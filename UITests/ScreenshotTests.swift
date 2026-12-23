import XCTest

/// Opens every screen and keeps a screenshot of each (exported by CI for review).
final class ScreenshotTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    private func snap(_ app: XCUIApplication, _ name: String) {
        sleep(1)
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func run(lang: String, theme: String) {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", lang, "-theme", theme]
        app.launch()
        let p = "\(lang)-\(theme)"
        snap(app, "\(p)-01-vakitler")
        let tabs = app.tabBars.buttons
        guard tabs.count >= 4 else { return XCTFail("tab bar not found") }
        tabs.element(boundBy: 1).tap(); snap(app, "\(p)-02-takvim")
        let seg = app.segmentedControls.firstMatch.buttons
        if seg.count >= 4 {
            seg.element(boundBy: 1).tap(); snap(app, "\(p)-02b-aylik")
            seg.element(boundBy: 3).tap(); snap(app, "\(p)-02c-ramazan")
        }
        tabs.element(boundBy: 2).tap(); snap(app, "\(p)-03-kible")
        tabs.element(boundBy: 3).tap(); snap(app, "\(p)-04-ayarlar")
        app.swipeUp(); snap(app, "\(p)-04b-ayarlar")
        app.terminate()
    }

    func testColorThemeKeepsSettingsSelectedAndPersists() {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-lang", "tr", "-theme", "acik"]
        app.launch()
        let settings = app.tabBars.buttons.element(boundBy: 3)
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let firuze = app.buttons["colorTheme.firuze"]
        XCTAssertTrue(firuze.waitForExistence(timeout: 5))
        firuze.tap()
        XCTAssertTrue(settings.isSelected)
        XCTAssertTrue(firuze.exists)
        let kum = app.buttons["colorTheme.kum"]
        XCTAssertTrue(kum.exists)
        kum.tap()
        XCTAssertTrue(settings.isSelected)
        app.terminate()
        app.launch()
        app.tabBars.buttons.element(boundBy: 3).tap()
        XCTAssertTrue(app.buttons["colorTheme.kum"].isSelected)
        app.buttons["colorTheme.bordo"].tap()
        app.terminate()
    }

    func testTurkishLight() { run(lang: "tr", theme: "acik") }
    func testTurkishDark() { run(lang: "tr", theme: "koyu") }
    func testGerman() { run(lang: "de", theme: "acik") }
    func testEnglish() { run(lang: "en", theme: "acik") }
}
