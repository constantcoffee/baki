import Foundation

/// Completed percentage points in a half-open local calendar interval.
/// At the boundary, construct a new value using the next interval.
public struct Percentage: Sendable {
  public let digits: Int
  public let ticks: Int
  public let nextChange: Date
  private let scale: Int

  public init(_ span: DateInterval, _ date: Date, _ digits: Int) {
    precondition(span.duration > 0)
    self.digits = min(2, max(0, digits))
    let units = [100, 1000, 10000][self.digits]
    scale = units
    let elapsed = min(1, max(0, date.timeIntervalSince(span.start) / span.duration))
    func boundary(_ tick: Int) -> Date {
      span.start.addingTimeInterval(span.duration * Double(tick) / Double(units))
    }
    // Division can round a scheduled wake just below its own tick.
    var tick = min(units - 1, Int(elapsed * Double(units)))
    if tick < units - 1 && date >= boundary(tick + 1) { tick += 1 }
    if tick > 0 && date < boundary(tick) { tick -= 1 }
    ticks = tick
    nextChange = boundary(tick + 1)
  }

  public func text(remaining: Bool = false) -> String {
    let value = remaining ? scale - ticks : ticks
    return String(format: "%.*f%%", digits, Double(value) * 100 / Double(scale))
  }
}
