import Foundation

/// Gregorian dates and year boundaries with ISO week numbering.
public func bakiCalendar(in zone: TimeZone = .current) -> Calendar {
  var c = Calendar(identifier: .gregorian)
  c.firstWeekday = 2
  c.minimumDaysInFirstWeek = 4
  c.timeZone = zone
  return c
}

public var localCalendar: Calendar { bakiCalendar() }

public func weekLabel(for date: Date, calendar: Calendar, includeYear: Bool = true) -> String {
  let week = calendar.component(.weekOfYear, from: date)
  let year = calendar.component(.yearForWeekOfYear, from: date)
  let suffix = includeYear && year != calendar.component(.year, from: date) ? " of \(year)" : ""
  return "Week \(week)" + suffix
}

public func relativeDate(_ date: Date, to now: Date, calendar c: Calendar) -> String {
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
