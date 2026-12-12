import Foundation

let rich = "[00:02.000] [星 光] [星, ,光] [(2000,300,2300),(2300,0,2300),(2600,1200,3800)]"
let regular = "[00:02]星 光\n[00:05.50]继续"
let lines = Verse.decode(regular, rich)
precondition(lines.count == 2 && lines[1].start == 5500)
precondition(lines[0].cursor(at: 2150, until: 5500) == 0.5)
precondition(lines[0].cursor(at: 2400, until: 5500) == 2)
precondition(lines[0].cursor(at: 3200, until: 5500) == 2.5)
precondition(lines[1].cursor(at: 6000, until: 6500) == 1)
precondition(Verse.decode("[00:02][01:01]你好\n纯文本").count == 3)
precondition(Verse.decode("纯文本")[0].start == nil)
precondition(
  Verse.decode(regular, rich.replacingOccurrences(of: "3800", with: "380"))[0].words.isEmpty)
var clock = PlayClock()
clock.update(position: 3500, status: 1, at: 10)
clock.update(position: nil, status: 2, at: 11)
precondition(clock.now(14) == 4500)
clock.update(position: 0, status: 1, at: 14)
precondition(clock.now(15) == 1000)
precondition(Screen(width: 466, height: 678) == .compact)
precondition(Screen(width: 678, height: 466) == .wide)
precondition(Screen(width: 626, height: 890) == .portrait)
precondition(Screen(width: 890, height: 626) == .landscape)
var decoder = Wire.Decoder()
let msg = Wire.message(13, 3, "music", Wire.string(1, String(repeating: "风", count: 200)))
var packets = [Wire.Fields]()
for b in msg { packets += try decoder.push(Data([b])) }
precondition(packets.count == 1 && packets[0].ints[2] == 3 && packets[0].string(4) == "music")
let combined = try decoder.push(msg + msg)
precondition(combined.count == 2)
do {
  _ = try decoder.push(Wire.number(Wire.limit + 1))
  fatalError("Oversized frame accepted")
} catch Wire.Failure.invalid {}
print("17 checks passed: timing, partial lyrics, play clock, layouts and framing")

for width: CGFloat in [390, 626] {
  for page in PlayerPage.allCases {
    let sign: CGFloat = page == .lyrics ? 1 : -1
    func swipe(_ x: CGFloat, _ y: CGFloat, projected: CGFloat) -> Bool {
      page.shouldFlip(
        for: CGSize(width: sign * x, height: y), predictedX: sign * projected, width: width)
    }
    precondition(swipe(120, 10, projected: 120))
    precondition(swipe(40, 5, projected: 260))
    precondition(!swipe(-120, 0, projected: -260))
    precondition(!swipe(120, 160, projected: 260))
    precondition(!swipe(22, 0, projected: 260))
    precondition(!swipe(40, 0, projected: -260))
    precondition(
      page.offset(for: CGSize(width: sign * 900, height: 0), width: width) == sign * width)
  }
}
print("Player swipe checks passed for both pages at compact and expanded widths")

var vehicle = VehicleState()
vehicle.accept([["did": "test", "iid": "7.2.1", "code": 200, "value": 23.5]], did: "test")
precondition(vehicle.readings["7.2.1"]?.value == 23.5)
vehicle.accept([["did": "different", "iid": "7.2.1", "value": 60]], did: "test")
precondition(vehicle.readings["7.2.1"]?.value == 23.5)
vehicle.accept([["did": "test", "iid": "7.2.1", "value": 999]], did: "test")
precondition(vehicle.readings["7.2.1"]?.value == 23.5)
vehicle.accept([["did": "test", "iid": "7.2.1", "code": 205, "value": 0]], did: "test")
precondition(vehicle.readings["7.2.1"]?.value == nil)
vehicle.accept([["did": "test", "iid": "7.1.5", "value": 0.5]], did: "test")
precondition(vehicle.readings["7.1.5"] == nil)
print("5 vehicle checks passed: device scope, values, ranges and error replies")

let sampleStart = Date(timeIntervalSince1970: 100000)
var trend = VehicleState()
for n in 0..<65 {
  trend.accept(
    [["did": "test", "iid": "7.2.1", "value": Double(20 + n % 5)]], did: "test",
    at: sampleStart.addingTimeInterval(Double(n * 30)))
}
precondition((trend.history["7.2.1"]?.count ?? 0) <= 61)
trend.accept(
  [["did": "test", "iid": "7.2.1", "code": 205]], did: "test",
  at: sampleStart.addingTimeInterval(2000))
precondition(trend.history["7.2.1"]?.last?.value == nil)
precondition(VehicleControl.climate[0].accepts(24.5))
precondition(!VehicleControl.climate[0].accepts(24.2))
precondition(!VehicleControl.climate[0].accepts(40))
precondition(!VehicleControl.audio[0].accepts(-1))
print("6 dashboard checks passed: bounded history, gaps and control ranges")
