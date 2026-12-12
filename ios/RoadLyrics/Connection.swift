import CryptoKit
import Foundation
import Network
import Security

struct Profile: Codable {
  let host: String
  let port: UInt16
  let fingerprint: String
  // Decode legacy profiles. The fixed MIS identity takes precedence over their signature.
  let signature: String?
  var effectiveSignature: String { CarClientIdentity.fingerprint }
  let relay: Bool?
  var pin: String { fingerprint.lowercased().replacingOccurrences(of: ":", with: "") }
  static func decode(_ data: Data) throws -> Self {
    guard data.count <= 8192 else { throw Wire.Failure.invalid }
    let p = try JSONDecoder().decode(Self.self, from: data)
    guard p.relay != true,
      p.port > 0,
      p.pin.count == 64,
      p.pin.allSatisfy(\.isHexDigit),
      isLocal(p.host)
    else { throw Wire.Failure.invalid }
    return p
  }
  static func isLocal(_ host: String) -> Bool {
    guard let addr = IPv4Address(host) else { return false }
    let a = addr.rawValue
    return
      a[0] == 10 || (a[0] == 192 && a[1] == 168) || (a[0] == 172 && (16...31).contains(a[1]))
      || isSimulatorLoopback(a)
  }
  private static func isSimulatorLoopback(_ a: Data) -> Bool {
    #if targetEnvironment(simulator) && DEBUG
      return a[0] == 127
    #else
      return false
    #endif
  }
  static var file: URL { URL.applicationSupportDirectory.appending(path: "music.json") }
  static func load() -> Self? {
    guard let data = try? Data(contentsOf: file) else { return nil }
    return try? decode(data)
  }
  static func save(_ data: Data) throws {
    _ = try decode(data)
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    var url = file
    try data.write(to: url, options: [.atomic, .completeFileProtection])
    var flags = URLResourceValues()
    flags.isExcludedFromBackup = true
    try url.setResourceValues(flags)
  }
}

@MainActor final class MusicLink {
  var onReady: (() -> Void)?
  var onMessage: ((Wire.Fields) -> Void)?
  var onEnd: ((String) -> Void)?
  private var socket: NWConnection?
  private var decoder = Wire.Decoder()
  private var timer: Timer?
  private var last = Date(), sentProbe = false
  private var serial = 0
  var authorized = false
  private var sentIdentity = false
  private var receivedBytes = 0
  private var finishedHandshake = false
  var stopRetry = false
  func start(_ p: Profile) {
    let tls = NWProtocolTLS.Options()
    let options = tls.securityProtocolOptions
    sec_protocol_options_set_min_tls_protocol_version(options, .TLSv12)
    sec_protocol_options_set_max_tls_protocol_version(options, .TLSv12)
    let pin = p.pin
    sec_protocol_options_set_verify_block(
      options,
      { _, trust, done in
        let server = sec_trust_copy_ref(trust).takeRetainedValue()
        guard let chain = SecTrustCopyCertificateChain(server) as? [SecCertificate],
          let leaf = chain.first
        else {
          done(false)
          return
        }
        let actual = SHA256.hash(data: SecCertificateCopyData(leaf) as Data).map {
          String(format: "%02x", $0)
        }.joined()
        done(pin == actual)
      }, .global())
    let parameters = NWParameters(tls: tls, tcp: NWProtocolTCP.Options())
    #if !targetEnvironment(simulator)
      parameters.requiredInterfaceType = .wifi
    #endif
    guard let port = NWEndpoint.Port(rawValue: p.port) else { return }
    let c = NWConnection(host: NWEndpoint.Host(p.host), port: port, using: parameters)
    socket = c
    c.stateUpdateHandler = { [weak self] state in
      Task { @MainActor [weak self] in
        guard let self, self.socket != nil else { return }
        switch state {
        case .ready:
          self.finishedHandshake = true
          self.onReady?()
          self.receive()
        case .failed(let error):
          if case .tls = error {
            self.stopRetry = true
            self.fail("证书校验或 TLS 握手失败")
          } else {
            self.fail("等待车载网络")
          }
        case .waiting(let error):
          if case .posix(.EPERM) = error {
            self.stopRetry = true
            self.fail("请在设置中允许本地网络访问")
          }
        default: break
        }
      }
    }
    c.start(queue: .main)
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      Task { @MainActor [weak self] in self?.check() }
    }
  }
  private func check() {
    let idle = Date().timeIntervalSince(last)
    if !authorized && idle > 10 {
      fail("连接超时")
      return
    }
    if idle > 42 {
      fail("车机没有响应")
      return
    }
    if authorized && idle > 22 && !sentProbe {
      sentProbe = true
      onHeartbeat?()
    }
  }
  var onHeartbeat: (() -> Void)?
  private func receive() {
    socket?.receive(minimumIncompleteLength: 1, maximumLength: 65536) {
      [weak self] bytes, _, complete, error in
      Task { @MainActor [weak self] in
        guard let self, self.socket != nil else { return }
        if let bytes {
          self.receivedBytes += bytes.count
          do {
            let packets = try self.decoder.push(bytes)
            for event in packets where self.socket != nil {
              self.last = Date()
              self.sentProbe = false
              self.onMessage?(event)
            }
          } catch {
            self.fail("音乐数据格式异常")
            return
          }
        }
        if complete || error != nil { self.fail("连接断开") } else { self.receive() }
      }
    }
  }
  @discardableResult func send(_ type: Int, _ caller: String, _ data: Data) -> Int {
    if type == 1 { sentIdentity = true }
    let id = serial
    serial = (id + 1) % 255
    socket?.send(
      content: Wire.message(id, type, caller, data),
      completion: .contentProcessed { [weak self] error in
        if error != nil { Task { @MainActor [weak self] in self?.fail("发送失败") } }
      })
    return id
  }
  func fail(_ text: String, invalidAuthorizationReply: Bool = false) {
    guard socket != nil else { return }
    if finishedHandshake && sentIdentity && !authorized {
      stopRetry = true
      close()
      if invalidAuthorizationReply {
        onEnd?("已通过车机证书校验。授权回复中没有有效的会话标识。")
      } else if receivedBytes == 0 {
        onEnd?("已通过车机证书校验。发起应用授权后未收到任何回复（" + text + "）。")
      } else {
        onEnd?("已通过车机证书校验。收到数据，但无法确认应用授权（" + text + "）。")
      }
    } else {
      close()
      onEnd?(text)
    }
  }
  func close() {
    timer?.invalidate()
    timer = nil
    socket?.cancel()
    socket = nil
  }
}
