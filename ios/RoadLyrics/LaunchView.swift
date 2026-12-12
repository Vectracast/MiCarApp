import SwiftUI

struct LaunchView: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @State private var dismissedFailure = false
  @AccessibilityFocusState private var focusFailure: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced

  private var failure: String? {
    if case .failed(let reason) = player.launch { return reason }
    return nil
  }
  private var status: String {
    switch player.launch {
    case .connecting:
      if player.searching { return player.discoveryStatus }
      return player.profile == nil ? "正在查找车机" : player.state
    case .confirmVehicle: return "发现新车机，请先核对车机指纹"
    case .failed(let reason): return reason
    case .ready: return ""
    }
  }
  private var showingFailure: Bool { failure != nil && !dismissedFailure && !pairing }

  var body: some View {
    GeometryReader { g in
      let compact = g.size.height < 480
      let size: CGFloat = compact ? 68 : 104
      ZStack {
        Color.black
        RadialGradient(
          colors: [.mint.opacity(0.09), .clear], center: .center,
          startRadius: 0, endRadius: size * 2.4)
        if showingFailure {
          ViewThatFits(in: .vertical) {
            prompt(compact).fixedSize(horizontal: false, vertical: true)
            ScrollView { prompt(true) }
          }
          .frame(maxWidth: 348).padding(.horizontal, 24).padding(.vertical, 14)
          .transition(.opacity.combined(with: .scale(scale: 0.97)))
        } else {
          Image("RoadMark").resizable().scaledToFit().frame(width: size, height: size)
            .accessibilityHidden(true)
            .overlay(alignment: .top) {
              Text("随行歌词").font(.system(size: compact ? 21 : 26, weight: .semibold))
                .tracking(3).fixedSize().offset(y: size + 14)
            }
            .offset(y: compact && player.launch != .connecting ? -60 : 0)
          VStack {
            Spacer()
            footer(compact)
          }
        }
      }
      .frame(width: g.size.width, height: g.size.height)
      .animation(reduced ? nil : .easeOut(duration: 0.18), value: showingFailure)
    }
    // Keep the logo, progress, and failure panel in one coordinate space. The system
    // alert otherwise reserves the Duo status rail, shifting its center to the left.
    .ignoresSafeArea(.container, edges: .all)
    .statusBarHidden(true)
    .onChange(of: player.launch) { _, _ in dismissedFailure = false }
  }

  private func footer(_ compact: Bool) -> some View {
    VStack(spacing: compact ? 10 : 18) {
      HStack(spacing: 9) {
        if player.launch == .connecting {
          ProgressView().controlSize(.small).tint(.mint)
        }
        Text(status).font(.system(size: 14, weight: .medium))
          .foregroundStyle(.white.opacity(0.76)).multilineTextAlignment(.center)
          .lineLimit(3).minimumScaleFactor(0.8)
      }
      if failure != nil || player.launch == .confirmVehicle {
        HStack(spacing: 14) {
          Button("重新连接") { player.reconnect() }
            .buttonStyle(.bordered).tint(.white)
          Button(player.launch == .confirmVehicle ? "核对并连接" : "连接设置") { pairing = true }
            .buttonStyle(.borderedProminent).tint(.mint).foregroundStyle(.black)
        }.controlSize(.large)
        if failure != nil {
          Button("演示模式") { dismissedFailure = false }
            .font(.subheadline).foregroundStyle(.mint)
        }
      }
    }
    .padding(.horizontal, 24)
    .padding(.bottom, compact ? 16 : 44)
  }

  private func prompt(_ compact: Bool) -> some View {
    VStack(spacing: compact ? 12 : 18) {
      if !compact {
        Image("RoadMark").resizable().scaledToFit().frame(width: 56, height: 56)
          .accessibilityHidden(true)
      }
      VStack(spacing: 9) {
        Text("未能连接车机").font(.title3.bold()).accessibilityFocused($focusFailure)
        Text(failure == "连接超时" ? "连接超时，请确认手机已加入车机热点。" : status)
          .font(.subheadline).foregroundStyle(.white.opacity(0.72))
      }
      Button("重新连接") { player.reconnect() }
        .buttonStyle(LaunchAction(primary: true))
      VStack(spacing: 5) {
        Text("是否进入演示模式？").font(.subheadline.weight(.medium))
        Text("仅使用本地数据，不会向车辆发送指令。").font(.footnote)
          .foregroundStyle(.white.opacity(0.65))
      }
      Button("进入演示模式") {
        guard failure != nil else { return }
        player.demo()
      }.buttonStyle(LaunchAction(primary: false))
    }
    .multilineTextAlignment(.center).padding(.horizontal, 22).padding(.vertical, compact ? 18 : 24)
    .background(Color(red: 0.068, green: 0.094, blue: 0.10), in: RoundedRectangle(cornerRadius: 28))
    .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.13), lineWidth: 1))
    .overlay(alignment: .topTrailing) {
      Button {
        dismissedFailure = true
      } label: {
        Image(systemName: "xmark").font(.system(size: 13, weight: .semibold))
          .foregroundStyle(.white.opacity(0.75))
          .frame(width: 27, height: 27).background(.white.opacity(0.08), in: Circle())
          .frame(width: 44, height: 44).contentShape(Rectangle())
      }.buttonStyle(.plain).accessibilityLabel("取消").padding(5)
    }
    .accessibilityAddTraits(.isModal)
    .accessibilityAction(.escape) { dismissedFailure = true }
    .onAppear { focusFailure = true }
  }
}

private struct LaunchAction: ButtonStyle {
  let primary: Bool
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.body.weight(.semibold))
      .foregroundStyle(primary ? Color.black : .white)
      .frame(maxWidth: .infinity).frame(minHeight: 48)
      .background(
        primary ? Color(red: 0.35, green: 0.95, blue: 0.79) : .white.opacity(0.09), in: Capsule()
      )
      .opacity(configuration.isPressed ? 0.68 : 1)
  }
}
