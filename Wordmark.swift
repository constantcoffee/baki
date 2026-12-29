import CoreGraphics

enum Wordmark {
  // Both the flipped panel and the icon renderer use downward-positive coordinates.
  static func draw(in context: CGContext, at origin: CGPoint, width: CGFloat, color: CGColor) {
    context.saveGState()
    context.translateBy(x: origin.x, y: origin.y)
    context.scaleBy(x: width / 742, y: width / 742)
    context.setFillColor(color)
    context.addPath(path)
    context.drawPath(using: .eoFill)
    context.restoreGState()
  }

  private static let path: CGPath = {
    // Original outlines for বাকি. Coordinates run downwards from the top of the crown.
    // The continuous headline joins the four stems, with a cut nib on each terminal.
    let wordmark = CGMutablePath()
    func move(_ x: CGFloat, _ y: CGFloat) { wordmark.move(to: CGPoint(x: x, y: y)) }
    func line(_ x: CGFloat, _ y: CGFloat) { wordmark.addLine(to: CGPoint(x: x, y: y)) }
    func curve(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ x: CGFloat, _ y: CGFloat) {
      wordmark.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: a, y: b),
                        control2: CGPoint(x: c, y: d))
    }
    // ব
    move(0, 121); line(25, 172); line(147, 172); line(147, 190)
    curve(97, 207, 48, 235, 16, 271)
    line(16, 308); line(187, 421); line(235, 379); line(214, 366)
    line(214, 172); line(253, 172)
    curve(265, 172, 270, 184, 270, 204)
    // া
    line(270, 413); line(334, 393); line(334, 172)
    line(375, 172); line(375, 413); line(439, 393); line(439, 172)
    line(562, 172); line(562, 193)
    // ক
    curve(510, 207, 467, 232, 445, 255)
    line(445, 296); line(602, 421); line(650, 379); line(627, 362)
    line(627, 234)
    curve(676, 244, 688, 294, 636, 318)
    line(678, 355)
    curve(758, 311, 744, 211, 627, 189)
    line(627, 172); line(716, 172); line(742, 121)
    line(439, 121)
    // ি
    curve(429, 45, 523, 28, 601, 111)
    line(644, 67)
    curve(530, -36, 358, -22, 375, 121)
    line(334, 121); line(334, 76); line(271, 94); line(271, 139)
    curve(262, 126, 247, 121, 222, 121)
    line(0, 121); wordmark.closeSubpath()
    // Open counters
    move(77,284); curve(94,267, 122,249, 147,240); line(147,331); wordmark.closeSubpath()
    move(500,270); curve(517,254, 540,243, 562,237); line(562,318); wordmark.closeSubpath()
    return wordmark.copy()!
  }()
}
