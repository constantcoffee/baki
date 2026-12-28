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

}

final class Almanac: NSView, NSViewToolTipOwner {
  var year = Year(Date())
  var pin: Int?, hover: Int?, start: NSPoint?
  var dragging = false
  var options: NSMenu?
  var selected: Int { hover ?? pin ?? year.index }
  var selection: Date { year.date(selected) }
  let plot = NSRect(x: 24, y: 146, width: 378, height: 77)
  var remaining = false
  var digits = 0
  var dark: Bool { effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
  var ink: NSColor { NSColor(white: dark ? 0.94 : 0.11, alpha: 1) }
  var muted: NSColor { NSColor(white: dark ? 0.73 : 0.35, alpha: 1) }
  var red: NSColor {
    dark
      ? NSColor(srgbRed: 1, green: 0.45, blue: 0.28, alpha: 1)
      : NSColor(srgbRed: 0.79, green: 0.21, blue: 0.07, alpha: 1)
  }
  var paper: NSColor {
    dark
      ? NSColor(srgbRed: 0.102, green: 0.10, blue: 0.094, alpha: 1)
      : NSColor(srgbRed: 0.98, green: 0.967, blue: 0.925, alpha: 1)
  }
  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    needsDisplay = true
  }
  let titleArea = NSRect(x: 175, y: 7, width: 239, height: 36)
  let numberArea = NSRect(x: 16, y: 43, width: 243, height: 66)
  @objc func flip() {
    remaining.toggle()
    changed()
  }
  func percent(_ d: Date) -> String { Percentage(year.span, d, digits).text(remaining: remaining) }
  func symbol(_ name: String) -> NSImage? {
    NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(
      .init(pointSize: 16, weight: .medium))
  }
  let copyButton = NSButton()
  var feedback: Timer?
  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { true }
  init() {
    super.init(frame: NSRect(x: 0, y: 0, width: 426, height: 315))
    for area in [titleArea, numberArea] {
      addToolTip(area, owner: self, userData: nil)
    }
    for (b, title, icon, x, action) in [
      (NSButton(), "Today", "calendar", 16, #selector(today)),
      (copyButton, "Copy date (⌘C)", "clipboard", 56, #selector(copyDay)),
      (NSButton(), "Settings", "gearshape", 374, #selector(settings(_:))),
    ] {
      b.frame = NSRect(x: x, y: 271, width: 36, height: 36)
      b.title = ""
      b.isBordered = false
      b.imagePosition = .imageOnly
      b.image = symbol(icon)
      b.contentTintColor = .labelColor
      b.toolTip = title
      b.setAccessibilityLabel(title)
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
  func view(
    _ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint,
    userData: UnsafeMutableRawPointer?
  ) -> String {
    "Double-click to switch between elapsed and remaining (R)"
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
    setAccessibilityLabel(remaining ? "Year remaining" : "Year so far")
    setAccessibilityValue(
      fmt("EEEE, MMMM d, yyyy", d, year.cal) + ", " + percent(d)
        + (remaining ? " remaining" : " elapsed"))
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
      copyButton.image = symbol("checkmark")
      copyButton.setAccessibilityLabel("Date copied")
      feedback?.invalidate()
      feedback = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
        self?.copyButton.image = self?.symbol("clipboard")
        self?.copyButton.setAccessibilityLabel("Copy date")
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
    if e.clickCount == 2 && (titleArea.contains(p) || numberArea.contains(p)) {
      flip()
      return
    }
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
    if e.charactersIgnoringModifiers == "r" {
      flip()
      return
    }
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
    text(
      fmt("yyyy", d, c) + (remaining ? "   /   YEAR REMAINING" : "   /   YEAR SO FAR"), 402, 22, 11,
      muted, .semibold, true)
    text(percent(d), 21, 41, 55, ink, .semibold)
    text("Day \(selected+1) of \(year.count)", 402, 57, 14, ink, .semibold, true)
    text("Week \(c.component(.weekOfYear,from:d))" + suffix, 402, 78, 13, muted, .medium, true)
    NSColor(white: dark ? 0.27 : 0.8, alpha: 1).setFill()
    for y in [113, 263] { NSRect(x: 24, y: y, width: 378, height: 1).fill() }
    let ink = self.ink
    let faint = NSColor(white: dark ? 0.29 : 0.78, alpha: 1)
    for i in 0..<year.count {
      let col = (i + year.offset) / 7
      let row = (i + year.offset) % 7
      let x = plot.minX + CGFloat(col) * pitch + pitch / 2
      let y = plot.minY + CGFloat(row) * 11 + 5.5
      let cell = NSRect(x: x - 2.3, y: y - 3.4, width: 4.6, height: 6.8)
      let active = i == year.index
      (active ? red : (remaining ? i > year.index : i < year.index) ? ink : faint).setFill()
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
