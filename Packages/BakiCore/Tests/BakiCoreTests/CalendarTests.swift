import BakiCore
import Foundation
import Testing

struct CalendarTests {
  let cal = bakiCalendar(in: TimeZone(identifier: "America/Los_Angeles")!)

  func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0) -> Date {
    cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
  }

  @Test func weekYearOnBothSidesOfJanuary() {
    let january = date(2027, 1, 1)
    #expect(weekLabel(for: january, calendar: cal) == "Week 53 of 2026")
    #expect(weekLabel(for: january, calendar: cal, includeYear: false) == "Week 53")
    #expect(weekLabel(for: date(2024, 12, 30), calendar: cal) == "Week 1 of 2025")
    #expect(weekLabel(for: date(2027, 1, 4), calendar: cal) == "Week 1")
  }

  @Test func leapGridAndBrowsing() throws {
    let day = date(2024, 2, 29, 12)
    let leap = Year(day, cal)
    #expect(leap.count == 366 && leap.index == 59 && leap.offset == 0)
    #expect(Year(date(2012, 1, 1), cal).columns == 54)
    let next = try #require(leap.shifting(day, byYears: 1, preferredDay: nil, time: day))
    #expect(next.year.count == 365 && next.year.now == date(2025, 2, 28, 12))
    let back = next.year.shifting(next.year.now, byYears: -1, preferredDay: next.preferredDay, time: day)
    #expect(back?.year.now == day)
  }

  @Test func daylightSavingTransitions() {
    let spring = Year(date(2026, 3, 7, 2), cal)
    #expect(spring.date(spring.index + 1) == date(2026, 3, 8, 3))
    let fall = Year(date(2026, 10, 31, 1), cal)
    #expect(fall.date(fall.index + 1) == date(2026, 11, 1).addingTimeInterval(3600))
    #expect(relativeDate(date(2026, 3, 9), to: date(2026, 3, 8), calendar: cal) == "Tomorrow")
    #expect(relativeDate(date(2026, 11, 1), to: date(2026, 11, 2), calendar: cal) == "Yesterday")
  }

  @Test func percentagesAndNextWake() {
    let span = Year(date(2026, 1, 1), cal).span
    let now = span.start.addingTimeInterval(span.duration * 0.12349)
    for (digits, pair) in [("12%", "88%"), ("12.3%", "87.7%"), ("12.34%", "87.66%")].enumerated() {
      let value = Percentage(span, now, digits)
      #expect(value.text() == pair.0)
      #expect(value.text(remaining: true) == pair.1)
      #expect(value.nextChange > now)
      #expect(Percentage(span, value.nextChange, digits).ticks == value.ticks + 1)
    }
    let last = Percentage(span, span.end.addingTimeInterval(-1), 2)
    #expect(last.text() == "99.99%" && last.nextChange == span.end)
    #expect(Percentage(span, span.start, 2).text(remaining: true) == "100.00%")
  }

  @Test func scheduledTicksAlwaysAdvance() {
    let span = Year(date(2024, 1, 1), cal).span
    var wake = span.start
    for tick in 0..<10000 {
      let value = Percentage(span, wake, 2)
      #expect(value.ticks == tick)
      wake = value.nextChange
    }
    #expect(wake == span.end)
  }

  @Test func localRolloverOnlyOnce() {
    let midnight = date(2027, 1, 1)
    let old = Year(midnight.addingTimeInterval(-1), cal)
    let fresh = Year(midnight, cal)
    #expect(Year.crossedMidnight(old, fresh))
    #expect(!Year.crossedMidnight(fresh, fresh))
    #expect(!Year.crossedMidnight(old, Year(midnight.addingTimeInterval(60), cal)))
    #expect(!Year.crossedMidnight(old, Year(midnight, bakiCalendar(in: .gmt))))
  }
}
