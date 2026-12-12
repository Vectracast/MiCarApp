import SwiftUI

extension Player {
  var currentVerse: Verse? {
    let time = clock.now()
    return lyrics.last(where: { ($0.start ?? .infinity) <= time })
  }
}

struct StarLyrics: View {
  @ObservedObject var player: Player
  let controls: Bool
  @Environment(\.accessibilityReduceMotion) private var reduced
  private func rand(_ n: Int) -> Double {
    let f = sin(Double(n) * 73.156 + 23.178) * 8172.371
    return f - floor(f)
  }
  var body: some View {
    GeometryReader { g in
      TimelineView(.animation(minimumInterval: 1 / 30, paused: !player.clock.playing || reduced)) {
        _ in
        let t = reduced ? 0 : player.clock.now() / 1000
        let phrase =
          player.currentVerse?.text ?? player.lyrics.first?.text
          ?? (player.title.isEmpty ? "等待播放" : player.title)
        let count = CGFloat(max(1, phrase.count))
        let size = min(g.size.height * 0.147, max(29, g.size.width * 0.87 / count))
        let y = g.size.height * (controls ? 0.395 : 0.47)
        let width = min(g.size.width * 0.87, size * count)
        ZStack {
          LinearGradient(
            colors: [
              Color(red: 0.11, green: 0.11, blue: 0.19),
              Color(red: 0.037, green: 0.036, blue: 0.065),
              Color(red: 0.017, green: 0.019, blue: 0.038),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
          Canvas { context, s in
            for n in 0..<74 {
              let x = rand(n * 7) * s.width
              let sy = rand(n * 3 + 1) * s.height
              let brightness = 0.62 + 0.32 * sin(t * 1.5 + Double(n))
              let radius = 0.4 + rand(n * 11) * 1.5
              let center = CGPoint(x: x, y: sy)
              let point = CGRect(
                x: x - radius * 2.6, y: sy - radius * 2.6, width: radius * 5.2, height: radius * 5.2
              )
              context.fill(
                Path(ellipseIn: point),
                with: .radialGradient(
                  Gradient(colors: [
                    .white.opacity(brightness), .indigo.opacity(brightness * 0.45), .clear,
                  ]), center: center, startRadius: 0, endRadius: radius * 2.6))
            }
            if !reduced {
              for k in 0..<Int(width * 0.54) {
                let f = rand(k + 71)
                if (f * count).truncatingRemainder(dividingBy: 1) > 0.94 { continue }
                let x = (s.width - width) / 2 + f * width
                let sy = y + size * (0.18 + 0.25 * rand(k + 94))
                let height = s.height * (0.18 + 0.5 * rand(4 * k))
                let a = CGPoint(x: x, y: sy)
                let b = CGPoint(x: x, y: sy + height)
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                let c = Color(red: 0.59, green: 0.58, blue: 1.0)
                context.stroke(
                  path,
                  with: .linearGradient(
                    Gradient(colors: [c.opacity(0.62 * rand(k)), c.opacity(0.12), .clear]),
                    startPoint: a, endPoint: b), lineWidth: 0.45)
                for p in 0..<3 {
                  let phase = (t * (0.09 + 0.38 * rand(k)) + rand(63 * k + p)).truncatingRemainder(
                    dividingBy: 1)
                  let dot = CGRect(x: x, y: sy + height * phase, width: 0.95, height: 1.35)
                  context.fill(
                    Path(ellipseIn: dot), with: .color(.white.opacity((1 - phase) * 0.79)))
                }
              }
            }
          }
          Text(phrase).font(.system(size: size, weight: .heavy)).multilineTextAlignment(.center)
            .lineLimit(3).minimumScaleFactor(0.5).foregroundStyle(.white)
            .overlay {
              Canvas { ctx, b in
                for k in 0..<1900 {
                  let r = rand(k * 9) * 1.45 + 0.45
                  ctx.fill(
                    Path(
                      ellipseIn: CGRect(
                        x: rand(3 * k) * b.width, y: rand(2 * k + 1) * b.height, width: r, height: r
                      )), with: .color(.indigo.opacity(0.6)))
                }
              }.mask(
                Text(phrase).font(.system(size: size, weight: .heavy)).multilineTextAlignment(
                  .center
                ).lineLimit(3).minimumScaleFactor(0.5))
            }
            .shadow(color: .indigo.opacity(0.84), radius: 10).shadow(
              color: .white.opacity(0.3), radius: 4
            )
            .frame(maxWidth: g.size.width * 0.9).position(x: g.size.width / 2, y: y)
        }.accessibilityElement(children: .ignore).accessibilityLabel(phrase)
      }
    }
  }
}

struct Record: View {
  @ObservedObject var player: Player
  @Environment(\.accessibilityReduceMotion) var reduced
  var body: some View {
    GeometryReader { g in
      let d = g.size.width
      ZStack {
        Circle().fill(
          RadialGradient(
            colors: [
              .black.opacity(0.65), .indigo.opacity(0.22), .white.opacity(0.3),
              .white.opacity(0.21), .indigo.opacity(0.20), .black.opacity(0.21),
            ],
            center: .center, startRadius: d * 0.14, endRadius: d * 0.5))
        Circle().fill(
          AngularGradient(
            colors: [
              .clear, .white.opacity(0.24), .clear, .white.opacity(0.19), .clear,
              .white.opacity(0.26), .clear,
            ], center: .center))
        Canvas { ctx, size in
          for i in 0..<840 {
            let a = Double(i) * 2.39996323
            let r = d * (0.381 + 0.047 * sin(Double(i) * 12.27) + 0.015 * cos(a * 8))
            let point = CGPoint(x: d / 2 + r * cos(a), y: d / 2 + r * sin(a))
            let radius = d * (0.021 + 0.017 * sin(Double(i)))
            ctx.fill(
              Path(
                ellipseIn: CGRect(
                  x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)),
              with: .radialGradient(
                Gradient(colors: [.white.opacity(0.1), .clear]), center: point, startRadius: 0,
                endRadius: radius))
          }
          for n in 0..<72 {
            let inset = 4 + CGFloat(n) * d * 0.0035
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
            ctx.stroke(
              Path(ellipseIn: rect), with: .color(.white.opacity(n % 4 == 0 ? 0.15 : 0.055)),
              lineWidth: 0.58)
          }
        }
        .drawingGroup()
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduced || !player.clock.playing))
        { _ in
          Artwork(image: player.artwork).frame(width: d * 0.5, height: d * 0.5).clipShape(Circle())
            .rotationEffect(.degrees(reduced ? 0 : player.clock.now() / 42))
        }
      }.clipShape(Circle()).shadow(color: .black.opacity(0.25), radius: 6, y: 4)
    }.aspectRatio(1, contentMode: .fit)
  }
}

