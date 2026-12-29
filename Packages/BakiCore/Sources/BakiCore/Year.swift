import Foundation

public struct Year: Sendable {
  public let now: Date, cal: Calendar, span: DateInterval
  public let index: Int, count: Int, offset: Int
  public var columns: Int { (count + offset + 6) / 7 }
  public init(_ d: Date, _ c: Calendar = localCalendar) {
    now = d
    cal = c
    span = c.dateInterval(of: .year, for: d)!
    index = c.ordinality(of: .day, in: .year, for: d)! - 1
    count = c.range(of: .day, in: .year, for: d)!.count
    offset = (c.component(.weekday, from: span.start) + 5) % 7
  }
  public func date(_ i: Int) -> Date {
    if i == index { return now }
    let day = cal.date(byAdding: .day, value: i, to: span.start)!
    return cal.date(
      bySettingHour: cal.component(.hour, from: now), minute: cal.component(.minute, from: now),
      second: cal.component(.second, from: now), of: day, matchingPolicy: .nextTime,
      repeatedTimePolicy: .first, direction: .forward) ?? day
  }
  /// Keep the requested day across shorter months (Feb 29 → Feb 28 → Feb 29).
  public func shifting(_ d: Date, byYears delta: Int, preferredDay: Int?, time live: Date)
    -> (year: Year, preferredDay: Int)?
  {
    let c = cal
    let y = c.component(.year, from: d) + delta
    guard (1...9999).contains(y) else { return nil }
    let day = preferredDay ?? c.component(.day, from: d)
    let first = c.date(from: DateComponents(year: y, month: c.component(.month, from: d), day: 1))!
    let limit = c.range(of: .day, in: .month, for: first)!.count
    let target = c.date(byAdding: .day, value: min(day, limit) - 1, to: first)!
    let date =
      c.date(
        bySettingHour: c.component(.hour, from: live), minute: c.component(.minute, from: live),
        second: c.component(.second, from: live), of: target) ?? target
    return (Year(date, c), day)
  }

  public static func crossedMidnight(_ old: Year, _ fresh: Year) -> Bool {
    old.span.end == fresh.span.start && old.cal.timeZone == fresh.cal.timeZone
      && old.span.end.timeIntervalSince(old.now) <= 65
      && fresh.now.timeIntervalSince(fresh.span.start) < 2
  }
}
