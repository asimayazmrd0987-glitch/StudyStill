import XCTest

final class Flow: XCTestCase {
  func testTimerAndExit() {
    let app = XCUIApplication()
    app.launch()
    let skip = app.buttons["Continue with a timer"]
    if skip.waitForExistence(timeout: 3) { skip.tap() }
    let timer = app.buttons["Start timer"]
    XCTAssertTrue(
      timer.waitForExistence(timeout: 3), "Run on a fresh test install with Timer only.")
    timer.tap()
    let end = app.buttons["End session"]
    XCTAssertTrue(end.waitForExistence(timeout: 5))
    end.tap()
    app.buttons["End this session"].tap()
    XCTAssertTrue(timer.waitForExistence(timeout: 5))
    app.tabBars.buttons["Schedule"].tap()
    XCTAssertTrue(app.staticTexts["Repeat weekly"].exists || app.buttons["Repeat weekly"].exists)
  }
}
