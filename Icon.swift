import CoreText
import Foundation
import ImageIO

let target = URL(fileURLWithPath: CommandLine.arguments[1])
let font = CTFontCreateWithName("KohinoorBangla-Semibold" as CFString, 380, nil)
let attr = NSAttributedString(
  string: "বাকি",
  attributes: [
    .init(kCTFontAttributeName as String): font,
    .init(kCTForegroundColorFromContextAttributeName as String): true,
  ])
let line = CTLineCreateWithAttributedString(attr)
let bounds = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])
let colors = CGColorSpaceCreateDeviceRGB()
func chunk(_ tag: String, _ data: Data) -> Data {
  var length = UInt32(data.count + 8).bigEndian
  return Data(tag.utf8) + withUnsafeBytes(of: &length) { Data($0) } + data
}
var icons = Data()
for (pointSize, tags) in [
  (16, ["icp4", "ic11"]), (32, ["icp5", "ic12"]), (128, ["ic07", "ic13"]), (256, ["ic08", "ic14"]),
  (512, ["ic09", "ic10"]),
] {
  for scale in [1, 2] {
    let side = pointSize * scale
    let cg = CGContext(
      data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: colors,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    cg.scaleBy(x: CGFloat(side) / 1024, y: CGFloat(side) / 1024)
    let tile = CGPath(
      roundedRect: CGRect(x: 74, y: 74, width: 876, height: 876), cornerWidth: 202,
      cornerHeight: 202, transform: nil)
    cg.setShadow(
      offset: CGSize(width: 0, height: -15), blur: 28, color: CGColor(gray: 0, alpha: 0.22))
    cg.setFillColor(CGColor(red: 0.98, green: 0.96, blue: 0.90, alpha: 1))
    cg.addPath(tile)
    cg.fillPath()
    cg.setShadow(offset: .zero, blur: 0, color: nil)
    cg.setFillColor(CGColor(red: 0.84, green: 0.22, blue: 0.075, alpha: 1))
    let factor = 708 / bounds.width
    cg.translateBy(x: 512, y: 512)
    cg.scaleBy(x: factor, y: factor)
    cg.textPosition = CGPoint(x: -bounds.midX, y: -bounds.midY)
    CTLineDraw(line, cg)
    let data = NSMutableData()
    let dst = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dst, cg.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(dst))
    icons.append(chunk(tags[scale - 1], data as Data))
  }
}
try chunk("icns", icons).write(to: target)
