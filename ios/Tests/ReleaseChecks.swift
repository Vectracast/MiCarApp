import Foundation

@main
struct ReleaseChecks {
  static func release(_ tag: String, draft: Bool = false, published: Bool = true) -> String {
    let date = published ? "\"2026-12-12T05:03:57Z\"" : "null"
    return """
      {"tag_name":"\(tag)","draft":\(draft),"prerelease":\(tag.contains("-preview.")),"published_at":\(date)}
      """
  }

  static func check(
    _ installed: String, pages: [[String]], status: Int = 200,
    headers: [String: String] = [:]
  ) async throws -> GitHubRelease? {
    var page = 0
    let result = try await GitHubReleases.check(installed: ReleaseVersion(installed)!) { request in
      precondition(request.value(forHTTPHeaderField: "Authorization") == nil)
      let url = request.url!
      precondition(
        url.absoluteString
          == "https://api.github.com/repos/Vectracast/MiCarApp/releases?per_page=100&page=\(page + 1)"
      )
      let body = "[" + pages[page].joined(separator: ",") + "]"
      page += 1
      var fields = headers
      if page < pages.count { fields["Link"] = "<https://api.github.com/next>; rel=\"next\"" }
      return (
        Data(body.utf8),
        HTTPURLResponse(
          url: url, statusCode: status, httpVersion: nil,
          headerFields: fields)!
      )
    }
    precondition(page == pages.count)
    return result
  }

  static func main() async throws {
    let build = "1.0-preview.5"
    let latest = "v1.0.0-preview.10"
    let result = try await check(
      build,
      pages: [
        [
          release("v1.0.0-preview.9"), release("v3.0", draft: true),
          release("v3.1", published: false),
        ],
        [
          release(latest), release("v2.0-beta.1"), release("v4.0/unsupported"),
          release("v1.0.0-preview.8"),
        ],
      ])
    precondition(
      result?.url.absoluteString == "https://github.com/Vectracast/MiCarApp/releases/tag/\(latest)")
    precondition(ReleaseVersion("v1.0.0-preview.5") == ReleaseVersion(build))
    precondition(ReleaseVersion("v1.10.0")! > ReleaseVersion("v1.9.1")!)
    let current = try await check(build, pages: [[release("v1.0.0-preview.5")]])
    let older = try await check(build, pages: [[release("v1.0.0-preview.4")]])
    precondition(current == nil && older == nil)
    let stable = try await check(build, pages: [[release(latest), release("v1.0.0")]])
    precondition(stable?.tag == "v1.0.0")
    let ignorePreview = try await check(
      "1.0", pages: [[release("v2.0.0-preview.1"), release("v1.0.1")]])
    precondition(ignorePreview?.tag == "v1.0.1")

    let failures: [(Int, [String: String], [String], UpdateError)] = [
      (200, [:], [], .noReleases), (200, [:], ["invalid"], .service),
      (404, [:], [], .access), (403, ["X-RateLimit-Remaining": "0"], [], .rateLimit),
      (429, [:], [], .rateLimit), (503, [:], [], .service),
    ]
    for (status, headers, data, expected) in failures {
      do {
        _ = try await check(build, pages: [data], status: status, headers: headers)
        preconditionFailure("Unexpected success for \(status)")
      } catch let error as UpdateError {
        precondition(error == expected)
      }
    }
    do {
      _ = try await GitHubReleases.check(installed: ReleaseVersion(build)!) { _ in
        throw URLError(.notConnectedToInternet)
      }
      preconditionFailure("Offline check succeeded")
    } catch let error as URLError {
      precondition(error.code == .notConnectedToInternet)
    }
    print("GitHub release selection, pagination and failure checks passed")
    if CommandLine.arguments.contains("--live") {
      let newest = try await GitHubReleases.check(installed: ReleaseVersion("0.0-preview.0"))
      guard let newest else { preconditionFailure("Expected a published release") }
      let same = try await GitHubReleases.check(installed: ReleaseVersion(newest.tag))
      precondition(same == nil)
      print("Public releases verified through \(newest.url)")
    }
  }
}
