import Foundation
import ImageIO

let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int) -> CGColor {
  CGColor(colorSpace: space, components: [CGFloat(hex >> 16)/255,
    CGFloat((hex >> 8) & 255)/255, CGFloat(hex & 255)/255, 1])!
}

func render(_ size: Int) -> CGImage {
  let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
    bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  let scale = CGFloat(size) / 1024
  context.translateBy(x: 0, y: CGFloat(size))
  context.scaleBy(x: scale, y: -scale)
  let tile = CGMutablePath()
  tile.move(to: CGPoint(x: 512, y: 100))
  for quadrant in 0..<4 {
    let rotate = CGAffineTransform(translationX: 512, y: 512)
      .rotated(by: CGFloat(quadrant) * .pi/2).translatedBy(x: -512, y: -512)
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y).applying(rotate) }
    tile.addLine(to: point(635,100))
    tile.addCurve(to: point(924,389), control1: point(852,100), control2: point(924,172))
    tile.addLine(to: point(924,512))
  }
  tile.closeSubpath()
  context.addPath(tile)
  context.clip()
  // Transparent enamel over a deep indigo ground. No shadow on the letters.
  let gradient = CGGradient(colorsSpace: space, colors:
    [color(0x205B78), color(0x113750), color(0x081E35)] as CFArray,
    locations: [0, 0.66, 1])!
  let center = CGPoint(x: 478, y: 370)
  context.drawRadialGradient(gradient, startCenter: center, startRadius: 0,
    endCenter: center, endRadius: 580, options: .drawsAfterEndLocation)
  let small = size <= 32
  let width: CGFloat = small ? 718 : 664
  Wordmark.draw(in: context, at: CGPoint(x: (1024 - width) / 2, y: small ? 311 : 255),
                width: width, color: color(0xFFF5DC))
  if !small {
    // Seven dates. The central woven lozenge takes the place of today's mark.
    for i in -3...3 where i != 0 {
      let x = 512 + CGFloat(i)*56
      let r: CGFloat = size < 128 ? 12 : 9
      context.setFillColor(color(0x8BB9C4))
      context.saveGState()
      context.translateBy(x: x, y: 717)
      context.rotate(by: .pi/4)
      context.fill(CGRect(x: -r, y: -r, width: 2*r, height: 2*r))
      context.restoreGState()
    }
    context.translateBy(x: 512, y: 717)
    context.setFillColor(color(0xFF673D))
    if size >= 128 {
      for row in -2...2 {
        let span = CGFloat(5 - 2 * abs(row)) * 7
        context.fill(CGRect(x: -span, y: CGFloat(row) * 14 - 7, width: 2 * span, height: 14))
      }
      context.setFillColor(color(0xFFF5DC))
      context.fill(CGRect(x: -7, y: -7, width: 14, height: 14))
    } else {
      context.rotate(by: .pi/4)
      context.fill(CGRect(x: -23, y: -23, width: 46, height: 46))
    }
  }
  return context.makeImage()!
}

@main
enum IconGenerator {
  static func main() {
    let directory = URL(fileURLWithPath: CommandLine.arguments[1])
    for points in [16, 32, 128, 256, 512] {
      for scale in 1...2 {
        let filename = "icon_\(points)x\(points)" + (scale == 2 ? "@2x" : "") + ".png"
        let url = directory.appendingPathComponent(filename)
        let output = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(output, render(points * scale), nil)
        precondition(CGImageDestinationFinalize(output))
      }
    }
  }
}
