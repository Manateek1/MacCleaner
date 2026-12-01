import XCTest

final class MenuBarPopoverUITests: XCTestCase {
    @MainActor
    func testSidebarNavigationOpensEveryPrimarySection() {
        let app = XCUIApplication(bundleIdentifier: "com.manateek1.MacCleaner")
        app.launchArguments += ["-MacCleaner.scanNoticeAcceptedVersion", "4"]
        app.launch()

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5), "The main window should be available for navigation.")
        let sidebar = app.outlines["sidebar-navigation"]
        XCTAssertTrue(sidebar.waitForExistence(timeout: 5), "The sidebar should be available for navigation.")

        let sections = [
            "overview",
            "smartScan",
            "largeFiles",
            "downloads",
            "duplicates",
            "similarPhotos",
            "junk",
            "aiClutter",
            "localModels",
            "privacyCleanup",
            "spaceLens",
            "deviceBackups",
            "performance",
            "maintenance",
            "applications",
            "appUpdates",
            "appSecurity",
            "malwareScan",
            "appLeftovers",
            "startup",
            "tools",
            "permissions",
            "activity",
            "settings"
        ]

        for section in sections {
            let sidebarButton = app.buttons["sidebar-section-\(section)"]
            for _ in 0..<12 {
                let fullyVisible = sidebarButton.exists
                    && sidebar.frame.insetBy(dx: 0, dy: 1).contains(sidebarButton.frame)
                if fullyVisible && sidebarButton.isHittable {
                    break
                }
                sidebar.scroll(byDeltaX: 0, deltaY: -80)
            }
            XCTAssertTrue(sidebarButton.exists, "The \(section) sidebar button should exist.")
            XCTAssertTrue(
                sidebar.frame.insetBy(dx: 0, dy: 1).contains(sidebarButton.frame),
                "The \(section) sidebar button should be fully visible before clicking."
            )
            XCTAssertTrue(sidebarButton.isHittable, "The \(section) sidebar button should be reachable by scrolling.")
            sidebarButton.click()

            let content = app.descendants(matching: .any)
                .matching(identifier: "section-content-\(section)")
                .firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 5), "The \(section) screen should open.")
        }
    }

    @MainActor
    func testHomeOpensOnFirstLaunchAndLinksToTools() {
        let app = XCUIApplication(bundleIdentifier: "com.manateek1.MacCleaner")
        app.launchArguments += ["-MacCleaner.scanNoticeAcceptedVersion", "0", "-MacCleaner.activityRecordingEnabled", "NO"]
        app.launch()

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Home"].exists)
        XCTAssertTrue(app.staticTexts["Startup Disk"].exists)

        let links = [
            ("home-open-scan", "smartScan"),
            ("home-tool-spaceLens", "spaceLens"),
            ("home-tool-duplicates", "duplicates"),
            ("Browse All Tools", "tools")
        ]
        for (button, section) in links {
            let link = button == "home-tool-spaceLens" ? app.links[button] : app.buttons[button]
            XCTAssertTrue(link.waitForExistence(timeout: 5), "Home should show \(button).")
            link.click()
            let content = app.descendants(matching: .any)
                .matching(identifier: "section-content-\(section)").firstMatch
            XCTAssertTrue(content.waitForExistence(timeout: 5), "Home should open \(section).")
            window.typeKey("1", modifierFlags: .command)
        }
    }

    @MainActor
    func testFolderScanFiltersFixturesAndRequiresTrashConfirmation() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacCleaner-UI-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        let first = folder.appendingPathComponent("sample-original.txt")
        let second = folder.appendingPathComponent("sample-copy.txt")
        let contents = Data(repeating: 52, count: 32_768)
        try contents.write(to: first)
        try contents.write(to: second)

        let app = XCUIApplication(bundleIdentifier: "com.manateek1.MacCleaner")
        app.launchArguments += ["-MacCleaner.activityRecordingEnabled", "NO"]
        app.launch()
        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        window.typeKey("4", modifierFlags: .command)

        let chooseFolder = app.buttons["scan-choose-folder"]
        expectation(for: NSPredicate(format: "exists == true AND enabled == true"), evaluatedWith: chooseFolder)
        waitForExpectations(timeout: 10)
        chooseFolder.click()
        let scanButton = app.buttons["Scan Folder"].firstMatch
        XCTAssertTrue(scanButton.waitForExistence(timeout: 5))
        app.typeKey("g", modifierFlags: [.command, .shift])
        let pathField = app.textFields["PathTextField"].firstMatch
        XCTAssertTrue(pathField.waitForExistence(timeout: 5))
        pathField.click()
        pathField.typeKey("a", modifierFlags: .command)
        pathField.typeText(folder.path + "/")
        pathField.typeKey(.return, modifierFlags: [])
        scanButton.click()

        let count = app.staticTexts["review-match-count"]
        XCTAssertTrue(count.waitForExistence(timeout: 10))
        XCTAssertTrue((count.value as? String ?? count.label).hasPrefix("2 matching files"))
        let reviewTrash = app.buttons["review-trash"]
        XCTAssertFalse(reviewTrash.isEnabled)

        let search = app.textFields["review-search"]
        search.click()
        search.typeText("no matching filename")
        let noResults = NSPredicate(format: "exists == true AND (label BEGINSWITH %@ OR value BEGINSWITH %@)", "0 matching files", "0 matching files")
        expectation(for: noResults, evaluatedWith: count)
        waitForExpectations(timeout: 5)
        search.typeKey("a", modifierFlags: .command)
        search.typeKey(.delete, modifierFlags: [])
        let bothResults = NSPredicate(format: "exists == true AND (label BEGINSWITH %@ OR value BEGINSWITH %@)", "2 matching files", "2 matching files")
        expectation(for: bothResults, evaluatedWith: count)
        waitForExpectations(timeout: 5)

        let selectionLabel = NSPredicate(format: "label BEGINSWITH %@", "Select sample-")
        let selectable = app.buttons.matching(selectionLabel).firstMatch
        if selectable.exists {
            selectable.click()
        } else {
            let row = app.descendants(matching: .any).matching(selectionLabel).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            row.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 12, dy: 17)).click()
        }
        XCTAssertTrue(reviewTrash.isEnabled)
        reviewTrash.click()
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.click()
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path))

        window.typeKey("2", modifierFlags: .command)
        let emptySmartScan = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "No Smart Scan review", "No Smart Scan review"))
            .firstMatch
        XCTAssertTrue(emptySmartScan.waitForExistence(timeout: 5))
        window.typeKey("1", modifierFlags: .command)
        let latestReview = app.buttons["home-open-latest-review"]
        XCTAssertTrue(latestReview.waitForExistence(timeout: 5))
        latestReview.click()
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertFalse(reviewTrash.isEnabled)
    }

    @MainActor
    func testStatusItemOpensVisibleSystemMonitorPanel() {
        let app = XCUIApplication(bundleIdentifier: "com.manateek1.MacCleaner")
        app.launch()

        let statusItem = app.statusItems.firstMatch
        XCTAssertTrue(statusItem.waitForExistence(timeout: 10), "Mac Cleaner should show its menu bar icon.")
        statusItem.click()

        let title = app.staticTexts["System Monitor"]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "Clicking the menu bar icon should open the system monitor panel.")
        XCTAssertTrue(title.isHittable, "The system monitor title should be visible in the opened panel.")
        XCTAssertTrue(app.staticTexts["CPU"].exists, "The panel should show a live CPU card instead of an empty strip.")
        XCTAssertTrue(app.staticTexts["Storage"].exists, "The panel should show storage information without scrolling.")
    }

    @MainActor
    func testCommandEightOpensPrivacyPermissions() {
        let app = XCUIApplication(bundleIdentifier: "com.manateek1.MacCleaner")
        app.launchArguments += ["-MacCleaner.scanNoticeAcceptedVersion", "4"]
        app.launch()

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 5), "The main window should be available for keyboard navigation.")
        window.typeKey("8", modifierFlags: .command)

        let content = app.descendants(matching: .any)
            .matching(identifier: "section-content-permissions")
            .firstMatch
        XCTAssertTrue(content.waitForExistence(timeout: 5), "Command-8 should open Privacy & Permissions.")
    }
}
