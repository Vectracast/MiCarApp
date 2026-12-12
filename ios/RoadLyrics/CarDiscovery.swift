import CryptoKit
import Foundation
import Network
import Security

struct CarEndpoint: Equatable {
  let host: String
  let fingerprint: String
}

// Resolve only advertised MIS services. The proxy listens separately from the SRV port.
@MainActor
final class CarDiscovery: NSObject, @MainActor NetServiceBrowserDelegate,
  @MainActor NetServiceDelegate
{
  private let browser = NetServiceBrowser()
  private let path = NWPathMonitor(requiredInterfaceType: .wifi)
  private var services = [NetService]()
  private var probes = [String: NWConnection]()
  private var timer: Task<Void, Never>?
  private var finished = false
  private var gateway: String?
  private var expected: String?
  private var different = false
  var onStatus: ((String) -> Void)?
  var onResult: ((CarEndpoint?, String, Bool) -> Void)?

  func start(pin: String?, testProfile: Profile? = nil) {
    expected = pin
    #if DEBUG && targetEnvironment(simulator)
      if let testProfile, testProfile.host == "127.0.0.1" {
        readCertificate(testProfile.host, port: testProfile.port)
        timer = Task { [weak self] in
          do { try await Task.sleep(for: .seconds(6)) } catch { return }
          self?.finish(nil, "模拟车机证书校验失败", stop: true)
        }
        return
      }
    #endif
    browser.delegate = self
    browser.searchForServices(ofType: "_mis._tcp.", inDomain: "local.")
    path.pathUpdateHandler = { [weak self] update in
      Task { @MainActor in
        for endpoint in update.gateways {
          if case .hostPort(.ipv4(let addr), _) = endpoint, addr.debugDescription == "172.31.2.1" {
            self?.gateway = "172.31.2.1"
          }
        }
      }
    }
    path.start(queue: .main)
    timer = Task { [weak self] in
      do {
        try await Task.sleep(for: .seconds(3))
        if let host = self?.gateway { self?.readCertificate(host) }
        try await Task.sleep(for: .seconds(6))
        if let self {
          self.finish(
            nil, self.different ? "车机证书与已配对的指纹不符" : "未发现车机音乐服务，请检查热点与本地网络权限", stop: self.different)
        }
      } catch {}
    }
  }

  func netServiceBrowser(
    _ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool
  ) {
    guard !finished, services.count < 8 else { return }
    services.append(service)
    service.delegate = self
    service.resolve(withTimeout: 4)
  }
  func netServiceDidResolveAddress(_ sender: NetService) {
    guard !finished else { return }
    for data in sender.addresses ?? [] {
      guard data.count >= MemoryLayout<sockaddr_in>.size else { continue }
      let address = data.withUnsafeBytes { $0.loadUnaligned(as: sockaddr_in.self) }
      guard address.sin_family == AF_INET else { continue }
      var ip = address.sin_addr
      let host = withUnsafeBytes(of: &ip) { $0.map(String.init).joined(separator: ".") }
      if Profile.isLocal(host) {
        readCertificate(host)
        return
      }
    }
  }
  func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {
    if errorDict[NetService.errorCode]?.intValue == -65570 {
      finish(nil, "请在设置中允许本地网络访问", stop: true)
    }
  }

  // Discovery never authenticates or transmits application data.
  private func readCertificate(_ host: String, port: UInt16 = 46666) {
    guard !finished, probes[host] == nil, Profile.isLocal(host) else { return }
    onStatus?("发现 " + host + "，正在读取车机指纹")
    let tls = NWProtocolTLS.Options()
    let opts = tls.securityProtocolOptions
    sec_protocol_options_set_min_tls_protocol_version(opts, .TLSv12)
    sec_protocol_options_set_max_tls_protocol_version(opts, .TLSv12)
    sec_protocol_options_set_verify_block(
      opts,
      { [weak self] _, trust, done in
        defer { done(false) }
        let server = sec_trust_copy_ref(trust).takeRetainedValue()
        guard let leaf = (SecTrustCopyCertificateChain(server) as? [SecCertificate])?.first else {
          return
        }
        let pin = SHA256.hash(data: SecCertificateCopyData(leaf) as Data).map {
          String(format: "%02x", $0)
        }.joined()
        Task { @MainActor in
          guard let self, !self.finished else { return }
          guard self.expected == nil || self.expected == pin else {
            self.different = true
            return
          }
          self.finish(CarEndpoint(host: host, fingerprint: pin), "已读取车机指纹，等待应用授权")
        }
      }, .global())
    let params = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
    #if !targetEnvironment(simulator)
      params.requiredInterfaceType = .wifi
    #endif
    guard let endpointPort = NWEndpoint.Port(rawValue: port) else { return }
    let c = NWConnection(host: NWEndpoint.Host(host), port: endpointPort, using: params)
    probes[host] = c
    c.start(queue: .main)
  }
  private func finish(_ result: CarEndpoint?, _ message: String, stop: Bool = false) {
    guard !finished else { return }
    cancel()
    onResult?(result, message, stop)
  }
  func cancel() {
    finished = true
    timer?.cancel()
    browser.stop()
    services.forEach { $0.stop() }
    path.cancel()
    probes.values.forEach { $0.cancel() }
    probes.removeAll()
  }
}
