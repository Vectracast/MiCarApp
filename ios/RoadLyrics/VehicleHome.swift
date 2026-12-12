import SwiftUI

struct VehicleHome: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @Binding var musicOpen: Bool
  private let accent = Color(red: 0.56, green: 0.87, blue: 0.78)
  private var active: Bool { player.online || player.preview }
  var body: some View {
    NavigationStack {
      GeometryReader { g in
        let wide = g.size.width > 700 || g.size.width > g.size.height
        ScrollView {
          VStack(alignment: .leading, spacing: 26) {
            HStack(alignment: .top) {
              VStack(alignment: .leading, spacing: 8) {
                Text("随行").font(.system(size: 34, weight: .bold))
                Text("你的车，一眼了解。").font(.subheadline).foregroundStyle(.white.opacity(0.5))
              }
              Spacer()
              HStack(spacing: 6) {
                Circle().fill(active ? accent : .orange).frame(width: 6, height: 6)
                Text(player.preview ? "演示模式" : player.online ? "车机直连" : "未连接")
                  .font(.caption.weight(.medium))
              }.padding(.horizontal, 12).padding(.vertical, 9).background(
                .white.opacity(0.06), in: Capsule())
            }
            if wide {
              HStack(alignment: .top, spacing: 22) {
                hero.frame(maxWidth: .infinity)
                metrics(columns: 2).frame(maxWidth: .infinity)
              }
            } else {
              hero
              metrics(columns: g.size.width > 580 ? 3 : 2)
            }
            HStack(spacing: 10) {
              Image(systemName: "dot.radiowaves.left.and.right").foregroundStyle(accent)
              VStack(alignment: .leading, spacing: 5) {
                Text(active ? "已开启状态同步" : "等待车载网络").font(.subheadline.weight(.medium))
                Text(active ? "温度、空调与媒体状态会自动更新" : "加入车机热点后自动连接，或前往连接设置")
                  .font(.caption).foregroundStyle(.white.opacity(0.42))
              }
              Spacer(minLength: 0)
            }.padding(17).frame(maxWidth: .infinity, alignment: .leading)
              .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 18))
            if !active {
              VStack(alignment: .leading, spacing: 12) {
                Text(player.searching ? player.discoveryStatus : player.state).font(.footnote)
                  .foregroundStyle(.secondary)
                HStack {
                  Button("连接设置") { pairing = true }.buttonStyle(.borderedProminent).tint(accent)
                    .foregroundStyle(.black)
                  Button("体验演示") { player.demo() }.buttonStyle(.bordered).tint(.white)
                }
              }
            }
          }.padding(.horizontal, wide ? 36 : 24).padding(.top, 12).padding(.bottom, 20)
        }.scrollIndicators(.hidden)
      }
      .background(
        LinearGradient(
          colors: [
            Color(red: 0.055, green: 0.095, blue: 0.105),
            Color(red: 0.025, green: 0.043, blue: 0.058),
          ], startPoint: .topLeading, endPoint: .bottomTrailing
        ).ignoresSafeArea()
      )
      .safeAreaInset(edge: .bottom, spacing: 0) {
        miniPlayer.padding(.horizontal, 16).padding(.bottom, 10)
      }
      .navigationBarTitleDisplayMode(.inline)
      .toolbarBackground(.hidden, for: .navigationBar)
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            pairing = true
          } label: {
            Label("连接与自动化", systemImage: "gearshape")
          }
        }
        ToolbarItem(placement: .bottomBar) {
          Button {
            player.refreshVehicle()
          } label: {
            Label("刷新车辆状态", systemImage: "arrow.clockwise")
          }
          .disabled(!player.online)
        }
      }
    }.tint(.white).foregroundStyle(.white)
  }
  private var hero: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        VStack(alignment: .leading, spacing: 7) {
          Text(player.vehicle.name).font(.title2.weight(.semibold)).lineLimit(1)
          Text(player.preview ? "本地演示数据" : player.vehicle.model.isEmpty ? "等待车辆连接" : "车辆已连接")
            .font(.caption).foregroundStyle(.white.opacity(0.45))
        }
        Spacer()
        Image(systemName: "car.side").font(.title2).foregroundStyle(accent.opacity(0.8))
      }.padding(22)
      CarIllustration().frame(height: 110).padding(.horizontal, 8)
      HStack {
        Label("车辆概览", systemImage: "waveform.path.ecg").font(.caption.weight(.medium))
          .foregroundStyle(accent)
        Spacer()
        TimelineView(.periodic(from: .now, by: 5)) { _ in
          if let time = player.vehicle.updated {
            let stale = !active || Date().timeIntervalSince(time) > 60
            Text(
              player.preview
                ? "演示数据"
                : (stale ? "上次同步 " : "同步于 ") + time.formatted(date: .omitted, time: .shortened)
            )
            .font(.caption2.monospacedDigit()).foregroundStyle(
              stale ? .orange : .white.opacity(0.4))
          } else {
            Text("等待同步").font(.caption2).foregroundStyle(.white.opacity(0.4))
          }
        }
      }.padding(22)
    }.background(
      RoundedRectangle(cornerRadius: 26).fill(
        LinearGradient(
          colors: [accent.opacity(0.10), .white.opacity(0.015)], startPoint: .topLeading,
          endPoint: .bottomTrailing))
    )
    .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(.white.opacity(0.07)))
  }
  private func metrics(columns: Int) -> some View {
    VStack(alignment: .leading, spacing: 15) {
      HStack {
        Text("座舱状态").font(.headline)
        Spacer()
        Text("自动同步").font(.caption).foregroundStyle(.white.opacity(0.38))
      }
      LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: columns), spacing: 12
      ) {
        ForEach(VehicleState.metrics) { metric in
          let reading = player.vehicle.readings[metric.id]
          VStack(alignment: .leading, spacing: 14) {
            HStack {
              Image(systemName: metric.symbol).font(.system(size: 17)).foregroundStyle(accent)
              Spacer()
              if reading?.value != nil && !active {
                Text("上次数据").font(.system(size: 9)).foregroundStyle(.orange)
              }
            }
            Text(reading?.value.map(metric.display) ?? "—")
              .font(.system(size: 25, weight: .medium, design: .rounded)).lineLimit(1)
              .minimumScaleFactor(0.7)
              .foregroundStyle(reading?.value == nil ? .white.opacity(0.26) : .white)
            HStack {
              Text(metric.title).font(.caption).foregroundStyle(.white.opacity(0.5))
              Spacer(minLength: 0)
              if reading?.value == nil {
                Text(reading == nil ? "待同步" : "暂不可用").font(.system(size: 9)).foregroundStyle(
                  .white.opacity(0.3))
              }
            }
          }.padding(17).frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 19))
            .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.035)))
        }
      }
    }
  }
  private var miniPlayer: some View {
    VStack(spacing: 0) {
      HStack(spacing: 8) {
        Button {
          musicOpen = true
        } label: {
          HStack(spacing: 12) {
            Artwork(image: player.artwork).frame(width: 48, height: 48).clipShape(
              RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 5) {
              Text(player.title.isEmpty ? "车载音乐" : player.title).font(
                .subheadline.weight(.semibold)
              ).lineLimit(1)
              Text(player.title.isEmpty ? "在车机播放音乐，轻点打开歌词" : player.artist).font(.caption)
                .foregroundStyle(.white.opacity(0.5)).lineLimit(1)
            }.frame(maxWidth: .infinity, alignment: .leading)
          }.contentShape(Rectangle())
        }.accessibilityLabel("打开音乐播放器")
        Button {
          player.perform(.toggle)
        } label: {
          Image(systemName: player.clock.playing ? "pause.fill" : "play.fill").font(
            .system(size: 20)
          ).frame(width: 44, height: 48)
        }.disabled(!player.canControl || player.busy).accessibilityLabel(
          player.clock.playing ? "暂停" : "播放")
        Button {
          player.perform(.next)
        } label: {
          Image(systemName: "forward.fill").font(.system(size: 19)).frame(width: 40, height: 48)
        }.disabled(!player.canControl || player.busy).accessibilityLabel("下一首")
      }.padding(.horizontal, 12).padding(.vertical, 11)
      TimelineView(.periodic(from: .now, by: 0.4)) { _ in
        GeometryReader { g in
          Capsule().fill(accent.opacity(0.8)).frame(
            width: g.size.width * min(1, max(0, player.clock.now() / max(1, player.clock.duration)))
          )
        }.frame(height: 2).background(.white.opacity(0.07)).padding(.horizontal, 22)
      }.padding(.bottom, 5)
    }.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 23))
      .overlay(RoundedRectangle(cornerRadius: 23).strokeBorder(.white.opacity(0.10)))
      .shadow(color: .black.opacity(0.2), radius: 16, y: 6).buttonStyle(.plain)
  }
}

