import AppIntents
import Foundation

extension Notification.Name {
  static let showCarLyrics = Notification.Name("RoadLyrics.Show")
}

struct ShowCarLyrics: AppIntent {
  static var title: LocalizedStringResource = "显示车载歌词"
  static var description = IntentDescription("连接已配对的音乐服务，并回到正在播放的歌词。")
  @available(iOS 26.0, *)
  static var supportedModes: IntentModes { .foreground(.immediate) }
  static var openAppWhenRun: Bool { true }

  @MainActor func perform() async throws -> some IntentResult {
    // Persist the destination so a cold launch can open the player after creating the home view.
    UserDefaults.standard.set(true, forKey: "openLyricsOnLaunch")
    NotificationCenter.default.post(name: .showCarLyrics, object: nil)
    return .result()
  }
}
struct LyricsShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: ShowCarLyrics(), phrases: ["打开\(.applicationName)的车载歌词"],
      shortTitle: "显示车载歌词", systemImageName: "music.note.list")
  }
}
