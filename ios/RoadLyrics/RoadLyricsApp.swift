import SwiftUI
import UniformTypeIdentifiers

extension EnvironmentValues {
  var hasVerticalToolbar: Bool {
    if #available(iOS 27.1, *) { return toolbarVerticalEdge != nil }
    return false
  }
}

@main struct RoadLyricsApp: App {
  @StateObject private var player = Player()
  var body: some Scene {
    WindowGroup { RoadLyricsRoot(player: player) }
  }
}

private struct RoadLyricsRoot: View {
  @ObservedObject var player: Player
  @Environment(\.scenePhase) var scene
  @State private var pairing = false
  @State private var musicOpen = false
  @State private var musicPairing = false
  @State private var started = false
  @State private var wantsLyrics = false

  private func requestLyrics() {
    UserDefaults.standard.removeObject(forKey: "openLyricsOnLaunch")
    pairing = false
    wantsLyrics = true
    guard started else { return }
    if player.preview || (player.launch == .ready && !player.online) {
      player.reconnect()
    } else if case .failed = player.launch {
      player.reconnect()
    } else if player.online {
      player.open()
      showRequestedLyrics()
    }
  }
  private func showRequestedLyrics() {
    guard wantsLyrics, player.isLive, !pairing else { return }
    wantsLyrics = false
    musicOpen = true
  }

  var body: some View {
    ZStack {
      if player.launch == .ready {
        VehicleHome(player: player, pairing: $pairing, musicOpen: $musicOpen)
      } else {
        LaunchView(player: player, pairing: $pairing)
      }
    }
    .preferredColorScheme(.dark)
    .onReceive(NotificationCenter.default.publisher(for: .showCarLyrics)) { _ in
      requestLyrics()
    }
    .onOpenURL { url in
      guard url.scheme == "roadlyrics", url.host == "lyrics" else { return }
      requestLyrics()
    }
    .onChange(of: player.launch) { _, phase in
      if phase == .ready {
        showRequestedLyrics()
      } else if musicOpen {
        wantsLyrics = true
        musicOpen = false
      }
    }
    .sheet(isPresented: $pairing, onDismiss: showRequestedLyrics) { Pairing(player: player) }
    .fullScreenCover(isPresented: $musicOpen) {
      NowPlaying(player: player, pairing: $musicPairing) { musicOpen = false }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $musicPairing) { Pairing(player: player) }
    }
    .onAppear {
      guard !started else { return }
      started = true
      wantsLyrics = wantsLyrics || UserDefaults.standard.bool(forKey: "openLyricsOnLaunch")
      UserDefaults.standard.removeObject(forKey: "openLyricsOnLaunch")
      #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-previewLyrics") {
          wantsLyrics =
            wantsLyrics || ProcessInfo.processInfo.arguments.contains("-previewPlayer")
          player.demo()
          if ProcessInfo.processInfo.arguments.contains("-previewSettings") { pairing = true }
          return
        }
        if ProcessInfo.processInfo.arguments.contains("-importTest") {
          let url = URL.documentsDirectory.appending(path: "demo.roadlyrics")
          defer { try? FileManager.default.removeItem(at: url) }
          guard let p = try? Profile.decode(Data(contentsOf: url)), p.host == "127.0.0.1" else {
            player.profile = nil
            return
          }
          player.profile = p
          if ProcessInfo.processInfo.arguments.contains("-checkDenied") {
            Task { await player.checkDenied() }
          }
          if ProcessInfo.processInfo.arguments.contains("-checkMusic") {
            player.scan()
            Task { await player.checkMock() }
          }
        }
      #endif
      player.open()
    }
    .onChange(of: scene) { _, value in
      guard started else { return }
      if value == .active {
        #if DEBUG && targetEnvironment(simulator)
          if ProcessInfo.processInfo.arguments.contains("-importTest")
            && player.profile?.host != "127.0.0.1"
          {
            return
          }
          if ProcessInfo.processInfo.arguments.contains("-previewLyrics") && !player.isLive {
            return
          }
        #endif
        if !player.preview { player.open() }
      } else if value == .background && !player.preview {
        player.stop()
        if !player.pausedRetry { player.state = "等待重新连接" }
      }
    }
  }
}

struct Pairing: View {
  @ObservedObject var player: Player
  var body: some View {
    NavigationStack { PairingContent(player: player) }
  }
}

private struct PairingContent: View {
  private static let repository = URL(string: "https://github.com/Vectracast/MiCarApp")!
  private static let appVersion: String = {
    let bundle = Bundle.main
    let version =
      bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    guard let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String else {
      return version
    }
    return "\(version)（Build \(build)）"
  }()

