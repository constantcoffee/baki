import Cocoa

struct ClockSettings: Codable {
  var weekday = "", month = "", day = "", year = ""
  var hour = "", minute = "", second = "", ampm = false, tenths = false
  var week = true, yearProgress = true, dayProgress = false
  var precision: Int?
  var panelTime: Bool?
  var neel: Bool?
  var usesNeel: Bool { neel ?? true }
  var showsPanelTime: Bool { panelTime ?? true }
  var digits: Int { min(2, max(0, precision ?? 0)) }
  var font = "System"
}
private var formats = [String: DateFormatter]()
func fmt(_ pattern: String, _ date: Date, _ cal: Calendar) -> String {
  let key = pattern + "|" + cal.timeZone.identifier + "|" + String(describing: cal.identifier)
  if let f = formats[key] { return f.string(from: date) }
  let f = DateFormatter()
  f.locale = .current
  f.calendar = cal
  f.timeZone = cal.timeZone
  f.dateFormat = pattern
  formats[key] = f
  return f.string(from: date)
}
func progress(_ span: DateInterval, _ d: Date) -> Double {
  min(1, max(0, d.timeIntervalSince(span.start) / span.duration))
}
struct Percentage {
  let digits: Int, scale: Int, ticks: Int
  init(_ span: DateInterval, _ date: Date, _ digits: Int) {
    self.digits = digits
    let units = [100, 1000, 10000][digits]
    scale = units
    ticks = min(units - 1, Int(progress(span, date) * Double(units)))
  }
  func text(remaining: Bool = false) -> String {
    let value = remaining ? scale - ticks : ticks
    return String(format: "%.*f%%", digits, Double(value) * 100 / Double(scale))
  }
}
func display(_ s: ClockSettings, _ d: Date, _ cal: Calendar, _ compact: Bool) -> (String, Date?) {
  var next: Date?
  func due(_ boundary: Date) { if next == nil || boundary < next! { next = boundary } }
  let dateParts = [s.weekday, s.month, s.day, s.year].filter { !$0.isEmpty }
  var chunks = dateParts.map { fmt($0, d, cal) }
  let fields = [s.hour, s.minute, s.second].filter { !$0.isEmpty }
  if !fields.isEmpty {
    var pattern = fields.joined(separator: ":")
    if s.tenths { pattern += ".S" }
    if s.ampm { pattern += " a" }
    chunks.append(fmt(pattern, d, cal))
    if s.tenths || !s.second.isEmpty {
      let scale: Double = s.tenths ? 10 : 1
      due(
        Date(
          timeIntervalSinceReferenceDate: (floor(d.timeIntervalSinceReferenceDate * scale) + 1)
            / scale))
    } else if let interval = cal.dateInterval(of: s.minute.isEmpty ? .hour : .minute, for: d) {
      due(interval.end)
    }
  }
  if !dateParts.isEmpty || s.week {
    if let end = cal.dateInterval(of: .day, for: d)?.end { due(end) }
  }
  if s.week {
    let n = cal.component(.weekOfYear, from: d)
    chunks.append("Week \(n)")
  }
  for (on, unit, label) in [
    (s.yearProgress, Calendar.Component.year, "Year"), (s.dayProgress, .day, "Day"),
  ] {
    guard on, let span = cal.dateInterval(of: unit, for: d) else { continue }
    let pct = Percentage(span, d, unit == .year ? s.digits : 0)
    let prefix = compact ? (unit == .year ? "" : "D ") : label + ": "
    chunks.append(prefix + pct.text())
    due(span.start.addingTimeInterval(span.duration * Double(pct.ticks + 1) / Double(pct.scale)))
  }
  return (chunks.isEmpty ? "baki" : chunks.joined(separator: compact ? "  ·  " : " "), next)
}

