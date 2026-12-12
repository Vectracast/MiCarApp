import SwiftUI

extension EnvironmentValues {
  fileprivate var hasVehicleSideBar: Bool {
    if #available(iOS 27.1, *) { return toolbarVerticalEdge != nil }
    return false
  }
}

struct VehicleHome: View {
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @Binding var musicOpen: Bool
  var body: some View {
    NavigationStack {
      VehicleDashboard(player: player, pairing: $pairing, musicOpen: $musicOpen)
    }.statusBarHidden(false).tint(.white).foregroundStyle(.white).transaction { $0.animation = nil }
  }
}

private struct VehicleDashboard: View {
  @Environment(\.hasVehicleSideBar) private var sideBar
  @ObservedObject var player: Player
  @Binding var pairing: Bool
  @Binding var musicOpen: Bool
  @State private var details = false
  private var active: Bool { player.isLive }
  private let mint = Color(red: 0.34, green: 0.93, blue: 0.76)
  private let ice = Color(red: 0.38, green: 0.8, blue: 1)
  private let gold = Color(red: 1, green: 0.75, blue: 0.39)
  private let muted = Color(white: 0.64)
  var body: some View {
    GeometryReader { g in
      let wide = g.size.width >= 700
      let rail = sideBar && g.size.height >= 500
      let roomy = g.size.height >= (wide ? 550 : 708)
      let gap: CGFloat = roomy ? (g.size.height < (wide ? 576 : 746) ? 10 : 16) : 13
      let edge: CGFloat = g.size.width > 500 ? 24 : 16
      VStack(spacing: 0) {
        ScrollView {
          VStack(spacing: gap) {
            header
            if !active {
              Button {
                player.reconnect()
              } label: {
                Label(
                  player.searching ? player.discoveryStatus : player.state,
                  systemImage: "arrow.clockwise"
                )
                .font(.subheadline).frame(maxWidth: .infinity).padding(8)
              }.foregroundStyle(gold)
            }
            if !rail { statusStrip(roomy) }
            if !rail && (details || roomy) { connectionDetails }
            let columns = wide ? 4 : 2
            LazyVGrid(
              columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: columns),
              spacing: gap
            ) {
              module("媒体音量", "speaker.wave.2.fill", mint) { media }
              module("空调与风量", "fan.fill", ice) { climate }
              module("后排座椅", "person.2.fill", gold) { seats(wide) }
              module("送风状态", "wind", ice) { ventilation(wide) }
            }
            if rail {
              if details {
                Button {
                  details = false
                } label: {
                  connectionDetails
                }
                .buttonStyle(.plain).accessibilityHint("收起连接详情")
              } else {
                summary
              }
            }
            if player.vehicleMessage.contains("未") {
              Text(player.vehicleMessage).font(.footnote).foregroundStyle(gold)
            }
          }
          .padding(.top, 10).padding(.bottom, gap)
        }
        .scrollIndicators(.hidden)
        .clipped()
        miniPlayer.padding(.top, 6).padding(.bottom, 9)
      }
      .padding(.horizontal, edge)
      .frame(maxWidth: 1080).frame(maxWidth: .infinity)
      .toolbar {
        if #available(iOS 27.1, *), rail {
          sideMetric("电源", "13.9.1", (value("13.9.1") ?? 0) > 0 ? mint : muted)
          ToolbarSpacer(.flexible, placement: .bottomBar)
          sideMetric("车内", "7.2.1", ice)
          ToolbarSpacer(.flexible, placement: .bottomBar)
          sideMetric("车外", "7.2.2", gold)
        }
      }
    }
    .background(Color.black.ignoresSafeArea())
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
  }
  @available(iOS 27.1, *)
  private func sideMetric(_ name: String, _ iid: String, _ color: Color) -> some ToolbarContent {
    ToolbarItem(placement: .bottomBar) {
      Button {
        details.toggle()
      } label: {
        VStack(spacing: 5) {
          Text(name).font(.system(size: 12, weight: .medium)).foregroundStyle(muted)
          Text(text(iid)).font(.system(size: 17, weight: .semibold, design: .rounded))
            .foregroundStyle(color).monospacedDigit().lineLimit(1).minimumScaleFactor(0.65)
        }.frame(width: 46, height: 48).contentShape(Rectangle())
      }.buttonStyle(.plain)
        .accessibilityLabel(name + text(iid)).accessibilityHint("显示或收起连接与温度趋势")
    }.sharedBackgroundVisibility(.hidden).axisBehavior(.verticalPreferred)
  }
  private var summary: some View {
    Button {
      details = true
    } label: {
      HStack(spacing: 8) {
        Image(systemName: "car.fill").foregroundStyle(mint)
        Text(player.vehicle.name).lineLimit(1)
        Spacer(minLength: 6)
        if let date = player.connectedAt {
          HStack(spacing: 4) {
            Text(player.preview ? "演示" : "已连接")
            Text(date, style: .timer).monospacedDigit()
          }.lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        Image(systemName: "chevron.down").font(.caption2)
      }.font(.subheadline).foregroundStyle(.secondary).padding(.horizontal, 10)
        .frame(height: 52).contentShape(Rectangle())
    }.buttonStyle(.plain)
  }
  private var header: some View {
    HStack(spacing: 9) {
      Image("RoadMark").resizable().scaledToFit().frame(width: 31, height: 31)
        .accessibilityHidden(true)
      Text("随行").font(.system(size: 24, weight: .semibold)).tracking(1)
      Spacer()
      Button {
        pairing = true
      } label: {
        HStack(spacing: 6) {
          Circle().fill(player.online ? mint : gold).frame(width: 6, height: 6)
          Text(player.preview ? "演示模式" : player.online ? "车机直连" : "未连接")
            .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.8))
        }.frame(height: 36).contentShape(Rectangle())
      }.buttonStyle(.plain).accessibilityHint("打开连接设置")
    }.padding(.horizontal, 4)
  }

  private func panel<C: View>(@ViewBuilder _ content: () -> C) -> some View {
    content()
      .padding(.horizontal, 12).padding(.vertical, 14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(Color(white: 0.067), in: RoundedRectangle(cornerRadius: 19))
      .overlay(
        RoundedRectangle(cornerRadius: 19).strokeBorder(.white.opacity(0.07), lineWidth: 0.75))
  }

  private func module<C: View>(
    _ text: String, _ icon: String, _ color: Color,
    @ViewBuilder content: () -> C
  ) -> some View {
    panel {
      VStack(alignment: .leading, spacing: 9) {
        title(text, icon, color)
        content()
      }
    }
  }
  private func title(_ text: String, _ icon: String, _ color: Color) -> some View {
    HStack(spacing: 6) {
      Image(systemName: icon).foregroundStyle(color)
      Text(text).foregroundStyle(.white.opacity(0.85))
    }.font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8).frame(
      height: 16)
  }
  private func value(_ iid: String) -> Double? { player.vehicle.readings[iid]?.value }
  private func text(_ iid: String) -> String {
    guard let metric = VehicleState.metrics.first(where: { $0.id == iid }), let v = value(iid)
    else { return "—" }
    return metric.display(v)
  }
  private func metric(_ name: String, _ symbol: String, _ color: Color, _ iid: String) -> some View
  {
    VStack(alignment: .leading, spacing: 5) {
      title(name, symbol, color)
      Text(text(iid))
        .font(.system(size: iid == "13.9.1" ? 21 : 25, weight: .semibold, design: .rounded))
        .foregroundStyle(iid == "13.9.1" && (value(iid) ?? 0) > 0 ? mint : .white)
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).frame(height: 29)
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
  @ViewBuilder private func statusStrip(_ roomy: Bool) -> some View {
    let strip = panel {
      HStack(spacing: 12) {
        metric("电源", "power", mint, "13.9.1")
        Divider().frame(height: 34)
        metric("车内", "thermometer.medium", ice, "7.2.1")
        Divider().frame(height: 34)
        metric("车外", "cloud.sun.fill", gold, "7.2.2")
        if !roomy {
          Image(systemName: details ? "chevron.up" : "chevron.down")
            .font(.system(size: 11, weight: .bold)).foregroundStyle(muted)
        }
      }.padding(.horizontal, 3)
    }
    if roomy {
      strip
    } else {
      Button {
        details.toggle()
      } label: {
        strip
      }.buttonStyle(.plain)
        .accessibilityHint("显示或收起连接与温度趋势")
    }
  }
  private var connectionDetails: some View {
    panel {
      HStack(spacing: 16) {
        VStack(alignment: .leading, spacing: 6) {
          title(player.vehicle.name, "car.fill", mint)
          TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let seconds =
              player.connectedAt.map { max(0, Int(timeline.date.timeIntervalSince($0))) } ?? 0
            Text(String(format: "%02d:%02d", seconds / 60, seconds % 60))
              .font(.system(size: 23, weight: .medium, design: .rounded)).monospacedDigit()
          }
          let count = player.vehicle.readings.values.filter { $0.value != nil }.count
          Text("已同步 \(count) / \(VehicleState.metrics.count) 项").font(.caption2).foregroundStyle(
            muted)
        }.frame(maxWidth: .infinity, alignment: .leading)
        VStack(alignment: .leading, spacing: 6) {
          title("车内温度趋势", "waveform.path.ecg", ice)
          let history = player.vehicle.history["7.2.1"] ?? []
          if history.compactMap(\.value).count >= 2 {
            HistoryGraph(samples: history, color: ice).frame(height: 46)
          } else {
            Text(active ? "等待下一次采样" : "暂无数据").font(.caption).foregroundStyle(muted).frame(
              height: 46)
          }
        }.frame(maxWidth: .infinity, alignment: .leading)
      }
    }
  }
  private var climate: some View {
    VStack(spacing: 6) {
      InlineVehicleStepper(
        player: player, control: VehicleControl.climate[0], suffix: "°", color: ice)
      InlineVehicleStepper(
        player: player, control: VehicleControl.climate[1], suffix: " 挡", color: ice)
      HStack(spacing: 6) {
        toggle("AC", control: VehicleControl.climate[2], color: ice)
        toggle("AUTO", control: VehicleControl.climate[3], color: ice)
      }
    }
  }
  private func toggle(_ label: String, control: VehicleControl, color: Color) -> some View {
    let current = player.controlDisplayValue(control)
    return Button {
      player.setVehicle(control, value: current == 1 ? 0 : 1)
    } label: {
      HStack(spacing: 4) {
        Circle().fill(current == 1 ? color : .gray).frame(width: 5, height: 5)
        Text(label).font(.system(size: 11, weight: .semibold))
      }
      .frame(maxWidth: .infinity).frame(height: 40)
      .background(
        current == 1 ? color.opacity(0.16) : .white.opacity(0.06),
        in: RoundedRectangle(cornerRadius: 10))
    }.buttonStyle(.plain).disabled(!player.canSetVehicle(control)).accessibilityLabel(
      control.title + (current == 1 ? "已开启" : "已关闭"))
  }
  private var media: some View {
    VStack(spacing: 6) {
      InlineVolumeControl(player: player, color: mint).frame(height: 94)
      HStack(spacing: 5) {
        ForEach(Array(["list.bullet", "repeat.1", "shuffle"].enumerated()), id: \.offset) {
          i, icon in
          let control = VehicleControl.audio[1]
          let selected = player.controlDisplayValue(control) == Double(i)
          Button {
            player.setVehicle(control, value: Double(i))
          } label: {
            Image(systemName: icon).font(.system(size: 14, weight: .semibold))
              .frame(maxWidth: .infinity).frame(height: 40)
              .foregroundStyle(selected ? mint : muted)
              .background(
                selected ? mint.opacity(0.16) : .white.opacity(0.06),
                in: RoundedRectangle(cornerRadius: 10))
          }.buttonStyle(.plain).disabled(!player.canSetVehicle(control))
            .accessibilityLabel(["顺序播放", "单曲循环", "随机播放"][i])
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
      }
    }
  }
  private func seats(_ wide: Bool) -> some View {
    VStack(spacing: 6) {
      HStack(spacing: 5) {
        ForEach(Array(["6.4.2", "6.5.2", "6.6.2"].enumerated()), id: \.offset) { index, iid in
          let occupied = value(iid) == 1
          VStack(spacing: 5) {
            Image(systemName: occupied ? "person.fill" : "person")
              .font(.system(size: 17)).foregroundStyle(occupied ? gold : .gray)
            Text(text(iid)).font(.system(size: 10)).foregroundStyle(occupied ? gold : muted)
          }.frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(["左", "中", "右"][index] + "侧" + text(iid))
        }
      }.frame(height: wide ? 94 : 57)
      HStack(spacing: 6) {
        heater("左", control: VehicleControl.seats[0])
        heater("右", control: VehicleControl.seats[1])
      }
    }
  }
  private func heater(_ label: String, control: VehicleControl) -> some View {
    let current = player.controlDisplayValue(control)
    let on = (current ?? 0) > 0
    let heat = current.map { $0 == 0 ? "关" : String(Int($0)) + "挡" } ?? "—"
    return Button {
      if let current { player.setVehicle(control, value: Double((Int(current) + 1) % 4)) }
    } label: {
      HStack(spacing: 3) {
        Image(systemName: "heat.waves")
        Text(label + heat)
      }.font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity).frame(height: 40)
        .foregroundStyle(on ? gold : muted)
        .background(
          on ? gold.opacity(0.14) : .white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
    }.buttonStyle(.plain).disabled(!player.canSetVehicle(control))
      .accessibilityLabel(control.title + heat + "，轻点切换挡位")
  }
  private func ventilation(_ wide: Bool) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      VStack(alignment: .leading, spacing: 5) {
        Text(text("7.4.2")).font(.system(size: 17, weight: .medium)).lineLimit(1)
          .minimumScaleFactor(0.75)
        Text("前挡除雾  " + text("7.7.5")).font(.system(size: 11)).foregroundStyle(muted)
      }.frame(height: wide ? 94 : 57)
      toggle("后排空调", control: VehicleControl.climate[4], color: ice)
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
              colors: [mint, ice], startPoint: .leading, endPoint: .trailing)
          )
          .frame(
            width: g.size.width * min(1, max(0, player.clock.now() / max(1, player.clock.duration)))
          )
        }.frame(height: 2).background(.white.opacity(0.08)).padding(.horizontal, 15)
      }.padding(.bottom, 5)
    }.background(
      Color(white: 0.11),
      in: RoundedRectangle(cornerRadius: 17)
    )
    .overlay(
      RoundedRectangle(cornerRadius: 17).strokeBorder(
        LinearGradient(
          colors: [.white.opacity(0.14), .white.opacity(0.05)], startPoint: .topLeading,
          endPoint: .bottomTrailing))
    )
    .buttonStyle(.plain)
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
    }.accessibilityLabel("本次连接的温度采样趋势")
  }
}
