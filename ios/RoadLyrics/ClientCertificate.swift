import CryptoKit
import Foundation
import Security

struct ClientCertificate {
  let fingerprint: String
  let source: String

  static let current: ClientCertificate? = {
    guard let url = Bundle.main.url(forResource: "RoadLyricsClient", withExtension: "cer"),
      let data = try? Data(contentsOf: url), !data.isEmpty, data.count <= 65536,
      let cert = SecCertificateCreateWithData(nil, data as CFData)
    else { return nil }
    #if targetEnvironment(simulator)
      guard SecCertificateCopySubjectSummary(cert) as String? == Bundle.main.bundleIdentifier else {
        return nil
      }
      let source = "模拟器测试证书"
    #else
      let source = "本次构建的签名证书"
    #endif
    let der = SecCertificateCopyData(cert) as Data
    let digest = SHA256.hash(data: der).map { String(format: "%02x", $0) }.joined(separator: ":")
    return ClientCertificate(fingerprint: digest, source: source)
  }()
}
