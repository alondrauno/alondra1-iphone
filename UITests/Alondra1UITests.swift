import XCTest

/// UI tests on synthetic fixtures (ALONDRA1_FIXTURES=1: fixed clock Monday 2026-11-23 10:00 Europe/Berlin, temporary
/// data, in-memory secrets). Functional flows first, then the screenshot set used in docs/SCREENSHOTS.md.
final class Alondra1UITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    func launch(theme: String = "dark", tab: String? = nil, select: String? = nil, extra: [String: String] = [:]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["ALONDRA1_FIXTURES"] = "1"
        app.launchEnvironment["ALONDRA1_THEME"] = theme
        if let tab { app.launchEnvironment["ALONDRA1_TAB"] = tab }
        if let select { app.launchEnvironment["ALONDRA1_SELECT"] = select }
        extra.forEach { app.launchEnvironment[$0] = $1 }
        app.launch()
        return app
    }

    // MARK: - Functional

    func testFourTabsAndModuleSwitcher() {
        let app = launch()
        for title in ["My Day", "Planned", "Lists", "Notes"] { XCTAssertTrue(app.tabBars.buttons[title].exists, title) }
        XCTAssertTrue(app.staticTexts["Send the workshop agenda"].waitForExistence(timeout: 5))
        app.buttons["module-switcher"].tap()
        XCTAssertTrue(app.buttons["Mail"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Calendar"].exists)
        XCTAssertTrue(app.buttons["Contacts"].exists)
        app.buttons["Contacts"].tap()
        XCTAssertTrue(app.staticTexts["Maya Chen"].waitForExistence(timeout: 5))
    }

    func testQuickAddCompleteAndUndo() {
        let app = launch()
        let field = app.textFields["New task title"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Call the plumber\n")
        XCTAssertTrue(app.staticTexts["Call the plumber"].waitForExistence(timeout: 3))
        app.buttons.matching(identifier: "Complete").firstMatch.tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 3))
        app.buttons["Undo"].tap()
    }

    func testTaskDetailShowsStepsFilesAndTags() {
        let app = launch(select: "Send the workshop agenda")
        XCTAssertTrue(app.staticTexts["Book the room"].waitForExistence(timeout: 5))
        app.swipeUp()
        XCTAssertTrue(app.staticTexts["workshop-outline.pdf"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["#Focus"].exists)
    }

    func testNotesEditorLoadsRichNote() {
        let app = launch(select: "Weekend in Lyon")
        let editor = app.webViews.firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 10))
        XCTAssertTrue(editor.staticTexts["Bouchon dinner"].waitForExistence(timeout: 10), "table content rendered by the shared editor")
    }

    func testSearchFindsTasksAndNotes() {
        let app = launch(select: "search", extra: ["ALONDRA1_QUERY": "lyon"])
        XCTAssertTrue(app.staticTexts["Weekend in Lyon"].waitForExistence(timeout: 5))
    }

    func testSettingsOffersPasswordlessSignIn() {
        let app = launch(select: "settings")
        app.buttons["Account & Cloud"].tap()
        XCTAssertTrue(app.textFields["Email address"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["Email me a code"].exists)
    }

    func testAccessibilityLargeText() {
        let app = XCUIApplication()
        app.launchEnvironment["ALONDRA1_FIXTURES"] = "1"
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["Send the workshop agenda"].waitForExistence(timeout: 5))
        if #available(iOS 17.0, *) { try? app.performAccessibilityAudit(for: [.dynamicType, .sufficientElementDescription]) }
    }

    // MARK: - Screenshots (docs/screenshots/iphone/<theme>/<device>-<screen>.png)

    func testScreenshots() throws {
        let device = ProcessInfo.processInfo.environment["SCREENSHOT_DEVICE"] ?? "iphone"
        let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"]
        let shots: [(String, String?, String?)] = [
            ("my-day", "myday", nil), ("planned", "planned", nil), ("calendar", "planned", "calendar"), ("lists", "lists", nil),
            ("task-detail-attachment-tags", nil, "Send the workshop agenda"), ("notes-list", "notes", nil),
            ("notes-editor-table-picture", nil, "Weekend in Lyon"), ("contacts", nil, "contacts"), ("mail", nil, "mail"),
            ("search", nil, "search"), ("settings", nil, "settings"), ("plan-for-me", nil, "plan"),
        ]
        for theme in ["light", "dark"] {
            for (name, tab, select) in shots {
                let target = dir.map { URL(fileURLWithPath: $0).appendingPathComponent(theme).appendingPathComponent("\(device)-\(name).png") }
                // A retry after a simulator flake continues where the previous attempt stopped.
                if let target, FileManager.default.fileExists(atPath: target.path) { continue }
                let app = launch(theme: theme, tab: tab, select: select, extra: ["ALONDRA1_QUERY": "pass"])
                _ = app.wait(for: .runningForeground, timeout: 5)
                Thread.sleep(forTimeInterval: name.contains("editor") ? 5 : 2)
                let png = XCUIScreen.main.screenshot().pngRepresentation
                let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
                attachment.name = "\(theme)/\(device)-\(name)"
                attachment.lifetime = .keepAlways
                add(attachment)
                if let url = target {
                    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                    try png.write(to: url)
                }
                app.terminate()
                Thread.sleep(forTimeInterval: 1) // let the simulator settle before the next launch
            }
        }
    }
}