var localCalendar: Calendar {
  var c = Calendar(identifier: .gregorian)
  c.firstWeekday = 2
  c.minimumDaysInFirstWeek = 4
  c.timeZone = .current
  return c
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSPopoverDelegate {
  let defaults = UserDefaults.standard
  var settings = ClockSettings()
  var compact: Bool { defaults.object(forKey: "compact") as? Bool ?? true }
  var item: NSStatusItem!
  var timer: Timer?
  var sleeping = false
  var menu = NSMenu()
  func applicationDidFinishLaunching(_ notification: Notification) {
    if let data = defaults.data(forKey: "settings"),
      let saved = try? JSONDecoder().decode(ClockSettings.self, from: data)
    {
      settings = saved
    }
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.target = self
    item.button?.action = #selector(toggle)
    item.button?.toolTip = "baki · The year so far"
    panel.delegate = self
    panel.behavior = .transient
    panel.animates = false
    let controller = NSViewController()
    controller.view = board
    panel.contentViewController = controller
    panel.contentSize = board.frame.size
    board.options = menu
    board.digits = settings.digits
    board.showTime = settings.showsPanelTime
    board.usesNeel = settings.usesNeel
    menu.delegate = self
    applyFont()
    let workspace = NSWorkspace.shared.notificationCenter
    for name in [NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification] {
      workspace.addObserver(self, selector: #selector(suspendClock), name: name, object: nil)
    }
    for name in [NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification] {
      workspace.addObserver(self, selector: #selector(resumeClock), name: name, object: nil)
    }
    for name in [
      NSNotification.Name.NSSystemTimeZoneDidChange, NSLocale.currentLocaleDidChangeNotification,
      NSNotification.Name.NSSystemClockDidChange, NSNotification.Name.NSCalendarDayChanged,
    ] {
      NotificationCenter.default.addObserver(
        self, selector: #selector(recalculate), name: name, object: nil)
    }
    refresh()
    if CommandLine.arguments.contains("--smoke-test") {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in
        toggle()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
          rebuildMenu()
          precondition(
            panel.isShown && menu.items.count >= 4 && !(item.button?.title.isEmpty ?? true))
          let palette = menu.item(withTitle: "Use Neel colors")!
          precondition(palette.state == (settings.usesNeel ? .on : .off))
          precondition(board.usesNeel == settings.usesNeel)
          board.step(-1)
          precondition(board.pin != nil)
          board.today()
          precondition(board.pin == nil)
          precondition(
            board.subviews.compactMap { $0 as? NSButton }.filter { $0.image != nil }.count == 4)
          let leap = localCalendar.date(
            from: DateComponents(year: 2024, month: 2, day: 29, hour: 12))!
          let boundary = Year(leap).span.end
          let december = Year(boundary.addingTimeInterval(-59))
          precondition(Almanac.crossedMidnight(december, Year(boundary)))
          precondition(!Almanac.crossedMidnight(december, Year(boundary.addingTimeInterval(60))))
          board.update(december.now)
          board.update(boundary)
          precondition(board.year.index == 0 && !board.remaining)
          board.stopMotion()
          board.expanded = true
          board.perspective.performClick(nil)
          board.stopMotion()
          precondition(board.amount.text(remaining: true) == "100.00%")
          let label = board.perspective.frame
          precondition(board.numberArea.contains(label))
          let center = board.convert(NSPoint(x: label.midX, y: label.midY), to: board.superview)
          precondition(board.hitTest(center) === board.perspective)
          board.perspective.performClick(nil)
          board.stopMotion()
          board.expanded = false
          for x in [45, 108, 157, 224] {
            let target = board.convert(NSPoint(x: x, y: 85), to: board.superview)
            for _ in 0..<2 {
              precondition(board.hitTest(target) === board.perspective)
              board.perspective.performClick(nil)
              board.stopMotion()
            }
          }
          board.toggleRelativeHover()
          precondition(!board.showsRelative)
          board.hover = 14
          precondition(board.showsRelative && board.relativeText == "In 2 weeks")
          board.toggleRelativeHover()
          precondition(!board.showsRelative)
          board.resetPanel()
          board.update(leap)
          board.shiftYear(1)
          precondition(localCalendar.component(.day, from: board.selection) == 28)
          board.shiftYear(-1)
          precondition(board.selection == leap)
          board.today()
          let a = NSPoint(x: 80, y: 160)
          let b = NSPoint(x: 200, y: 212)
          for (first, last) in [(a, b), (b, a)] {
            board.beginPress(first)
            precondition(board.stripHit(NSPoint(x: 165, y: 285)) != nil)
            board.dragTo(last)
            precondition(board.anchor == board.hit(first))
            board.release(last)
            precondition(board.distance == abs(board.hit(first)! - board.hit(last)!))
            board.today()
          }
          board.beginPress(a)
          board.release(a)
          precondition(board.pin == board.hit(a) && board.showsRelative)
          board.beginPress(a)
          board.dragTo(b)
          board.resetPanel()
          board.release(b)
          precondition(board.pin == nil && board.anchor == nil)
          board.beginPress(a)
          let monday = NSPoint(x: 138, y: 280)
          let sunday = NSPoint(x: 354, y: 280)
          board.release(a)
          board.beginPress(monday)
          board.release(monday)
          precondition(board.showsRelative && board.pin == board.stripHit(monday))
          board.beginPress(monday)
          board.dragTo(sunday)
          board.release(sunday)
          precondition(board.distance == 6)
          board.step(-1)
          precondition(board.distance == 5)
          board.today()
          let short = board.readoutLayout("0.99%")
          let long = board.readoutLayout("99.01%")
          precondition(short.size == long.size && short.labelX < long.labelX)
          let original = board.percent(board.selection)
          board.perspective.performClick(nil)
          board.stopMotion()
          precondition(board.remaining)
          board.expanded = true
          precondition(board.numberArea.contains(board.perspective.frame))
          board.perspective.performClick(nil)
          board.expanded = false
          board.stopMotion()
          precondition(!board.remaining && original == board.percent(board.selection))
          if CommandLine.arguments.contains("--snapshot") {
            board.usesNeel = true
            for (style, name) in [(NSAppearance.Name.aqua, "baki-light"), (.darkAqua, "baki-dark")]
            {
              board.appearance = NSAppearance(named: style)
              precondition(board.dark == (style == .darkAqua))
              board.displayIfNeeded()
              let rep = board.bitmapImageRepForCachingDisplay(in: board.bounds)!
              board.cacheDisplay(in: board.bounds, to: rep)
              let png = rep.representation(using: .png, properties: [:])!
              precondition(png.count > 1000)
              try! png.write(
                to: Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent(
                  name + ".png"))
              board.flip()
              board.stopMotion()
            }
            board.appearance = nil
          }
          print("Panel, selection, settings and status title ready")
          NSApp.terminate(nil)
        }
      }
    }
  }
  let panel = NSPopover()
  let board = Almanac()
  @objc func toggle() {
    if panel.isShown {
      panel.close()
      return
    }
    guard let button = item.button else { return }
    board.resetPanel()
    NSApp.activate(ignoringOtherApps: true)
    panel.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    board.window?.makeFirstResponder(board)
    refresh()
  }
  func popoverDidShow(_ notification: Notification) {
    board.window?.makeFirstResponder(board)
    refresh()
  }
  func popoverDidClose(_ notification: Notification) {
    board.stopMotion()
    refresh()
  }
  @objc func suspendClock() {
    sleeping = true
    timer?.invalidate()
    timer = nil
  }
  @objc func resumeClock() {
    sleeping = false
    recalculate()
  }
  @objc func recalculate() {
    formats.removeAll()
    refresh()
  }
  @objc func refresh() {
    timer?.invalidate()
    timer = nil
    guard !sleeping else { return }
    let now = Date()
    let (title, next) = display(settings, now, localCalendar, compact)
    if panel.isShown { board.update(now) }
    if item.button?.title != title { item.button?.title = title }
    if let next = panel.isShown
      ? min(next ?? .distantFuture, localCalendar.dateInterval(of: .minute, for: now)!.end) : next
    {
      let t = Timer(fire: next.addingTimeInterval(0.002), interval: 0, repeats: false) {
        [weak self] _ in self?.refresh()
      }
      t.tolerance = min(0.25, max(0, next.timeIntervalSince(now) * 0.025))
      RunLoop.main.add(t, forMode: .common)
      timer = t
    }
  }
  func menuNeedsUpdate(_ sender: NSMenu) { rebuildMenu() }
  @objc func toggleNeel() {
    settings.neel = !settings.usesNeel
    save()
  }
  @objc func togglePanelTime() {
    settings.panelTime = !settings.showsPanelTime
    save()
  }
  @objc func style() {
    defaults.set(!compact, forKey: "compact")
    refresh()
  }
  @objc func copyDate(_ sender: NSMenuItem) {
    guard let value = sender.representedObject as? String else { return }
    let pb = NSPasteboard.general
    pb.clearContents()
    pb.setString(value, forType: .string)
  }
  func save() {
    board.digits = settings.digits
    board.showTime = settings.showsPanelTime
    board.usesNeel = settings.usesNeel
    defaults.set(try? JSONEncoder().encode(settings), forKey: "settings")
    applyFont()
    refresh()
  }
  func applyFont() {
    item.button?.font =
      NSFont(name: settings.font, size: 13)
      ?? .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
  }
  func rebuildMenu() {
    self.menu.removeAllItems()
    let d = board.selection
    let cal = localCalendar
    let dayText = fmt("EEEE, MMMM d, yyyy", d, cal)
    let copy = NSMenuItem(title: "Copy", action: nil, keyEquivalent: "")
    let formats = NSMenu()
    let iso = ISO8601DateFormatter()
    iso.timeZone = cal.timeZone
    for value in [
      String(iso.string(from: d).prefix(10)), dayText, iso.string(from: d),
      display(settings, d, cal, compact).0,
    ] {
      let r = formats.addItem(withTitle: value, action: #selector(copyDate(_:)), keyEquivalent: "")
      r.target = self
      r.representedObject = value
    }
    copy.submenu = formats
    self.menu.addItem(copy)
    let precision = NSMenu()
    self.menu.addItem(withTitle: "Year percentage", action: nil, keyEquivalent: "").submenu =
      precision
    for (n, title) in ["Whole numbers · 98%", "One decimal · 98.8%", "Two decimals · 98.86%"]
      .enumerated()
    {
      let row = precision.addItem(
        withTitle: title, action: #selector(selectOption(_:)), keyEquivalent: "")
      row.target = self
      row.representedObject = ["precision", String(n)]
      row.state = settings.digits == n ? .on : .off
    }
    let flip = self.menu.addItem(
      withTitle: board.remaining ? "Show year so far" : "Show year remaining",
      action: #selector(Almanac.flip), keyEquivalent: "")
    flip.target = board
    let neel = self.menu.addItem(
      withTitle: "Use Neel colors", action: #selector(toggleNeel), keyEquivalent: "")
    neel.target = self
    neel.state = settings.usesNeel ? .on : .off
    let panelTime = self.menu.addItem(
      withTitle: "Show time in panel", action: #selector(togglePanelTime), keyEquivalent: "")
    panelTime.target = self
    panelTime.state = settings.showsPanelTime ? .on : .off
    let short = self.menu.addItem(
      withTitle: "Compact display", action: #selector(style), keyEquivalent: "")
    short.target = self
    short.state = compact ? .on : .off
    let customize = self.menu.addItem(
      withTitle: "Customize menu bar…", action: nil, keyEquivalent: "")
    let menu = NSMenu()
    customize.submenu = menu
    func choices(_ name: String, _ key: String, _ current: String, _ values: [(String, String)]) {
      let parent = NSMenuItem(title: name, action: nil, keyEquivalent: "")
      let sub = NSMenu()
      for (label, value) in values {
        let entry = NSMenuItem(title: label, action: #selector(selectOption(_:)), keyEquivalent: "")
        entry.target = self
        entry.representedObject = [key, value]
        entry.state = current == value ? .on : .off
        sub.addItem(entry)
      }
      parent.submenu = sub
      menu.addItem(parent)
    }
    let off = ("Off", "")
    choices("Weekday", "weekday", settings.weekday, [off, ("Sun", "EEE"), ("Sunday", "EEEE")])
    choices(
      "Month", "month", settings.month, [off, ("Jan", "MMM"), ("January", "MMMM"), ("01", "MM")])
    choices("Day", "day", settings.day, [off, ("1", "d"), ("01", "dd")])
    choices("Year", "year", settings.year, [off, ("2026", "yyyy"), ("26", "yy")])
    choices("Hour", "hour", settings.hour, [off, ("12-hour", "h"), ("24-hour", "HH")])
    choices("Minute", "minute", settings.minute, [off, ("1", "m"), ("01", "mm")])
    choices("Second", "second", settings.second, [off, ("1", "s"), ("01", "ss")])
    for (label, key, value) in [
      ("Tenths of a second", "tenths", settings.tenths), ("AM / PM", "ampm", settings.ampm),
      ("Week number", "week", settings.week),
      ("Year progress", "yearProgress", settings.yearProgress),
      ("Day progress", "dayProgress", settings.dayProgress),
    ] {
      let entry = NSMenuItem(title: label, action: #selector(selectOption(_:)), keyEquivalent: "")
      entry.target = self
      entry.representedObject = [key, value ? "false" : "true"]
      entry.state = value ? .on : .off
      menu.addItem(entry)
    }
    menu.addItem(.separator())
    choices(
      "Typeface", "font", settings.font,
      [
        ("System", "System"), ("Helvetica Neue Light", "HelveticaNeue-Light"),
        ("Helvetica Neue", "HelveticaNeue"), ("Helvetica Neue Bold", "HelveticaNeue-Bold"),
        ("Helvetica Neue UltraLight", "HelveticaNeue-UltraLight"), ("Andale Mono", "AndaleMono"),
        ("Courier", "Courier"), ("Monaco", "Monaco"), ("Menlo", "Menlo-Regular"),
        ("PT Mono", "PTMono-Regular"),
      ])
    self.menu.addItem(.separator())
    let quit = self.menu.addItem(
      withTitle: "Quit baki", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    quit.target = NSApp
  }
  @objc func selectOption(_ sender: NSMenuItem) {
    guard let option = sender.representedObject as? [String], option.count == 2 else { return }
    let value = option[1]
    switch option[0] {
    case "weekday": settings.weekday = value
    case "month": settings.month = value
    case "day": settings.day = value
    case "year": settings.year = value
    case "hour": settings.hour = value
    case "minute": settings.minute = value
    case "second": settings.second = value
    case "font": settings.font = value
    case "tenths": settings.tenths = value == "true"
    case "ampm": settings.ampm = value == "true"
    case "precision": settings.precision = Int(value)
    case "week": settings.week = value == "true"
    case "yearProgress": settings.yearProgress = value == "true"
    case "dayProgress": settings.dayProgress = value == "true"
    default: return
    }
    save()
  }
}
if CommandLine.arguments.contains("--self-test") {
  var c = localCalendar
  c.timeZone = TimeZone(secondsFromGMT: 0)!
  func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
    c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
  }
  var s = ClockSettings()
  let d = date(2026, 12, 27, 18)
  precondition(display(s, d, c, true).0 == "Week 52  ·  98%")
  let span = Year(d, c).span
  for (digits, expected) in ["2%", "1.2%", "1.17%"].enumerated() {
    precondition(Percentage(span, d, digits).text(remaining: true) == expected)
    precondition(
      Percentage(span, span.end.addingTimeInterval(-1), digits).ticks == [99, 999, 9999][digits])
  }
  s.precision = 1
  precondition(display(s, d, c, true).0 == "Week 52  ·  98.8%")
  s.precision = 2
  precondition(display(s, d, c, true).0 == "Week 52  ·  98.83%")
  precondition(display(s, date(2027, 1, 1), c, true).0.hasPrefix("Week 53 "))
  precondition(Year(date(2012, 1, 1), c).columns == 54)
  precondition(Year(date(2024, 2, 29), c).index == 59)
  precondition(
    display(s, date(2025, 1, 1), c, true).1 == date(2025, 1, 1).addingTimeInterval(3153.6))
  s.week = false
  precondition(display(s, date(2024, 7, 2), c, false).0 == "Year: 50.00%")
  precondition(display(s, date(2025, 1, 1).addingTimeInterval(-1), c, false).1 == date(2025, 1, 1))
  precondition(display(s, date(2025, 1, 1), c, false).0 == "Year: 0.00%")
  s.yearProgress = false
  precondition(display(s, d, c, true).1 == nil)
  s.hour = "HH"
  s.minute = "mm"
  precondition(display(s, d, c, true).1 == d.addingTimeInterval(60))
  s.second = "ss"
  precondition(display(s, d, c, true).0 == "18:00:00")
  precondition(display(s, d, c, true).1 == d.addingTimeInterval(1))
  s.tenths = true
  precondition(abs(display(s, d, c, true).1!.timeIntervalSince(d) - 0.1) < 0.00001)
  c.timeZone = TimeZone(identifier: "America/Los_Angeles")!
  for (month, day, hours) in [(3, 8, 23), (11, 1, 25)] {
    let start = date(2026, month, day)
    let length = c.dateInterval(of: .day, for: start)!.duration
    precondition(length == Double(hours) * 3600)
    var v = ClockSettings()
    v.week = false
    v.yearProgress = false
    v.dayProgress = true
    precondition(display(v, start.addingTimeInterval(length / 2), c, true).0 == "D 50%")
  }
  let spring = Year(date(2026, 3, 7, 2), c)
  precondition(spring.date(spring.index + 1) == date(2026, 3, 8, 3))
  let autumn = Year(date(2026, 10, 31, 1), c)
  precondition(autumn.date(autumn.index + 1) == date(2026, 11, 1).addingTimeInterval(3600))
  precondition(Almanac.relative(date(2026, 3, 9), to: date(2026, 3, 8), calendar: c) == "Tomorrow")
  precondition(
    Almanac.relative(date(2026, 11, 1), to: date(2026, 11, 2), calendar: c) == "Yesterday")
  precondition(
    Almanac.relative(date(2026, 12, 31), to: date(2027, 1, 2), calendar: c) == "2 days ago")
  let data = try! JSONEncoder().encode(s)
  let decoded = try! JSONDecoder().decode(ClockSettings.self, from: data)
  precondition(decoded.tenths && decoded.showsPanelTime && decoded.usesNeel)
  let originalTitle = display(s, d, c, true).0
  s.neel = false
  s.panelTime = false
  let saved = try! JSONEncoder().encode(s)
  let restored = try! JSONDecoder().decode(ClockSettings.self, from: saved)
  precondition(!restored.usesNeel && !restored.showsPanelTime && display(restored, d, c, true).0 == originalTitle)
  precondition(Almanac.dateLine(d, c, showTime: false) == fmt("EEE, MMM d", d, c))
  precondition(Almanac.dateLine(d, c, showTime: true) == fmt("EEE, MMM d  ·  HH:mm", d, c))
  print("Passed calendar, DST, rollover, timer cadence, clock and preferences")
} else {
  let app = NSApplication.shared
  let delegate = AppDelegate()
  app.delegate = delegate
  app.setActivationPolicy(.accessory)
  app.run()
}
