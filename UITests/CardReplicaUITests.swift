import XCTest

final class CardReplicaUITests: XCTestCase {

    /// CI 模拟器在负载下 launch 可能需要数十秒，5 秒的固定等待会误报。
    private let uiTimeout: TimeInterval = 30

    @MainActor
    private func launch(seeded: Bool = false, arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        if seeded {
            app.launchArguments.append("-uiTestSeededCards")
        }
        app.launchArguments.append(contentsOf: arguments)
        app.launch()
        return app
    }

    /// Opens the scanner entry from the card list toolbar.
    @MainActor
    private func openScanEntry(_ app: XCUIApplication) {
        let scanEntry = app.buttons["scanEntry"]
        XCTAssertTrue(scanEntry.waitForExistence(timeout: uiTimeout))
        scanEntry.tap()
        XCTAssertTrue(app.buttons["captureButton"].waitForExistence(timeout: uiTimeout))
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
}
