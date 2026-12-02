import XCTest

final class CardReplicaUITests: XCTestCase {

    /// CI 模拟器在负载下 launch 可能需要数十秒，5 秒的固定等待会误报。
    private let uiTimeout: TimeInterval = 30

    @MainActor
    private func launch(seeded: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        if seeded {
            app.launchArguments.append("-uiTestSeededCards")
        }
        app.launch()
        return app
    }

    // T01 — First launch shows the correct empty state and scan entry.
    @MainActor
    func testFirstLaunchShowsEmptyState() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.buttons["scanEntry"].waitForExistence(timeout: uiTimeout))
        let emptyScan = app.descendants(matching: .any)
            .matching(identifier: "emptyStateScanButton")
            .firstMatch
        XCTAssertTrue(
            emptyScan.waitForExistence(timeout: uiTimeout),
            "empty-state scan entry not found; hierarchy:\n\(app.debugDescription)"
        )
    }

    // T02 — Enter the scanner placeholder from the card list and return.
    @MainActor
    func testScanEntryNavigatesAndBack() {
        let app = launch()
        let scanEntry = app.buttons["scanEntry"]
        XCTAssertTrue(scanEntry.waitForExistence(timeout: uiTimeout))
        scanEntry.tap()
        XCTAssertTrue(app.staticTexts["扫描功能在 R2 接入"].waitForExistence(timeout: uiTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
    }
}
