import SwiftUI
import UIKit

struct AlbumPalette {
  var top = Color(red: 0.20, green: 0.27, blue: 0.38)
  var base = Color(red: 0.105, green: 0.18, blue: 0.31)
  var accent = UIColor.systemBlue
  init() {}
  init(image: UIImage) {
    self.init()
    guard let source = image.cgImage else { return }
    var pixels = [UInt8](repeating: 0, count: 16 * 16 * 4)
    guard
      let ctx = CGContext(
        data: &pixels, width: 16, height: 16, bitsPerComponent: 8, bytesPerRow: 64,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return }
    ctx.interpolationQuality = .medium
    ctx.draw(source, in: CGRect(x: 0, y: 0, width: 16, height: 16))
    var x = 0.0
    var y = 0.0
    var r = 0.0
    var g = 0.0
    var b = 0.0
    for i in stride(from: 0, to: pixels.count, by: 4) {
      let red = Double(pixels[i]) / 255
      let green = Double(pixels[i + 1]) / 255
      let blue = Double(pixels[i + 2]) / 255
      r += red
      g += green
      b += blue
      x += 2 * red - green - blue
      y += sqrt(3) * (green - blue)
    }
    let hue = (atan2(y, x) / (2 * .pi) + 1).truncatingRemainder(dividingBy: 1)
    let bright = min(0.42, max(0.23, (r + g + b) / 768 * 0.46 + 0.11))
    let sat = min(0.68, 0.23 + hypot(x, y) / 410)
    top = Color(hue: hue, saturation: sat * 0.74, brightness: bright + 0.075)
    base = Color(
      hue: hue > 0.68 && hue < 0.87 ? hue - 0.09 : hue, saturation: sat, brightness: bright)
    accent = UIColor(hue: hue, saturation: 0.55, brightness: 1, alpha: 1)
  }
}

// Original sample covers used only in the local demo.
@MainActor enum DemoArt {
  static let images = (0..<7).map(make)
  static func make(_ index: Int) -> UIImage {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let hue: [CGFloat] = [0.61, 0.04, 0.78, 0.50, 0.92, 0.67, 0.1]
    let h = hue[index]
    func ink(_ shift: CGFloat, _ s: CGFloat, _ v: CGFloat) -> UIColor {
      UIColor(
        hue: (1 + h + shift).truncatingRemainder(dividingBy: 1), saturation: s, brightness: v,
        alpha: 1)
    }
    return UIGraphicsImageRenderer(size: CGSize(width: 760, height: 760), format: format).image {
      render in
      let c = render.cgContext
      let grad = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [
          ink(0, 0.86, 0.29).cgColor, ink(-0.05, 0.49, 0.95).cgColor, ink(0, 0.74, 0.36).cgColor,
        ] as CFArray, locations: [0, 0.58, 1])!
      c.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 280, y: 760), options: [])
      let center = CGPoint(x: 370 + 90 * sin(Double(index)), y: 340)
      let radius = CGFloat(125 + index * 5)
      ink(0.41, 0.27, 1).setFill()
      c.fillEllipse(
        in: CGRect(
          x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
      for ring in 1...8 {
        let size = radius + CGFloat(ring) * 13
        c.setLineWidth(1.2)
        UIColor.white.withAlphaComponent(0.26).setStroke()
        c.strokeEllipse(
          in: CGRect(x: center.x - size, y: center.y - size, width: size * 2, height: size * 2))
      }
      for n in 0...14 {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: 760))
        for i in stride(from: 0, through: 760, by: 2) {
          let t = Double(i) / 760
          let height =
            416 + Double(n) * 24 + 52 * sin(6 * t + Double(n) / 3 + Double(index)) + 22
            * sin(t * 12 + Double(n))
          path.addLine(to: CGPoint(x: Double(i), y: height))
        }
        path.addLine(to: CGPoint(x: 760, y: 760))
        path.close()
        ink(-0.03 + CGFloat(n) * 0.004, 0.60 + 0.02 * CGFloat(n), 0.8 - 0.041 * CGFloat(n))
          .setFill()
        path.fill()
      }
      ("S O U N D S C A P E     /     0" + String(index + 1) as NSString).draw(
        at: CGPoint(x: 51, y: 62),
        withAttributes: [
          .font: UIFont.monospacedSystemFont(ofSize: 20, weight: .medium),
          .foregroundColor: UIColor.white,
        ])
    }
  }
}
struct Artwork: View {
  var image: UIImage?
  var title: String = ""
  var body: some View {
    GeometryReader { g in
      ZStack {
        if let image {
          Image(uiImage: image).resizable().scaledToFill()
        } else {
          LinearGradient(
            colors: [.indigo, .teal.opacity(0.45)], startPoint: .topLeading,
            endPoint: .bottomTrailing)
          if title.isEmpty {
            Image(systemName: "music.note").font(.largeTitle)
          } else {
            Text(title).font(.title3.bold()).lineLimit(3).padding(8)
          }
        }
      }.frame(width: g.size.width, height: g.size.height).clipped()
    }.aspectRatio(1, contentMode: .fit).accessibilityHidden(true)
  }
}
