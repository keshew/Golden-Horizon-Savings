import XCTest

@MainActor
final class SavingsFlowTests: XCTestCase {
    private let app = XCUIApplication()

    private func tap(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[name].firstMatch
        for _ in 0..<8 {
            if button.waitForExistence(timeout: 1) {
                if button.isHittable && button.isEnabled {
                    button.tap()
                    return
                }
                if button.frame.midY < app.frame.midY {
                    app.swipeDown()
                    continue
                }
            }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.035, dy: 0.77))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.035, dy: 0.22))
            start.press(forDuration: 0.08, thenDragTo: end)
        }
        XCTFail("Missing button \(name)", file: file, line: line)
    }

    private func enter(_ name: String, _ value: String) {
        let field = app.textFields[name].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(value)
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
    }

    private func assertBalance(_ identifier: String, equals amount: String) {
        let field = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        let expected = NSPredicate(format: "exists == true AND label == %@", "$" + amount + ".00")
        let ready = XCTNSPredicateExpectation(predicate: expected, object: field)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 6), .completed)
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testFreshInstallToCompletedGoal() throws {
        continueAfterFailure = false
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        try XCTSkipUnless(app.staticTexts["Imagine Your Future"].waitForExistence(timeout: 6),
                          "This flow requires a fresh app container.")
        capture("Introduction")
        tap("Continue")
        XCTAssertTrue(app.staticTexts["Make Every Step Count"].waitForExistence(timeout: 3))
        tap("Continue")
        tap("Get Started")
        XCTAssertTrue(app.buttons["Create a goal"].waitForExistence(timeout: 5))
        capture("Overview")
        tap("Create a goal")
        enter("goal.name", "Alpine trip")
        enter("amount.Target amount", "100")
        tap("goal.save")
        tap("Goals")
        tap("goal.Alpine trip")
        assertBalance("balance.goal", equals: "0")
        capture("Goal")
        tap("Deposit")
        enter("amount.Deposit", "60")
        tap("entry.save")
        assertBalance("balance.goal", equals: "60")
        tap("Withdraw")
        enter("amount.Withdrawal", "70")
        XCTAssertFalse(app.buttons["entry.save"].isEnabled)
        tap("quick.10")
        XCTAssertTrue(app.buttons["entry.save"].firstMatch.isEnabled)
        tap("entry.save")
        assertBalance("balance.goal", equals: "50")
        app.terminate()
        app.launch()
        assertBalance("balance.total", equals: "50")
        capture("Restored balance")
        tap("activity.Withdrawal")
        tap("quick.25")
        tap("entry.save")
        assertBalance("balance.total", equals: "35")
        tap("activity.Withdrawal")
        tap("Delete entry")
        tap("Confirm deletion")
        assertBalance("balance.total", equals: "60")
        tap("Insights")
        tap("1M")
        capture("Insights")
        tap("Goals")
        tap("goal.Alpine trip")
        tap("Deposit")
        tap("quick.50")
        tap("entry.save")
        XCTAssertTrue(app.staticTexts["Goal completed"].firstMatch.waitForExistence(timeout: 5))
        capture("Completed")
        tap("Continue")
        tap("Compare")
        XCTAssertTrue(app.staticTexts["Compare two plans"].waitForExistence(timeout: 3))
        capture("Forecast")
        tap("Close")
        archiveAndRestore()
        tap("goal.Alpine trip")
        tap("Duplicate goal")
        tap("goal.save")
        XCTAssertTrue(app.staticTexts["Alpine trip (copy)"].firstMatch.waitForExistence(timeout: 4))
        tap("Delete goal")
        tap("Delete permanently")
        tap("Profile")
        checkPreferences()
        tap("Reset all data")
        tap("Erase everything")
        XCTAssertTrue(app.staticTexts["Imagine Your Future"].waitForExistence(timeout: 6))
    }

    private func archiveAndRestore() {
        tap("Archive goal")
        tap("goal.Alpine trip")
        tap("Restore goal")
    }

    private func checkPreferences() {
        tap("Daylight")
        capture("Profile")
        tap("Savings reminders")
        XCTAssertTrue(app.switches.firstMatch.waitForExistence(timeout: 5))
        tap("Close")
        tap("Midnight")
    }
}
