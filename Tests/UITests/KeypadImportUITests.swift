// SPDX-License-Identifier: GPL-3.0-only
// Real system Files taps against the production editor hosted in a simulator.
// This target does not exercise Facet startup or device/native-cache access.
import XCTest

final class KeypadImportUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        if let run = testRun, run.failureCount > 0 {
            capture("Failure")
            let tree = XCTAttachment(string: app.debugDescription)
            tree.name = "Accessibility tree at failure"
            tree.lifetime = .keepAlways
            add(tree)
        }
        app.terminate()
    }

    private var importButton: XCUIElement { app.buttons["keypad-import-button"] }
    private var count: XCUIElement { app.descendants(matching: .any)["keypad-preview-count"] }
    private var title: XCUIElement { app.descendants(matching: .any)["keypad-theme-title"] }
    private var success: XCUIElement { app.descendants(matching: .any)["keypad-import-success"] }
    private var failure: XCUIElement {
        app.descendants(matching: .any).matching(identifier: "keypad-import-error").firstMatch
    }
    private var pickerCancel: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ==[cd] %@ OR label ==[cd] %@", "Cancel", "Hủy")).firstMatch
    }

    private func launch(language: String, style: String) {
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", language == "vi" ? "vi_VN" : "en_US"]
        app.launchEnvironment["KEYPAD_UI_STYLE"] = style
        app.launch()
        XCTAssertTrue(importButton.waitForExistence(timeout: 15), "The production import control is missing")
        XCTAssertTrue(app.staticTexts["keypad-ui-harness"].exists)
        XCTAssertTrue(importButton.label.contains(language == "vi" ? "Nhập" : "Import"),
                      "Requested editor language was not loaded: " + importButton.label)
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        image.name = name
        image.lifetime = .keepAlways
        add(image)
    }

    private func wait(_ message: String, timeout: TimeInterval = 15, _ condition: @escaping () -> Bool) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in condition() }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: timeout), .completed, message)
    }

    private func scrollTo(_ element: XCUIElement) {
        for _ in 0..<7 {
            if element.exists && element.isHittable && element.frame.maxY < app.frame.maxY - 50 { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.exists && element.isHittable, "An editor control could not be reached")
    }

    private func scrollToImport() {
        for _ in 0..<7 {
            if importButton.exists && importButton.isHittable { return }
            app.swipeDown()
        }
        XCTAssertTrue(importButton.isHittable, "Import was not reachable after returning from Files")
    }

    private func openPicker() {
        scrollToImport()
        XCTAssertTrue(importButton.isEnabled)
        importButton.tap()
        // On a loaded simulator, the remote Files sheet can appear before its
        // controls enter the accessibility tree. Wait for readiness without
        // replacing the real picker or skipping cancellation/selection checks.
        XCTAssertTrue(pickerCancel.waitForExistence(timeout: 30), "Apple's document picker did not finish loading its controls")
        wait("The Files cancel control did not become interactive", timeout: 10) {
            self.pickerCancel.isHittable
        }
    }

    private func location(_ labels: [String]) -> XCUIElement {
        let predicates = labels.map { NSPredicate(format: "label BEGINSWITH[cd] %@", $0) }
        return app.descendants(matching: .any).matching(NSCompoundPredicate(orPredicateWithSubpredicates: predicates)).firstMatch
    }

    private func selectFile(_ filename: String, screenshot: String? = nil) {
        openPicker()
        let basename = (filename as NSString).deletingPathExtension
        // Only system Files cells qualify; editor labels cannot satisfy this.
        let file = app.cells.matching(NSPredicate(format: "label BEGINSWITH[c] %@", basename)).firstMatch
        for _ in 0..<4 {
            if file.waitForExistence(timeout: 2) && file.isHittable { break }
            let folder = location(["Facet UI Harness"])
            if folder.exists && folder.isHittable { folder.tap(); continue }
            let local = location(["On My iPhone", "Trên iPhone của tôi", "Trên iPhone"])
            if local.exists && local.isHittable { local.tap(); continue }
            let browse = app.buttons.matching(NSPredicate(format: "label ==[cd] %@ OR label ==[cd] %@", "Browse", "Duyệt")).firstMatch
            if browse.exists && browse.isHittable { browse.tap() }
        }
        XCTAssertTrue(file.waitForExistence(timeout: 10), "Synthetic archive is missing from the system Files picker: " + filename)
        XCTAssertTrue(file.isEnabled, "The .passthm/ZIP item is disabled in Files")
        XCTAssertTrue(file.isHittable)
        if let screenshot { capture(screenshot) }
        file.tap()
        let open = app.buttons.matching(NSPredicate(format: "label ==[cd] %@ OR label ==[cd] %@", "Open", "Mở")).firstMatch
        if open.waitForExistence(timeout: 1) && open.isHittable { open.tap() }
        wait("Files did not dismiss after selecting a document") {
            !self.pickerCancel.exists || !self.pickerCancel.isHittable
        }
    }

    private func verifyImport(_ filename: String, screenshot: String) {
        XCTAssertTrue(success.waitForExistence(timeout: 15), "Selecting the document did not publish an editor result")
        XCTAssertTrue(success.label.contains(filename), success.label)
        wait("The editor remained blocked after import") { self.importButton.isEnabled }
        capture(screenshot + "-import")
        scrollTo(count)
        wait("The imported 0–9 images did not reach the editor") { self.count.value as? String == "10" }
        XCTAssertTrue(title.label.contains((filename as NSString).deletingPathExtension), title.label)
        XCTAssertTrue(app.buttons["keypad-remove-button"].exists)
        capture(screenshot + "-preview")
    }

    func testEnglishLightCancelReopenAndPASSTHM() {
        launch(language: "en", style: "light")
        openPicker()
        pickerCancel.tap()
        wait("Files did not close after Cancel") { !self.pickerCancel.exists || !self.pickerCancel.isHittable }
        XCTAssertFalse(success.exists, "Cancelling a picker fabricated an import result")
        selectFile("FacetSample.passthm", screenshot: "EN-light-system-Files")
        verifyImport("FacetSample.passthm", screenshot: "EN-light")
    }

    func testEnglishDarkZIPFromFiles() {
        launch(language: "en", style: "dark")
        selectFile("FacetLocal.zip")
        verifyImport("FacetLocal.zip", screenshot: "EN-dark")
    }

    func testVietnameseLightPASSTHMFromFiles() {
        launch(language: "vi", style: "light")
        selectFile("FacetSample.passthm")
        verifyImport("FacetSample.passthm", screenshot: "VI-light")
    }

    func testVietnameseDarkInvalidArchiveKeepsEditor() {
        launch(language: "vi", style: "dark")
        selectFile("FacetSample.passthm")
        verifyImport("FacetSample.passthm", screenshot: "VI-dark")
        let previousTitle = title.label
        selectFile("FacetBroken.passthm")
        XCTAssertTrue(failure.waitForExistence(timeout: 15), "A failed import did not leave visible error feedback")
        capture("VI-dark-invalid-archive-error")
        scrollTo(count)
        XCTAssertEqual(count.value as? String, "10", "A failed import cleared the previous key images")
        XCTAssertEqual(title.label, previousTitle, "A failed import renamed the previous theme")
        XCTAssertTrue(app.buttons["keypad-remove-button"].exists)
        capture("VI-dark-invalid-archive-preserved-preview")
    }
}
