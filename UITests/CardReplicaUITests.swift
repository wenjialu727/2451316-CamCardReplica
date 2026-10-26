import XCTest

final class CardReplicaUITests: XCTestCase {

    @MainActor
    private func launch(seeded: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        if seeded {
            app.launchArguments.append("-uiTestSeededCards")
        }
        app.launch()
        return app
    }

    // T01 — First launch shows the correct empty state.
    @MainActor
    func testFirstLaunchShowsEmptyState() {
        let app = launch()
        XCTAssertTrue(app.otherElements["holderEmptyState"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "王建国").count, 0)
    }

    // T02 — Enter scanner from the card holder.
    @MainActor
    func testScanEntryNavigatesAndBack() {
        let app = launch()
        let scanEntry = app.buttons["scanEntry"]
        XCTAssertTrue(scanEntry.waitForExistence(timeout: 5))
        scanEntry.tap()
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: 5))
    }

    // T12 (seeded) — a saved card appears in the holder.
    @MainActor
    func testSeededCardAppearsInHolder() {
        let app = launch(seeded: true)
        XCTAssertTrue(app.staticTexts["王建国"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["华诚科技"].waitForExistence(timeout: 5))
    }

    // T13 — Detail shows all saved fields.
    @MainActor
    func testCardDetailShowsAllFields() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailName"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.descendants(matching: .any)["detailName"].label, "王建国")
        XCTAssertEqual(app.descendants(matching: .any)["detailCompany"].label, "华诚科技")
        XCTAssertEqual(app.descendants(matching: .any)["detailEmail"].label, "wang.jianguo@huacheng-tech.example.com")
    }

    // T17 — Delete removes the card from the list.
    @MainActor
    func testDeleteCardRemovesFromList() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()

        let deleteButton = app.buttons["deleteCard"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5))
        deleteButton.tap()

        let confirm = app.buttons["删除"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["王建国"].waitForExistence(timeout: 2))
    }
}
