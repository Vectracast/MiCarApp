import SwiftUI

private struct HingeReader: ViewModifier {
  @Binding var half: Bool
  @Binding var closed: Bool?
  @ViewBuilder func body(content: Content) -> some View {
    if #available(iOS 27.1, *) {
      content.onHingeChange { _, update in
        half = update.hinge?.status == .partiallyOpen
        closed = update.hinge.map { $0.status == .closed }
      }
    } else {
      content
    }
  }
}
struct NowPlaying: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  var close: () -> Void = {}
  @AppStorage("largeLyrics") private var bigger = false
  @State private var half = false
  @State private var closed: Bool?
  @State private var page = PlayerPage.lyrics
  @GestureState private var pageDrag: CGFloat?
  @State private var queueOpen = false
  @State private var starControls = false
  @State private var hiddenTimer: Task<Void, Never>?
  @State private var special = true
  @Environment(\.accessibilityReduceMotion) var reduced
  @Environment(\.accessibilityVoiceOverEnabled) var voiceOver
  private func mode(_ g: GeometryProxy) -> Screen {
    let w = g.size.width + g.safeAreaInsets.leading + g.safeAreaInsets.trailing
    let h = g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom
    if let closed { return w > h ? (closed ? .wide : .landscape) : (closed ? .compact : .portrait) }
    return Screen(width: w, height: h)
  }
  var body: some View {
    GeometryReader { g in
      let screen = mode(g)
      ZStack {
        LinearGradient(
          colors: [player.palette.top, player.palette.base], startPoint: .topTrailing,
          endPoint: .bottomLeading
        )
        .ignoresSafeArea()
        if !player.isLive {
          landing.buttonStyle(.plain)
        } else if half && g.size.height > g.size.width {
          folded(g).buttonStyle(.plain)
        } else if screen == .wide && special {
          stars.buttonStyle(.plain).statusBarHidden(true)
        } else {
          standard(screen)
        }
      }
      .frame(width: g.size.width, height: g.size.height)
      .overlay(alignment: .bottom) {
        if !player.notice.isEmpty {
          Button {
            player.notice = ""
          } label: {
            Label(player.notice, systemImage: "xmark.circle.fill").font(.footnote).padding(12)
              .background(.ultraThinMaterial, in: Capsule())
          }
        }
      }
      .foregroundStyle(.white)
      .onChange(of: screen) { _, _ in
        starControls = false
        special = true
      }
      .onChange(of: player.returnToSong) { _, _ in
        page = .lyrics
        queueOpen = false
        special = true
      }
      .sheet(isPresented: $queueOpen) { queueSheet }
    }.modifier(HingeReader(half: $half, closed: $closed))
      #if DEBUG && targetEnvironment(simulator)
        .task {
          let args = ProcessInfo.processInfo.arguments
          guard args.contains("-previewLyrics"), args.contains("-layoutTour") else { return }
          do {
            try await Task.sleep(for: .seconds(5))
            flip(.cover)
            try await Task.sleep(for: .seconds(6))
            let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
              .first
            scene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
            try await Task.sleep(for: .seconds(6))
            toggleControls()
          } catch { return }
        }
      #endif
  }
  private var landing: some View {
    VStack(spacing: 18) {
      Image(systemName: "waveform").font(.system(size: 54, weight: .thin))
      Text(player.profile == nil ? "随行歌词" : player.pausedRetry ? "等待车机授权" : "正在连接车机").font(
        .largeTitle.bold())
      Text(player.searching || player.profile == nil ? player.discoveryStatus : player.state)
        .font(.body).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75))
      Label("客户端身份已固定 · " + CarClientIdentity.packageName, systemImage: "checkmark.seal")
        .font(.footnote).foregroundStyle(.white.opacity(0.84))
      if let endpoint = player.found {
        Text(endpoint.host + "  ·  SHA-256 " + String(endpoint.fingerprint.prefix(10)) + "…").font(
          .footnote.monospaced()
        ).opacity(0.74)
      }
      HStack {
        Button(player.found == nil ? "直连设置" : "查看指纹与授权") { pairing = true }.padding(.horizontal, 24)
          .frame(height: 48).background(
            .white, in: Capsule()
          ).foregroundStyle(.black)
        Button("本地演示") { player.demo() }.padding(.horizontal, 24).frame(height: 48).background(
          .white.opacity(0.14), in: Capsule())
      }
    }.padding(24)
  }
  private func standard(_ screen: Screen) -> some View {
    let portrait = screen == .portrait || screen == .compact
    return NavigationStack {
      GeometryReader { available in
        if portrait { vertical(screen, available) } else { horizontal(screen, available) }
      }
      .buttonStyle(.plain).background(
        LinearGradient(
          colors: [player.palette.top, player.palette.base], startPoint: .topTrailing,
          endPoint: .bottomLeading
        ).ignoresSafeArea()
      )
      .navigationBarTitleDisplayMode(.inline)
      .toolbarBackground(.hidden, for: .navigationBar, .bottomBar)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            close()
          } label: {
            Label("收起播放器", systemImage: "chevron.down")
          }
        }
        if screen == .portrait {
          ToolbarItem(placement: .principal) { pageIndicator }
        }
        if screen != .portrait {
          ToolbarItemGroup(placement: .bottomBar) {
            Button {
              bigger.toggle()
            } label: {
              Label("歌词字号", systemImage: "textformat.size")
            }
            if portrait {
              Button {
                flip(page.other)
              } label: {
                Label("切换歌词", systemImage: page == .lyrics ? "square.stack" : "quote.bubble")
              }
            }
            Button {
              queueOpen = true
            } label: {
              Label("播放列表", systemImage: "list.bullet")
            }
          }
        }
      }
    }.tint(.white)
  }
  private var pageIndicator: some View {
    Button {
      flip(page.other)
    } label: {
      HStack(spacing: 5) {
        ForEach(PlayerPage.allCases, id: \.self) { item in
          Capsule().fill(.white.opacity(page == item ? 0.9 : 0.33))
            .frame(width: page == item ? 11 : 4, height: 4)
        }
      }.frame(width: 44, height: 44).contentShape(Rectangle())
    }.accessibilityLabel("切换页面").accessibilityValue(page == .lyrics ? "歌词" : "封面")
  }
  private func vertical(_ screen: Screen, _ g: GeometryProxy) -> some View {
    let large = screen == .portrait
    let space: CGFloat = large ? min(62, g.size.width * 0.09) : 24
    let width = g.size.width
    let x = (page == .lyrics ? -width : 0) + (pageDrag ?? 0)
    return ZStack {
      coverPage(large: large, space: space, width: width)
        .offset(x: x).allowsHitTesting(page == .cover).accessibilityHidden(page != .cover)
      lyricsPage(screen, large: large, space: space)
        .contentShape(Rectangle())
        .simultaneousGesture(pageSwipe(width))
        .offset(x: x + width).allowsHitTesting(page == .lyrics).accessibilityHidden(page != .lyrics)
    }
    .frame(width: width, height: g.size.height).clipped()
    .animation(reduced || pageDrag != nil ? nil : .snappy(duration: 0.28), value: x)
  }
  private func pageSwipe(_ width: CGFloat) -> some Gesture {
    DragGesture(minimumDistance: 12, coordinateSpace: .global)
      .updating($pageDrag) { drag, offset, _ in
        offset = page.offset(for: drag.translation, width: width)
      }
      .onEnded { drag in
        if page.shouldFlip(
          for: drag.translation, predictedX: drag.predictedEndTranslation.width, width: width)
        {
          flip(page.other)
        }
      }
  }
  private func coverPage(large: Bool, space: CGFloat, width: CGFloat) -> some View {
    VStack(spacing: large ? 14 : 9) {
      GeometryReader { box in
        let side = max(box.size.width, box.size.height)
        Artwork(image: player.artwork)
          .frame(width: side, height: side)
          .position(x: box.size.width / 2, y: box.size.height / 2)
      }
      .clipped()
      .mask(
        LinearGradient(
          stops: [
            .init(color: .white, location: 0), .init(color: .white, location: 0.76),
            .init(color: large ? .white : .clear, location: 1),
          ], startPoint: .leading, endPoint: .trailing)
      )
      .mask(
        LinearGradient(
          stops: [
            .init(color: .clear, location: 0), .init(color: .white, location: 0.2),
            .init(color: .white, location: 0.69), .init(color: .clear, location: 1),
          ], startPoint: .top, endPoint: .bottom)
      )
      .ignoresSafeArea(edges: .top)
      .contentShape(Rectangle()).onTapGesture { flip(.lyrics) }
      .simultaneousGesture(pageSwipe(width))
      .accessibilityAddTraits(.isButton).accessibilityLabel("显示歌词")
      VStack(spacing: large ? 19 : 12) {
        heading(large ? 27 : 23, withArt: false, showPages: !large)
          .simultaneousGesture(pageSwipe(width))
        if large {
          TimelineView(.periodic(from: .now, by: 0.2)) { _ in
            Button {
              flip(.lyrics)
            } label: {
              Text(player.currentVerse?.text ?? "查看歌词").lineLimit(1).frame(
                maxWidth: .infinity, alignment: .leading)
            }
          }
          HStack {
            icon("quote.bubble", "歌词") { flip(.lyrics) }
            Spacer()
          }.opacity(0.75)
        }
        Scrubber(player: player)
        transport(full: true, sizeButton: large, queueButton: large)
      }.padding(.horizontal, space).padding(.bottom, large ? 27 : 10)
    }
  }
  private func lyricsPage(_ screen: Screen, large: Bool, space: CGFloat) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      heading(large ? 26 : 22, withArt: !large, showPages: !large)
      lyrics(screen)
      HStack(spacing: 12) {
        playCircle
        if large { icon("textformat.size", "歌词字号") { bigger.toggle() } }
        Spacer()
        if large { icon("list.bullet", "播放列表") { queueOpen = true } }
      }
    }.padding(.top, large ? 24 : 10).padding(.bottom, 10).padding(.horizontal, space)
  }
  private func flip(_ target: PlayerPage) {
    withAnimation(reduced ? nil : .easeInOut(duration: 0.28)) { page = target }
  }
  private func horizontal(_ screen: Screen, _ g: GeometryProxy) -> some View {
    let small = screen == .wide
    return HStack(spacing: small ? 14 : 28) {
      VStack(spacing: 4) {
        Artwork(image: player.artwork).frame(maxWidth: .infinity, maxHeight: .infinity)
          .mask(
            RadialGradient(
              colors: [.white, .white, .clear], center: .center, startRadius: 0,
              endRadius: min(g.size.width * 0.31, g.size.height * 0.57)))
        transport(full: false).padding(.horizontal, small ? 10 : 65)
      }.frame(width: g.size.width * 0.53)
      VStack(alignment: .leading, spacing: 12) {
        heading(small ? 19 : 25, withArt: false)
        lyrics(screen)
        Scrubber(player: player)
      }.padding(.top, small ? 6 : 40)
    }.padding(.bottom, small ? 6 : 30).padding(.trailing, 10)
  }
  private func folded(_ g: GeometryProxy) -> some View {
    let seam = (g.size.height + g.safeAreaInsets.bottom - g.safeAreaInsets.top) / 2
    let diameter = min(g.size.width * 0.51, seam * 0.88)
    return VStack(spacing: 0) {
      HStack(spacing: g.size.width * 0.055) {
        Record(player: player).frame(width: diameter, height: diameter)
          .offset(x: -g.size.width * 0.11)
          .frame(width: g.size.width * 0.40, alignment: .leading)
        lyrics(.portrait, half: true).padding(.trailing, 25)
      }.frame(height: seam - 14).clipped()
        .overlay(alignment: .topLeading) {
          round("chevron.down", "收起播放器") { close() }.padding(.leading, 16)
        }
      VStack(spacing: 10) {
        CoverShelf(player: player)
        HStack(spacing: 0) {
          Button {
            queueOpen = true
          } label: {
            Text(player.title + "  ·  " + player.artist).font(.subheadline).lineLimit(1).frame(
              maxWidth: .infinity, alignment: .leading)
          }.padding(.leading, 18)
          transport(full: false, mini: true)
        }.padding(.trailing, 12).frame(maxWidth: max(350, g.size.width * 0.635)).frame(height: 52)
          .background(.white.opacity(0.13), in: Capsule()).overlay(
            Capsule().stroke(.white.opacity(0.20)))
      }.padding(.top, 22).padding(.bottom, 30)
    }
  }
  private var stars: some View {
    ZStack {
      StarLyrics(player: player, controls: starControls || voiceOver)
        .ignoresSafeArea().contentShape(Rectangle()).onTapGesture { toggleControls() }
        .accessibilityAddTraits(.isButton).accessibilityHint("轻点显示或隐藏控制栏")
      if starControls || voiceOver {
        VStack {
          HStack {
            round("chevron.down", "收起播放器") { close() }
            Spacer()
            round("list.bullet", "播放列表") { queueOpen = true }
          }
          Spacer()
          HStack(spacing: 10) {
            Artwork(image: player.artwork).frame(width: 56, height: 56).clipShape(
              RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 5) {
              Text(player.title).font(.headline).lineLimit(1)
              Text(player.artist).font(.subheadline).opacity(0.72).lineLimit(1)
            }
            Spacer()
            transport(full: false, mini: true)
          }
        }.padding(22).transition(.opacity)
      }
    }.onDisappear { hiddenTimer?.cancel() }
  }
  func toggleControls() {
    hiddenTimer?.cancel()
    withAnimation { starControls.toggle() }
    if starControls {
      hiddenTimer = Task {
        do { try await Task.sleep(for: .seconds(5)) } catch { return }
        withAnimation { starControls = false }
      }
    }
  }
  @ViewBuilder private func lyrics(_ screen: Screen, half: Bool = false) -> some View {
    if !player.lyrics.isEmpty {
      LyricsView(player: player, screen: screen, half: half).id(player.trackID)
    } else {
      Text(player.trackID.isEmpty ? "在车机上播放音乐" : player.lyricStatus).foregroundStyle(
        .white.opacity(0.72)
      ).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
  private func heading(_ font: CGFloat, withArt: Bool, showPages: Bool = false) -> some View {
    HStack(spacing: 11) {
      if withArt {
        Button {
          flip(.cover)
        } label: {
          Artwork(image: player.artwork).frame(width: 58, height: 58).clipShape(
            RoundedRectangle(cornerRadius: 7))
        }.accessibilityLabel("查看封面")
      }
      VStack(alignment: .leading, spacing: 8) {
        Text(player.title.isEmpty ? "等待车机播放" : player.title).font(
          .system(size: font, weight: .semibold)
        ).lineLimit(1).minimumScaleFactor(0.68)
        HStack(spacing: 6) {
          Text(player.artist).font(.system(size: font * 0.63)).lineLimit(1)
          Text(player.preview ? "演示" : player.state).font(.caption2).padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))
        }.foregroundStyle(.white.opacity(0.72))
      }
      Spacer(minLength: 0)
      if showPages { pageIndicator }
    }
  }
  private func icon(_ name: String, _ label: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: name).font(.system(size: 19)).frame(width: 44, height: 44).contentShape(
        Rectangle())
    }.accessibilityLabel(label)
  }
  private func round(_ name: String, _ label: String, _ action: @escaping () -> Void) -> some View {
    icon(name, label, action).background(.white.opacity(0.13), in: Circle()).overlay(
      Circle().stroke(.white.opacity(0.14)).allowsHitTesting(false))
  }
  private var playCircle: some View {
    round(player.clock.playing ? "pause.fill" : "play.fill", player.clock.playing ? "暂停" : "播放") {
      player.perform(.toggle)
    }
    .disabled(!player.canControl || player.busy)
  }
  private func transport(
    full: Bool, mini: Bool = false, sizeButton: Bool = true, queueButton: Bool = true
  ) -> some View {
    HStack(spacing: 0) {
      if full && sizeButton {
        icon("textformat.size", "歌词字号") { bigger.toggle() }
        Spacer(minLength: 0)
      }
      ForEach([0, 1, 2], id: \.self) { n in
        if n > 0 && !mini { Spacer(minLength: 0) }
        let icon =
          n == 0
          ? "backward.fill"
          : n == 2 ? "forward.fill" : player.clock.playing ? "pause.fill" : "play.fill"
        Button {
          player.perform(n == 0 ? .previous : n == 2 ? .next : .toggle)
        } label: {
          Image(systemName: icon).font(.system(size: mini ? 16 : 26, weight: .medium)).frame(
            width: 44, height: 48
          ).contentShape(Rectangle())
        }.accessibilityLabel(n == 0 ? "上一首" : n == 2 ? "下一首" : player.clock.playing ? "暂停" : "播放")
          .disabled(!player.canControl || player.busy)
      }
      if full && queueButton {
        Spacer(minLength: 0)
        icon("list.bullet", "播放列表") { queueOpen = true }
      }
    }
  }
  private var queueSheet: some View {
    NavigationStack {
      List {
        if player.queue.isEmpty { Text("车机尚未返回播放列表") }
        ForEach(player.queue) { track in
          Button {
            if track.id != player.trackID { player.select(track) }
            queueOpen = false
          } label: {
            HStack {
              Artwork(
                image: track.id == player.trackID ? player.artwork : player.thumbnails[track.id],
                title: track.title
              ).frame(width: 46, height: 46).clipShape(RoundedRectangle(cornerRadius: 6))
              VStack(alignment: .leading) {
                Text(track.title).font(.headline).foregroundStyle(.primary)
                Text(track.artist).font(.caption).foregroundStyle(.secondary)
              }
              Spacer()
              if track.id == player.trackID { Image(systemName: "waveform") }
            }
          }.buttonStyle(.plain).onAppear { player.loadCovers(around: track.id) }
            .disabled(!track.playable || player.busy || !player.canControl)
            .accessibilityLabel(track.title + "，" + track.artist)
            .accessibilityValue(
              (track.id == player.trackID && player.artwork != nil)
                || player.thumbnails[track.id] != nil ? "封面已加载" : "封面加载中")
        }
      }.navigationTitle("播放列表").navigationBarTitleDisplayMode(.inline).toolbar {
        Button("完成") { queueOpen = false }
      }.onAppear { player.loadCovers() }
    }
  }
}
struct Scrubber: View {
  @ObservedObject var player: Player
  @State private var drag: Double?
  func stamp(_ ms: Double) -> String {
    let n = Int(min(86_400_000, max(ms, 0)) / 1000)
    return String(format: "%d:%02d", n / 60, n % 60)
  }
  var body: some View {
    TimelineView(.periodic(from: .now, by: 0.25)) { _ in
      let duration = player.clock.duration
      let value = drag ?? player.clock.now()
      VStack(spacing: 0) {
        GeometryReader { g in
          let w = max(1, g.size.width)
          let x = min(1, value / max(1, duration)) * w
          ZStack(alignment: .leading) {
            Capsule().fill(.white.opacity(0.23)).frame(height: 2)
            Capsule().fill(.white).frame(width: x, height: 2)
            Circle().fill(.white).frame(width: 9, height: 9).offset(x: max(0, min(w - 9, x - 4.5)))
          }.frame(height: 26).contentShape(Rectangle())
            .gesture(
              DragGesture(minimumDistance: 0).onChanged {
                drag = min(1, max(0, $0.location.x / w)) * duration
              }.onEnded { _ in
                if let drag { player.seek(drag) }
                drag = nil
              })
        }.frame(height: 26)
        HStack {
          Text(stamp(value))
          Spacer()
          Text(stamp(duration))
        }.font(.caption2.monospacedDigit()).opacity(0.67)
      }
    }.disabled(!player.canControl || player.busy)
  }
}