  @ObservedObject var player: Player
  @Environment(\.hasVerticalToolbar) private var sideBar
  @State private var manual = false
  @State private var importing = false
  @State private var remove = false
  @State private var problem = ""
  @State private var server = ""
  @State private var pin = ""
  @Environment(\.dismiss) var dismiss
  var body: some View {
    ScrollViewReader { proxy in
      List {
        Section {
          LabeledContent("客户端包名", value: CarClientIdentity.packageName)
          DisclosureGroup {
            Text(CarClientIdentity.fingerprint).font(.system(.footnote, design: .monospaced))
              .textSelection(.enabled).accessibilityIdentifier("clientFingerprint")
          } label: {
            LabeledContent("客户端指纹", value: "SHA-256 · 已固定")
          }
        } header: {
          Text("车机协议身份")
        } footer: {
          Text("每次连接都会单独校验车机证书。")
        }
        if !player.online && (!sideBar || !player.discoveryStatus.isEmpty || player.found != nil) {
          Section {
            if !player.discoveryStatus.isEmpty { Text(player.discoveryStatus).font(.footnote) }
            if let found = player.found {
              LabeledContent("车机 IP", value: found.host)
              Text("车机证书 SHA-256").font(.caption)
              Text(found.fingerprint).font(.system(.footnote, design: .monospaced)).textSelection(
                .enabled)
              if player.profile == nil {
                Button("确认车机指纹并连接") { save(found.host, found.fingerprint) }
              }
            }
            if !sideBar {
              Button(player.searching ? "正在查找车机…" : "搜索车机并读取指纹") { player.scan() }
                .disabled(player.searching)
            }
          } header: {
            Text("局域网发现")
          } footer: {
            Text("请先核对首次发现的证书。车机指纹用于识别车辆，应用授权由车端验证。")
          }.id("discovery")
        }
        Section("音乐连接") {
          LabeledContent("当前状态", value: player.state)
          if let p = player.profile {
            LabeledContent("车机地址", value: p.host)
            if !sideBar {
              Button("使用已保存的配置重连", action: reconnect)
              Button("移除配对", role: .destructive) { remove = true }
            }
          }
          if !sideBar {
            Button("导入直连配置") { importing = true }
            DisclosureGroup("手动配置车机授权") { manualFields }
          }
          if !problem.isEmpty { Text(problem).foregroundStyle(.orange) }
        }
        Section("关于随行歌词") {
          LabeledContent("版本号", value: Self.appVersion)
          Link(destination: Self.repository) {
            HStack {
              VStack(alignment: .leading, spacing: 5) {
                Text("GitHub").foregroundStyle(.primary)
                Text(verbatim: Self.repository.absoluteString)
                  .font(.footnote).lineLimit(2).minimumScaleFactor(0.85)
              }
              Spacer(minLength: 6)
              Image(systemName: "arrow.up.right").font(.footnote).accessibilityHidden(true)
            }.contentShape(Rectangle())
          }
          .contextMenu {
            Button("复制 GitHub 地址", systemImage: "doc.on.doc") {
              UIPasteboard.general.string = Self.repository.absoluteString
            }
          }
        }
      }.navigationTitle("连接设置").navigationBarTitleDisplayMode(.inline)
        .toolbar {
          if #available(iOS 27.1, *), sideBar {
            ToolbarItem(placement: .topBarTrailing) {
              Button("完成", systemImage: "checkmark") { dismiss() }
            }.axisBehavior(.verticalPreferred)
            if !player.online {
              railAction(
                player.searching ? "查找中" : "搜索", "magnifyingglass", disabled: player.searching
              ) {
                player.scan()
              }
            }
            if player.profile != nil {
              railAction("重连", "arrow.clockwise", action: reconnect)
            }
            railAction("导入", "square.and.arrow.down") { importing = true }
            railAction("手动", "slider.horizontal.3") { manual = true }
            if player.profile != nil {
              ToolbarSpacer(.fixed, placement: .bottomBar)
              railAction("移除", "trash", color: .red) { remove = true }
            }
          } else {
            ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
          }
        }
        .onChange(of: player.searching) { _, searching in
          if searching && sideBar { withAnimation { proxy.scrollTo("discovery", anchor: .center) } }
        }
        .navigationDestination(isPresented: $manual) {
          Form {
            Section("手动配置车机授权") { manualFields }
            if !problem.isEmpty { Text(problem).foregroundStyle(.orange) }
          }
          .navigationTitle("手动配置").navigationBarTitleDisplayMode(.inline)
        }
        .confirmationDialog("移除本机的配对文件？", isPresented: $remove) {
          Button("移除配对", role: .destructive) {
            do { try player.forget() } catch { problem = "移除失败" }
          }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data]) { result in
          do {
            try player.configure(result.get())
            dismiss()
          } catch { problem = "请使用有效的车机直连配置，不支持转接文件。" }
        }
    }
  }

  private func reconnect() {
    player.reconnect()
    dismiss()
  }

  @ViewBuilder private var manualFields: some View {
    TextField("车机 IPv4", text: $server).keyboardType(.decimalPad)
    TextField("已核实的车机证书 SHA-256", text: $pin).textInputAutocapitalization(.never)
      .autocorrectionDisabled()
    Button("保存并连接") { save(server, pin) }.disabled(pin.isEmpty || server.isEmpty)
  }

  @available(iOS 27.1, *)
  private func railAction(
    _ label: String, _ symbol: String, color: Color = .white,
    disabled: Bool = false, action: @escaping () -> Void
  ) -> some ToolbarContent {
    ToolbarItem(placement: .bottomBar) {
      Button(action: action) {
        VStack(spacing: 5) {
          Image(systemName: symbol).font(.system(size: 18, weight: .medium))
          Text(label).font(.system(size: 11, weight: .medium))
        }.foregroundStyle(color).frame(width: 46, height: 46).contentShape(Rectangle())
      }.buttonStyle(.plain).disabled(disabled).accessibilityLabel(label)
    }.sharedBackgroundVisibility(.hidden).axisBehavior(.verticalPreferred)
  }

  private func save(_ host: String, _ fingerprint: String, port: UInt16 = 46666) {
    do {
      let p = Profile(
        host: host, port: port, fingerprint: fingerprint,
        signature: nil,
        relay: false)
      try Profile.save(JSONEncoder().encode(p))
      player.profile = Profile.load()
      if player.profile?.pin != player.found?.fingerprint { player.found = nil }
      player.reconnect()
      dismiss()
    } catch { problem = "请检查车机地址和服务端证书指纹。" }
  }
}
