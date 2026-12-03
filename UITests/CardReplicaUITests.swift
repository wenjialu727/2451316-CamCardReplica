import XCTest

final class CardReplicaUITests: XCTestCase {

    /// CI 模拟器在负载下 launch 可能需要数十秒，5 秒的固定等待会误报。
    private let uiTimeout: TimeInterval = 30

    @MainActor
    private func launch(
        seeded: Bool = false,
        arguments: [String] = [],
        environment: [String: String] = [:]
    ) -> XCUIApplication {
        let app = XCUIApplication()
        if seeded {
            app.launchArguments.append("-uiTestSeededCards")
        }
        app.launchArguments.append(contentsOf: arguments)
        for (key, value) in environment {
            app.launchEnvironment[key] = value
        }
        app.launch()
        return app
    }

    /// Resolves the toolbar "add" menu, tolerating identifier/label exposure.
    @MainActor
    private func addCardButton(_ app: XCUIApplication) -> XCUIElement {
        let byID = app.descendants(matching: .any)
            .matching(identifier: "addCardButton")
            .firstMatch
        if byID.exists {
            return byID
        }
        return app.buttons["添加"]
    }

    /// Opens the toolbar "add" menu (scan + manual entry).
    @MainActor
    private func openAddMenu(_ app: XCUIApplication) {
        let add = addCardButton(app)
        XCTAssertTrue(add.waitForExistence(timeout: uiTimeout), "missing addCardButton")
        add.tap()
    }

    /// Taps a menu item by identifier, falling back to its visible label
    /// because SwiftUI menus do not always propagate accessibility identifiers.
    @MainActor
    private func tapMenuItem(_ app: XCUIApplication, identifier: String, label: String) {
        // Identifier first. Neither a label-only query nor firstMatch is safe
        // here: the presented menu can expose more than one element carrying the
        // item title, and the toolbar Menu button itself may match as well. So
        // scan every match and tap the one that is actually hittable.
        for query in [app.buttons.matching(identifier: identifier),
                      app.buttons.matching(identifier: label),
                      app.menuItems.matching(identifier: label)] {
            if query.firstMatch.waitForExistence(timeout: 5),
               let target = hittableElement(in: query) {
                target.tap()
                return
            }
        }
        XCTFail("missing menu item \(identifier) / \(label)")
    }

    /// First existing and hittable element of a query, in hierarchy order.
    @MainActor
    private func hittableElement(in query: XCUIElementQuery) -> XCUIElement? {
        for element in query.allElementsBoundByIndex where element.exists && element.isHittable {
            return element
        }
        return nil
    }

    /// Opens the scanner entry from the toolbar "add" menu.
    @MainActor
    private func openScanEntry(_ app: XCUIApplication) {
        openAddMenu(app)
        tapMenuItem(app, identifier: "scanEntry", label: "扫描名片")
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
    }

    /// Stubbed import → confirm quad → confirmation page (T11/T12 prelude).
    @MainActor
    private func reachConfirmation(_ app: XCUIApplication) {
        openScanEntry(app)
        app.buttons["importButton"].tap()
        let confirmQuad = app.buttons["confirmQuadButton"]
        XCTAssertTrue(confirmQuad.waitForExistence(timeout: uiTimeout))
        confirmQuad.tap()
        XCTAssertTrue(app.staticTexts["correctedNotice"].waitForExistence(timeout: uiTimeout))
    }

