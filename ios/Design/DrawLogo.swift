// Run from the repository root with swift ios/Design/DrawLogo.swift.
import AppKit

let assets = URL(fileURLWithPath: "ios/RoadLyrics/Assets.xcassets", isDirectory: true)
let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ value: Int) -> CGColor {
  let components = [16, 8, 0].map { CGFloat((value >> $0) & 255) / 255 }
  return CGColor(colorSpace: rgb, components: components + [1])!
}
func gradient(_ colors: [Int]) -> CGGradient {
  CGGradient(colorsSpace: rgb, colors: colors.map(color) as CFArray, locations: nil)!
}

// A single bending lane crosses a five-band waveform. All coordinates are in a 1024 pt square.
func draw(_ ctx: CGContext, side: CGFloat, icon: Bool) {
  ctx.saveGState()
  defer { ctx.restoreGState() }
  let scale = side / 1024
  ctx.translateBy(x: 0, y: side)
  ctx.scaleBy(x: scale, y: -scale)
  if icon {
    ctx.drawLinearGradient(
      gradient([0x123134, 0x07131C, 0x060D19]),
      start: CGPoint(x: 40, y: 0), end: CGPoint(x: 780, y: 1024),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
  } else {
    ctx.translateBy(x: 512, y: 512)
    ctx.scaleBy(x: 1.26, y: 1.26)
    ctx.translateBy(x: -512, y: -512)
  }
  let bars = CGMutablePath()
  let lean = CGAffineTransform(a: 1, b: 0, c: -0.2, d: 1, tx: 102.4, ty: 0)
  let bounds: [(CGFloat, CGFloat)] = [(415, 723), (244, 814), (145, 879), (220, 780), (304, 610)]
  for (i, span) in bounds.enumerated() {
    let rect = CGRect(
      x: 512 + 144 * CGFloat(i - 2) - 54, y: span.0, width: 108, height: span.1 - span.0)
    bars.addRoundedRect(in: rect, cornerWidth: 54, cornerHeight: 54, transform: lean)
  }
  ctx.addPath(bars)
  ctx.clip()
  let lane = CGMutablePath()
  lane.move(to: CGPoint(x: 50, y: 612))
  lane.addCurve(
    to: CGPoint(x: 510, y: 514), control1: CGPoint(x: 260, y: 514),
    control2: CGPoint(x: 360, y: 654))
  lane.addCurve(
    to: CGPoint(x: 970, y: 408), control1: CGPoint(x: 665, y: 367),
    control2: CGPoint(x: 775, y: 488))
  ctx.addRect(CGRect(x: 0, y: 0, width: 1024, height: 1024))
  ctx.addPath(lane.copy(strokingWithWidth: 68, lineCap: .round, lineJoin: .round, miterLimit: 1))
  ctx.clip(using: .evenOdd)
  ctx.drawLinearGradient(
    gradient([0xA8FFD5, 0x46F4C2, 0x3DDBF2, 0x5E9BFF]),
    start: CGPoint(x: 260, y: 260), end: CGPoint(x: 712, y: 847),
    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

let icon = CGContext(
  data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
  space: rgb, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
draw(icon, side: 1024, icon: true)
let png = NSBitmapImageRep(cgImage: icon.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: assets.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))
var box = CGRect(x: 0, y: 0, width: 104, height: 104)
let pdf = CGContext(
  assets.appendingPathComponent("RoadMark.imageset/RoadMark.pdf") as CFURL, mediaBox: &box, nil)!
pdf.beginPDFPage(nil)
draw(pdf, side: 104, icon: false)
pdf.endPDFPage()
pdf.closePDF()
