import SwiftUI
import UIKit

// Use actual glyph positions rather than dividing the width by the number of
// characters. This preserves punctuation, mixed scripts and wrapped lines.
final class SungLabel: UIView {
  let layout = NSLayoutManager()
  let storage = NSTextStorage()
  let box = NSTextContainer(size: .zero)
  private var offsets = [Int]()
  private var previousSize: CGFloat = 0
  private var centered = false
  var highlight = UIColor.white { didSet { if oldValue != highlight { setNeedsDisplay() } } }
  var cursor = 0.0 { didSet { if cursor != oldValue { setNeedsDisplay() } } }
  override init(frame: CGRect) {
    super.init(frame: frame)
    isOpaque = false
    contentMode = .redraw
    box.lineFragmentPadding = 0
    layout.addTextContainer(box)
    storage.addLayoutManager(layout)
  }
  required init?(coder: NSCoder) { nil }
  func set(_ text: String, size: CGFloat, center: Bool) {
    guard text != storage.string || size != previousSize || center != centered else { return }
    previousSize = size
    centered = center
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = center ? .center : .left
    paragraph.lineSpacing = 5
    storage.setAttributedString(
      NSAttributedString(
        string: text,
        attributes: [
          .paragraphStyle: paragraph, .font: UIFont.systemFont(ofSize: size, weight: .bold),
          .foregroundColor: UIColor.white,
        ]))
    offsets = text.indices.map { $0.utf16Offset(in: text) } + [text.utf16.count]
    setNeedsDisplay()
  }
  func measure(_ width: CGFloat) -> CGSize {
    if box.size.width != width { box.size = CGSize(width: width, height: 10000) }
    layout.ensureLayout(for: box)
    return CGSize(width: width, height: ceil(layout.usedRect(for: box).height) + 2)
  }
  override func draw(_ rect: CGRect) {
    guard let context = UIGraphicsGetCurrentContext(), !storage.string.isEmpty else { return }
    _ = measure(bounds.width)
    let all = layout.glyphRange(for: box)
    context.saveGState()
    context.setAlpha(0.43)
    layout.drawGlyphs(forGlyphRange: all, at: .zero)
    context.restoreGState()
    if cursor <= 0 { return }
    let whole = min(Int(cursor), offsets.count - 1)
    let char = offsets[whole]
    let rects = CGMutablePath()
    if char > 0 {
      let done = layout.glyphRange(
        forCharacterRange: NSRange(location: 0, length: char), actualCharacterRange: nil)
      layout.enumerateEnclosingRects(
        forGlyphRange: done, withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
        in: box
      ) { r, _ in rects.addRect(r) }
    }
    if whole + 1 < offsets.count {
      let current = layout.glyphRange(
        forCharacterRange: NSRange(location: char, length: offsets[whole + 1] - char),
        actualCharacterRange: nil)
      var r = layout.boundingRect(forGlyphRange: current, in: box)
      r.size.width *= CGFloat(cursor - Double(whole))
      rects.addRect(r)
    }
    context.saveGState()
    context.addPath(rects)
    context.clip()
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    layout.drawGlyphs(forGlyphRange: all, at: .zero)
    context.setBlendMode(.sourceIn)
    context.setFillColor(highlight.cgColor)
    context.fill(bounds)
    context.endTransparencyLayer()
    context.restoreGState()
  }
}
struct SungText: UIViewRepresentable {
  let text: String, size: CGFloat, centered: Bool, cursor: Double
  var highlight: UIColor = .white
  func makeUIView(context: Context) -> SungLabel { SungLabel(frame: .zero) }
  func updateUIView(_ view: SungLabel, context: Context) {
    view.set(text, size: size, center: centered)
    view.highlight = highlight
    view.cursor = cursor
  }
  func sizeThatFits(_ proposal: ProposedViewSize, uiView: SungLabel, context: Context) -> CGSize? {
    guard let width = proposal.width, width > 0, width.isFinite else { return nil }
    return uiView.measure(width)
  }
}

extension View {
  @ViewBuilder
  fileprivate func onLyricScroll(_ browse: @escaping () -> Void) -> some View {
    if #available(iOS 18, *) {
      // Observe the vertical scroll view without competing with the horizontal pager.
      onScrollPhaseChange { _, phase in
        if phase == .interacting { browse() }
      }
    } else {
      simultaneousGesture(
        DragGesture(minimumDistance: 24, coordinateSpace: .global).onChanged { drag in
          if abs(drag.translation.height) > abs(drag.translation.width) { browse() }
        })
    }
  }
}

