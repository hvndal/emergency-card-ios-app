import XCTest

/// Captures the real app, with the fictional demo traveller, for the App Store screenshots and preview.
/// The language comes from TEST_RUNNER_SCREENSHOT_LANGUAGE (see .github/workflows/screenshots.yml).
/// The fictional demo data exists in Debug builds only, which is what tests use.
/// Every screen is attached to the result bundle under the name Tools/store/render.js expects.
final class ScreenshotTests: XCTestCase {
    private var environment: [String: String] { ProcessInfo.processInfo.environment }
    private var language: String { environment["SCREENSHOT_LANGUAGE"] ?? "en" }

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureStoreScreens() throws {
        let app = launch(onboardingSeen: true)

        XCTAssertTrue(app.buttons["edit"].waitForExistence(timeout: 20))
        pause(1)
        capture(app, "home")
        app.buttons["flip"].tap()
        pause(1)
        capture(app, "home-back")
        app.buttons["flip"].tap()
        pause(1)

        // The lock screen as a stranger sees it: black card.
        app.buttons["simulator"].tap()
        XCTAssertTrue(app.buttons["fullscreen"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["theme-oledObsidian"].tap()
        app.swipeDown()
        app.buttons["fullscreen"].tap()
        let fullScreen = app.descendants(matching: .any)["fullscreen-view"]
        XCTAssertTrue(fullScreen.waitForExistence(timeout: 10))
        pause(1)
        capture(app, "lockscreen")
        fullScreen.tap()
        XCTAssertTrue(app.buttons["fullscreen"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["theme-paperWhite"].tap()
        back(app)

        app.buttons["edit"].tap()
        XCTAssertTrue(app.buttons["done"].waitForExistence(timeout: 10))
        capture(app, "editor")
        app.buttons["done"].tap()

        XCTAssertTrue(app.buttons["save"].waitForExistence(timeout: 10))
        app.buttons["save"].tap()
        pause(1)
        capture(app, "export")
        back(app)

        app.buttons["settings"].tap()
        pause(1)
        capture(app, "settings")
    }

    @MainActor
    func testCaptureIntroduction() throws {
        let app = launch(onboardingSeen: false)
        XCTAssertTrue(app.buttons["onboarding-next"].waitForExistence(timeout: 20))
        capture(app, "intro")
    }

    /// The first setup, screen by screen, starting with no card, so a layout problem shows in the captures.
    @MainActor
    func testCaptureSetup() throws {
        let app = launch(onboardingSeen: true, extra: ["--demo-empty"])
        XCTAssertTrue(app.buttons["make-card"].waitForExistence(timeout: 20))
        app.buttons["make-card"].tap()
        let names = ["who", "allergies", "blood", "contact", "medicines", "conditions", "place"]
        for (step, name) in names.enumerated() {
            let next = app.buttons["next-\(step)"]
            XCTAssertTrue(next.waitForExistence(timeout: 10))
            pause(1)
            if name == "allergies" { app.buttons["term-penicillin"].tap() }
            if name == "blood" { app.buttons["blood-O+"].tap() }
            if name == "conditions" { app.buttons["term-asthma"].tap() }
            capture(app, "setup-\(name)")
            next.tap()
        }
        XCTAssertTrue(app.buttons["edit"].waitForExistence(timeout: 10))
        pause(1)
        capture(app, "setup-result")
    }

    /// Run with the simulator set to dark appearance.
    @MainActor
    func testCaptureDark() throws {
        let app = launch(onboardingSeen: true)
        XCTAssertTrue(app.buttons["edit"].waitForExistence(timeout: 20))
        pause(1)
        capture(app, "home-dark")
    }

    /// The app preview: a calm walk through the real app. Tools/ci/record_preview.sh records the screen
    /// between the "ready" and "done" files written here.
    @MainActor
    func testPreviewTour() throws {
        guard let signal = environment["PREVIEW_SIGNAL"] else {
            throw XCTSkip("Only used to record the app preview")
        }
        let app = launch(onboardingSeen: true)
        XCTAssertTrue(app.buttons["edit"].waitForExistence(timeout: 20))
        FileManager.default.createFile(atPath: "\(signal)/ready", contents: nil)
        pause(5)                                        // the recorder takes a few seconds to start
        app.buttons["flip"].tap()                       // the QR code on the back
        pause(1.5)
        app.buttons["flip"].tap()
        pause(0.5)
        app.buttons["simulator"].tap()
        pause(1)
        app.swipeUp()
        app.buttons["theme-midnightPine"].tap()
        app.swipeDown()
        pause(0.5)
        app.buttons["fullscreen"].tap()
        pause(2)
        app.descendants(matching: .any)["fullscreen-view"].tap()
        pause(0.5)
        back(app)
        pause(0.5)
        app.buttons["edit"].tap()
        pause(1)
        app.buttons["done"].tap()
        pause(0.5)
        app.buttons["save"].tap()
        pause(3)
        FileManager.default.createFile(atPath: "\(signal)/done", contents: nil)
        pause(1)
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    @MainActor
    private func launch(onboardingSeen: Bool, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-data"] + (onboardingSeen ? [] : ["--demo-intro"]) + extra + ["-AppleLanguages", "(\(language))",
                               "-AppleLocale", language.replacingOccurrences(of: "-", with: "_")]
        app.launch()
        return app
    }

    @MainActor
    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    @MainActor
    private func capture(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
