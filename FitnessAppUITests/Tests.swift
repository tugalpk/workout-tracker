import XCTest

final class Tests: XCTestCase {
    let app = XCUIApplication()
    override func setUp() { continueAfterFailure = true; app.launchArguments = ["-demoMeasure"]; app.launch() }

    func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
    }
    var chart: XCUIElement { app.descendants(matching: .any).matching(identifier: "zoomableChart").firstMatch }

    /// Basılı tutarken ekran görüntüsü.
    func holdShot(_ name: String, _ e: XCUIElement) {
        let done = expectation(description: name)
        DispatchQueue.global().asyncAfter(deadline: .now() + 1.6) {
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways
            DispatchQueue.main.async { self.add(a); done.fulfill() }
        }
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5)).press(forDuration: 2.5)
        wait(for: [done], timeout: 10)
    }

    func testMeasurementsAndCharts() {
        app.tabBars.buttons["Günlük"].tap()
        shot("01-gunluk")
        let field = app.textFields.matching(NSPredicate(format: "identifier BEGINSWITH 'measurement-biceps'")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText("36,8")
        shot("02-olcu-yazarken")
        app.buttons["Bitti"].tap(); Thread.sleep(forTimeInterval: 1.5)
        app.buttons["Biceps"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Biceps"].waitForExistence(timeout: 5)); shot("03-ayrinti")
        app.swipeUp(velocity: .slow)
        shot("04-ayrinti-grafik")
        let before = chart.frame
        chart.pinch(withScale: 3, velocity: 2)
        shot("05-pinch-ac")
        XCTAssertEqual(before.height, chart.frame.height, accuracy: 0.5)
        XCTAssertEqual(before.width, chart.frame.width, accuracy: 0.5)
        chart.swipeRight()
        shot("06-kaydir")
        holdShot("07-basili-tut", chart)
        chart.pinch(withScale: 0.2, velocity: -2)
        shot("08-pinch-kapat")
        app.buttons["2. set"].firstMatch.tap()
        shot("09-ikinci-set")
        app.switches.firstMatch.tap()
        shot("10-yuzde")
        app.buttons["Kapat"].firstMatch.tap()

        // Kaydedildi mi? Yeni ölçü ekle ve sil.
        XCTAssertEqual(field.value as? String, "36,8")
        app.swipeUp()
        app.buttons["Yeni ölçü ekle"].tap()
        app.alerts.textFields.firstMatch.typeText("Boyun")
        app.alerts.buttons["Ekle"].tap()
        XCTAssertTrue(app.buttons["Boyun"].waitForExistence(timeout: 5))
        shot("11-yeni-olcu")
        app.buttons["Boyun"].tap()
        app.buttons["Diğer"].firstMatch.tap()
        app.buttons["Ölçüyü sil"].tap()
        app.alerts.buttons["Sil"].tap()
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.buttons["Boyun"].exists)
        XCTAssertEqual(app.state, .runningForeground)
        shot("12-silindi")

        app.buttons["Grafikleri karşılaştır"].tap()
        app.buttons["Vücut ağırlığı"].tap(); app.buttons["Biceps ölçüsü"].tap()
        app.swipeUp()
        for n in ["Biceps", "Triceps"] { app.buttons[n].firstMatch.tap() }
        app.swipeDown(); app.swipeDown(velocity: .slow)
        shot("13-karsilastir")
    }

    func testOtherCharts() {
        app.tabBars.buttons["Günlük"].tap()
        app.swipeUp(); app.swipeUp()
        shot("20-kilo-grafigi")
        app.tabBars.buttons["Antrenmanlarım"].tap()
        shot("21-antrenman")
        app.staticTexts["Dumbbell Curl"].firstMatch.tap()
        shot("22-hareket")
        app.buttons["1. set"].firstMatch.tap()
        chart.pinch(withScale: 2.5, velocity: 2)
        shot("23-hareket-ilk-set-pinch")
        app.buttons["Kapat"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Bölgeler'")).firstMatch.tap()
        shot("24-bolgeler")
        app.staticTexts["Triceps"].firstMatch.tap()
        shot("25-triceps")
    }
}
