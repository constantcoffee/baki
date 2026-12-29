import Cocoa

// Draw at 1x and 2x so Finder can choose a native TIFF representation.
let directory = URL(fileURLWithPath: CommandLine.arguments[1])
func dye(_ rgb: Int) -> NSColor {
  NSColor(srgbRed: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8) & 255)/255,
          blue: CGFloat(rgb & 255)/255, alpha: 1)
}
let ink = dye(0x15364D)
let red = dye(0xCB421F)
let cream = dye(0xFAF5E9)
let blue = dye(0x83B7CA)
let muted = dye(0x406A82)
let vermilion = dye(0xFF724B)

// A non-leap year in five rows of 73. The center lozenge echoes the app icon.
func selvedge() {
  ink.setFill()
  NSRect(x: 0, y: 0, width: 608, height: 62).fill()
  for row in -2...2 {
    for column in -36...36 {
      let x = CGFloat(304 + 8 * column)
      let y = CGFloat(31 + 8 * row)
      let distance = abs(column % 12)
      let offset = min(distance, 12 - distance)
      let ring = abs(row) + offset
      let center = abs(column) + abs(row) <= 2
      let thread: NSColor
      if center {
        thread = ring == 0 ? cream : vermilion
      } else if ring == 2 {
        thread = cream
      } else if ring == 4 || (ring == 0 && column != 0) {
        thread = blue
      } else {
        thread = muted
      }
      thread.setFill()
      let width: CGFloat = center ? 7 : ring == 2 ? 6 : 4
      let height: CGFloat = center ? 7 : ring == 2 ? 5 : 2
      NSRect(x: x - width/2, y: y - height/2, width: width, height: height).fill()
    }
  }
}

for scale in 1...2 {
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 608 * scale,
    pixelsHigh: 464 * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
    isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: 608, height: 464)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  cream.setFill()
  NSRect(origin: .zero, size: rep.size).fill()
  func line(_ value: String, _ size: CGFloat, _ weight: NSFont.Weight, _ y: CGFloat) {
    let text = NSAttributedString(string: value, attributes: [
      .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: ink])
    text.draw(at: NSPoint(x: round((608 - text.size().width) / 2), y: y))
  }
  line("Drag baki to Applications", 23, .semibold, 346)
  line("Open baki from Applications. It lives in your menu bar.", 14, .medium, 116)
  let arrow = NSBezierPath()
  for i in 0..<7 {
    let x = CGFloat(261 + i * 11)
    arrow.move(to: NSPoint(x: x, y: 256))
    arrow.line(to: NSPoint(x: x + 5, y: 256))
  }
  arrow.move(to: NSPoint(x: 338, y: 265))
  arrow.line(to: NSPoint(x: 347, y: 256))
  arrow.line(to: NSPoint(x: 338, y: 247))
  arrow.lineWidth = 3
  arrow.lineCapStyle = .round
  arrow.lineJoinStyle = .round
  red.setStroke()
  arrow.stroke()
  NSGraphicsContext.current!.cgContext.translateBy(x: 0, y: 402)
  selvedge()
  NSGraphicsContext.restoreGraphicsState()
  let name = scale == 1 ? "paper.png" : "paper@2x.png"
  try rep.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent(name))
}
