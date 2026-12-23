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
        capture(app, "home")

        // The lock screen as a stranger sees it: black card, no notifications in the way.
        app.buttons["simulator"].tap()
        XCTAssertTrue(app.buttons["fullscreen"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["theme-oledObsidian"].tap()
        let fewer = app.steppers.firstMatch.buttons.element(boundBy: 0)
        fewer.tap()
        fewer.tap()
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
        pause(3)                                        // the recorder starts
        app.buttons["simulator"].tap()
        pause(2)
        app.swipeUp()
        app.buttons["theme-midnightPine"].tap()
        app.swipeDown()
        pause(1.5)
        app.buttons["fullscreen"].tap()
        pause(3)
        app.descendants(matching: .any)["fullscreen-view"].tap()
        pause(1)
        back(app)
        pause(1)
        app.buttons["edit"].tap()
        pause(2)
        app.swipeUp()
        pause(1.5)
        app.buttons["done"].tap()
        pause(1)
        app.buttons["save"].tap()
        pause(2.5)
        back(app)
        pause(1)
        FileManager.default.createFile(atPath: "\(signal)/done", contents: nil)
        pause(1)
    }

    private func pause(_ seconds: Double) { Thread.sleep(forTimeInterval: seconds) }

    @MainActor
    private func launch(onboardingSeen: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--demo-data"] + (onboardingSeen ? [] : ["--demo-intro"]) + ["-AppleLanguages", "(\(language))",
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
