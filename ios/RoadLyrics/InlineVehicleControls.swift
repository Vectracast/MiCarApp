import SwiftUI

struct InlineVehicleStepper: View {
  @ObservedObject var player: Player
  let control: VehicleControl
  var suffix = ""
  var caption: String? = nil
  var color: Color = .orange
  var body: some View {
    let current = player.controlDisplayValue(control)
    HStack(spacing: 3) {
      step("minus", label: "降低" + control.title, to: current.map { $0 - control.step })
      Spacer(minLength: 0)
      VStack(spacing: 1) {
        Text(
          current.map { $0.formatted(.number.precision(.fractionLength(0...1))) + suffix } ?? "—"
        )
        .font(.system(size: 22, weight: .medium, design: .rounded)).monospacedDigit().lineLimit(1)
        .minimumScaleFactor(0.7)
        if let caption { Text(caption).font(.system(size: 8)).foregroundStyle(.gray) }
      }.frame(maxWidth: .infinity)
      Spacer(minLength: 0)
      step("plus", label: "提高" + control.title, to: current.map { $0 + control.step })
    }.buttonStyle(.plain)
  }
  private func step(_ symbol: String, label: String, to value: Double?) -> some View {
    Button {
      if let value { player.setVehicle(control, value: value) }
    } label: {
      Image(systemName: symbol).font(.system(size: 12, weight: .semibold)).frame(
        width: 34, height: 38
      )
      .foregroundStyle(color).background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
    }.disabled(!player.canSetVehicle(control) || value.map { !control.accepts($0) } != false)
      .accessibilityLabel(label)
  }
}
struct InlineVolumeControl: View {
  @ObservedObject var player: Player
  @State private var draft: Double?
  @State private var editing = false
  private let control = VehicleControl.audio[0]
  var body: some View {
    let actual = player.vehicle.readings[control.id]?.value
    let target = draft ?? player.controlDisplayValue(control) ?? actual ?? 0
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .firstTextBaseline, spacing: 3) {
        Text(Int(target.rounded()).formatted()).font(
          .system(size: 28, weight: .medium, design: .rounded)
        )
        .monospacedDigit()
        Text("%").font(.system(size: 11)).foregroundStyle(.gray)
        Spacer()
        ProgressView().controlSize(.mini).frame(width: 10, height: 10)
          .opacity(player.vehicleTargets[control.id] != nil ? 1 : 0)
      }
      Slider(value: Binding(get: { target }, set: { draft = $0 }), in: 0...100, step: 1) {
        isEditing in
        editing = isEditing
        if !isEditing, let draft, draft != actual { player.setVehicle(control, value: draft) }
      }.tint(.purple).disabled(!player.canSetVehicle(control)).accessibilityLabel("媒体音量")
      Text(editing ? "松开发送" : draft != nil && draft != actual ? "等待车机同步" : "直接滑动调节")
        .font(.system(size: 9)).foregroundStyle(.gray)
    }.onChange(of: player.vehicleTargets[control.id]) { _, target in
      if target == nil, !editing { draft = nil }
    }.onChange(of: actual) { _, v in if !editing, v == draft { draft = nil } }
      .accessibilityAdjustableAction { direction in
        let delta = direction == .increment ? 1.0 : -1.0
        let next = min(100, max(0, target + delta))
        draft = next
        player.setVehicle(control, value: next)
      }
      .onChange(of: player.vehicleMessage) { _, message in if message.contains("未") { draft = nil }
      }
  }
}
