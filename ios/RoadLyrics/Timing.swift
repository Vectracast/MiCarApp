import Foundation

struct Verse: Equatable {
  struct Word: Equatable {
    let text: String
    let start: Double
    let end: Double
  }
  let start: Double?
  let text: String
  var words: [Word] = []

  // Return progress in extended grapheme clusters, including a partial glyph.
  func cursor(at time: Double, until next: Double?) -> Double {
    guard let start, time >= start else { return 0 }
    var count = 0.0
    for word in words {
      let length = Double(word.text.count)
      if time < word.start { return count }
      if time < word.end {
        return count + length * (time - word.start) / (word.end - word.start)
      }
      count += length
    }
    if !words.isEmpty { return count }
    let end = next ?? start + min(8000, max(2500, Double(text.count) * 400))
    return Double(text.count) * min(1, (time - start) / max(1, end - start))
  }
  private static let stamp = try! NSRegularExpression(
    pattern: #"\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]"#)
  private static let group = try! NSRegularExpression(pattern: #"\[([^\[\]]*)\]"#)
  private static let timing = try! NSRegularExpression(
    pattern: #"\((\d{1,8}),\s*(\d{1,8}),\s*(\d{1,8})\)"#)
  private static func parse(_ raw: String, rich: Bool) -> [Verse] {
    var output = [Verse]()
    var budget = 256000
    for row in raw.prefix(256000).split(whereSeparator: \.isNewline).prefix(4000) {
      let line = String(row.prefix(8192)) as NSString
      let range = NSRange(location: 0, length: line.length)
      let tags = stamp.matches(in: line as String, range: range)
      let fields = group.matches(in: line as String, range: range).map {
        line.substring(with: $0.range(at: 1))
      }
      let hasWords = fields.count == 4 && fields[3].hasPrefix("(")
      let plain = group.stringByReplacingMatches(in: line as String, range: range, withTemplate: "")
        .trimmingCharacters(in: .whitespaces)
      let text = hasWords ? fields[1] : plain
      guard !text.isEmpty else { continue }
      if tags.isEmpty && !rich { output.append(Verse(start: nil, text: text)) }
      for tag in tags {
        budget -= text.utf8.count
        if output.count >= 4000 || budget < 0 { return output }
        func field(_ n: Int) -> String {
          tag.range(at: n).location == NSNotFound ? "" : line.substring(with: tag.range(at: n))
        }
        let start =
          (Double(field(1)) ?? 0) * 60000 + (Double(field(2)) ?? 0) * 1000
          + (Double((field(3) + "000").prefix(3)) ?? 0)
        var verse = Verse(start: start, text: text)
        if hasWords {
          let data = fields[3] as NSString
          let times = timing.matches(
            in: fields[3], range: NSRange(location: 0, length: data.length))
          var tokens = fields[2].components(separatedBy: ",")
          if tokens.joined() != text || tokens.count != times.count {
            tokens = text.map(String.init)
          }
          if tokens.count == times.count {
            var prior = start
            for (token, match) in zip(tokens, times) {
              func ms(_ i: Int) -> Double { Double(data.substring(with: match.range(at: i))) ?? -1 }
              let a = ms(1)
              let b = ms(3)
              guard a >= prior, b >= a, abs(a + ms(2) - b) <= 1 else {
                verse.words = []
                break
              }
              prior = a
              verse.words.append(Word(text: token, start: a, end: b))
            }
          }
        }
        output.append(verse)
      }
    }
    return output
  }
  static func decode(_ regular: String, _ karaoke: String = "") -> [Verse] {
    var lines = parse(regular, rich: false)
    let rich = parse(karaoke, rich: true)
    if !rich.isEmpty {
      if rich.count >= lines.compactMap(\.start).count
        && (rich.contains { !$0.words.isEmpty } || !lines.contains { $0.start != nil })
      {
        lines = rich
      } else {
        var byTime = [Double: Verse]()
        for l in rich where !l.words.isEmpty { if let t = l.start { byTime[t] = l } }
        lines = lines.map { l in l.start.flatMap { byTime[$0] } ?? l }
      }
    }
    return lines.sorted { ($0.start ?? .infinity) < ($1.start ?? .infinity) }
  }
}

struct PlayClock {
  var base = 0.0, duration = 0.0, playing = false
  private var anchor = ProcessInfo.processInfo.systemUptime
  func now(_ uptime: Double = ProcessInfo.processInfo.systemUptime) -> Double {
    let value = base + (playing ? max(0, uptime - anchor) * 1000 : 0)
    return min(duration > 0 ? duration : .infinity, value)
  }
  mutating func update(
    position: Double?, status: Int?, at uptime: Double = ProcessInfo.processInfo.systemUptime
  ) {
    base = max(0, position ?? now(uptime))
    anchor = uptime
    if let status { playing = status == 1 }
  }
}

enum Screen: String {
  case compact, wide, portrait, landscape
  init(width: Double, height: Double) {
    let inner = min(width, height) >= 550
    self = width > height ? (inner ? .landscape : .wide) : (inner ? .portrait : .compact)
  }
}

enum PlayerPage: Hashable, CaseIterable {
  case cover, lyrics

  var other: Self { self == .lyrics ? .cover : .lyrics }
  private var direction: CGFloat { self == .lyrics ? 1 : -1 }

  func offset(for drag: CGSize, width: CGFloat) -> CGFloat? {
    guard abs(drag.width) > abs(drag.height) * 1.25 else { return nil }
    return direction * min(width, max(0, direction * drag.width))
  }

  func shouldFlip(for drag: CGSize, predictedX: CGFloat, width: CGFloat) -> Bool {
    guard let offset = offset(for: drag, width: width) else { return false }
    let distance = abs(offset)
    return distance > min(width * 0.22, 90)
      || (distance > 28 && direction * predictedX > width * 0.35)
  }
}
