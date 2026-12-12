import Foundation

/// Our preview tags use the bundle build number, e.g. 1.0 (5) → v1.0.0-preview.5.
struct ReleaseVersion: Comparable {
  let numbers: [Int]
  let preview: Int?

  init?(_ tag: String) {
    let raw = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    let parts = raw.components(separatedBy: "-preview.")
    let fields = parts[0].components(separatedBy: ".")
    guard (2...3).contains(fields.count), parts.count <= 2 else { return nil }
    func number(_ text: String) -> Int? {
      guard !text.isEmpty, text.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
      return Int(text)
    }
    var parsed = fields.compactMap(number)
    guard parsed.count == fields.count else { return nil }
    if parsed.count == 2 { parsed.append(0) }
    numbers = parsed
    if parts.count == 2 {
      guard let build = number(parts[1]) else { return nil }
      preview = build
    } else {
      preview = nil
    }
  }

  static func < (lhs: Self, rhs: Self) -> Bool {
    if lhs.numbers != rhs.numbers { return lhs.numbers.lexicographicallyPrecedes(rhs.numbers) }
    guard let left = lhs.preview else { return false }
    guard let right = rhs.preview else { return true }
    return left < right
  }

  static let bundleVersion =
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
  static let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
  static let display = "\(bundleVersion)（Build \(build)）"
  static let installed = ReleaseVersion(
    Bundle.main.object(forInfoDictionaryKey: "ReleaseChannel") as? String == "preview"
      ? "\(bundleVersion)-preview.\(build)" : bundleVersion)
}

struct GitHubRelease: Decodable {
  let tag: String
  let draft: Bool
  let prerelease: Bool
  let published: String?
  var url: URL { GitHubReleases.repository.appendingPathComponent("releases/tag/\(tag)") }

  private enum CodingKeys: String, CodingKey {
    case tag = "tag_name"
    case draft, prerelease
    case published = "published_at"
  }
}

enum UpdateError: LocalizedError {
  case access, rateLimit, noReleases, service, version

  var errorDescription: String? {
    switch self {
    case .access: return "暂时无法访问 GitHub 仓库，请稍后重试。"
    case .rateLimit: return "GitHub 请求次数已达上限，请稍后再试。"
    case .noReleases: return "暂时没有适用于当前版本的发布记录。"
    case .service: return "无法读取 GitHub 发布信息，请稍后再试。"
    case .version: return "无法识别当前安装版本。"
    }
  }
}

enum GitHubReleases {
  static let project = "Vectracast/MiCarApp"
  static let repository = URL(string: "https://github.com/\(project)")!

  static func check(installed: ReleaseVersion? = ReleaseVersion.installed) async throws
    -> GitHubRelease?
  {
    guard let installed else { throw UpdateError.version }
    let config = URLSessionConfiguration.ephemeral
    config.urlCache = nil
    config.httpCookieStorage = nil
    config.urlCredentialStorage = nil
    config.timeoutIntervalForRequest = 12
    config.timeoutIntervalForResource = 20
    let session = URLSession(configuration: config)
    defer { session.invalidateAndCancel() }
    return try await check(installed: installed) { request in
      try await session.data(for: request)
    }
  }

  static func check(
    installed: ReleaseVersion,
    load: (URLRequest) async throws -> (Data, URLResponse)
  ) async throws -> GitHubRelease? {
    var page = 1
    var latest: (version: ReleaseVersion, release: GitHubRelease)?
    while true {
      try Task.checkCancellation()
      // /latest excludes all of the project's preview releases.
      let url = URL(
        string: "https://api.github.com/repos/\(project)/releases?per_page=100&page=\(page)")!
      var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
      request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
      request.setValue("RoadLyrics-iOS", forHTTPHeaderField: "User-Agent")
      request.setValue("2026-03-10", forHTTPHeaderField: "X-GitHub-Api-Version")
      let (data, response) = try await load(request)
      try Task.checkCancellation()
      guard let http = response as? HTTPURLResponse else { throw UpdateError.service }
      switch http.statusCode {
      case 200: break
      case 429: throw UpdateError.rateLimit
      case 403
      where http.value(forHTTPHeaderField: "X-RateLimit-Remaining") == "0"
        || http.value(forHTTPHeaderField: "Retry-After") != nil:
        throw UpdateError.rateLimit
      case 401, 403, 404: throw UpdateError.access
      default: throw UpdateError.service
      }
      guard let releases = try? JSONDecoder().decode([GitHubRelease].self, from: data) else {
        throw UpdateError.service
      }
      for release in releases where !release.draft && release.published != nil {
        guard let version = ReleaseVersion(release.tag),
          !release.prerelease || version.preview != nil,
          installed.preview != nil || version.preview == nil
        else { continue }
        if latest.map({ $0.version < version }) ?? true { latest = (version, release) }
      }
      guard http.value(forHTTPHeaderField: "Link")?.contains("rel=\"next\"") == true else { break }
      page += 1
    }
    guard let latest else { throw UpdateError.noReleases }
    return installed < latest.version ? latest.release : nil
  }
}