struct LyricsView: View {
  @ObservedObject var player: Player
  let screen: Screen
  var half = false
  @Environment(\.accessibilityReduceMotion) private var reduced
  @State private var following = true
  @State private var active = -1
  @AppStorage("largeLyrics") private var bigger = false
  @ScaledMetric private var scaled: CGFloat = 1
  var centered: Bool { false }
  var size: CGFloat {
    min(1.35, scaled * (bigger ? 1.2 : 1))
      * (half ? 31 : screen == .wide ? 22 : screen == .compact ? 27 : screen == .portrait ? 29 : 28)
  }
  var timed: Bool { player.lyrics.first?.start != nil }
  func find(_ now: Double) -> Int {
    var lo = 0
    var hi = player.lyrics.count
    while lo < hi {
      let mid = (lo + hi) / 2
      if (player.lyrics[mid].start ?? .infinity) <= now { lo = mid + 1 } else { hi = mid }
    }
    return lo - 1
  }
  func next(_ i: Int, _ line: Verse) -> Double? {
    if player.lyrics.indices.contains(i + 1), let next = player.lyrics[i + 1].start { return next }
    guard let start = line.start, player.clock.duration > start else { return nil }
    return min(player.clock.duration, start + min(8000, max(2500, Double(line.text.count) * 400)))
  }
  var body: some View {
    GeometryReader { geo in
      ScrollViewReader { proxy in
        let inset = timed ? geo.size.height * 0.78 : 16
        ScrollView(.vertical) {
          LazyVStack(alignment: centered ? .center : .leading, spacing: 0) {
            ForEach(player.lyrics.indices, id: \.self) { i in
              let line = player.lyrics[i]
              Group {
                if i == active {
                  TimelineView(
                    .animation(minimumInterval: 1 / 30, paused: !player.clock.playing || reduced)
                  ) { _ in
                    SungText(
                      text: line.text, size: size, centered: centered,
                      cursor: reduced
                        ? Double(line.text.count)
                        : line.cursor(at: player.clock.now(), until: next(i, line)),
                      highlight: half ? player.palette.accent : .white)
                  }.accessibilityElement(children: .ignore).accessibilityLabel("当前歌词，" + line.text)
                } else {
                  Text(line.text).font(.system(size: size, weight: .bold))
                    .foregroundStyle(.white.opacity(timed ? 0.35 : 0.9))
                    .multilineTextAlignment(centered ? .center : .leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
              }.frame(maxWidth: .infinity, alignment: centered ? .center : .leading)
                .padding(.vertical, half ? 6 : screen == .wide ? 10 : 14).id(i)
            }
          }.padding(.vertical, inset)
        }
        .onLyricScroll { if timed && following { following = false } }
        .scrollIndicators(.hidden)
        .mask(
          LinearGradient(
            colors: [.clear, .white, .white, .clear], startPoint: .top, endPoint: .bottom
          )
          .overlay(
            LinearGradient(
              stops: [
                .init(color: .clear, location: 0), .init(color: .white, location: 0.13),
                .init(color: .white, location: 0.87), .init(color: .clear, location: 1),
              ], startPoint: .top, endPoint: .bottom))
        )
        .overlay(alignment: .bottomTrailing) {
          if !following {
            Button("回到当前句") {
              following = true
              center(proxy)
            }.buttonStyle(.borderedProminent).tint(.indigo)
          }
        }
        .onChange(of: geo.size, initial: true) { _, _ in
          active = find(player.clock.now())
          center(proxy, false)
        }
        .onChange(of: bigger) { _, _ in if following { center(proxy, false) } }
        .onChange(of: player.returnToSong) { _, _ in
          following = true
          center(proxy)
        }
        .onChange(of: player.lyrics) { _, _ in
          following = true
          active = find(player.clock.now())
          center(proxy, false)
        }
        .onChange(of: active) { old, _ in if following { center(proxy, old >= 0) } }
        .task(id: player.clock.playing) {
          while !Task.isCancelled {
            let index = find(player.clock.now())
            if index != active { active = index }
            do { try await Task.sleep(for: .milliseconds(60)) } catch { return }
          }
        }
      }
    }
  }
  func center(_ proxy: ScrollViewProxy, _ animated: Bool = true) {
    guard timed else { return }
    let index = max(active, 0)
    DispatchQueue.main.async {
      withAnimation(!reduced && animated ? .easeInOut(duration: 0.36) : nil) {
        proxy.scrollTo(index, anchor: UnitPoint(x: 0.5, y: half ? 0.33 : 0.28))
      }
    }
  }
}
