import Cocoa

struct Year {
  let now: Date, cal: Calendar, span: DateInterval
  let index: Int, count: Int, offset: Int
  var columns: Int { (count + offset + 6) / 7 }
  init(_ d: Date, _ c: Calendar = localCalendar) {
    now = d
    cal = c
    span = c.dateInterval(of: .year, for: d)!
    index = c.ordinality(of: .day, in: .year, for: d)! - 1
    count = c.range(of: .day, in: .year, for: d)!.count
    offset = (c.component(.weekday, from: span.start) + 5) % 7
  }
  func date(_ i: Int) -> Date {
    if i == index { return now }
    let day = cal.date(byAdding: .day, value: i, to: span.start)!
    return cal.date(
      bySettingHour: cal.component(.hour, from: now), minute: cal.component(.minute, from: now),
      second: cal.component(.second, from: now), of: day, matchingPolicy: .nextTime,
      repeatedTimePolicy: .first, direction: .forward) ?? day
  }
  func percent(_ d: Date) -> String {
    String(format: "%.2f%%", min(9999, floor(progress(span, d) * 10000)) / 100)
  }
}

final class Almanac: NSView {
  var year = Year(Date())
  var pin: Int?, hover: Int?, start: NSPoint?
  var dragging = false
  var options: NSMenu?
  var selected: Int { hover ?? pin ?? year.index }
  var selection: Date { year.date(selected) }
  let plot = NSRect(x: 24, y: 146, width: 378, height: 77)
  let ink = NSColor(white: 0.11, alpha: 1)
  let muted = NSColor(white: 0.35, alpha: 1)
  let red = NSColor(srgbRed: 0.81, green: 0.22, blue: 0.08, alpha: 1)
  let paper = NSColor(srgbRed: 0.98, green: 0.967, blue: 0.925, alpha: 1)
  let copyButton = NSButton()
  var feedback: Timer?
  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { true }
  init() {
    super.init(frame: NSRect(x: 0, y: 0, width: 426, height: 315))
    appearance = NSAppearance(named: .aqua)
    for (b, title, x, w, action) in [
      (NSButton(), "Today", 19, 62, #selector(today)),
      (copyButton, "Copy date", 83, 92, #selector(copyDay)),
      (NSButton(), "Settings…", 313, 94, #selector(settings(_:))),
    ] {
      b.frame = NSRect(x: x, y: 272, width: w, height: 30)
      b.title = title
      b.target = self
      b.action = action
      b.bezelStyle = .rounded
      addSubview(b)
    }
    addTrackingArea(
      NSTrackingArea(
        rect: plot, options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited], owner: self,
        userInfo: nil))
    setAccessibilityRole(.group)
    setAccessibilityLabel("Year so far")
    setAccessibilityElement(true)
  }
  required init?(coder: NSCoder) { fatalError() }
  func update(_ now: Date) {
    let fresh = Year(now)
    if fresh.span != year.span {
      pin = nil
      hover = nil
      start = nil
    }
    year = fresh
    changed()
  }
  func changed() {
    needsDisplay = true
    let d = selection
    setAccessibilityValue(
      fmt("EEEE, MMMM d, yyyy", d, year.cal) + ", " + year.percent(d) + " elapsed")
    NSAccessibility.post(element: self, notification: .valueChanged)
  }
  @objc func today() {
    pin = nil
    hover = nil
    start = nil
    dragging = false
    update(Date())
    window?.makeFirstResponder(self)
  }
  @objc func settings(_ sender: NSButton) {
    options?.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
  }
  @objc func copyDay() {
    let f = ISO8601DateFormatter()
    f.timeZone = year.cal.timeZone
    f.formatOptions = [.withFullDate]
    let p = NSPasteboard.general
    p.clearContents()
    if p.setString(f.string(from: selection), forType: .string) {
      copyButton.title = "Copied"
      feedback?.invalidate()
      feedback = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
        self?.copyButton.title = "Copy date"
      }
    }
  }
  var pitch: CGFloat { plot.width / CGFloat(year.columns) }
  func hit(_ p: NSPoint) -> Int? {
    guard plot.contains(p) else { return nil }
    let n = Int((p.x - plot.minX) / pitch) * 7 + Int((p.y - plot.minY) / 11) - year.offset
    return min(year.count - 1, max(0, n))
  }
  func point(_ e: NSEvent) -> NSPoint { convert(e.locationInWindow, from: nil) }
  override func mouseMoved(with e: NSEvent) {
    guard pin == nil else { return }
    let n = hit(point(e))
    if n != hover {
      hover = n
      changed()
    }
  }
  override func mouseExited(with e: NSEvent) {
    hover = nil
    changed()
  }
  override func mouseDown(with e: NSEvent) {
    let p = point(e)
    guard let n = hit(p) else { return }
    window?.makeFirstResponder(self)
    dragging = false
    start = p
    hover = n
    changed()
  }
  override func mouseDragged(with e: NSEvent) {
    guard let start else { return }
    let p = point(e)
    if hypot(p.x - start.x, p.y - start.y) > 3 { dragging = true }
    if dragging {
      hover = hit(p)
      changed()
    }
  }
  override func mouseUp(with e: NSEvent) {
    guard start != nil else { return }
    pin = dragging ? nil : hit(point(e))
    hover = nil
    start = nil
    dragging = false
    changed()
  }
  override func rightMouseDown(with e: NSEvent) {
    guard let n = hit(point(e)) else { return }
    pin = n
    hover = nil
    changed()
    let m = NSMenu()
    m.addItem(withTitle: "Copy date", action: #selector(copyDay), keyEquivalent: "").target = self
    NSMenu.popUpContextMenu(m, with: e, for: self)
  }
  func step(_ delta: Int) {
    pin = min(year.count - 1, max(0, selected + delta))
    hover = nil
    changed()
  }
  override func performKeyEquivalent(with e: NSEvent) -> Bool {
    if e.modifierFlags.contains(.command), e.charactersIgnoringModifiers == "c" {
      copyDay()
      return true
    }
    return super.performKeyEquivalent(with: e)
  }
  override func keyDown(with e: NSEvent) {
    switch e.keyCode {
    case 123: step(-7)
    case 124: step(7)
    case 125: step(1)
    case 126: step(-1)
    case 53 where pin != nil || hover != nil || start != nil: today()
    default: super.keyDown(with: e)
    }
  }
  override func draw(_ dirtyRect: NSRect) {
    paper.setFill()
    bounds.fill()
    func text(
      _ str: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: NSColor,
      _ weight: NSFont.Weight = .medium, _ right: Bool = false
    ) {
      let f = NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
      let line = NSAttributedString(
        string: str, attributes: [.font: f, .foregroundColor: color, .kern: size > 30 ? -2 : 0])
      line.draw(at: NSPoint(x: right ? x - line.size().width : x, y: y))
    }
    let d = selection
    let c = year.cal
    let preview = hover != nil || pin != nil
    let weekYear = c.component(.yearForWeekOfYear, from: d)
    let suffix = weekYear == c.component(.year, from: d) ? "" : " of \(weekYear)"
    text("বাকি", 24, 14, 21, red, .bold)
    text("baki", 75, 15, 19, ink, .bold)
    text(fmt("yyyy", d, c) + "   /   YEAR SO FAR", 402, 22, 11, muted, .semibold, true)
    text(year.percent(d), 21, 41, 55, ink, .semibold)
    text("Day \(selected+1) of \(year.count)", 402, 57, 14, ink, .semibold, true)
    text("Week \(c.component(.weekOfYear,from:d))" + suffix, 402, 78, 13, muted, .medium, true)
    NSColor(white: 0.8, alpha: 1).setFill()
    for y in [113, 263] { NSRect(x: 24, y: y, width: 378, height: 1).fill() }
    for i in 0..<year.count {
      let col = (i + year.offset) / 7
      let row = (i + year.offset) % 7
      let x = plot.minX + CGFloat(col) * pitch + pitch / 2
      let y = plot.minY + CGFloat(row) * 11 + 5.5
      let cell = NSRect(x: x - 2.3, y: y - 3.4, width: 4.6, height: 6.8)
      let active = i == year.index
      (active ? red : i < year.index ? ink : NSColor(white: 0.78, alpha: 1)).setFill()
      NSBezierPath(roundedRect: cell, xRadius: 1, yRadius: 1).fill()
      if active || (preview && i == selected) {
        let path = NSBezierPath(roundedRect: cell.insetBy(dx: -1, dy: -1), xRadius: 2, yRadius: 2)
        if !active {
          paper.setFill()
          path.fill()
        }
        (active ? ink : red).setStroke()
        path.lineWidth = 1.3
        path.stroke()
      }
    }
    for m in 0..<12 {
      let first = c.date(byAdding: .month, value: m, to: year.span.start)!
      let col = (c.ordinality(of: .day, in: .year, for: first)! - 1 + year.offset) / 7
      text(
        ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][m],
        24 + CGFloat(col) * pitch, 126, 10, muted)
    }
    text(preview ? (hover == nil ? "PINNED" : "PREVIEW") : "TODAY", 24, 236, 11, red, .bold)
    text(fmt("EEE, MMM d  ·  HH:mm", d, c), 402, 233, 14, ink, .medium, true)
  }
}
