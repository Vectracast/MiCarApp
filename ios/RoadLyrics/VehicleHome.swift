import SwiftUI

private enum Cockpit {
  static let cyan = Color(red: 0.29, green: 0.85, blue: 1)
  static let blue = Color(red: 0.22, green: 0.42, blue: 1)
  static let muted = Color(red: 0.43, green: 0.54, blue: 0.66)
}

struct VehicleHome: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @Binding var musicOpen: Bool
  private var active: Bool { player.online || player.preview }
  var body: some View {
    NavigationStack {
      GeometryReader { g in
        let wide = g.size.width > g.size.height
        let compact = g.size.height < 650
        ScrollView {
          VStack(alignment: .leading, spacing: 24) {
            header
            if wide {
              HStack(alignment: .top, spacing: 28) {
                vehicle(height: max(210, g.size.height - 155)).frame(maxWidth: .infinity)
                instruments.frame(maxWidth: .infinity)
              }
            } else {
              vehicle(height: compact ? 188 : 245)
              instruments
            }
            if !active { connection }
          }.padding(.horizontal, wide ? 28 : 22).padding(.top, 12).padding(.bottom, 24)
        }.scrollIndicators(.hidden)
      }
      .background(CockpitBackground().ignoresSafeArea())
      .safeAreaInset(edge: .bottom, spacing: 0) {
        miniPlayer.padding(.horizontal, 16).padding(.bottom, 10)
      }
      .navigationBarTitleDisplayMode(.inline)
      .toolbarBackground(.hidden, for: .navigationBar)
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button {
            player.refreshVehicle()
          } label: {
            Label("刷新车辆状态", systemImage: "arrow.clockwise")
          }.disabled(!player.online)
        }
        ToolbarItem(placement: .topBarTrailing) {
          Button {
            pairing = true
          } label: {
            Label("连接与自动化", systemImage: "gearshape")
          }
        }
      }
    }.tint(Cockpit.cyan).foregroundStyle(.white)
  }
  private var header: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 6) {
        Text("随行 / COCKPIT").font(.system(size: 10, weight: .semibold, design: .monospaced))
          .tracking(3).foregroundStyle(Cockpit.cyan)
        Text(player.vehicle.name).font(.system(size: 28, weight: .semibold)).lineLimit(1)
          .minimumScaleFactor(0.75)
      }
      Spacer(minLength: 8)
      VStack(alignment: .trailing, spacing: 7) {
        HStack(spacing: 6) {
          Circle().fill(active ? Cockpit.cyan : .orange).frame(width: 5, height: 5).shadow(
            color: Cockpit.cyan, radius: 5)
          Text(player.preview ? "演示模式" : player.online ? "车机直连" : "等待连接").font(
            .system(size: 11, weight: .medium))
        }
        TimelineView(.periodic(from: .now, by: 5)) { _ in
          let stale =
            !active || (player.vehicle.updated.map { Date().timeIntervalSince($0) > 60 } ?? true)
          Text(
            player.preview
              ? "DEMO"
              : player.vehicle.updated.map {
                (stale ? "上次 " : "同步 ") + $0.formatted(date: .omitted, time: .shortened)
              } ?? "未同步"
          )
          .font(.system(size: 9, design: .monospaced)).foregroundStyle(
            stale ? .orange.opacity(0.8) : Cockpit.muted)
        }
      }
    }
  }
  private func vehicle(height: CGFloat) -> some View {
    ZStack(alignment: .bottom) {
      CockpitVehicle(active: active)
      HStack {
        VStack(alignment: .leading, spacing: 5) {
          Text("VEHICLE LINK").font(.system(size: 8, weight: .medium, design: .monospaced))
            .tracking(2).foregroundStyle(Cockpit.muted)
          HStack(spacing: 5) {
            Image(systemName: active ? "checkmark.shield" : "wifi.slash")
            Text(player.preview ? "本地演示" : active ? "状态同步中" : "等待车载网络")
          }.font(.system(size: 11, weight: .medium)).foregroundStyle(Cockpit.cyan)
        }
        Spacer()
        Text("车辆示意").font(.system(size: 9)).foregroundStyle(Cockpit.muted)
      }.padding(.bottom, 5)
    }.frame(height: height)
  }
  private var instruments: some View {
    VStack(alignment: .leading, spacing: 17) {
      HStack(spacing: 10) {
        Rectangle().fill(Cockpit.cyan).frame(width: 3, height: 13)
        Text("座舱实时状态").font(.system(size: 13, weight: .semibold))
        Spacer()
        Text("LIVE DATA").font(.system(size: 8, weight: .medium, design: .monospaced)).tracking(1.5)
          .foregroundStyle(Cockpit.muted)
      }
      LazyVGrid(
        columns: [GridItem(.flexible(), spacing: 18), GridItem(.flexible(), spacing: 18)],
        spacing: 18
      ) {
        ForEach(Array(VehicleState.metrics.prefix(4))) { metric in primary(metric) }
      }
      Rectangle().fill(Cockpit.cyan.opacity(0.13)).frame(height: 1).padding(.top, 3)
      LazyVGrid(
        columns: [GridItem(.flexible(), spacing: 20), GridItem(.flexible(), spacing: 20)],
        spacing: 15
      ) {
        ForEach(Array(VehicleState.metrics.suffix(4))) { metric in secondary(metric) }
      }
    }
  }
  private func primary(_ metric: VehicleMetric) -> some View {
    let reading = player.vehicle.readings[metric.id]
    return VStack(alignment: .leading, spacing: 9) {
      HStack(spacing: 7) {
        Image(systemName: metric.symbol).font(.system(size: 12)).foregroundStyle(
          Cockpit.cyan.opacity(0.8))
        Text(metric.title).font(.system(size: 11)).foregroundStyle(Cockpit.muted)
        Spacer(minLength: 0)
      }
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text(reading?.value.map { $0.formatted(.number.precision(.fractionLength(0...1))) } ?? "—")
          .font(.system(size: 42, weight: .light, design: .rounded)).monospacedDigit().lineLimit(1)
          .minimumScaleFactor(0.65)
        Text(metric.unit == " 挡" ? "挡" : "°C").font(
          .system(size: 12, weight: .medium, design: .monospaced)
        ).foregroundStyle(Cockpit.cyan.opacity(0.8))
      }.foregroundStyle(reading?.value == nil ? Cockpit.muted : .white)
      GeometryReader { g in
        let value = reading?.value
        let fraction =
          value.map {
            min(
              1,
              max(
                0,
                ($0 - metric.range.lowerBound) / (metric.range.upperBound - metric.range.lowerBound)
              ))
          } ?? 0
        HStack(spacing: 3) {
          ForEach(0..<18, id: \.self) { i in
            Rectangle().fill(
              value != nil && Double(i) / 18 < fraction
                ? Cockpit.cyan.opacity(0.9) : Cockpit.cyan.opacity(0.10))
          }
        }.frame(width: g.size.width, height: 3)
      }.frame(height: 3)
      if !active || reading?.value == nil {
        Text(!active && reading?.value != nil ? "上次数据" : reading == nil ? "待同步" : "暂不可用")
          .font(.system(size: 9)).foregroundStyle(!active ? .orange.opacity(0.8) : Cockpit.muted)
      }
    }.frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 2)
  }
  private func secondary(_ metric: VehicleMetric) -> some View {
    let value = player.vehicle.readings[metric.id]?.value
    return HStack(spacing: 8) {
      Image(systemName: metric.symbol).font(.system(size: 13)).foregroundStyle(
        Cockpit.cyan.opacity(0.65)
      ).frame(width: 18)
      VStack(alignment: .leading, spacing: 5) {
        Text(metric.title).font(.system(size: 10)).foregroundStyle(Cockpit.muted)
        Text(value.map(metric.display) ?? "—").font(.system(size: 13, weight: .medium)).lineLimit(1)
          .foregroundStyle(value == nil ? Cockpit.muted : .white.opacity(0.9))
      }
      Spacer(minLength: 0)
    }
  }
  private var connection: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(player.searching ? player.discoveryStatus : player.state).font(.footnote)
        .foregroundStyle(Cockpit.muted)
      HStack {
        Button("连接设置") { pairing = true }.buttonStyle(.borderedProminent).tint(Cockpit.cyan)
          .foregroundStyle(.black)
        Button("体验演示") { player.demo() }.buttonStyle(.bordered).tint(Cockpit.cyan)
      }
    }
  }
  private var miniPlayer: some View {
    VStack(spacing: 0) {
      HStack(spacing: 7) {
        Button {
          musicOpen = true
        } label: {
          HStack(spacing: 12) {
            Artwork(image: player.artwork).frame(width: 43, height: 43).clipShape(
              RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 5) {
              Text(player.title.isEmpty ? "车载音乐" : player.title).font(
                .system(size: 14, weight: .semibold)
              ).lineLimit(1)
              Text(player.title.isEmpty ? "轻点打开歌词" : player.artist).font(.system(size: 11))
                .foregroundStyle(Cockpit.muted).lineLimit(1)
            }.frame(maxWidth: .infinity, alignment: .leading)
          }.contentShape(Rectangle())
        }.accessibilityLabel("打开音乐播放器")
        Button {
          player.perform(.toggle)
        } label: {
          Image(systemName: player.clock.playing ? "pause.fill" : "play.fill").font(
            .system(size: 18)
          ).frame(width: 44, height: 44)
        }.disabled(!player.canControl || player.busy).accessibilityLabel(
          player.clock.playing ? "暂停" : "播放")
        Button {
          player.perform(.next)
        } label: {
          Image(systemName: "forward.fill").font(.system(size: 18)).frame(width: 40, height: 44)
        }.disabled(!player.canControl || player.busy).accessibilityLabel("下一首")
      }.padding(.horizontal, 12).padding(.vertical, 11)
      TimelineView(.periodic(from: .now, by: 0.4)) { _ in
        GeometryReader { g in
          Rectangle().fill(
            LinearGradient(
              colors: [Cockpit.blue, Cockpit.cyan], startPoint: .leading, endPoint: .trailing)
          )
          .frame(
            width: g.size.width * min(1, max(0, player.clock.now() / max(1, player.clock.duration)))
          )
        }.frame(height: 2).background(Cockpit.cyan.opacity(0.08)).padding(.horizontal, 15)
      }.padding(.bottom, 5)
    }.background(
      Color(red: 0.035, green: 0.065, blue: 0.11).opacity(0.97),
      in: RoundedRectangle(cornerRadius: 17)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 17).strokeBorder(
        LinearGradient(
          colors: [Cockpit.cyan.opacity(0.40), Cockpit.blue.opacity(0.12)], startPoint: .topLeading,
          endPoint: .bottomTrailing))
    )
    .shadow(color: .black.opacity(0.65), radius: 18, y: 7).buttonStyle(.plain)
  }
}

