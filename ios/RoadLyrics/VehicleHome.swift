import SwiftUI

struct VehicleHome: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @Binding var musicOpen: Bool
  private var active: Bool { player.online || player.preview }
  private let mint = Color(red: 0.45, green: 0.96, blue: 0.62)
  private let gold = Color(red: 1, green: 0.76, blue: 0.29)
  var body: some View {
    NavigationStack {
      GeometryReader { g in
        let columns = g.size.width > 850 ? 4 : g.size.width > 580 ? 3 : 2
        ScrollView {
          VStack(alignment: .leading, spacing: 24) {
            header
            LazyVGrid(
              columns: Array(repeating: GridItem(.flexible(), spacing: 22), count: columns),
              alignment: .leading, spacing: 26
            ) {
              module { vehicle }
              module { temperature }
              module { climate }
              module { audio }
              module { seats }
              module { ventilation }
              module { session }
              module { playback }
            }
            if player.vehicleMessage.contains("未") {
              Text(player.vehicleMessage).font(.footnote).foregroundStyle(.orange)
            }
            if !active {
              Text(player.searching ? player.discoveryStatus : player.state).font(.footnote)
                .foregroundStyle(.gray)
              HStack {
                Button("连接设置") { pairing = true }.buttonStyle(.bordered)
                Button("体验演示") { player.demo() }.buttonStyle(.bordered)
              }
            }
          }.padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 25)
        }.scrollIndicators(.hidden)
      }
      .background(Color.black.ignoresSafeArea())
      .safeAreaInset(edge: .bottom, spacing: 0) {
        miniPlayer.padding(.horizontal, 14).padding(.bottom, 9)
      }
      .navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar)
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
    }.tint(.white).foregroundStyle(.white).transaction { $0.animation = nil }
  }
  private var header: some View {
    HStack(alignment: .center) {
      VStack(alignment: .leading, spacing: 5) {
        Text("随行").font(.system(size: 27, weight: .semibold))
        Text("车辆 · 座舱 · 音乐").font(.system(size: 10)).foregroundStyle(.gray)
      }
      Spacer()
      VStack(alignment: .trailing, spacing: 6) {
        HStack(spacing: 5) {
          Circle().fill(active ? mint : .orange).frame(width: 5, height: 5)
          Text(player.preview ? "演示模式" : player.online ? "车机直连" : "未连接").font(
            .system(size: 10, weight: .medium))
        }
        TimelineView(.periodic(from: .now, by: 5)) { _ in
          Text(
            player.preview
              ? "DEMO"
              : player.vehicle.updated.map {
                (!active ? "上次 " : "同步 ") + $0.formatted(date: .omitted, time: .shortened)
              } ?? "等待数据"
          )
          .font(.system(size: 9, design: .monospaced)).foregroundStyle(.gray)
        }
      }
    }
  }
  private func module<C: View>(@ViewBuilder _ content: () -> C) -> some View {
    VStack(alignment: .leading, spacing: 9) {
      content()
      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, alignment: .leading).frame(height: 156).contentShape(Rectangle())
    .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.09)).frame(height: 0.5) }
  }
  private func title(_ text: String, _ icon: String, _ color: Color) -> some View {
    HStack(spacing: 5) {
      Image(systemName: icon).foregroundStyle(color)
      Text(text).foregroundStyle(.white.opacity(0.85))
      Spacer(minLength: 0)
    }
    .font(.system(size: 11, weight: .medium)).lineLimit(1)
  }
  private func value(_ iid: String) -> Double? { player.vehicle.readings[iid]?.value }
  private func text(_ iid: String) -> String {
    guard let metric = VehicleState.metrics.first(where: { $0.id == iid }), let v = value(iid)
    else { return "—" }
    return metric.display(v)
  }
  private func number(_ iid: String) -> String {
    value(iid)?.formatted(.number.precision(.fractionLength(0...1))) ?? "—"
  }
  private var vehicle: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text(player.vehicle.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
        Spacer(minLength: 3)
        Image(systemName: "power").font(.system(size: 10)).foregroundStyle(mint)
      }
      Group {
        if UIImage(named: "DashboardCar") != nil {
          Image("DashboardCar").resizable().scaledToFit().accessibilityLabel("车辆示意图")
        } else {
          Image(systemName: "car.side.fill").resizable().scaledToFit().foregroundStyle(
            .white.opacity(0.75)
          ).padding(.horizontal, 12)
        }
      }.frame(height: 72).frame(maxWidth: .infinity)
      HStack {
        Text(text("13.9.1")).foregroundStyle(mint)
        Spacer()
        Text("车辆示意").foregroundStyle(.gray)
      }.font(.system(size: 9))
    }
  }
  private var temperature: some View {
    VStack(alignment: .leading, spacing: 5) {
      title("车内温度", "thermometer.medium", .cyan)
      HStack(alignment: .firstTextBaseline, spacing: 3) {
        Text(number("7.2.1")).font(.system(size: 28, weight: .medium, design: .rounded))
          .monospacedDigit()
        Text("°C").font(.system(size: 10)).foregroundStyle(.gray)
        Spacer(minLength: 0)
        Text("外 " + text("7.2.2")).font(.system(size: 10)).foregroundStyle(.cyan)
      }
      HistoryGraph(samples: player.vehicle.history["7.2.1"] ?? [], color: .cyan).frame(height: 35)
      historyCaption("7.2.1")
    }
  }
  private var climate: some View {
    VStack(alignment: .leading, spacing: 6) {
      title("空调与风量", "fan", gold)
      InlineVehicleStepper(
        player: player, control: VehicleControl.climate[0], suffix: "°", color: gold)
      InlineVehicleStepper(
        player: player, control: VehicleControl.climate[1], caption: "风量", color: gold)
      HStack(spacing: 5) {
        toggle("AC", control: VehicleControl.climate[2], color: gold)
        toggle("AUTO", control: VehicleControl.climate[3], color: gold)
      }
    }
  }
  private func toggle(_ label: String, control: VehicleControl, color: Color) -> some View {
    let current = player.controlDisplayValue(control)
    return Button {
      player.setVehicle(control, value: current == 1 ? 0 : 1)
    } label: {
      HStack(spacing: 4) {
        Circle().fill(current == 1 ? color : .gray).frame(width: 4, height: 4)
        Text(label).font(.system(size: 9, weight: .medium))
      }
      .frame(maxWidth: .infinity).frame(height: 27).background(
        current == 1 ? color.opacity(0.16) : .white.opacity(0.055),
        in: RoundedRectangle(cornerRadius: 7))
    }.buttonStyle(.plain).disabled(!player.canSetVehicle(control)).accessibilityLabel(
      control.title + (current == 1 ? "已开启" : "已关闭"))
  }
  private var audio: some View {
    VStack(alignment: .leading, spacing: 7) {
      title("媒体音量", "speaker.wave.2", .purple)
      InlineVolumeControl(player: player)
    }
  }
  private var seats: some View {
    VStack(alignment: .leading, spacing: 7) {
      title("后排座椅", "person.2", mint)
      HStack(spacing: 9) {
        ForEach(Array(["6.4.2", "6.5.2", "6.6.2"].enumerated()), id: \.offset) { index, iid in
          VStack(spacing: 5) {
            let v = value(iid)
            ZStack {
              RoundedRectangle(cornerRadius: 10).fill(
                v == 1 ? mint.opacity(0.18) : .white.opacity(0.055))
              Image(systemName: v == 1 ? "person.fill" : "person").font(.system(size: 18))
                .foregroundStyle(v == 1 ? mint : .gray.opacity(0.5))
            }.frame(height: 44)
            Text(["左", "中", "右"][index] + " " + text(iid)).font(.system(size: 8)).foregroundStyle(
              v == 1 ? mint : .gray)
          }.frame(maxWidth: .infinity)
        }
      }
      HStack(spacing: 5) {
        heater("左", control: VehicleControl.seats[0])
        heater("右", control: VehicleControl.seats[1])
      }
    }
  }
  private func heater(_ label: String, control: VehicleControl) -> some View {
    Button {
      if let v = player.controlDisplayValue(control) {
        player.setVehicle(control, value: Double((Int(v) + 1) % 4))
      }
    } label: {
      Text(label + " " + heat(control.id)).font(.system(size: 9)).frame(maxWidth: .infinity).frame(
        height: 27
      )
      .foregroundStyle(.orange).background(
        .orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 7))
    }.buttonStyle(.plain).disabled(!player.canSetVehicle(control)).accessibilityLabel(
      control.title + heat(control.id) + "，轻点切换挡位")
  }
  private func heat(_ iid: String) -> String {
    value(iid).map { $0 == 0 ? "关" : String(Int($0)) + "挡" } ?? "—"
  }
  private var ventilation: some View {
    VStack(alignment: .leading, spacing: 10) {
      title("通风状态", "wind", .orange)
      Text(text("7.4.2")).font(.system(size: 19, weight: .medium)).lineLimit(1).minimumScaleFactor(
        0.7)
      HStack(spacing: 3) {
        ForEach(0..<16, id: \.self) { i in
          Capsule().fill(
            (value("7.4.1") ?? 0) > 0
              ? Color.orange.opacity(0.2 + Double(i % 4) * 0.16) : .gray.opacity(0.16)
          ).frame(height: 13)
        }
      }
      toggle("后排空调", control: VehicleControl.climate[4], color: .orange)
      Text("前挡 " + text("7.7.5")).font(.system(size: 9)).foregroundStyle(.gray)
    }
  }
  private var session: some View {
    VStack(alignment: .leading, spacing: 8) {
      title("本次连接", "dot.radiowaves.left.and.right", .green)
      TimelineView(.periodic(from: .now, by: 1)) { timeline in
        let seconds =
          player.connectedAt.map { max(0, Int(timeline.date.timeIntervalSince($0))) } ?? 0
        Text(String(format: "%02d:%02d", seconds / 60, seconds % 60)).font(
          .system(size: 27, weight: .medium, design: .monospaced)
        ).monospacedDigit()
      }
      let count = player.vehicle.readings.values.filter { $0.value != nil }.count
      TickMeter(
        fraction: Double(count) / Double(VehicleState.metrics.count), color: .green, count: 22
      ).frame(height: 13)
      HStack {
        Text("有效状态 " + String(count))
        Spacer()
        Text(player.preview ? "DEMO" : active ? "LOCAL" : "离线")
      }.font(.system(size: 9, design: .monospaced)).foregroundStyle(.gray)
    }
  }
  private var playback: some View {
    VStack(alignment: .leading, spacing: 9) {
      title("播放模式", "repeat", .pink)
      HStack(spacing: 6) {
        ForEach(Array(["list.bullet", "repeat.1", "shuffle"].enumerated()), id: \.offset) {
          i, icon in
          Button {
            player.setVehicle(VehicleControl.audio[1], value: Double(i))
          } label: {
            Image(systemName: icon).font(.system(size: 15)).frame(maxWidth: .infinity).frame(
              height: 39
            )
            .foregroundStyle(
              player.controlDisplayValue(VehicleControl.audio[1]) == Double(i)
                ? Color.black : .white.opacity(0.45)
            )
            .background(
              player.controlDisplayValue(VehicleControl.audio[1]) == Double(i)
                ? Color.pink : .white.opacity(0.06),
              in: RoundedRectangle(cornerRadius: 10))
          }.buttonStyle(.plain).disabled(!player.canSetVehicle(VehicleControl.audio[1]))
            .accessibilityLabel(["顺序播放", "单曲循环", "随机播放"][i])
        }
      }
      Text(text("14.1.12")).font(.system(size: 10)).foregroundStyle(.gray)
    }
  }
  private func historyCaption(_ iid: String) -> some View {
    HStack {
      Text("本次连接趋势")
      Spacer(minLength: 2)
      Text(String(player.vehicle.history[iid]?.compactMap(\.value).count ?? 0) + " 点")
    }.font(.system(size: 8, design: .monospaced)).foregroundStyle(.gray)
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
                .foregroundStyle(Color.gray).lineLimit(1)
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
              colors: [Color.purple, Color.cyan], startPoint: .leading, endPoint: .trailing)
          )
          .frame(
            width: g.size.width * min(1, max(0, player.clock.now() / max(1, player.clock.duration)))
          )
        }.frame(height: 2).background(Color.cyan.opacity(0.08)).padding(.horizontal, 15)
      }.padding(.bottom, 5)
    }.background(
      Color(white: 0.065).opacity(0.97),
      in: RoundedRectangle(cornerRadius: 17)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 17).strokeBorder(
        LinearGradient(
          colors: [.white.opacity(0.14), .white.opacity(0.05)], startPoint: .topLeading,
          endPoint: .bottomTrailing))
    )
    .shadow(color: .black.opacity(0.65), radius: 18, y: 7).buttonStyle(.plain)
  }
}

