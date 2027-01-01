import XCTest
@testable import CatcurCore

final class PreferencesTests: XCTestCase {
    func testDefaults() {
        let p = Preferences()
        XCTAssertTrue(p.showCat && p.laserDot && p.shrinkOnMenu)
        XCTAssertFalse(p.putToSleep || p.hideCursor || p.sound)
        XCTAssertEqual(p.size, .medium)
    }

    func testHidingTheCursorTurnsTheLaserOn() {
        var p = Preferences()
        p.setLaserDot(false)
        p.setHideCursor(true)
        XCTAssertTrue(p.laserDot)
    }

    func testTurningTheLaserOffBringsTheCursorBack() {
        var p = Preferences()
        p.setHideCursor(true)
        p.setLaserDot(false)
        XCTAssertFalse(p.hideCursor)
        XCTAssertFalse(p.shouldHideCursor(dotOnScreen: true))
    }

    func testCursorIsNeverHiddenWithoutTheDot() {
        var p = Preferences()
        p.setHideCursor(true)
        XCTAssertTrue(p.shouldHideCursor(dotOnScreen: true))
        XCTAssertFalse(p.shouldHideCursor(dotOnScreen: false))
        p.showCat = false
        XCTAssertFalse(p.shouldHideCursor(dotOnScreen: true))
    }
}