private struct CockpitBackground: View {
  var body: some View {
    ZStack {
      Color(red: 0.018, green: 0.029, blue: 0.053)
      GeometryReader { g in
        RadialGradient(
          colors: [Cockpit.blue.opacity(0.17), .clear], center: .topLeading, startRadius: 0,
          endRadius: g.size.height * 0.8)
        Canvas { ctx, s in
          for x in stride(from: 0.0, through: s.width, by: 28) {
            for y in stride(from: 0.0, through: s.height, by: 28) {
              ctx.fill(
                Path(ellipseIn: CGRect(x: x, y: y, width: 0.8, height: 0.8)),
                with: .color(Cockpit.cyan.opacity(0.11)))
            }
          }
        }
      }
    }
  }
}

private struct CockpitVehicle: View {
  let active: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  var body: some View {
    GeometryReader { g in
      TimelineView(.animation(minimumInterval: 1 / 24, paused: reduced || !active)) { timeline in
        let phase =
          reduced
          ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 8) / 8
        Canvas { ctx, _ in
          let scale = min(g.size.width / 430, g.size.height / 280)
          ctx.translateBy(x: g.size.width / 2, y: g.size.height * 0.47)
          ctx.scaleBy(x: scale, y: scale)
          // An illuminated technical plan view, with proportions of a four-door sedan.
          let floor = CGRect(x: -194, y: -83, width: 388, height: 192)
          ctx.fill(
            Path(ellipseIn: floor.insetBy(dx: -25, dy: -25)),
            with: .radialGradient(
              Gradient(colors: [Cockpit.blue.opacity(0.18), .clear]), center: CGPoint(x: 0, y: 10),
              startRadius: 0, endRadius: 210))
          for n in 0..<3 {
            ctx.stroke(
              Path(ellipseIn: floor.insetBy(dx: Double(n) * 15, dy: Double(n) * 7)),
              with: .color(Cockpit.cyan.opacity(n == 0 ? 0.3 : 0.08)),
              style: StrokeStyle(lineWidth: 0.7, dash: n == 1 ? [4, 7] : []))
          }
          for i in -4...4 {
            let x = Double(i) * 40
            var grid = Path()
            grid.move(to: CGPoint(x: x - 25, y: 100))
            grid.addLine(to: CGPoint(x: x + 25, y: -95))
            ctx.stroke(grid, with: .color(Cockpit.cyan.opacity(0.055)), lineWidth: 0.7)
          }
          var car = ctx
          car.rotate(by: .degrees(-48))
          car.scaleBy(x: 0.92, y: 0.79)
          for x in [-58.0, 45.0] {
            for y in [-77.0, 65.0] {
              car.fill(
                Path(roundedRect: CGRect(x: x, y: y, width: 13, height: 40), cornerRadius: 4),
                with: .color(Color(red: 0.03, green: 0.05, blue: 0.08)))
              car.stroke(
                Path(roundedRect: CGRect(x: x, y: y, width: 13, height: 40), cornerRadius: 4),
                with: .color(Cockpit.cyan.opacity(0.6)), lineWidth: 0.7)
            }
          }
          var body = Path()
          body.move(to: CGPoint(x: 0, y: -132))
          body.addCurve(
            to: CGPoint(x: 49, y: -100), control1: CGPoint(x: 36, y: -132),
            control2: CGPoint(x: 47, y: -126))
          body.addCurve(
            to: CGPoint(x: 53, y: 92), control1: CGPoint(x: 56, y: -42),
            control2: CGPoint(x: 55, y: 50))
          body.addQuadCurve(to: CGPoint(x: 33, y: 127), control: CGPoint(x: 51, y: 122))
          body.addQuadCurve(to: CGPoint(x: -33, y: 127), control: CGPoint(x: 0, y: 138))
          body.addQuadCurve(to: CGPoint(x: -53, y: 92), control: CGPoint(x: -51, y: 122))
          body.addCurve(
            to: CGPoint(x: -49, y: -100), control1: CGPoint(x: -55, y: 50),
            control2: CGPoint(x: -56, y: -42))
          body.addCurve(
            to: CGPoint(x: 0, y: -132), control1: CGPoint(x: -47, y: -126),
            control2: CGPoint(x: -36, y: -132))
          body.closeSubpath()
          car.addFilter(.shadow(color: Cockpit.cyan.opacity(0.35), radius: 12))
          car.fill(
            body,
            with: .linearGradient(
              Gradient(colors: [
                Color(red: 0.27, green: 0.39, blue: 0.51),
                Color(red: 0.055, green: 0.12, blue: 0.20),
                Color(red: 0.19, green: 0.31, blue: 0.43),
              ]), startPoint: CGPoint(x: -53, y: -65), endPoint: CGPoint(x: 53, y: 65)))
          car.stroke(body, with: .color(Cockpit.cyan.opacity(0.9)), lineWidth: 1.1)
          car.addFilter(.shadow(color: .clear, radius: 0))
          var cabin = Path()
          cabin.move(to: CGPoint(x: -36, y: -42))
          cabin.addQuadCurve(to: CGPoint(x: 36, y: -42), control: CGPoint(x: 0, y: -66))
          cabin.addLine(to: CGPoint(x: 39, y: 64))
          cabin.addQuadCurve(to: CGPoint(x: -39, y: 64), control: CGPoint(x: 0, y: 86))
          cabin.closeSubpath()
          car.fill(
            cabin,
            with: .linearGradient(
              Gradient(colors: [
                Color(red: 0.015, green: 0.045, blue: 0.08),
                Color(red: 0.10, green: 0.23, blue: 0.34),
                Color(red: 0.02, green: 0.07, blue: 0.12),
              ]), startPoint: CGPoint(x: -20, y: -40), endPoint: CGPoint(x: 30, y: 70)))
          car.stroke(cabin, with: .color(Cockpit.cyan.opacity(0.65)), lineWidth: 0.8)
          for y in [-17.0, 45.0] {
            var beam = Path()
            beam.move(to: CGPoint(x: -37, y: y))
            beam.addLine(to: CGPoint(x: 37, y: y))
            car.stroke(beam, with: .color(Cockpit.cyan.opacity(0.5)), lineWidth: 0.8)
          }
          for x in [-41.0, 27.0] {
            car.fill(
              Path(roundedRect: CGRect(x: x, y: -111, width: 14, height: 4), cornerRadius: 2),
              with: .color(.white))
            car.fill(
              Path(roundedRect: CGRect(x: x, y: 115, width: 14, height: 3), cornerRadius: 1),
              with: .color(Color(red: 1, green: 0.28, blue: 0.33)))
          }
          for x in [-43.0, 43.0] {
            var seam = Path()
            seam.move(to: CGPoint(x: x, y: -16))
            seam.addLine(to: CGPoint(x: x, y: 99))
            car.stroke(seam, with: .color(Cockpit.cyan.opacity(0.3)), lineWidth: 0.7)
          }
          if active && !reduced {
            var scan = car
            scan.clip(to: body)
            let y = -150 + phase * 310
            scan.fill(
              Path(CGRect(x: -65, y: y - 20, width: 130, height: 35)),
              with: .linearGradient(
                Gradient(colors: [.clear, Cockpit.cyan.opacity(0.18), .clear]),
                startPoint: CGPoint(x: 0, y: y - 20), endPoint: CGPoint(x: 0, y: y + 15)))
            var line = Path()
            line.move(to: CGPoint(x: -60, y: y))
            line.addLine(to: CGPoint(x: 60, y: y))
            scan.stroke(line, with: .color(Cockpit.cyan.opacity(0.7)), lineWidth: 0.7)
          }
          for side in [-1.0, 1.0] {
            var lead = Path()
            lead.move(to: CGPoint(x: side * 87, y: -33))
            lead.addLine(to: CGPoint(x: side * 134, y: -55))
            lead.addLine(to: CGPoint(x: side * 184, y: -55))
            ctx.stroke(lead, with: .color(Cockpit.cyan.opacity(0.35)), lineWidth: 0.7)
            ctx.fill(
              Path(ellipseIn: CGRect(x: side * 87 - 2, y: -35, width: 4, height: 4)),
              with: .color(Cockpit.cyan))
            let bracket = CGRect(x: side < 0 ? -202 : 190, y: -108, width: 12, height: 12)
            var corner = Path()
            corner.move(to: CGPoint(x: bracket.minX, y: bracket.maxY))
            corner.addLine(to: CGPoint(x: bracket.minX, y: bracket.minY))
            corner.addLine(to: CGPoint(x: bracket.maxX, y: bracket.minY))
            ctx.stroke(corner, with: .color(Cockpit.cyan.opacity(0.45)), lineWidth: 1)
          }
        }
      }
    }.accessibilityLabel("车辆俯视示意图")
  }
}
