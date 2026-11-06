import XCTest

final class CardReplicaUITests: XCTestCase {

    @MainActor
    private func launch(seeded: Bool = false, confirmFlow: Bool = false, persistentStoreDir: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if seeded {
            app.launchArguments.append("-uiTestSeededCards")
        }
        if confirmFlow {
            app.launchArguments.append("-uiTestConfirmFlow")
        }
        if let dir = persistentStoreDir {
            app.launchArguments.append("-uiTestPersistentStore")
            app.launchEnvironment["UITEST_STORE_DIR"] = dir
        }
        app.launch()
        return app
    }

    private func tempStoreDir() -> String {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("CardReplicaUITests-\(UUID().uuidString)").path
    }

    // T01 — First launch shows the correct empty state.
    @MainActor
    func testFirstLaunchShowsEmptyState() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: 5))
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

    // T05（入口）— 扫描页提供相册导入与拍照入口；系统相册选择器本身留人工。
    @MainActor
    func testScanEntryShowsImportEntry() {
        let app = launch()
        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["importButton"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["captureButton"].exists)
    }

    // T12 (seeded) — a saved card appears in the holder.
    @MainActor
    func testSeededCardAppearsInHolder() {
        let app = launch(seeded: true)
        XCTAssertTrue(app.staticTexts["王建国"].waitForExistence(timeout: 5))
        let companyText = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "华诚科技")
        ).firstMatch
        XCTAssertTrue(companyText.waitForExistence(timeout: 5))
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

    // T19（入口）— 详情页提供导出入口；系统文件保存界面本身留人工（M17）。
    @MainActor
    func testDetailShowsExportEntry() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.buttons["exportCard"].waitForExistence(timeout: 5))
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

        // The toolbar delete button also carries the label "删除"; scope to the
        // confirmation dialog (action sheet on iPhone) to avoid ambiguity.
        let confirm = app.sheets.buttons["删除"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["王建国"].waitForExistence(timeout: 2))
    }

    // T11 (confirm flow) — review → save lands the confirmed card in the holder.
    @MainActor
    func testConfirmFlowSavesCardToHolder() {
        let app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        // Enter the scan page; the test injection pushes the confirm page there.
        app.buttons["scanEntry"].tap()
        let saveButton = app.buttons["confirmSave"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["确认名片信息"].exists)

        // Confirm the extracted name is shown in the editable field.
        let nameField = app.textFields["confirm_name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))

        // Save → both pushed pages pop → the card appears in the holder.
        saveButton.tap()
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars["名片夹"].exists)
    }

    // T11 (confirm flow) — cancel discards the extraction, nothing is saved.
    @MainActor
    func testConfirmFlowCancelDiscardsNothing() {
        let app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        app.buttons["scanEntry"].tap()
        let cancelButton = app.buttons["confirmCancel"]
        XCTAssertTrue(cancelButton.waitForExistence(timeout: 5))

        cancelButton.tap()
        // Back on the scan entry page; the holder is still empty.
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["cardRow_王建国"].exists)
    }

    // T18 — 保存 → 杀进程 → 重开，名片仍在。
    @MainActor
    func testPersistenceAcrossRelaunch() {
        let dir = tempStoreDir()
        let app = launch(confirmFlow: true, persistentStoreDir: dir)
        app.buttons["scanEntry"].tap()

        let saveButton = app.buttons["confirmSave"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: 5))
        saveButton.tap()
        XCTAssertTrue(app.buttons["cardRow_王建国"].waitForExistence(timeout: 5))
        app.terminate()

        let relaunched = launch(persistentStoreDir: dir)
        XCTAssertTrue(relaunched.buttons["cardRow_王建国"].waitForExistence(timeout: 5))
    }

    // 截图采集（仅供人工界面验收，CI 导出 ui-screenshots artifact；不断言业务逻辑）。
    @MainActor
    func testCaptureScreenshotsForReview() {
        let empty = launch()
        XCTAssertTrue(empty.staticTexts["名片夹为空"].waitForExistence(timeout: 5))
        attachScreenshot("01-card-holder-empty", empty)

        let seeded = launch(seeded: true)
        XCTAssertTrue(seeded.buttons["cardRow_王建国"].firstMatch.waitForExistence(timeout: 5))
        attachScreenshot("02-card-holder-seeded", seeded)

        seeded.buttons["cardRow_王建国"].firstMatch.tap()
        XCTAssertTrue(seeded.descendants(matching: .any)["detailName"].waitForExistence(timeout: 5))
        attachScreenshot("03-card-detail", seeded)

        seeded.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(seeded.buttons["scanEntry"].waitForExistence(timeout: 5))
        seeded.buttons["scanEntry"].tap()
        XCTAssertTrue(seeded.navigationBars["扫描名片"].waitForExistence(timeout: 5))
        attachScreenshot("04-scan-entry", seeded)

        let confirm = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        confirm.buttons["scanEntry"].tap()
        XCTAssertTrue(confirm.buttons["confirmSave"].waitForExistence(timeout: 5))
        attachScreenshot("05-scan-confirm", confirm)
    }

    @MainActor
    private func attachScreenshot(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
