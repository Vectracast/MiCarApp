import SwiftUI
import UniformTypeIdentifiers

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
  @State private var importing = false
  @State private var remove = false
  @State private var problem = ""
  @State private var server = ""
  @State private var pin = ""
  @Environment(\.dismiss) var dismiss
  var body: some View {
    NavigationStack {
      List {
        Section {
          LabeledContent("客户端包名", value: CarClientIdentity.packageName)
          Label("客户端 SHA-256 · 已固定", systemImage: "checkmark.circle.fill")
            .font(.footnote).foregroundStyle(.mint)
          Text(CarClientIdentity.fingerprint).font(.system(.footnote, design: .monospaced))
            .textSelection(.enabled).accessibilityIdentifier("clientFingerprint")
        } header: {
          Text("车机协议身份")
        } footer: {
          Text("使用已指定的固定包名和客户端指纹。车机证书仍单独校验。")
        }
        if !player.online {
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
            Button(player.searching ? "正在查找车机…" : "搜索车机并读取指纹") { player.scan() }.disabled(
              player.searching)
          } header: {
            Text("局域网发现")
          } footer: {
            Text("请先核对首次发现的证书。车机指纹用于识别车辆，应用授权由车端验证。")
          }
        }
        Section("音乐连接") {
          LabeledContent("当前状态", value: player.state)
          if let p = player.profile {
            LabeledContent("车机地址", value: p.host)
            Button("使用已保存的配置重连") {
              player.reconnect()
              dismiss()
            }
            Button("移除配对", role: .destructive) { remove = true }
          }
          Button("导入直连配置") { importing = true }
          DisclosureGroup("手动配置车机授权") {
            TextField("车机 IPv4", text: $server).keyboardType(.decimalPad)
            TextField("已核实的车机证书 SHA-256", text: $pin).textInputAutocapitalization(.never)
              .autocorrectionDisabled()
            Button("保存并连接") {
              save(server, pin)
            }.disabled(pin.isEmpty || server.isEmpty)
          }
          Text("直连配置保存车机地址和服务端证书指纹。客户端身份已固定。").font(.footnote).foregroundStyle(.secondary)
          if !problem.isEmpty { Text(problem).foregroundStyle(.orange) }
        }
        Section("上车自动打开") {
          Text("在 Wi-Fi 设置中为车机热点开启自动加入。")
          Text("在快捷指令中添加个人自动化，选择加入该 Wi-Fi 时立即运行，操作选「显示车载歌词」。")
          Text("也可以选择「打开 App」，然后选「随行歌词」。")
          Text("首次连接请允许访问本地网络。锁屏时可能需要先解锁。")
        }
      }.navigationTitle("连接与自动化").navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("完成") { dismiss() } }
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