// The near edge of each tilted case faces away from the focused record.
// Keep the narrow printed spine facing the viewer on both sides.
private struct JewelCase: View {
  let track: Track
  let image: UIImage?
  let edge: CGFloat
  let distance: CGFloat
  let playing: Bool?
  let reduceMotion: Bool
  var body: some View {
    let amount = min(1, abs(distance))
    let left = distance < 0
    let spine = edge * 0.05
    let angle = amount * (left ? 62.0 : -62.0)
    ZStack {
      Artwork(image: image, title: track.title)
        .frame(width: edge, height: edge)
        .overlay {
          LinearGradient(
            stops: [
              .init(color: .white.opacity(0.18), location: 0),
              .init(color: .white.opacity(0.015), location: 0.24),
              .init(color: .white.opacity(0.09), location: 0.30),
              .init(color: .clear, location: 0.32),
              .init(color: .black.opacity(0.06), location: 0.77),
              .init(color: .white.opacity(0.12), location: 1),
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .overlay(alignment: .leading) {
          LinearGradient(
            colors: [.black.opacity(0.48), .white.opacity(0.34), .black.opacity(0.25), .clear],
            startPoint: .leading, endPoint: .trailing
          ).frame(width: edge * 0.036)
        }
        .overlay(alignment: .bottomLeading) {
          if let playing {
            Image(systemName: playing ? "pause.fill" : "play.fill").font(
              .system(size: edge * 0.077, weight: .bold)
            )
            .foregroundStyle(.black).frame(width: edge * 0.15, height: edge * 0.15).background(
              .white, in: Circle()
            ).padding(edge * 0.065)
          }
        }
        .overlay(
          Rectangle().strokeBorder(
            LinearGradient(
              colors: [.white.opacity(0.48), .clear, .white.opacity(0.2)], startPoint: .topLeading,
              endPoint: .bottomTrailing), lineWidth: 0.9)
        )
        .rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.42)
      if amount > 0.01 {
        let theta = abs(angle) * .pi / 180
        let near = 1 / (1 - 0.21 * sin(theta))
        let h = near * edge
        ZStack {
          Artwork(image: image, title: track.title)
            .frame(width: h, height: h).frame(width: spine, height: h).clipped().blur(radius: 4)
            .clipped()
          LinearGradient(
            colors: [
              .white.opacity(0.25), .black.opacity(0.45), .black.opacity(0.3), .white.opacity(0.32),
            ],
            startPoint: .leading, endPoint: .trailing)
          HStack(spacing: spine * 0.55) {
            Image(systemName: "waveform")
            Text(track.title).bold()
            Text(track.artist).opacity(0.75)
            Spacer(minLength: 0)
            Text("STEREO").font(.system(size: spine * 0.42, weight: .semibold, design: .monospaced))
          }.font(.system(size: spine * 0.64)).lineLimit(1).foregroundStyle(.white.opacity(0.9))
            .frame(width: h * 0.92, height: spine).rotationEffect(.degrees(90)).frame(
              width: spine, height: h)
        }.frame(width: spine, height: h)
          .overlay(Rectangle().strokeBorder(.white.opacity(0.25), lineWidth: 0.55))
          .scaleEffect(x: amount, y: 1)
          .offset(x: (left ? -1 : 1) * (edge * 0.5 * cos(theta) * near + spine * amount * 0.42))
      }
    }
    .scaleEffect(1 - 0.054 * amount)
    .rotationEffect(.degrees(reduceMotion ? 0 : -4 * (1 - amount)))
    .shadow(color: .black.opacity(0.26), radius: edge * 0.035, x: left ? 3 : -3, y: 5)
  }
}

struct CoverShelf: View {
  @ObservedObject var player: Player
  @State private var focus = 0
  @GestureState private var drag: CGFloat = 0
  @Environment(\.accessibilityReduceMotion) var reduced
  var tracks: [Track] {
    if !player.trackID.isEmpty && !player.queue.contains(where: { $0.id == player.trackID }) {
      return [Track(id: player.trackID, title: player.title, artist: player.artist)] + player.queue
    }
    return player.queue
  }
  var body: some View {
    GeometryReader { g in
      let list = tracks
      let edge = min(g.size.height * 0.71, g.size.width * 0.269)
      let pitch = max(1, edge * 0.338)
      let last = max(0, list.count - 1)
      let center = max(0, min(CGFloat(last), CGFloat(focus) - drag / pitch))
      let near = Int(center.rounded())
      ZStack {
        ForEach(max(0, near - 6)..<min(list.count, near + 7), id: \.self) { i in
          let track = list[i]
          let delta = CGFloat(i) - center
          let active = player.trackID == track.id
          Button {
            if i != focus {
              focus = i
            } else if active {
              player.perform(.toggle)
            } else {
              player.select(track)
            }
          } label: {
            JewelCase(
              track: track, image: active ? player.artwork : player.thumbnails[track.id],
              edge: edge, distance: delta, playing: active ? player.clock.playing : nil,
              reduceMotion: reduced
            )
            .frame(width: abs(delta) < 0.5 ? edge : edge * 0.56, height: edge)
            .contentShape(Rectangle())
          }
          .accessibilityLabel(track.title + "，" + track.artist)
          .offset(x: delta * pitch + min(1, max(-1, delta)) * edge * 0.477)
          .zIndex(-Double(abs(delta)))
        }
      }
      .frame(width: g.size.width, height: g.size.height)
      .contentShape(Rectangle())
      .simultaneousGesture(
        DragGesture(minimumDistance: 10).updating($drag) { value, offset, _ in
          offset = value.translation.width
        }.onEnded { value in
          let step = Int((value.predictedEndTranslation.width / pitch).rounded())
          focus = min(last, max(0, focus - step))
        }
      )
      .animation(reduced || drag != 0 ? nil : .snappy(duration: 0.32), value: center)
      .onChange(of: player.trackID, initial: true) { _, id in
        focus = list.firstIndex { $0.id == id } ?? 0
        player.loadCovers()
      }
      .onChange(of: player.queue) { _, _ in
        focus = list.firstIndex { $0.id == player.trackID } ?? 0
        player.loadCovers()
      }
      .onChange(of: focus) { _, i in
        if list.indices.contains(i) { player.loadCovers(around: list[i].id) }
      }
    }
  }
}
