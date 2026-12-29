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

// The panel draws the label with its number so both share the same transition.
final class PerspectiveButton: NSButton {
  override func mouseMoved(with event: NSEvent) {
    superview?.mouseMoved(with: event)
  }
  override func resetCursorRects() {
    addCursorRect(bounds, cursor: .pointingHand)
  }
}

final class Almanac: NSView, NSViewToolTipOwner {
  var year = Year(Date())
  var pin: Int?, hover: Int?, start: Int?
  var options: NSMenu?
  var selected: Int { hover ?? pin ?? year.index }
  var selection: Date { year.date(selected) }
  let plot = NSRect(x: 24, y: 146, width: 378, height: 77)
  var remaining = false
  var digits = 0
  var showTime = true { didSet { needsDisplay = true } }
  static func dateLine(_ date: Date, _ calendar: Calendar, showTime: Bool) -> String {
    fmt(showTime ? "EEE, MMM d  ·  HH:mm" : "EEE, MMM d", date, calendar)
  }
  var dark: Bool { effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
  var usesNeel = true {
    didSet {
      relativeButton.contentTintColor = relativeHover ? red : .labelColor
      needsDisplay = true
    }
  }
  private func dye(_ light: Int, _ night: Int) -> NSColor {
    let rgb = dark ? night : light
    return NSColor(srgbRed: CGFloat(rgb >> 16) / 255,
                   green: CGFloat((rgb >> 8) & 255) / 255,
                   blue: CGFloat(rgb & 255) / 255, alpha: 1)
  }
  var ink: NSColor { usesNeel ? dye(0x203C52, 0xB3D2DF) : dye(0x1C1C1C, 0xF0F0F0) }
  var muted: NSColor { usesNeel ? dye(0x52606A, 0xA7B5BA) : dye(0x595959, 0xBABABA) }
  var red: NSColor { usesNeel ? dye(0xC53613, 0xFF7950) : dye(0xC93612, 0xFF7347) }
  var remainingInk: NSColor { usesNeel ? dye(0xA43D31, 0xEE9479) : red }
  var paper: NSColor { usesNeel ? dye(0xF8F3E7, 0x171E22) : dye(0xFAF7EC, 0x1A1A18) }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    relativeButton.contentTintColor = relativeHover ? red : .labelColor
    needsDisplay = true
  }
  let headerCenter: CGFloat = 25
  let titleArea = NSRect(x: 350, y: 7, width: 64, height: 36)
  let numberArea = NSRect(x: 16, y: 43, width: 264, height: 66)
  let relativeButton = NSButton()
  var relativeHover = false
  let perspective = PerspectiveButton()
  var expanded = false
  var amount: Percentage { Percentage(year.span, selection, expanded ? 2 : digits) }
  // Each readout carries its own caption. The shared button never moves.
  func readoutLayout(_ value: String) -> (size: CGFloat, labelX: CGFloat) {
    func labelX(at size: CGFloat) -> CGFloat {
      let width = (value as NSString).size(withAttributes: [
        .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold), .kern: -2
      ]).width
      return 21 + ceil(width) + 7
    }
    let x = labelX(at: 55)
    return x > 224 ? (48, labelX(at: 48)) : (55, x)
  }
  func positionPerspective() {
    perspective.frame = numberArea
    let action = remaining ? "Show year so far" : "Show year remaining"
    guard perspective.accessibilityLabel() != action else { return }
    perspective.toolTip = action + " (R)"
    perspective.setAccessibilityLabel(action)
  }
  var rollover: Double?
  var phase: Double = 0
  static func relative(_ date: Date, to now: Date, calendar c: Calendar) -> String {
    let n = c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: date)).day!
    switch n {
    case 0: return "Today"
    case -1: return "Yesterday"
    case 1: return "Tomorrow"
    default:
      let weeks = abs(n) >= 14 && n % 7 == 0
      let value = weeks ? abs(n) / 7 : abs(n)
      let amount = "\(value) " + (weeks ? "weeks" : "days")
      return n < 0 ? amount + " ago" : "In " + amount
    }
  }
  var showsRelative: Bool {
    anchor == nil && (hover == nil ? pin != nil : relativeHover)
  }
  var relativeText: String {
    Self.relative(selection, to: live, calendar: year.cal)
  }
  @objc func toggleRelativeHover() {
    relativeHover.toggle()
    window?.makeFirstResponder(self)
    changed()
  }
  func resetPanel() {
    remaining = false
    relativeHover = false
    expanded = false
    stopMotion()
    today()
  }
  static func crossedMidnight(_ old: Year, _ fresh: Year) -> Bool {
    old.span.end == fresh.span.start && old.cal.timeZone == fresh.cal.timeZone
      && old.span.end.timeIntervalSince(old.now) <= 65
      && fresh.now.timeIntervalSince(fresh.span.start) < 2
  }
  func celebrate() {
    remaining = false
    stopMotion()
    guard window?.isVisible == true, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    else { return }
    rollover = 0
    let start = ProcessInfo.processInfo.systemUptime
    let t = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] timer in
      guard let self else {
        timer.invalidate()
        return
      }
      let t = (ProcessInfo.processInfo.systemUptime - start) / 0.85
      guard t < 1, self.window?.isVisible == true else {
        self.stopMotion()
        return
      }
      self.rollover = t
      self.needsDisplay = true
    }
    animation = t
    RunLoop.main.add(t, forMode: .common)
  }
  var animation: Timer?
  var anchor: Int?
  var lens: Int?
  var scrollAmount: CGFloat = 0
  var lastScroll: TimeInterval = -1
  var live = Date()
  var preferredDay: Int?
  var browsing = false
  var strip: NSRect { NSRect(x: 120, y: 257, width: 252, height: 40) }
  var distance: Int? { anchor.map { abs(selected - $0) } }
  func stopMotion() {
    animation?.invalidate()
    animation = nil
    rollover = nil
    phase = remaining ? 1 : 0
    needsDisplay = true
  }
  @objc func flip() {
    if rollover != nil { stopMotion() }
    remaining.toggle()
    changed()
    animation?.invalidate()
    guard window?.isVisible == true, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    else {
      stopMotion()
      return
    }
    let from = phase
    let to: Double = remaining ? 1 : 0
    let duration = max(0.1, 0.40 * abs(to - from))
    let begin = ProcessInfo.processInfo.systemUptime
    let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] t in
      guard let self else {
        t.invalidate()
        return
      }
      let elapsed = ProcessInfo.processInfo.systemUptime - begin
      if elapsed >= duration || self.window?.isVisible != true {
        self.stopMotion()
        return
      }
      self.phase = from + (to - from) * elapsed / duration
      self.needsDisplay = true
    }
    animation = timer
    RunLoop.main.add(timer, forMode: .common)
  }
  override func viewWillMove(toWindow newWindow: NSWindow?) {
    if newWindow == nil {
      stopMotion()
    }
    super.viewWillMove(toWindow: newWindow)
  }
  func shiftYear(_ delta: Int) {
    guard start == nil else { return }
    if rollover != nil { stopMotion() }
    let c = year.cal
    let d = selection
    let y = c.component(.year, from: d) + delta
    guard (1...9999).contains(y) else { return }
    let day = preferredDay ?? c.component(.day, from: d)
    let first = c.date(from: DateComponents(year: y, month: c.component(.month, from: d), day: 1))!
    let limit = c.range(of: .day, in: .month, for: first)!.count
    let target = c.date(byAdding: .day, value: min(day, limit) - 1, to: first)!
    let date =
      c.date(
        bySettingHour: c.component(.hour, from: live), minute: c.component(.minute, from: live),
        second: c.component(.second, from: live), of: target) ?? target
    year = Year(date, c)
    browsing = true
    preferredDay = day
    pin = year.index
    hover = nil
    anchor = nil
    lens = nil
    changed()
  }
  override func scrollWheel(with e: NSEvent) {
    guard e.momentumPhase.isEmpty, start == nil else { return }
    let delta =
      abs(e.scrollingDeltaX) > abs(e.scrollingDeltaY) ? e.scrollingDeltaX : e.scrollingDeltaY
    if e.phase.contains(.began) || e.timestamp - lastScroll > 0.28 { scrollAmount = 0 }
    lastScroll = e.timestamp
    guard scrollAmount.isFinite else { return }
    scrollAmount += delta
    if abs(scrollAmount) >= (e.hasPreciseScrollingDeltas ? 32 : 1) {
      shiftYear(scrollAmount > 0 ? -1 : 1)
      scrollAmount = e.hasPreciseScrollingDeltas && !e.phase.isEmpty ? .infinity : 0
    }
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
    super.init(frame: NSRect(x: 0, y: 0, width: 426, height: 303))
    perspective.title = ""
    perspective.isBordered = false
    perspective.isTransparent = true
    perspective.target = self
    perspective.action = #selector(flip)
    addSubview(perspective)
    positionPerspective()
    relativeButton.setButtonType(.toggle)
    addToolTip(titleArea, owner: self, userData: nil)
    for (b, title, icon, x, action) in [
      (NSButton(), "Today", "calendar", 12, #selector(today)),
      (copyButton, "Copy date (⌘C)", "clipboard", 48, #selector(copyDay)),
      (relativeButton, "Show distance from today on hover", "clock.arrow.circlepath", 84,
       #selector(toggleRelativeHover)),
      (NSButton(), "Settings", "gearshape", 378, #selector(settings(_:))),
    ] {
      b.frame = NSRect(x: CGFloat(x), y: strip.midY - 18, width: 36, height: 36)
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
        rect: bounds, options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited], owner: self,
        userInfo: nil))
    setAccessibilityRole(.group)
    setAccessibilityLabel("Year so far")
    setAccessibilityElement(true)
  }
  func view(
    _ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint,
    userData: UnsafeMutableRawPointer?
  ) -> String {
    (remaining ? "Year remaining" : "Year elapsed") + " · Double-click to switch (R)"
  }
  required init?(coder: NSCoder) { fatalError() }
  func update(_ now: Date) {
    live = now
    if browsing {
      changed()
      return
    }
    let fresh = Year(now)
    let rolloverDue = Self.crossedMidnight(year, fresh)
    if fresh.span != year.span {
      pin = nil
      hover = nil
      start = nil
      anchor = nil
      lens = nil
    }
    year = fresh
    if rolloverDue { celebrate() }
    changed()
  }
  func changed() {
    positionPerspective()
    relativeButton.state = relativeHover ? .on : .off
    relativeButton.contentTintColor = relativeHover ? red : .labelColor
    needsDisplay = true
    let d = selection
    setAccessibilityLabel(remaining ? "Year remaining" : "Year so far")
    setAccessibilityValue(
      fmt("EEEE, MMMM d, yyyy", d, year.cal) + ", " + percent(d)
        + (remaining ? " remaining" : " elapsed")
        + (showsRelative ? ", " + relativeText : "")
        + (distance.map { ", \($0) days apart" } ?? ""))
    NSAccessibility.post(element: self, notification: .valueChanged)
  }
  @objc func today() {
    anchor = nil
    lens = nil
    browsing = false
    preferredDay = nil
    pin = nil
    hover = nil
    start = nil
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
  func stripHit(_ p: NSPoint) -> Int? {
    guard let lens, strip.contains(p) else { return nil }
    let n = lens + Int((p.x - strip.minX) / 36)
    return (0..<year.count).contains(n) ? n : nil
  }
  func magnify(_ n: Int) {
    lens = n - (n + year.offset) % 7
  }
  override func mouseMoved(with e: NSEvent) {
    let p = point(e)
    // Keep precision stable as the pointer crosses from the number onto its label.
    let precise = numberArea.contains(p) &&
      (expanded || p.x < readoutLayout(amount.text(remaining: remaining)).labelX - 6)
    if precise != expanded {
      expanded = precise
      needsDisplay = true
    }
    let previous = lens
    var n = hit(p)
    if let n {
      magnify(n)
    } else if let item = stripHit(p) {
      n = item
    } else if p.y < plot.minY || p.y > strip.maxY {
      lens = nil
    }
    if pin != nil && (!relativeHover || anchor != nil) { n = nil }
    if hover != n || previous != lens {
      hover = n
      changed()
    }
  }
  override func mouseExited(with e: NSEvent) {
    expanded = false
    lens = nil
    if start == nil { hover = nil }
    changed()
  }
  func beginPress(_ p: NSPoint) {
    guard let n = hit(p) ?? stripHit(p) else { return }
    window?.makeFirstResponder(self)
    preferredDay = nil
    anchor = nil
    pin = nil
    start = n
    hover = n
    magnify(n)
    changed()
  }
  override func mouseDown(with e: NSEvent) {
    let p = point(e)
    if e.clickCount == 2 && titleArea.contains(p) {
      flip()
      return
    }
    beginPress(p)
  }
  func dragTo(_ p: NSPoint) {
    guard let start, let n = hit(p) ?? stripHit(p), n != hover else { return }
    anchor = n == start ? nil : start
    hover = n
    magnify(n)
    changed()
  }
  override func mouseDragged(with e: NSEvent) { dragTo(point(e)) }
  func release(_ p: NSPoint) {
    guard let start else { return }
    let end = hit(p) ?? stripHit(p) ?? hover ?? start
    pin = end
    anchor = end == start ? nil : start
    hover = nil
    self.start = nil
    changed()
  }
  override func mouseUp(with e: NSEvent) { release(point(e)) }
  override func rightMouseDown(with e: NSEvent) {
    guard let n = hit(point(e)) else { return }
    preferredDay = nil
    anchor = nil
    pin = n
    hover = nil
    changed()
    let m = NSMenu()
    m.addItem(withTitle: "Copy date", action: #selector(copyDay), keyEquivalent: "").target = self
    NSMenu.popUpContextMenu(m, with: e, for: self)
  }
  func step(_ delta: Int) {
    preferredDay = nil
    lens = nil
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
    case 116: shiftYear(-1)
    case 121: shiftYear(1)
    case 123: step(-7)
    case 124: step(7)
    case 125: step(1)
    case 126: step(-1)
    case 53 where relativeHover || pin != nil || hover != nil || start != nil: resetPanel()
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
    if let context = NSGraphicsContext.current?.cgContext {
      Wordmark.draw(in: context, at: CGPoint(x: 24, y: 14), width: 38, color: red.cgColor)
    }
    text("baki", 70, 15, 19, ink, .bold)
    text(fmt("yyyy", d, c), 402, headerCenter - 7.5, 12, muted, .semibold, true)
    let ink = self.ink
    let progress = min(1, max(0, (phase - 0.28) / 0.44))
    let mix = progress * progress * (3 - 2 * progress)
    let amount = self.amount
    func readout(_ value: String, left: Bool, offset: CGFloat) {
      let layout = readoutLayout(value)
      text(value, 21, 96 - layout.size + offset, layout.size, left ? remainingInk : ink, .semibold)
      let labelColor = left ? remainingInk : muted
      text(left ? "left" : "so far", layout.labelX, 80 + offset, 14, labelColor)
    }
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(rect: numberArea).addClip()
    if let rollover {
      let t = min(1, rollover * 2.5)
      let last = Percentage(year.span, year.span.end.addingTimeInterval(-1), digits)
      readout(last.text(), left: false, offset: -66 * t)
      readout(amount.text(), left: false, offset: 66 * (1 - t))
    } else {
      if phase < 1 { readout(amount.text(), left: false, offset: -66 * mix) }
      if phase > 0 { readout(amount.text(remaining: true), left: true, offset: 66 * (1 - mix)) }
    }
    NSGraphicsContext.restoreGraphicsState()
    let week = "Week \(c.component(.weekOfYear, from: d))" + suffix
    let date = Self.dateLine(d, c, showTime: showTime)
    text("Day \(selected+1) of \(year.count)", 402, 48, 14, ink, .semibold, true)
    text(week, 402, 67, 12, muted, .medium, true)
    text(date, 402, 85, 12, muted, .medium, true)
    (usesNeel ? dye(0xD8D2C5, 0x3E494C) : dye(0xCCCCCC, 0x454545)).setFill()
    for y in [113, 251] { NSRect(x: 24, y: y, width: 378, height: 1).fill() }
    let faint = usesNeel ? dye(0xD5CFC0, 0x414C50) : dye(0xC7C7C7, 0x4A4A4A)
    let ref = browsing ? (pin ?? year.index) : year.index
    let accent = red
    let marker = accent.blended(withFraction: mix, of: ink) ?? accent
    let outline = ink.blended(withFraction: mix, of: accent) ?? ink
    let rangeInk = remaining ? ink : accent
    let past: NSColor
    let future: NSColor
    if usesNeel {
      let contrast = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
      past = dye(0x142E46, 0x789FB8).blended(
        withFraction: 0.5, of: dye(contrast ? 0x396379 : 0x416D82, 0xB9DFE9)) ?? ink
      future = dye(0x93392F, 0xCB735F).blended(
        withFraction: 0.5, of: dye(contrast ? 0xBC5842 : 0xC76549, 0xF3A889)) ?? remainingInk
    } else {
      past = ink
      future = ink
    }
    let blooming = rollover == nil && phase > 0 && phase < 1
    // Only the moving boundary carries wet pigment. Phase alone determines
    // the color so reversing a flip retraces the bloom without a flash.
    let blueDye = dye(0x12639C, 0x62C3E4)
    let redDye = dye(0xDF5226, 0xFF9166)
    for i in 0..<year.count {
      let col = (i + year.offset) / 7
      let row = (i + year.offset) % 7
      let x = plot.minX + CGFloat(col) * pitch + pitch / 2
      let y = plot.minY + CGFloat(row) * 11 + 5.5
      let cell = NSRect(x: x - 2.3, y: y - 3.4, width: 4.6, height: 6.8)
      let active = i == ref
      let marked = anchor.map { (min($0, selected)...max($0, selected)).contains(i) } ?? false
      let fill: NSColor
      if let rollover {
        let progress = min(1, max(0, (rollover - 0.77 * Double(i) / Double(year.count - 1)) / 0.23))
        let fade = progress * progress * (3 - 2 * progress)
        fill = past.blended(withFraction: fade, of: faint) ?? faint
      } else if blooming {
        let across = Double(col) / Double(year.columns - 1)
        let edge = Double(row - 3) / 3
        let delay = 0.57 * across + 0.105 * edge * edge
        let t = min(1, max(0, (phase - delay) / 0.325))
        let wave = t * t * (3 - 2 * t)
        let from = i < ref ? past : faint
        let to = i < ref ? faint : future
        let base = from.blended(withFraction: wave, of: to) ?? from
        // Each side blooms in its own dye instead of mixing to a muddy midpoint.
        let pigment = i < ref ? blueDye : redDye
        let wet = 4 * wave * (1 - wave)
        fill = usesNeel ? (base.blended(withFraction: 0.96 * wet, of: pigment) ?? base) : base
      } else {
        fill = remaining ? (i > ref ? future : faint) : (i < ref ? past : faint)
      }
      (active ? marker : marked ? rangeInk : fill).setFill()
      NSBezierPath(roundedRect: cell, xRadius: 1, yRadius: 1).fill()
      if active || (preview && i == selected) {
        let path = NSBezierPath(roundedRect: cell.insetBy(dx: -1, dy: -1), xRadius: 2, yRadius: 2)
        if !active {
          paper.setFill()
          path.fill()
        }
        (active ? outline : rangeInk).setStroke()
        if !active {
          let dash: [CGFloat] = [2.5, 1.25]
          path.setLineDash(dash, count: dash.count, phase: 0)
        }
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
    if showsRelative {
      if let n = hover ?? pin, n != year.index || browsing {
        let offset = n + year.offset
        let x = plot.minX + CGFloat(offset / 7) * pitch + pitch / 2
        let y = plot.minY + CGFloat(offset % 7) * 11 + 5.5
        let ring = NSBezierPath(ovalIn: NSRect(x: x - 6, y: y - 6, width: 12, height: 12))
        rangeInk.setStroke()
        ring.lineWidth = 1.5
        ring.stroke()
      }
    }
    if let anchor, let distance {
      text("\(distance) day" + (distance == 1 ? "" : "s") + " apart", 24, 228, 13, red, .semibold)
      text(
        fmt("MMM d", year.date(anchor), c) + " → " + fmt("MMM d", d, c), 402, 228, 13, ink, .medium,
        true)
    } else {
      if showsRelative {
        text(relativeText, 24, 228, 13, red, .semibold)
      } else if browsing {
        text("EXPLORING", 24, 230, 11, red, .bold)
      }
    }
    if let lens {
      for j in 0..<7 {
        let i = lens + j
        guard (0..<year.count).contains(i) else { continue }
        let x = strip.minX + CGFloat(j) * 36
        let date = year.date(i)
        let label = fmt("d", date, c)
        let focus = i == selected
        if focus {
          accent.setFill()
          NSBezierPath(
            roundedRect: NSRect(x: x + 2, y: strip.minY + 1, width: 32, height: 38), xRadius: 7, yRadius: 7
          ).fill()
        }
        text(
          ["M", "T", "W", "T", "F", "S", "S"][j], x + 14, strip.minY + 3, 9, focus ? paper : muted, .semibold)
        text(label, x + (label.count == 1 ? 13 : 8), strip.minY + 15, 15, focus ? paper : ink, .semibold)
      }
    }
  }
}
