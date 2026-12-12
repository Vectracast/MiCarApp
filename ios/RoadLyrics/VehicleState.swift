import Foundation

struct VehicleMetric: Identifiable {
  let id: String, title: String, symbol: String, unit: String
  let range: ClosedRange<Double>
  var labels: [Int: String] = [:]
  func display(_ value: Double) -> String {
    if !labels.isEmpty { return labels[Int(value)] ?? "暂不可用" }
    return value.formatted(.number.precision(.fractionLength(0...1))) + unit
  }
}

struct VehicleState {
  static let metrics: [VehicleMetric] = [
    .init(id: "7.2.1", title: "车内温度", symbol: "thermometer.medium", unit: "°", range: -80...99),
    .init(id: "7.2.2", title: "车外温度", symbol: "sun.max", unit: "°", range: -80...99),
    .init(id: "7.2.3", title: "空调设定", symbol: "snowflake", unit: "°", range: 18...32),
    .init(id: "7.4.1", title: "前排风量", symbol: "fan", unit: " 挡", range: 0...8),
    .init(
      id: "13.9.1", title: "车辆电源", symbol: "power", unit: "", range: 0...3,
      labels: [0: "关闭", 1: "唤醒", 2: "通电", 3: "运行"]),
    .init(
      id: "7.1.5", title: "空调 AC", symbol: "air.conditioner.horizontal", unit: "", range: 0...1,
      labels: [0: "关闭", 1: "开启"]),
    .init(
      id: "7.1.6", title: "自动空调", symbol: "sparkles", unit: "", range: 0...2,
      labels: [0: "关闭", 1: "开启", 2: "暂不可用"]),
    .init(id: "14.1.15", title: "媒体音量", symbol: "speaker.wave.2", unit: "%", range: 0...100),
    .init(
      id: "7.1.10", title: "后排空调", symbol: "fan", unit: "", range: 0...1,
      labels: [0: "关闭", 1: "开启"]),
    .init(
      id: "7.4.2", title: "送风方向", symbol: "wind", unit: "", range: 0...7,
      labels: [0: "关闭", 1: "吹面", 2: "吹脚", 3: "吹面与脚", 4: "吹窗", 5: "吹面与窗", 6: "吹脚与窗", 7: "全部"]),
    .init(
      id: "7.7.5", title: "前挡除雾", symbol: "windshield.front.and.heat.waves", unit: "", range: 0...2,
      labels: [0: "关闭", 1: "除雾", 2: "除霜"]),
    .init(
      id: "6.4.2", title: "后排左侧", symbol: "person", unit: "", range: 0...1,
      labels: [0: "空座", 1: "有人"]),
    .init(
      id: "6.5.2", title: "后排中间", symbol: "person", unit: "", range: 0...1,
      labels: [0: "空座", 1: "有人"]),
    .init(
      id: "6.6.2", title: "后排右侧", symbol: "person", unit: "", range: 0...1,
      labels: [0: "空座", 1: "有人"]),
    .init(id: "6.4.1", title: "左侧加热", symbol: "heat.waves", unit: " 挡", range: 0...3),
    .init(id: "6.6.1", title: "右侧加热", symbol: "heat.waves", unit: " 挡", range: 0...3),
    .init(
      id: "14.1.12", title: "播放模式", symbol: "repeat", unit: "", range: 0...2,
      labels: [0: "顺序播放", 1: "单曲循环", 2: "随机播放"]),
  ]
  struct Sample {
    let time: Date
    let value: Double?
  }
  var history = [String: [Sample]]()
  mutating func record(_ iid: String, value: Double?, at time: Date) {
    var samples = history[iid] ?? []
    samples.removeAll { time.timeIntervalSince($0.time) > 1800 }
    if let last = samples.last, time.timeIntervalSince(last.time) < 5 {
      samples[samples.count - 1] = Sample(time: time, value: value)
    } else {
      samples.append(Sample(time: time, value: value))
    }
    history[iid] = Array(samples.suffix(360))
  }
  struct Reading {
    var value: Double?
    var received: Date
  }
  var readings = [String: Reading]()
  var name = "我的小米汽车"
  var model = ""
  var updated: Date? { readings.values.map(\.received).max() }
  mutating func accept(_ items: [[String: Any]], did: String, at time: Date = Date()) {
    for item in items where item["did"] as? String == did {
      guard let iid = item["iid"] as? String,
        let metric = Self.metrics.first(where: { $0.id == iid })
      else { continue }
      let code = item["code"] as? Int
      guard code == nil || code == 200 else {
        readings[iid] = Reading(value: nil, received: time)
        record(iid, value: nil, at: time)
        continue
      }
      guard let number = item["value"] as? NSNumber else { continue }
      let value = number.doubleValue
      guard value.isFinite, metric.range.contains(value),
        metric.labels.isEmpty || value.rounded() == value
      else { continue }
      readings[iid] = Reading(value: value, received: time)
      record(iid, value: value, at: time)
    }
  }
}
