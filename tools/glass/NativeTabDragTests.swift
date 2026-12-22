import XCTest

final class NativeTabDragTests: XCTestCase {
    @MainActor
    func testDrag() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(zh-Hans)", "-AppleLocale", "zh_CN"]
        app.launch()
        let bar = app.tabBars.firstMatch
        _ = bar.waitForExistence(timeout: 20)
        sleep(3)
        let w = app.frame.width
        let h = app.frame.height
        let origin = app.coordinate(withNormalizedOffset: .zero)
        func point(_ index: Int) -> XCUICoordinate {
            let button = bar.buttons.element(boundBy: index)
            if button.exists && !button.frame.isEmpty {
                print("Native tab", index, button.frame)
                return button.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            }
            return origin.withOffset(CGVector(dx: w * [CGFloat(0.20), 0.50, 0.80][index], dy: h - 50))
        }
        func drag(_ a: Int, _ b: Int) {
            let start = point(a)
            let end = point(b)
            start.press(forDuration: 0.35, thenDragTo: end, withVelocity: XCUIGestureVelocity(rawValue: 115), thenHoldForDuration: 0.35)
            sleep(1)
            if bar.buttons.count == 3 {
                XCTAssertTrue(bar.buttons.element(boundBy: b).isSelected, "drag target \(b)")
            }
        }
        print("Native bar count", app.tabBars.count)
        drag(0,1)
        point(1).tap()
        drag(1,2)
        drag(2,0)
        sleep(1)
        let scroll = origin.withOffset(CGVector(dx: w * 0.48, dy: h * 0.73))
        scroll.press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: w * 0.48, dy: h * 0.30)))
        sleep(1)
        point(0).tap()
        sleep(2)
        XCTAssertEqual(app.tabBars.count, 1)
        func drive(_ symbol: String) -> XCUIElement {
            app.buttons["piko.drive." + symbol].firstMatch
        }
        for symbol in ["magnifyingglass", "plus", "square.grid.2x2"] {
            XCTAssertTrue(drive(symbol).waitForExistence(timeout: 8), symbol)
            print("File button", symbol, drive(symbol).frame)
        }
        drive("plus").tap()
        XCTAssertTrue(drive("xmark").waitForExistence(timeout: 6))
        sleep(1)
        drive("xmark").tap()
        drive("magnifyingglass").tap()
        XCTAssertTrue(drive("chevron.backward").waitForExistence(timeout: 6))
        sleep(1)
        drive("chevron.backward").tap()
        XCTAssertTrue(drive("magnifyingglass").waitForExistence(timeout: 6))
        drive("square.grid.2x2").tap()
        sleep(2)
    }
}
