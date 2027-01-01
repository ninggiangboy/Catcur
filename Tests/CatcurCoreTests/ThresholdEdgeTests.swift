import XCTest
@testable import CatcurCore

/// The other side of thresholds whose main test is in BehaviorTests.
final class ThresholdEdgeTests: XCTestCase {
    /// Nudges the pointer at a fixed interval and reports whether any idle action started.
    private func idleActs(nudgingEvery interval: Double) -> Bool {
        let d = Driver()
        var seen = false
        d.onFrame = { if [.groom, .yawn, .tilt].contains(d.state) { seen = true } }
        var direction = 1.0
        for _ in 0..<20 {
            d.move(by: 0, direction, after: 0)
            direction = -direction
            d.run(interval)
        }
        return seen
    }

    func testIdleActionsStartOnlyAfterOnePointFiveStillSeconds() {
        XCTAssertFalse(idleActs(nudgingEvery: 1.4))
        XCTAssertTrue(idleActs(nudgingEvery: 1.7))
    }

    func testASlowCatCrouchesBeforePouncing() {
        let d = Driver(pointer: SIMD2(300, 450))
        d.move(by: 700, 0)
        d.run(0.155)
        XCTAssertEqual(d.state, .move)
        XCTAssertLessThan(d.brain.speed, Tuning.fastRunSpeed)
        d.click()
        XCTAssertEqual(d.state, .crouch)
    }

    func testRollKeepsItsSpeedForTheFirstThirdOfASecond() {
        let d = Driver()
        d.scroll(200)
        var last = 0.0
        func spinStep() -> Double {
            last = d.brain.frame.pose.spin
            d.run(1.0 / 60)
            return d.brain.frame.pose.spin - last
        }
        d.run(0.05)
        let first = spinStep()
        d.run(0.25)
        XCTAssertEqual(spinStep(), first, accuracy: first * 0.01)
        d.run(0.15)
        XCTAssertLessThan(spinStep(), first * 0.8)
    }

    func testPurrCountsSwingsJustOverTenPoints() {
        let d = Driver()
        d.shake(count: 5, length: 11, gap: 0.12)
        XCTAssertEqual(d.state, .purr)
    }

    func testPurrWindowHoldsFiveSwingsWithinOnePointTwoSeconds() {
        let d = Driver()
        d.shake(count: 5, length: 30, gap: 0.25)
        XCTAssertEqual(d.state, .purr)
    }

    func testDizzyWindowHoldsFourSwingsWithinPointSevenSeconds() {
        let d = Driver()
        d.shake(count: 4, length: 100, gap: 0.22)
        XCTAssertEqual(d.state, .dizzy)
    }
}
