import XCTest

final class CardReplicaUITests: XCTestCase {

    /// CI 模拟器在负载下 launch 可能需要数十秒，5 秒的固定等待会误报。
    private let uiTimeout: TimeInterval = 30
    /// 只用于「有则截图、无则跳过」的可选用例（搜索框、标签筛选）。
    private let optionalTimeout: TimeInterval = 10

    @MainActor
    private func launch(seeded: Bool = false, confirmFlow: Bool = false, persistentStoreDir: String? = nil, manualAdjust: Bool = false) -> XCUIApplication {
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
        if manualAdjust {
            app.launchArguments.append("-uiTestManualAdjust")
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
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(app.staticTexts.matching(identifier: "王建国").count, 0)
    }

    // T02 — Enter scanner from the card holder.
    @MainActor
    func testScanEntryNavigatesAndBack() {
        let app = launch()
        let scanEntry = app.buttons["scanEntry"]
        XCTAssertTrue(scanEntry.waitForExistence(timeout: uiTimeout))
        scanEntry.tap()
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: uiTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
    }

    // T05（入口）— 扫描页提供相册导入与拍照入口；系统相册选择器本身留人工。
    @MainActor
    func testScanEntryShowsImportEntry() {
        let app = launch()
        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.descendants(matching: .any)["importButton"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.descendants(matching: .any)["captureButton"].exists)
    }

    // T12 (seeded) — a saved card appears in the holder.
    @MainActor
    func testSeededCardAppearsInHolder() {
        let app = launch(seeded: true)
        XCTAssertTrue(app.staticTexts["王建国"].waitForExistence(timeout: uiTimeout))
        let companyText = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "华诚科技")
        ).firstMatch
        XCTAssertTrue(companyText.waitForExistence(timeout: uiTimeout))
    }

    // T13 — Detail shows all saved fields.
    @MainActor
    func testCardDetailShowsAllFields() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailName"].waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(app.descendants(matching: .any)["detailName"].label, "王建国")
        XCTAssertEqual(app.descendants(matching: .any)["detailCompany"].label, "华诚科技")
        XCTAssertEqual(app.descendants(matching: .any)["detailEmail"].label, "wang.jianguo@huacheng-tech.example.com")
    }

    // T19（入口）— 详情页提供导出入口；系统文件保存界面本身留人工（M17）。
    @MainActor
    func testDetailShowsExportEntry() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        row.tap()
        XCTAssertTrue(app.buttons["exportCard"].waitForExistence(timeout: uiTimeout))
    }

    // T17 — Delete removes the card from the list.
    @MainActor
    func testDeleteCardRemovesFromList() {
        let app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        row.tap()

        let deleteButton = app.buttons["deleteCard"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: uiTimeout))
        deleteButton.tap()

        // The toolbar delete button also carries the label "删除"; scope to the
        // confirmation dialog (action sheet on iPhone) to avoid ambiguity.
        let confirm = app.sheets.buttons["删除"]
        XCTAssertTrue(confirm.waitForExistence(timeout: uiTimeout))
        confirm.tap()

        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(app.staticTexts["王建国"].waitForExistence(timeout: 2))
    }

    // T11 (confirm flow) — review → save lands the confirmed card in the holder.
    @MainActor
    func testConfirmFlowSavesCardToHolder() {
        let app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        // Enter the scan page; the test injection pushes the confirm page there.
        app.buttons["scanEntry"].tap()
        let saveButton = app.buttons["confirmSave"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.navigationBars["确认名片信息"].exists)

        // Confirm the extracted name is shown in the editable field.
        let nameField = app.textFields["confirm_name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: uiTimeout))

        // Save → both pushed pages pop → the card appears in the holder.
        saveButton.tap()
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.navigationBars["名片夹"].exists)
    }

    // T11 (confirm flow) — cancel discards the extraction, nothing is saved.
    @MainActor
    func testConfirmFlowCancelDiscardsNothing() {
        let app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        app.buttons["scanEntry"].tap()
        let cancelButton = app.buttons["confirmCancel"]
        XCTAssertTrue(cancelButton.waitForExistence(timeout: uiTimeout))

        cancelButton.tap()
        // Back on the scan entry page; the holder is still empty.
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(app.buttons["cardRow_王建国"].exists)
    }

    // T18 — 保存 → 杀进程 → 重开，名片仍在。
    @MainActor
    func testPersistenceAcrossRelaunch() {
        let dir = tempStoreDir()
        let app = launch(confirmFlow: true, persistentStoreDir: dir)
        app.buttons["scanEntry"].tap()

        let saveButton = app.buttons["confirmSave"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: uiTimeout))
        saveButton.tap()
        XCTAssertTrue(app.buttons["cardRow_王建国"].waitForExistence(timeout: uiTimeout))
        app.terminate()

        let relaunched = launch(persistentStoreDir: dir)
        XCTAssertTrue(relaunched.buttons["cardRow_王建国"].waitForExistence(timeout: uiTimeout))
    }

    // 截图采集（仅供人工界面验收，CI 导出 ui-screenshots artifact）。
    @MainActor
    func testCaptureScreenshotsForReview() {
        var app = launch()
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("01-card-holder-empty", app)

        app = launch(seeded: true)
        XCTAssertTrue(app.buttons["cardRow_王建国"].firstMatch.waitForExistence(timeout: uiTimeout))
        attachScreenshot("02-card-holder-seeded", app)

        let searchField = app.searchFields.firstMatch
        if searchField.waitForExistence(timeout: optionalTimeout) {
            searchField.tap()
            searchField.typeText("王建国")
            attachScreenshot("03-card-holder-search", app)
        }

        app = launch(seeded: true)
        XCTAssertTrue(app.buttons["cardRow_王建国"].firstMatch.waitForExistence(timeout: uiTimeout))
        let chip = app.buttons["tagFilter_客户"].firstMatch
        if chip.waitForExistence(timeout: optionalTimeout) {
            chip.tap()
            attachScreenshot("04-card-holder-tag-filter", app)
        }

        app = launch(seeded: true)
        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailName"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("05-card-detail", app)

        app.buttons["editCard"].tap()
        XCTAssertTrue(app.textFields["editName"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("06-card-detail-edit", app)

        app.buttons["saveCard"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailName"].waitForExistence(timeout: uiTimeout))
        app.buttons["deleteCard"].tap()
        if app.sheets.buttons["删除"].waitForExistence(timeout: 3) {
            attachScreenshot("07-card-detail-delete-confirm", app)
            app.sheets.buttons["取消"].tap()
        }

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["cardRow_王建国"].firstMatch.waitForExistence(timeout: uiTimeout))
        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.navigationBars["扫描名片"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("08-scan-entry", app)

        app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.buttons["confirmSave"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("09-scan-confirm", app)

        app.buttons["showRawOCR"].tap()
        XCTAssertTrue(app.navigationBars["识别结果"].waitForExistence(timeout: uiTimeout))
        attachScreenshot("10-raw-ocr", app)
    }

    // 端到端用户旅程：空态 → 扫描保存 → 详情 → 编辑 → 标签 → 导出入口 → 删除 → 空态
    @MainActor
    func testFullUserJourney() {
        let dir = tempStoreDir()
        let app = launch(confirmFlow: true, persistentStoreDir: dir)

        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))

        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.buttons["confirmSave"].waitForExistence(timeout: uiTimeout))
        app.buttons["confirmSave"].tap()

        let row = app.buttons["cardRow_王建国"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailName"].waitForExistence(timeout: uiTimeout))

        app.buttons["editCard"].tap()
        let companyField = app.textFields["editCompany"]
        XCTAssertTrue(companyField.waitForExistence(timeout: uiTimeout))
        companyField.tap()
        companyField.typeText("X")
        app.buttons["saveCard"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["detailCompany"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.descendants(matching: .any)["detailCompany"].label.contains("X"))

        let tagField = app.textFields["newTagField"]
        XCTAssertTrue(tagField.waitForExistence(timeout: uiTimeout))
        tagField.tap()
        tagField.typeText("TestTag")
        app.buttons["addTagButton"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["tag_TestTag"].waitForExistence(timeout: uiTimeout))

        XCTAssertTrue(app.buttons["exportCard"].exists)

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["cardRow_王建国"].firstMatch.waitForExistence(timeout: uiTimeout))

        app.buttons["cardRow_王建国"].firstMatch.tap()
        XCTAssertTrue(app.buttons["deleteCard"].waitForExistence(timeout: uiTimeout))
        app.buttons["deleteCard"].tap()
        let confirm = app.sheets.buttons["删除"]
        XCTAssertTrue(confirm.waitForExistence(timeout: uiTimeout))
        confirm.tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
    }

    // T11 (manual entry) — 加号手动输入 → 填写 → 保存 → 列表可见（评审一5）。
    @MainActor
    func testManualEntryCreatesCard() {
        let app = launch(persistentStoreDir: tempStoreDir())
        let manualEntry = app.buttons["manualEntry"]
        XCTAssertTrue(manualEntry.waitForExistence(timeout: uiTimeout))
        manualEntry.tap()

        XCTAssertTrue(app.navigationBars["确认名片信息"].waitForExistence(timeout: uiTimeout))
        // Blank mode: no OCR section for a card that was never scanned.
        XCTAssertFalse(app.buttons["showRawOCR"].exists)

        let nameField = app.textFields["confirm_name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: uiTimeout))
        nameField.tap()
        nameField.typeText("ManualTest")

        let saveButton = app.buttons["confirmSave"]
        saveButton.tap()

        XCTAssertTrue(app.buttons["cardRow_ManualTest"].firstMatch.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.navigationBars["名片夹"].exists)
    }

    // 区域调整入口（评审一4）：确认页对已检测到区域的图片提供调整按钮。
    @MainActor
    func testConfirmPageShowsRegionAdjustEntry() {
        let app = launch(confirmFlow: true, persistentStoreDir: tempStoreDir())
        app.buttons["scanEntry"].tap()
        XCTAssertTrue(app.buttons["confirmSave"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.buttons["adjustRegion"].exists)
    }

    @MainActor
    private func attachScreenshot(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