private struct CarIllustration: View {
  var body: some View {
    GeometryReader { g in
      let scale = min(g.size.width / 600, g.size.height / 240)
      Canvas { ctx, _ in
        ctx.translateBy(x: (g.size.width - 600 * scale) / 2, y: (g.size.height - 240 * scale) / 2)
        ctx.scaleBy(x: scale, y: scale)
        let ground = CGRect(x: 24, y: 190, width: 555, height: 20)
        ctx.fill(
          Path(ellipseIn: ground),
          with: .radialGradient(
            Gradient(colors: [.black.opacity(0.7), .clear]), center: CGPoint(x: 300, y: 200),
            startRadius: 15, endRadius: 280))
        var body = Path()
        body.move(to: CGPoint(x: 31, y: 157))
        body.addCurve(
          to: CGPoint(x: 91, y: 123), control1: CGPoint(x: 34, y: 129),
          control2: CGPoint(x: 58, y: 129))
        body.addCurve(
          to: CGPoint(x: 206, y: 67), control1: CGPoint(x: 131, y: 90),
          control2: CGPoint(x: 164, y: 67))
        body.addCurve(
          to: CGPoint(x: 351, y: 75), control1: CGPoint(x: 257, y: 59),
          control2: CGPoint(x: 311, y: 59))
        body.addLine(to: CGPoint(x: 433, y: 119))
        body.addCurve(
          to: CGPoint(x: 555, y: 143), control1: CGPoint(x: 483, y: 124),
          control2: CGPoint(x: 541, y: 131))
        body.addCurve(
          to: CGPoint(x: 567, y: 181), control1: CGPoint(x: 566, y: 149),
          control2: CGPoint(x: 575, y: 171))
        body.addLine(to: CGPoint(x: 544, y: 190))
        body.addLine(to: CGPoint(x: 51, y: 190))
        body.closeSubpath()
        ctx.fill(
          body,
          with: .linearGradient(
            Gradient(colors: [
              Color(white: 0.82), Color(red: 0.40, green: 0.53, blue: 0.55),
              Color(red: 0.19, green: 0.29, blue: 0.31), Color(white: 0.10),
            ]), startPoint: CGPoint(x: 280, y: 62), endPoint: CGPoint(x: 280, y: 200)))
        ctx.stroke(body, with: .color(.white.opacity(0.27)), lineWidth: 1.3)
        var glass = Path()
        glass.move(to: CGPoint(x: 139, y: 119))
        glass.addQuadCurve(to: CGPoint(x: 209, y: 77), control: CGPoint(x: 176, y: 78))
        glass.addQuadCurve(to: CGPoint(x: 343, y: 84), control: CGPoint(x: 281, y: 66))
        glass.addLine(to: CGPoint(x: 402, y: 119))
        glass.closeSubpath()
        ctx.fill(
          glass,
          with: .linearGradient(
            Gradient(colors: [
              Color(red: 0.22, green: 0.32, blue: 0.36), Color(red: 0.055, green: 0.10, blue: 0.13),
            ]), startPoint: CGPoint(x: 260, y: 75), endPoint: CGPoint(x: 290, y: 122)))
        var pillar = Path()
        pillar.move(to: CGPoint(x: 273, y: 74))
        pillar.addLine(to: CGPoint(x: 282, y: 122))
        ctx.stroke(pillar, with: .color(Color(white: 0.13)), lineWidth: 7)
        for x in [126.0, 458.0] {
          ctx.fill(
            Path(ellipseIn: CGRect(x: x - 40, y: 149, width: 80, height: 80)),
            with: .color(Color(white: 0.055)))
          ctx.fill(
            Path(ellipseIn: CGRect(x: x - 28, y: 161, width: 56, height: 56)),
            with: .linearGradient(
              Gradient(colors: [Color(white: 0.69), Color(white: 0.19)]),
              startPoint: CGPoint(x: x, y: 161), endPoint: CGPoint(x: x, y: 217)))
          ctx.fill(
            Path(ellipseIn: CGRect(x: x - 22, y: 167, width: 44, height: 44)),
            with: .color(Color(white: 0.13)))
          for i in 0..<5 {
            let a = Double(i) * 2 * Double.pi / 5
            var spoke = Path()
            spoke.move(to: CGPoint(x: x, y: 189))
            spoke.addLine(to: CGPoint(x: x + 21 * cos(a), y: 189 + 21 * sin(a)))
            ctx.stroke(spoke, with: .color(Color(white: 0.62)), lineWidth: 4)
          }
          ctx.fill(
            Path(ellipseIn: CGRect(x: x - 5, y: 184, width: 10, height: 10)),
            with: .color(Color(white: 0.6)))
        }
        var crease = Path()
        crease.move(to: CGPoint(x: 172, y: 145))
        crease.addQuadCurve(to: CGPoint(x: 410, y: 145), control: CGPoint(x: 290, y: 151))
        ctx.stroke(crease, with: .color(.white.opacity(0.30)), lineWidth: 1)
        ctx.fill(
          Path(roundedRect: CGRect(x: 519, y: 145, width: 37, height: 4), cornerRadius: 2),
          with: .color(.white.opacity(0.9)))
        ctx.fill(
          Path(roundedRect: CGRect(x: 36, y: 142, width: 23, height: 4), cornerRadius: 2),
          with: .color(.red.opacity(0.8)))
      }
    }.accessibilityLabel("车辆示意图")
  }
}
