import SwiftUI

/// Owned by the settings screen so scrolling a list cell into view never starts another request.
@MainActor @Observable
final class ReleaseCheck {
  private(set) var request = 0
  private(set) var checking = false
  private(set) var available: GitHubRelease?
  private(set) var failure: String?
  var showingNotice = false
  private var completedRequest: Int?

  func tapped() {
    if available != nil {
      showingNotice = true
    } else if !checking {
      request += 1
    }
  }

  func run() async {
    guard completedRequest != request else { return }
    checking = true
    defer { checking = false }
    failure = nil
    do {
      let result = try await GitHubReleases.check()
      guard !Task.isCancelled else { return }
      available = result
    } catch {
      guard !Task.isCancelled else { return }
      failure =
        (error as? UpdateError)?.errorDescription
        ?? "请检查网络是否可以访问 GitHub，然后重试。"
    }
    // Returning from another settings page must not repeat a dismissed alert.
    completedRequest = request
    showingNotice = available != nil || request > 0
  }
}

struct ReleaseUpdateRow: View {
  let check: ReleaseCheck

  var body: some View {
    Button(action: check.tapped) {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text("版本号").foregroundStyle(.primary)
          Text(ReleaseVersion.display).font(.footnote).monospacedDigit().foregroundStyle(.secondary)
        }
        Spacer(minLength: 6)
        if check.checking {
          ProgressView().controlSize(.small).accessibilityLabel("正在检查更新")
        } else {
          Text(check.available == nil ? "检查更新" : "查看新版")
            .foregroundStyle(.tint).font(.callout)
        }
      }.contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .disabled(check.checking)
    .accessibilityIdentifier("checkForUpdates")
  }
}

struct ReleaseCheckPresenter: ViewModifier {
  @Bindable var check: ReleaseCheck
  @Environment(\.openURL) private var openURL

  private var title: String {
    if check.available != nil { return "发现新版本" }
    return check.failure == nil ? "已是最新版本" : "检查更新失败"
  }

  func body(content: Content) -> some View {
    content
      .task(id: check.request) { await check.run() }
      .alert(title, isPresented: $check.showingNotice) {
        if let release = check.available {
          Button("查看更新") { openURL(release.url) }
          Button("稍后", role: .cancel) {}
        } else if check.failure != nil {
          Button("重试", action: check.tapped)
          Button("取消", role: .cancel) {}
        } else {
          Button("好", role: .cancel) {}
        }
      } message: {
        if let release = check.available {
          Text("随行歌词 \(release.tag) 已发布。可前往 GitHub 查看更新并下载 IPA，重新签名后安装。")
        } else if let failure = check.failure {
          Text(failure)
        } else {
          Text("随行歌词 \(ReleaseVersion.display)")
        }
      }
  }
}
