import XCTest
@testable import CatcurCore

/// The cat keeps off the line being clicked or typed on.
final class TextClearanceTests: XCTestCase {
    /// Where the top of the cat is, in y-down coordinates.
    private func top(_ d: Driver) -> Double { d.brain.position.y - Tuning.catHeight * d.brain.scale }

    private func overText(pointer: SIMD2<Double> = SIMD2(720, 450), scale: Double = 0.96) -> Driver {
        let d = Driver(pointer: pointer, scale: scale)
        d.brain.setOverText(true, at: d.time)
        d.run(2)
        return d
    }

    func testStandsBelowTheLineOverTextAtEverySize() {
        for scale in [0.64, 0.96, 1.28] {
            let d = overText(scale: scale)
            XCTAssertGreaterThan(top(d), d.pointer.y + 10, "scale \(scale)")
            XCTAssertEqual(d.brain.scale, scale, accuracy: 0.01)
        }
    }

    func testStandsAboveTheLineAtTheBottomOfTheScreen() {
        let d = overText(pointer: SIMD2(720, 880))
        XCTAssertLessThan(d.brain.position.y, d.pointer.y - 10)
    }

    func testAClickOnTextNeitherSwatsNorPounces() {
        let d = overText()
        var seen = Set<CatState>()
        d.onFrame = { seen.insert(d.state) }
        d.click()
        d.run(1)
        d.move(by: 500, 0)
        d.click()
        d.run(1)
        XCTAssertTrue(seen.isDisjoint(with: [.swatL, .swatR, .crouch, .pounce]), "\(seen)")
    }

    func testDoesNotStalkOverText() {
        let d = overText()
        d.drift(150)
        XCTAssertNotEqual(d.state, .stalk)
    }

    func testComesBackShortlyAfterThePointerLeavesText() {
        let d = overText()
        d.brain.setOverText(false, at: d.time)
        d.run(0.3)
        XCTAssertTrue(d.brain.isOverText)
        d.run(2)
        XCTAssertFalse(d.brain.isOverText)
        XCTAssertEqual(d.brain.position.y, d.pointer.y + 30 * 0.96, accuracy: 20)
    }

    func testTypingShrinksTheCatAndMovesItBelowTheLine() {
        let d = Driver()
        d.brain.typed(at: d.time)
        d.run(2)
        XCTAssertEqual(d.brain.scale, 0.96 * Tuning.typingScale, accuracy: 0.01)
        XCTAssertGreaterThan(top(d), d.pointer.y + 10)
    }

    func testOnlyARealMoveEndsTyping() {
        let d = Driver()
        d.brain.typed(at: d.time)
        d.run(1)
        d.move(by: 5, 0)
        XCTAssertTrue(d.brain.isTyping)
        d.move(by: 5, 0)
        XCTAssertFalse(d.brain.isTyping)
        d.run(2)
        XCTAssertEqual(d.brain.scale, 0.96, accuracy: 0.01)
    }

    func testAClickEndsTyping() {
        let d = Driver()
        d.brain.typed(at: d.time)
        d.click()
        XCTAssertFalse(d.brain.isTyping)
    }

    func testTypingWakesASleepingCatToMoveIt() {
        let d = Driver()
        d.run(40)
        d.brain.typed(at: d.time)
        d.run(4)
        XCTAssertNotEqual(d.state, .sleep)
        XCTAssertGreaterThan(top(d), d.pointer.y + 10)
    }

    func testForcedSleepIgnoresTyping() {
        let d = Driver()
        d.brain.setForcedSleep(true, at: d.time)
        let place = d.brain.position
        d.brain.typed(at: d.time)
        d.run(2)
        XCTAssertFalse(d.brain.isTyping)
        XCTAssertEqual(d.brain.position, place)
    }
}