    /// Taps a holder row and waits for the detail page (T13 prelude).
    @MainActor
    private func openDetail(_ app: XCUIApplication, name: String) {
        let row = app.descendants(matching: .any)
            .matching(identifier: "cardRow_\(name)")
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout), "missing cardRow_\(name)")
        row.tap()
        XCTAssertTrue(app.staticTexts["detailField_name"].waitForExistence(timeout: uiTimeout))
    }

    // T01 — First launch shows the correct empty state and scan entry.
    @MainActor
    func testFirstLaunchShowsEmptyState() {
        let app = launch()
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(addCardButton(app).waitForExistence(timeout: uiTimeout))
        let emptyScan = app.descendants(matching: .any)
            .matching(identifier: "emptyStateScanButton")
            .firstMatch
        XCTAssertTrue(
            emptyScan.waitForExistence(timeout: uiTimeout),
            "empty-state scan entry not found; hierarchy:\n\(app.debugDescription)"
        )
    }

    // T02 — Enter the scanner entry page and return.
    @MainActor
    func testScanEntryNavigatesAndBack() {
        let app = launch()
        openScanEntry(app)
        XCTAssertTrue(app.buttons["importButton"].exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
    }

    // T03 — Denied permission shows the settings guidance, cancel returns.
    @MainActor
    func testCameraPermissionDeniedShowsSettingsGuidance() {
        let app = launch(arguments: ["-uiTestCameraDenied"])
        openScanEntry(app)
        app.buttons["captureButton"].tap()

        XCTAssertTrue(app.buttons["openSettingsButton"].waitForExistence(timeout: uiTimeout))
        let deniedText = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", "相机权限被拒绝"))
            .firstMatch
        XCTAssertTrue(deniedText.exists)

        app.buttons["cancelCapture"].tap()
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
    }

    // T04 — Fake camera: shutter → use photo → draft → retake back to entry.
    @MainActor
    func testCapturedPhotoReachesDraftAndReturns() {
        let app = launch(arguments: ["-uiTestFakeCamera"])
        openScanEntry(app)
        app.buttons["captureButton"].tap()

        let shutter = app.buttons["shutterButton"]
        XCTAssertTrue(shutter.waitForExistence(timeout: uiTimeout))
        shutter.tap()

        let usePhoto = app.buttons["usePhotoButton"]
        XCTAssertTrue(usePhoto.waitForExistence(timeout: uiTimeout))
        usePhoto.tap()

        XCTAssertTrue(app.staticTexts["draftNotice"].waitForExistence(timeout: uiTimeout))
        app.buttons["retakeButton"].tap()
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
    }

    // T05 — Stubbed library import reaches the draft screen and returns.
    @MainActor
    func testStubbedImportReachesDraftAndReturns() {
        let app = launch(arguments: ["-uiTestStubImport"])
        openScanEntry(app)
        app.buttons["importButton"].tap()

        XCTAssertTrue(app.staticTexts["draftNotice"].waitForExistence(timeout: uiTimeout))
        app.buttons["retakeButton"].tap()
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
    }

    // T20a — Cancel after capture leaves no stale review state behind.
    @MainActor
    func testCancelAfterCaptureLeavesNoResidualState() {
        let app = launch(arguments: ["-uiTestFakeCamera"])
        openScanEntry(app)
        app.buttons["captureButton"].tap()

        let shutter = app.buttons["shutterButton"]
        XCTAssertTrue(shutter.waitForExistence(timeout: uiTimeout))
        shutter.tap()
        XCTAssertTrue(app.buttons["usePhotoButton"].waitForExistence(timeout: uiTimeout))

        app.buttons["cancelCapture"].tap()
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))

        app.buttons["captureButton"].tap()
        XCTAssertTrue(app.buttons["shutterButton"].waitForExistence(timeout: uiTimeout))
    }

    // T06 — Detected quad shows the overlay and confirm reaches the corrected view.
    @MainActor
    func testDetectedQuadShowsOverlayAndCorrects() {
        let app = launch(arguments: ["-uiTestFakeCamera", "-uiTestDetectedQuad"])
        openScanEntry(app)
        app.buttons["captureButton"].tap()

        let shutter = app.buttons["shutterButton"]
        XCTAssertTrue(shutter.waitForExistence(timeout: uiTimeout))
        shutter.tap()
        let usePhoto = app.buttons["usePhotoButton"]
        XCTAssertTrue(usePhoto.waitForExistence(timeout: uiTimeout))
        usePhoto.tap()

        let detected = app.staticTexts
            .matching(NSPredicate(format: "label == %@", "已检测到名片区域"))
            .firstMatch
        XCTAssertTrue(detected.waitForExistence(timeout: uiTimeout))
        let overlay = app.descendants(matching: .any)
            .matching(identifier: "quadOverlay")
            .firstMatch
        XCTAssertTrue(overlay.waitForExistence(timeout: uiTimeout))

        app.buttons["confirmQuadButton"].tap()
        XCTAssertTrue(app.staticTexts["correctedNotice"].waitForExistence(timeout: uiTimeout))
    }

    // T06b — Detection miss falls back to the whole image and still corrects.
    @MainActor
    func testDetectionMissContinuesWithWholeImage() {
        let app = launch(arguments: ["-uiTestStubImport", "-uiTestDetectionMiss"])
        openScanEntry(app)
        app.buttons["importButton"].tap()

        let missed = app.staticTexts
            .matching(NSPredicate(format: "label == %@", "未检测到名片区域"))
            .firstMatch
        XCTAssertTrue(missed.waitForExistence(timeout: uiTimeout))
        let overlay = app.descendants(matching: .any)
            .matching(identifier: "quadOverlay")
            .firstMatch
        XCTAssertFalse(overlay.exists)

        app.buttons["confirmQuadButton"].tap()
        XCTAssertTrue(app.staticTexts["correctedNotice"].waitForExistence(timeout: uiTimeout))
    }

    // T20b — Cancelling quad adjustment keeps the detected quad on the draft.
    @MainActor
    func testCancelQuadAdjustKeepsDetectedQuad() {
        let app = launch(arguments: ["-uiTestStubImport", "-uiTestDetectedQuad"])
        openScanEntry(app)
        app.buttons["importButton"].tap()

        let detected = app.staticTexts
            .matching(NSPredicate(format: "label == %@", "已检测到名片区域"))
            .firstMatch
        XCTAssertTrue(detected.waitForExistence(timeout: uiTimeout))

        app.buttons["adjustQuadButton"].tap()
        let handles = [
            "quadHandleTopLeft",
            "quadHandleTopRight",
            "quadHandleBottomLeft",
            "quadHandleBottomRight",
        ]
        for identifier in handles {
            let handle = app.descendants(matching: .any)
                .matching(identifier: identifier)
                .firstMatch
            XCTAssertTrue(handle.waitForExistence(timeout: uiTimeout), "missing \(identifier)")
        }

        app.buttons["cancelQuadButton"].tap()

        let detectedAgain = app.staticTexts
            .matching(NSPredicate(format: "label == %@", "已检测到名片区域"))
            .firstMatch
        XCTAssertTrue(detectedAgain.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(
            app.descendants(matching: .any).matching(identifier: "quadOverlay").firstMatch.exists
        )
    }

    // T11 — The confirmation page prefills every field from the extraction and
    // allows saving.
    @MainActor
    func testConfirmFieldsPrefillFromExtraction() {
        let app = launch(arguments: ["-uiTestStubImport", "-uiTestDetectedQuad", "-uiTestEmptyStore"])
        reachConfirmation(app)

        let name = app.textFields["confirmField_name"]
        XCTAssertTrue(name.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(name.value as? String, "王建国")
        XCTAssertEqual(app.textFields["confirmField_company"].value as? String, "华诚科技")
        XCTAssertEqual(app.textFields["confirmField_mobile"].value as? String, "13800001234")

        let save = app.buttons["confirmSave"]
        XCTAssertTrue(save.exists)
        XCTAssertTrue(save.isEnabled)
    }

    // T12 — A manual correction is persisted and the saved card appears in the
    // holder immediately.
    @MainActor
    func testManualCorrectionAndSaveAppearsInHolder() {
        let app = launch(arguments: ["-uiTestStubImport", "-uiTestDetectedQuad", "-uiTestEmptyStore"])
        reachConfirmation(app)

        let jobTitle = app.textFields["confirmField_jobTitle"]
        XCTAssertTrue(jobTitle.waitForExistence(timeout: uiTimeout))
        jobTitle.tap()
        app.typeText("CTO")

        app.buttons["confirmSave"].tap()

        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        let summary = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", "CTO · 华诚科技"))
            .firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: uiTimeout))
        let row = app.descendants(matching: .any)
            .matching(identifier: "cardRow_王建国")
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
    }

    // T13 — The detail page shows every field of the seeded card.
    @MainActor
    func testDetailShowsAllFields() {
        let app = launch(seeded: true)
        openDetail(app, name: "王建国")

        XCTAssertEqual(app.staticTexts["detailField_name"].label, "王建国")
        XCTAssertEqual(app.staticTexts["detailField_company"].label, "华诚科技")
        XCTAssertEqual(app.staticTexts["detailField_jobTitle"].label, "技术总监")
        XCTAssertEqual(app.staticTexts["detailField_mobile"].label, "+86-138-0000-1234")
        XCTAssertEqual(
            app.staticTexts["detailField_email"].label,
            "wang.jianguo@huacheng-tech.example.com"
        )
        XCTAssertEqual(
            app.staticTexts["detailField_address"].label,
            "上海市浦东新区世纪大道1000号"
        )
        XCTAssertEqual(
            app.staticTexts["detailField_notes"].label,
            "2026 移动计算会议认识"
        )
    }

    // T14 — A manual edit is persisted and still there after reopening.
    @MainActor
    func testEditPersistsAndReopens() {
        let app = launch(seeded: true)
        openDetail(app, name: "王建国")

        app.buttons["detailEditButton"].tap()
        let department = app.textFields["editField_department"]
        XCTAssertTrue(department.waitForExistence(timeout: uiTimeout))
        department.tap()
        app.typeText("R&D")
        app.buttons["editSaveButton"].tap()

        let departmentValue = app.staticTexts["detailField_department"]
        XCTAssertTrue(departmentValue.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(departmentValue.label, "R&D")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        openDetail(app, name: "王建国")
        XCTAssertEqual(app.staticTexts["detailField_department"].label, "R&D")
    }

    // T15 — Search matches by company and by name.
    @MainActor
    func testSearchFindsByNameAndCompany() {
        let app = launch(seeded: true)
        app.buttons["searchEntry"].tap()

        let field = app.textFields["searchField"]
        XCTAssertTrue(field.waitForExistence(timeout: uiTimeout))
        field.tap()
        field.typeText("Bluepeak")

        let sarah = app.descendants(matching: .any)
            .matching(identifier: "searchResult_Sarah Johnson")
            .firstMatch
        XCTAssertTrue(sarah.waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(
            app.descendants(matching: .any).matching(identifier: "searchResult_王建国").firstMatch.exists
        )
        XCTAssertFalse(
            app.descendants(matching: .any).matching(identifier: "cardRow_王建国").firstMatch.exists
        )

        app.buttons["clearSearchButton"].tap()
        field.tap()
        field.typeText("Sarah")
        XCTAssertTrue(sarah.waitForExistence(timeout: uiTimeout))
    }

    // T16 — A tag chip filters the result list, tapping again clears it.
    @MainActor
    func testTagChipFiltersList() {
        let app = launch(seeded: true)
        app.buttons["searchEntry"].tap()

        let chip = app.buttons["tagChip_客户"]
        XCTAssertTrue(chip.waitForExistence(timeout: uiTimeout))
        chip.tap()

        let wang = app.descendants(matching: .any)
            .matching(identifier: "searchResult_王建国")
            .firstMatch
        XCTAssertTrue(wang.waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(
            app.descendants(matching: .any).matching(identifier: "searchResult_罗敏").firstMatch.exists
        )

        chip.tap()
        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "searchResult_罗敏")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )
    }

    // T17 — Deleting from the detail page removes the card from the holder.
    @MainActor
    func testDeleteRemovesCardFromHolder() {
        let app = launch(seeded: true)
        openDetail(app, name: "罗敏")

        app.buttons["detailDeleteButton"].tap()
        let confirm = app.buttons["deleteConfirmButton"]
        if confirm.waitForExistence(timeout: 5) {
            confirm.tap()
        } else {
            app.alerts.buttons["删除"].tap()
        }

        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(
            app.descendants(matching: .any).matching(identifier: "cardRow_罗敏").firstMatch.exists
        )
        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "cardRow_王建国")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )
    }

    // T18 — A manually created card survives a full relaunch (persistence).
    @MainActor
    func testPersistedCardSurvivesRelaunch() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("uitest-\(UUID().uuidString)")
        let environment = ["UITEST_STORE_DIR": directory.path]
        let arguments = ["-uiTestPersistentStore"]

        let app = launch(arguments: arguments, environment: environment)
        openAddMenu(app)
        tapMenuItem(app, identifier: "manualEntryButton", label: "手动输入")

        let name = app.textFields["editorField_name"]
        XCTAssertTrue(name.waitForExistence(timeout: uiTimeout))
        name.tap()
        app.typeText("持久卡")
        let company = app.textFields["editorField_company"]
        company.tap()
        app.typeText("测试公司")
        app.buttons["editorSaveButton"].tap()

        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "cardRow_持久卡")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )

        app.terminate()

        let relaunched = launch(arguments: arguments, environment: environment)
        XCTAssertTrue(
            relaunched.descendants(matching: .any)
                .matching(identifier: "cardRow_持久卡")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )
        XCTAssertFalse(
            relaunched.descendants(matching: .any)
                .matching(identifier: "cardRow_王建国")
                .firstMatch
                .exists
        )
    }

    // T19 — The export sheet renders the shared VCF text for all cards.
    @MainActor
    func testExportProducesVCardText() {
        let app = launch(seeded: true)
        app.buttons["exportButton"].tap()

        let count = app.staticTexts["exportCount"]
        XCTAssertTrue(count.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(count.label, "共 3 张")

        let text = app.descendants(matching: .any)
            .matching(identifier: "exportText")
            .firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(text.label.contains("BEGIN:VCARD"))
        XCTAssertTrue(text.label.contains("FN:王建国"))
        XCTAssertTrue(text.label.contains("TEL;TYPE=CELL:+86-138-0000-1234"))

        app.buttons["exportCloseButton"].tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
    }

    // R8.2 — A detected rotation surfaces as the "已自动旋转 90°" marker.
    @MainActor
    func testConfirmShowsAutoRotatedMarker() {
        let app = launch(arguments: [
            "-uiTestStubImport",
            "-uiTestDetectedQuad",
            "-uiTestOrientationRotated",
        ])
        reachConfirmation(app)

        let marker = app.staticTexts["autoRotatedMarker"]
        XCTAssertTrue(marker.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(marker.label.contains("90"))
    }

    // R8.2 — Without a rotation signal the marker must not render at all.
    @MainActor
    func testConfirmHidesMarkerWithoutRotation() {
        let app = launch(arguments: ["-uiTestStubImport", "-uiTestDetectedQuad"])
        reachConfirmation(app)

        XCTAssertFalse(app.staticTexts["autoRotatedMarker"].exists)
    }

    // MARK: - R11 recordable full journey

    /// Captures a keep-alive screenshot so the recorded video has per-step
    /// landmarks in the xcresult attachments.
    @MainActor
    private func attach(_ name: String, _ app: XCUIApplication) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    /// Best-effort keyboard dismissal: tap the navigation bar so the focused
    /// field resigns, then the Return key if a keyboard is still up. Deliberately
    /// never asserts that the keyboard is gone — the recording run must keep
    /// moving even when a field insists on keeping focus.
    @MainActor
    private func dismissKeyboard(_ app: XCUIApplication) {
        guard app.keyboards.count > 0 else { return }
        app.navigationBars.element(boundBy: 0).tap()
        if app.keyboards.count > 0 {
            let returnKey = app.keyboards.buttons["Return"]
            if returnKey.exists && returnKey.isHittable {
                returnKey.tap()
            }
        }
    }

    // R11 — One continuous, recordable end-to-end walkthrough of the real user
    // path. Skipped in the normal suite; the dedicated CI recording step runs
    // only this case with UI_RECORDING=1 (xcrun simctl io booted recordVideo)
    // so the artifact is a single unbroken video for inspection / defense.
    @MainActor
    func testFullJourneyForRecording() throws {
        guard ProcessInfo.processInfo.environment["UI_RECORDING"] == "1" else {
            throw XCTSkip("recorded only in the dedicated CI step")
        }
        let app = launch(
            arguments: ["-uiTestEmptyStore", "-uiTestStubImport", "-uiTestDetectedQuad"],
            environment: ["UI_RECORDING": "1"]
        )

        // Step 01 — launch on an empty holder.
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        attach("step-01-empty", app)
        sleep(1)

        // Step 02 — add menu → scan entry → stubbed import reaches the draft.
        openAddMenu(app)
        tapMenuItem(app, identifier: "scanEntry", label: "扫描名片")
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
        app.buttons["importButton"].tap()
        XCTAssertTrue(app.staticTexts["draftNotice"].waitForExistence(timeout: uiTimeout))
        attach("step-02-draft", app)
        sleep(1)

        // Step 03 — detected quad → corner adjust page → confirmation scene.
        let detected = app.staticTexts
            .matching(NSPredicate(format: "label == %@", "已检测到名片区域"))
            .firstMatch
        XCTAssertTrue(detected.waitForExistence(timeout: uiTimeout))
        app.buttons["adjustQuadButton"].tap()
        let handle = app.descendants(matching: .any)
            .matching(identifier: "quadHandleTopLeft")
            .firstMatch
        XCTAssertTrue(handle.waitForExistence(timeout: uiTimeout))
        app.buttons["confirmQuadButton"].tap()
        XCTAssertTrue(detected.waitForExistence(timeout: uiTimeout))
        app.buttons["confirmQuadButton"].tap()
        XCTAssertTrue(app.staticTexts["correctedNotice"].waitForExistence(timeout: uiTimeout))
        attach("step-03-quad-adjust", app)
        sleep(1)

        // Step 04 — confirmation page: assert the three prefilled rows, then
        // manually set the job title.
        XCTAssertEqual(app.textFields["confirmField_name"].value as? String, "王建国")
        XCTAssertEqual(app.textFields["confirmField_company"].value as? String, "华诚科技")
        XCTAssertEqual(app.textFields["confirmField_mobile"].value as? String, "13800001234")
        let jobTitle = app.textFields["confirmField_jobTitle"]
        XCTAssertTrue(jobTitle.waitForExistence(timeout: uiTimeout))
        jobTitle.tap()
        app.typeText("CTO")
        attach("step-04-confirm", app)
        sleep(1)

        // Step 05 — save returns to the holder with the corrected card.
        app.buttons["confirmSave"].tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        let row = app.descendants(matching: .any)
            .matching(identifier: "cardRow_王建国")
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: uiTimeout))
        let summary = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", "CTO · 华诚科技"))
            .firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: uiTimeout))
        attach("step-05-saved", app)
        sleep(1)

        // Step 06 — detail page: assert mobile, add tag 客户, edit department R&D.
        openDetail(app, name: "王建国")
        XCTAssertTrue(app.staticTexts["detailField_mobile"].waitForExistence(timeout: uiTimeout))
        let tagInput = app.textFields["tagInput"]
        XCTAssertTrue(tagInput.waitForExistence(timeout: uiTimeout))
        tagInput.tap()
        app.typeText("客户")
        app.buttons["addTagButton"].tap()
        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "detailTag_客户")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )
        // The tag field left the keyboard up; it swallowed the tap on the
        // toolbar edit button and that is where the recording run died.
        dismissKeyboard(app)

        app.buttons["detailEditButton"].tap()
        let department = app.textFields["editField_department"]
        XCTAssertTrue(department.waitForExistence(timeout: uiTimeout))
        department.tap()
        app.typeText("R&D")
        dismissKeyboard(app)

        // Tap save only once it is really hittable (poll ~2 s, 0.2 s apart).
        let editSave = app.buttons["editSaveButton"]
        var saveIsTappable = false
        for _ in 0..<10 {
            if editSave.exists && editSave.isHittable {
                saveIsTappable = true
                break
            }
            Thread.sleep(forTimeInterval: 0.2)
        }
        if saveIsTappable {
            editSave.tap()
        } else {
            XCTFail("editSaveButton never became hittable")
        }

        // Leaving the edit screen is the real success signal: the toolbar edit
        // and delete buttons only exist in read-only mode.
        let editExited = app.buttons["detailEditButton"]
        if !editExited.waitForExistence(timeout: 3) {
            for _ in 0..<2 {
                if editSave.exists {
                    editSave.tap()
                }
                if editExited.waitForExistence(timeout: 3) {
                    break
                }
            }
        }
        XCTAssertTrue(
            editExited.waitForExistence(timeout: uiTimeout),
            "edit screen did not close after saving"
        )

        let departmentValue = app.staticTexts["detailField_department"]
        XCTAssertTrue(departmentValue.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(departmentValue.label, "R&D")
        attach("step-06-detail-edit", app)
        sleep(1)

        // Step 07 — back to list → search: Sarah no hit, 王 hit, tag chip 客户 filters.
        dismissKeyboard(app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        app.buttons["searchEntry"].tap()
        let searchField = app.textFields["searchField"]
        XCTAssertTrue(searchField.waitForExistence(timeout: uiTimeout))
        searchField.tap()
        searchField.typeText("Sarah")
        XCTAssertTrue(app.staticTexts["searchEmpty"].waitForExistence(timeout: uiTimeout))
        dismissKeyboard(app)
        app.buttons["clearSearchButton"].tap()
        searchField.tap()
        searchField.typeText("王")
        XCTAssertTrue(
            app.descendants(matching: .any)
                .matching(identifier: "searchResult_王建国")
                .firstMatch
                .waitForExistence(timeout: uiTimeout)
        )
        let chip = app.buttons["tagChip_客户"]
        XCTAssertTrue(chip.waitForExistence(timeout: uiTimeout))
        if !chip.isHittable {
            dismissKeyboard(app)
        }
        XCTAssertTrue(chip.isHittable, "tag chip is not hittable")
        chip.tap()
        attach("step-07-search", app)
        sleep(1)

        // Step 08 — export sheet renders the VCard text for the single card.
        dismissKeyboard(app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        app.buttons["exportButton"].tap()
        let count = app.staticTexts["exportCount"]
        XCTAssertTrue(count.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(count.label, "共 1 张")
        let text = app.descendants(matching: .any)
            .matching(identifier: "exportText")
            .firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(text.label.contains("FN:王建国"))
        attach("step-08-export", app)
        sleep(1)
        app.buttons["exportCloseButton"].tap()
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))

        // Step 09 — delete from detail, holder returns to the empty state.
        openDetail(app, name: "王建国")
        app.buttons["detailDeleteButton"].tap()
        let deleteConfirm = app.buttons["deleteConfirmButton"]
        if deleteConfirm.waitForExistence(timeout: 5) {
            deleteConfirm.tap()
        } else {
            app.alerts.buttons["删除"].tap()
        }
        XCTAssertTrue(app.navigationBars["名片夹"].waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(app.staticTexts["名片夹为空"].waitForExistence(timeout: uiTimeout))
        XCTAssertFalse(
            app.descendants(matching: .any)
                .matching(identifier: "cardRow_王建国")
                .firstMatch
                .exists
        )
        attach("step-09-deleted", app)
        sleep(1)
    }
}
