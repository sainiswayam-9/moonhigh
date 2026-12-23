import XCTest

final class FlowTests: XCTestCase {
    let app = XCUIApplication()
    override func setUpWithError() throws {
        continueAfterFailure = false
        app.launchArguments = ["-sandboxUI","-fresh"]
        app.launch()
    }
    func tap(_ label: String) {
        let item = app.buttons[label].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 6),label)
        item.tap()
    }
    func testDailyWorkflow() {
        tap("Add task")
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.textFields["Task name"].tap()
        app.textFields["Task name"].typeText("Read")
        let daily = app.switches["Repeat every day"].firstMatch
        daily.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.5)).tap()
        tap("Save")
        tap("Complete Read")
        tap("Undo Read")
        tap("Complete Read")
        tap("day1")
        tap("Complete Read")
        tap("Today")
        tap("Read")
        tap("Delete routine")
        tap("Delete")
        XCTAssertTrue(app.staticTexts["A clear day"].waitForExistence(timeout: 4))
    }
    func testOneOff() {
        tap("Add task")
        app.textFields.firstMatch.tap()
        app.textFields.firstMatch.typeText("Call")
        tap("Save")
        tap("Call")
        app.textFields.firstMatch.tap()
        app.textFields.firstMatch.typeText(" Sam")
        tap("Save")
        tap("Complete Call Sam")
        tap("Undo Call Sam")
        tap("Call Sam")
        tap("Delete task")
        tap("Delete")
        XCTAssertTrue(app.staticTexts["A clear day"].waitForExistence(timeout: 4))
    }
    func testJournal() {
        tap("Journal")
        tap("New entry")
        app.textViews.firstMatch.tap()
        app.textViews.firstMatch.typeText("First idea")
        tap("Save")
        app.terminate()
        app.launchArguments = ["-sandboxUI"]
        app.launch()
        tap("Journal")
        tap("First idea")
        app.textViews.firstMatch.tap()
        app.textViews.firstMatch.typeText(" today")
        tap("Save")
        tap("day1")
        let search = app.textFields["Search all entries"]
        search.tap()
        search.typeText("idea")
        tap("First idea today")
        tap("Delete entry")
        tap("Delete")
        XCTAssertTrue(app.staticTexts["No matches"].waitForExistence(timeout: 4))
    }
    func testForegroundDelivery() {
        tap("Settings")
        let send = app.buttons["Send test in 5 seconds"]
        XCTAssertTrue(send.waitForExistence(timeout: 5))
        if !send.isHittable { app.swipeUp() }
        send.tap()
        let spring = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = spring.alerts.buttons["Allow"].firstMatch
        if allow.waitForExistence(timeout: 4) { allow.tap() }
        XCTAssertTrue(app.staticTexts["Test received by Moonhigh."].waitForExistence(timeout: 15))
    }
    func testSettings() {
        tap("Settings")
        app.textFields.firstMatch.tap()
        app.textFields.firstMatch.typeText("Alex")
        tap("Done")
        tap("Settings")
        XCTAssertEqual(app.textFields.firstMatch.value as? String, "Alex")
    }
}