private struct TickMeter: View {
  let fraction: Double?
  let color: Color
  let count: Int
  var body: some View {
    HStack(spacing: 2) {
      ForEach(0..<count, id: \.self) { i in
        Capsule().fill(
          fraction != nil && Double(i) / Double(count) < (fraction ?? 0)
            ? color : color.opacity(0.16))
      }
    }.accessibilityHidden(true)
  }
}
private struct HistoryGraph: View {
  let samples: [VehicleState.Sample]
  let color: Color
  var body: some View {
    GeometryReader { g in
      Canvas { ctx, size in
        for i in 0...24 {
          var tick = Path()
          let x = size.width * Double(i) / 24
          tick.move(to: CGPoint(x: x, y: 0))
          tick.addLine(to: CGPoint(x: x, y: size.height))
          ctx.stroke(tick, with: .color(color.opacity(0.12)), lineWidth: 0.5)
        }
        let valid = samples.compactMap(\.value)
        guard let first = samples.first?.time, let last = samples.last?.time, !valid.isEmpty else {
          return
        }
        let lo = (valid.min() ?? 0) - 0.6
        let hi = (valid.max() ?? 1) + 0.6
        let duration = max(60, last.timeIntervalSince(first))
        var path = Path()
        var previous: Date?
        var endpoint: CGPoint?
        for sample in samples {
          guard let value = sample.value else {
            previous = nil
            continue
          }
          let point = CGPoint(
            x: 2 + (size.width - 4) * sample.time.timeIntervalSince(first) / duration,
            y: 3 + (size.height - 6) * (1 - (value - lo) / (hi - lo)))
          if let previous, sample.time.timeIntervalSince(previous) < 65 {
            path.addLine(to: point)
          } else {
            path.move(to: point)
          }
          previous = sample.time
          endpoint = point
        }
        ctx.stroke(
          path, with: .color(color),
          style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        if let p = endpoint {
          ctx.fill(
            Path(ellipseIn: CGRect(x: p.x - 2, y: p.y - 2, width: 4, height: 4)),
            with: .color(.white))
        }
      }
      if samples.compactMap(\.value).count < 2 {
        Text("正在积累数据").font(.system(size: 8)).foregroundStyle(.gray).frame(
          maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
      }
    }.accessibilityLabel("本次连接的温度采样趋势")
  }
}
