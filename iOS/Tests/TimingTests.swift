import XCTest

@testable import StillStudy

final class TimingTests: XCTestCase {
  func testMidnight() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York")!
    for (month, day, hours) in [(3, 8, 23), (11, 1, 25)] {
      let start = calendar.date(from: DateComponents(year: 2026, month: month, day: day))!
      let end = Timing.midnight(after: start, calendar: calendar)
      XCTAssertEqual(end.timeIntervalSince(start), Double(hours) * 3600)
      XCTAssertNotEqual(end, start.addingTimeInterval(86400))
    }
  }
  func testOverlap() {
    let friday = Timing(weekdays: [6], from: 1320, to: 60)
    XCTAssertTrue(friday.conflicts(Timing(weekdays: [7], from: 30, to: 90)))
    XCTAssertFalse(friday.conflicts(Timing(weekdays: [7], from: 60, to: 90)))
    XCTAssertTrue(
      Timing(weekdays: [7], from: 1380, to: 60).conflicts(Timing(weekdays: [1], from: 0, to: 30)))
  }
  func testShortAndEmpty() {
    let now = Date()
    XCTAssertFalse(Timing(start: now, end: now.addingTimeInterval(899)).canMonitor)
    XCTAssertTrue(Timing(start: now, end: now.addingTimeInterval(900)).canMonitor)
    XCTAssertNotNil(Rule().problem)
  }
  func testStaleEndAndRevocation() {
    let now = Date()
    let a = Plan(timing: Timing(start: now.addingTimeInterval(-1000), end: now))
    let b = Plan(timing: Timing(start: now, end: now.addingTimeInterval(1000)))
    var book = Book(plans: [a, b])
    book.reconcile(at: now.addingTimeInterval(-1), authorized: true)
    book.reconcile(at: now, authorized: true)
    book.reconcile(at: now, authorized: true)
    XCTAssertEqual(book.active?.planID, b.id)
    XCTAssertEqual(book.history.count, 1)
    book.reconcile(at: now, authorized: false)
    XCTAssertEqual(book.active?.protected, false)
  }
  func testCancelAndRestore() throws {
    let now = Date()
    var p = Plan(timing: Timing(weekdays: Set(1...7), from: 0, to: 0))
    p.skipped = p.occurrence(now)?.start
    XCTAssertNil(p.occurrence(now))
    let later = Timing.local.date(byAdding: .day, value: 1, to: now)!
    XCTAssertNotNil(p.occurrence(later))
    let data = try JSONEncoder().encode(Book(plans: [p]))
    XCTAssertEqual(try JSONDecoder().decode(Book.self, from: data).plans, [p])
  }
}
