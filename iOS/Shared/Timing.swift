import Foundation

struct Slot: Codable, Equatable {
  var start: Date
  var end: Date
  func contains(_ date: Date) -> Bool { start <= date && date < end }
  func overlaps(_ rhs: Slot) -> Bool { start < rhs.end && rhs.start < end }
}

struct Timing: Codable, Equatable {
  var start = Date()
  var end = Date().addingTimeInterval(1500)
  var weekdays: Set<Int> = []  // Gregorian weekday 1 = Sunday
  var from = 16 * 60
  var to = 18 * 60
  var weekly: Bool { !weekdays.isEmpty }
  var minutes: Int { to > from ? to - from : 1440 + to - from }
  var duration: TimeInterval { weekly ? Double(minutes) * 60 : end.timeIntervalSince(start) }
  var canMonitor: Bool { duration >= 900 && duration <= 604800 }
  static var local: Calendar {
    var value = Calendar(identifier: .gregorian)
    value.timeZone = .autoupdatingCurrent
    return value
  }
  static func midnight(after date: Date, calendar: Calendar = local) -> Date {
    calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date))!
  }
  func slots(around date: Date, calendar c: Calendar = local) -> [Slot] {
    if !weekly { return [Slot(start: start, end: end)] }
    let today = c.startOfDay(for: date)
    return (-1...8).compactMap { offset -> Slot? in
      guard let day = c.date(byAdding: .day, value: offset, to: today),
        weekdays.contains(c.component(.weekday, from: day)),
        let last = c.date(byAdding: .day, value: to <= from ? 1 : 0, to: day),
        let a = c.date(bySettingHour: from / 60, minute: from % 60, second: 0, of: day),
        let b = c.date(bySettingHour: to / 60, minute: to % 60, second: 0, of: last),
        b > a
      else { return nil }
      return Slot(start: a, end: b)
    }
  }
  func conflicts(_ other: Timing, calendar: Calendar = local) -> Bool {
    if !weekly {
      let fixed = Slot(start: start, end: end)
      return other.slots(around: start, calendar: calendar).contains { fixed.overlaps($0) }
    }
    if !other.weekly { return other.conflicts(self, calendar: calendar) }
    for day in weekdays {
      let a = day * 1440 + from
      for d in other.weekdays {
        for week in -1...1 {
          let b = (d + week * 7) * 1440 + other.from
          if a < b + other.minutes && b < a + minutes { return true }
        }
      }
    }
    return false
  }
}
