import Foundation

struct VehicleControl: Identifiable {
  let id: String, title: String
  let range: ClosedRange<Double>
  let step: Double
  var labels: [Int: String] = [:]
  static let climate: [Self] = [
    .init(id: "7.2.3", title: "空调温度", range: 18...32, step: 0.5),
    .init(id: "7.4.1", title: "前排风量", range: 0...8, step: 1),
    .init(id: "7.1.5", title: "空调 AC", range: 0...1, step: 1, labels: [0: "关闭", 1: "开启"]),
    .init(id: "7.1.6", title: "自动空调", range: 0...1, step: 1, labels: [0: "关闭", 1: "开启"]),
    .init(id: "7.1.10", title: "后排空调", range: 0...1, step: 1, labels: [0: "关闭", 1: "开启"]),
  ]
  static let audio: [Self] = [
    .init(id: "14.1.15", title: "媒体音量", range: 0...100, step: 1),
    .init(
      id: "14.1.12", title: "播放模式", range: 0...2, step: 1, labels: [0: "顺序", 1: "单曲", 2: "随机"]),
  ]
  static let seats: [Self] = [
    .init(id: "6.4.1", title: "后排左侧加热", range: 0...3, step: 1),
    .init(id: "6.6.1", title: "后排右侧加热", range: 0...3, step: 1),
  ]
  static var all: [Self] { climate + audio + seats }
  func accepts(_ value: Double) -> Bool {
    value.isFinite && range.contains(value) && abs(value / step - (value / step).rounded()) < 0.0001
  }
}
