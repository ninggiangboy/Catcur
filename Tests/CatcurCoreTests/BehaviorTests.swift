import CoreGraphics
import XCTest
@testable import CatcurCore

final class BehaviorTests: XCTestCase {
    // MARK: Follow and rest

    func testFollowStartsBeyondSixtyPoints() {
        let near = Driver()
        near.move(by: 58, 0)
        near.run(0.5)
        XCTAssertEqual(near.state, .sit)

        let far = Driver()
        far.move(by: 63, 0)
        far.run(1.0 / 60)
        XCTAssertEqual(far.state, .notice)
    }

    func testLooksBeforeRunning() {
        let d = Driver()
        d.move(by: 300, 0)
        d.run(1.0 / 60)
        XCTAssertEqual(d.state, .notice)
        let waited = d.run(until: .move)
        XCTAssertEqual(waited!, Tuning.noticeTime, accuracy: 0.04)
    }

    func testStartsFollowingWhenThePointerEntersTheCat() {
        let d = Driver()
        d.move(to: SIMD2(d.brain.position.x, d.brain.position.y - 30))
        d.run(1.0 / 60)
        XCTAssertEqual(d.state, .notice)
    }

    func testSpeedIsCappedAndStopsBesideThePointer() {
        let d = Driver(pointer: SIMD2(100, 450))
        d.move(to: SIMD2(1340, 450))
        var top = 0.0
        d.onFrame = { top = max(top, d.brain.speed) }
        d.run(3)
        XCTAssertLessThanOrEqual(top, Tuning.maxSpeed)
        XCTAssertGreaterThan(top, 600)
        XCTAssertGreaterThanOrEqual(abs(d.brain.position.x - d.pointer.x), 16)
    }

    func testSitsAfterArrivingForOnePointTwoSeconds() {
        let d = Driver()
        d.move(by: 200, 0)
        XCTAssertNotNil(d.run(until: .arrived))
        let waited = d.run(until: .sit)
        XCTAssertEqual(waited!, Tuning.sitAfterArriving, accuracy: 0.04)
    }

    func testLoafsAtFourteenSecondsAndSleepsAtThirtyTwo() {
        let d = Driver()
        d.run(13.9)
        XCTAssertNotEqual(d.state, .loaf)
        d.run(0.2)
        XCTAssertEqual(d.state, .loaf)
        d.run(17.8)
        XCTAssertEqual(d.state, .loaf)
        d.run(0.2)
        XCTAssertEqual(d.state, .sleep)
    }

    func testStretchesOnWaking() {
        let d = Driver()
        d.run(33)
        d.move(by: 2, 0)
        d.run(1.0 / 60)
        XCTAssertEqual(d.state, .stretch)
        let waited = d.run(until: .sit)
        XCTAssertEqual(waited!, Tuning.stretchTime, accuracy: 0.04)
    }

    // MARK: Idle actions

    func testIdleActionsNeedAStillPointer() {
        let d = Driver()
        var seen = Set<CatState>()
        d.onFrame = { seen.insert(d.state) }
        for _ in 0..<12 {
            d.move(by: 0, 1, after: 0)
            d.run(1)
            d.move(by: 0, -1, after: 0)
        }
        XCTAssertTrue(seen.isDisjoint(with: [.groom, .yawn, .tilt]), "\(seen)")
    }

    func testIdleActionsNeverRepeatTwiceInARow() {
        var scheduler = IdleScheduler(seed: 3)
        var last: CatState?
        var seen = Set<CatState>()
        for _ in 0..<500 {
            let pick = scheduler.pick()
            XCTAssertNotEqual(pick, last)
            last = pick
            seen.insert(pick)
        }
        XCTAssertEqual(seen, [.groom, .yawn, .tilt])
    }

    func testIdleActionsAreSpacedTwoAndAHalfToSixSeconds() {
        var scheduler = IdleScheduler(seed: 5)
        for _ in 0..<200 {
            scheduler.schedule(after: 10)
            XCTAssertGreaterThanOrEqual(scheduler.nextTime, 12.5)
            XCTAssertLessThanOrEqual(scheduler.nextTime, 16)
        }
    }

    // MARK: Swat and pounce

    func testClickBesideTheCatSwatsAlternatingPaws() {
        let d = Driver()
        d.click()
        XCTAssertEqual(d.state, .swatL)
        d.run(0.2)
        d.click()
        XCTAssertEqual(d.state, .swatR)
        d.run(Tuning.swatTime - 0.03)
        XCTAssertEqual(d.state, .swatR)
        d.run(0.06)
        XCTAssertEqual(d.state, .sit)
    }

    /// A pointer far from the cat, before the cat has started to move.
    private func farDriver(_ distance: Double) -> Driver {
        let d = Driver(pointer: SIMD2(300, 450))
        d.move(by: distance, 0)
        return d
    }

    func testClickDistanceChoosesSwatOrPounce() {
        let near = farDriver(68)
        near.click()
        XCTAssertTrue(near.state.isSwat)

        let far = farDriver(73)
        far.click()
        XCTAssertEqual(far.state, .crouch)
    }

    func testPounceCrouchesThenLeapsThenSwats() {
        let d = farDriver(250)
        d.click()
        XCTAssertEqual(d.run(until: .pounce)!, Tuning.crouchTime, accuracy: 0.04)
        XCTAssertEqual(d.run(until: .swatL)!, Tuning.leapTime, accuracy: 0.04)
    }

    func testLeapReachesAtMostThreeHundredFortyPoints() {
        let d = farDriver(800)
        d.click()
        let start = d.brain.position.x
        d.run(until: .pounce)
        d.run(until: .move)
        XCTAssertEqual(d.brain.position.x - start, Tuning.leapMaxDistance, accuracy: 8)
    }

    func testPouncesAtOnceWhenAlreadyRunningFast() {
        let d = farDriver(700)
        d.run(0.4)
        XCTAssertGreaterThan(d.brain.speed, Tuning.fastRunSpeed)
        d.click()
        XCTAssertEqual(d.state, .pounce)
    }

    // MARK: Stalk

    func testStalkNeedsMoreThanOneHundredThirtyPoints() {
        let little = Driver()
        little.drift(128)
        XCTAssertEqual(little.state, .sit)

        let enough = Driver()
        enough.drift(137)
        XCTAssertEqual(enough.state, .stalk)
    }

    func testStalkSwatsTwiceAndCoolsDownForSixSeconds() {
        let d = Driver()
        let start = d.time
        d.drift(150)
        var swats: [CatState] = []
        d.onFrame = { if d.state.isSwat && swats.last != d.state { swats.append(d.state) } }
        d.run(2.5)
        XCTAssertEqual(swats, [.swatL, .swatR])
        d.drift(150)
        XCTAssertNotEqual(d.state, .stalk)
        d.run(start + Tuning.stalkCooldown - d.time + 0.1)
        d.drift(150)
        XCTAssertEqual(d.state, .stalk)
    }

    // MARK: Purr and dizzy

    func testPurrNeedsFiveGentleSwings() {
        let four = Driver()
        four.shake(count: 4, length: 30, gap: 0.15)
        XCTAssertNotEqual(four.state, .purr)

        let five = Driver()
        five.shake(count: 5, length: 30, gap: 0.15)
        XCTAssertEqual(five.state, .purr)
        XCTAssertEqual(five.run(until: .sit)!, Tuning.purrTime, accuracy: 0.3)
    }

    func testPurrIgnoresSwingsAtOrUnderTenPoints() {
        let d = Driver()
        d.shake(count: 8, length: 10, gap: 0.12)
        XCTAssertNotEqual(d.state, .purr)
    }

    func testPurrIgnoresSlowSwings() {
        let d = Driver()
        d.shake(count: 7, length: 30, gap: 0.3)
        XCTAssertNotEqual(d.state, .purr)
    }

    func testSwingsOfSixtyAreGentleAndSixtyOneAreHard() {
        let gentle = Driver()
        gentle.shake(count: 5, length: 60, gap: 0.1)
        XCTAssertEqual(gentle.state, .purr)

        let hard = Driver()
        hard.shake(count: 5, length: 61, gap: 0.1)
        XCTAssertEqual(hard.state, .dizzy)
    }

    func testDizzyNeedsFourHardSwingsQuickly() {
        let three = Driver()
        three.shake(count: 3, length: 100)
        XCTAssertNotEqual(three.state, .dizzy)

        let slow = Driver()
        slow.shake(count: 4, length: 100, gap: 0.24)
        XCTAssertNotEqual(slow.state, .dizzy)

        let four = Driver()
        four.shake(count: 4, length: 100)
        XCTAssertEqual(four.state, .dizzy)
        XCTAssertEqual(four.run(until: .sit)!, Tuning.dizzyTime, accuracy: 0.05)
    }

    func testDizzyCoolsDownForSevenSecondsAfterItEnds() {
        let d = Driver()
        d.shake(count: 4, length: 100)
        d.run(until: .sit)
        let ended = d.time
        d.run(Tuning.dizzyCooldown - 1)
        d.shake(count: 4, length: 100)
        XCTAssertNotEqual(d.state, .dizzy)
        d.run(ended + Tuning.dizzyCooldown - d.time + 1)
        d.shake(count: 4, length: 100)
        XCTAssertEqual(d.state, .dizzy)
    }

    // MARK: Roll

    func testRollSlowsDownAfterTheLastScrollAndUncurls() {
        let d = Driver()
        d.scroll(150)
        XCTAssertEqual(d.state, .roll)
        d.run(0.3)
        XCTAssertEqual(d.state, .roll)
        XCTAssertNotNil(d.run(until: .sit, limit: 4))
    }

    func testStrongerScrollRollsLonger() {
        func turns(_ delta: Double) -> Double {
            let d = Driver()
            d.scroll(delta)
            var spin = 0.0
            d.onFrame = { spin = max(spin, abs(d.brain.frame.pose.spin)) }
            d.run(until: .sit, limit: 5)
            return spin
        }
        XCTAssertGreaterThan(turns(280), turns(60) * 1.5)
    }

    // MARK: Priority, one adjacent pair at a time

    func testDizzyInterruptsRoll() {
        let d = Driver()
        d.scroll(200)
        d.shake(count: 4, length: 100)
        XCTAssertEqual(d.state, .dizzy)
        d.scroll(200)
        XCTAssertEqual(d.state, .dizzy)
    }

    func testRollInterruptsACrouchingPounce() {
        let d = farDriver(250)
        d.click()
        d.scroll(100)
        XCTAssertEqual(d.state, .roll)
        d.click()
        XCTAssertEqual(d.state, .roll)
    }

    func testPounceIsNotReplacedBySwat() {
        let d = farDriver(250)
        d.click()
        d.move(by: -230, 0)
        d.click()
        XCTAssertEqual(d.state, .crouch)
    }

    func testSwatInterruptsPurrButNotTheOtherWay() {
        let swatting = Driver()
        swatting.click()
        swatting.shake(count: 5, length: 30, gap: 0.06)
        XCTAssertTrue(swatting.state.isSwat)

        let purring = Driver()
        purring.shake(count: 5, length: 30, gap: 0.15)
        purring.click()
        XCTAssertTrue(purring.state.isSwat)
    }

    func testPurrInterruptsStalk() {
        let d = Driver()
        d.drift(150)
        XCTAssertEqual(d.state, .stalk)
        d.shake(count: 5, length: 30, gap: 0.15)
        XCTAssertEqual(d.state, .purr)
    }

    func testStalkInterruptsABaseState() {
        let sitting = Driver()
        sitting.drift(150)
        XCTAssertEqual(sitting.state, .stalk)
    }

    func testAirborneLeapFinishesBeforeDizzy() {
        let d = farDriver(250)
        d.click()
        d.run(until: .pounce)
        d.shake(count: 4, length: 100, gap: 0.05)
        XCTAssertEqual(d.state, .pounce)
        XCTAssertNotNil(d.run(until: .dizzy, limit: 0.5))
    }

    func testAirborneLeapFinishesBeforeRoll() {
        let d = farDriver(250)
        d.click()
        d.run(until: .pounce)
        d.scroll(120)
        XCTAssertEqual(d.state, .pounce)
        XCTAssertNotNil(d.run(until: .roll, limit: 0.5))
    }

    func testReactionsWakeASleepingCat() {
        let clicked = Driver()
        clicked.run(33)
        clicked.click()
        XCTAssertTrue(clicked.state.isSwat)

        let scrolled = Driver()
        scrolled.run(33)
        scrolled.scroll(50)
        XCTAssertEqual(scrolled.state, .roll)
    }

    // MARK: Standing spot

    func testNeverStopsOverTheClickPoint() {
        let xs = [0.0, 3, 40, 70, 720, 1370, 1437, 1440]
        let ys = [0.0, 3, 60, 450, 860, 897, 900]
        for scale in [0.64, 0.96, 1.28] {
            let d = Driver(scale: scale)
            for x in xs {
                for y in ys {
                    d.move(to: SIMD2(x, y))
                    d.run(3)
                    let cat = d.brain.position
                    let s = d.brain.scale
                    let covered = abs(x - cat.x) < 50 * s + 4 && y > cat.y - 100 * s && y < cat.y + 12 * s
                    XCTAssertFalse(covered, "scale \(scale) pointer \(x),\(y) cat \(cat) \(d.state)")
                    XCTAssertGreaterThanOrEqual(hypot(x - cat.x, y - cat.y), 16)
                }
            }
        }
    }

    func testStandsOnTheSideItComesFrom() {
        let d = Driver(pointer: SIMD2(700, 450))
        d.move(to: SIMD2(1100, 450))
        d.run(3)
        XCTAssertLessThan(d.brain.position.x, 1100)
        d.move(to: SIMD2(400, 450))
        d.run(3)
        XCTAssertGreaterThan(d.brain.position.x, 400)
    }

    func testWalksAcrossDisplays() {
        let left = CGRect(x: -1920, y: 0, width: 1920, height: 1080)
        let d = Driver(screens: [Driver.screen, left])
        d.move(to: SIMD2(-900, 600))
        d.run(5)
        XCTAssertLessThan(d.brain.position.x, -700)
        XCTAssertEqual(d.brain.position.y, 600 + 30 * 0.96, accuracy: 4)
    }

    // MARK: Menus, forced sleep, Reduce Motion

    func testShrinksAndStandsOutsideAnOpenMenu() {
        let d = Driver()
        let menu = CGRect(x: 720, y: 450, width: 240, height: 300)
        d.brain.setMenu(menu, at: d.time)
        d.run(0.2)
        XCTAssertEqual(d.brain.scale, 0.96 * 0.45, accuracy: 0.03)
        d.move(to: SIMD2(800, 600))
        d.run(1.5)
        XCTAssertLessThan(d.brain.position.x, menu.minX)
        XCTAssertEqual(d.brain.position.y, 600 + 30 * d.brain.scale, accuracy: 4)
        d.brain.setMenu(nil, at: d.time)
        d.run(0.4)
        XCTAssertEqual(d.brain.scale, 0.96, accuracy: 0.03)
    }

    func testStandsRightOfAMenuWithNoRoomOnTheLeft() {
        let d = Driver(pointer: SIMD2(120, 450))
        let menu = CGRect(x: 10, y: 440, width: 240, height: 300)
        d.brain.setMenu(menu, at: d.time)
        d.run(1.5)
        XCTAssertGreaterThan(d.brain.position.x, menu.maxX)
    }

    func testAClickWhileAMenuIsOpenTapsInPlace() {
        let d = Driver()
        let menu = CGRect(x: 720, y: 450, width: 240, height: 300)
        d.brain.setMenu(menu, at: d.time)
        d.move(to: SIMD2(900, 600))
        d.run(1.5)
        let place = d.brain.position
        d.click()
        XCTAssertEqual(d.state, .swatL)
        // Choosing an item closes the menu at once; the tap still plays where the cat is.
        d.brain.setMenu(nil, at: d.time)
        d.run(0.4)
        XCTAssertEqual(d.state, .swatL)
        XCTAssertEqual(d.brain.position, place)
        d.run(2)
        XCTAssertEqual(d.state, .sit)
    }

    func testIgnoresGesturesWhileAMenuIsOpen() {
        let d = Driver()
        d.brain.setMenu(CGRect(x: 900, y: 450, width: 240, height: 300), at: d.time)
        var seen = Set<CatState>()
        d.onFrame = { seen.insert(d.state) }
        d.scroll(200)
        d.shake(count: 5, length: 100)
        d.shake(count: 6, length: 30)
        d.drift(200)
        d.run(1)
        XCTAssertTrue(seen.isDisjoint(with: [.swatL, .swatR, .crouch, .pounce, .roll, .purr, .dizzy, .stalk]), "\(seen)")
    }

    func testForcedSleepStaysPutAndIgnoresEverything() {
        let d = Driver()
        d.brain.setForcedSleep(true, at: d.time)
        let place = d.brain.position
        d.move(by: 500, 0)
        d.click()
        d.scroll(200)
        d.shake(count: 5, length: 100)
        d.run(2)
        XCTAssertEqual(d.state, .sleep)
        XCTAssertEqual(d.brain.position, place)
        d.brain.setForcedSleep(false, at: d.time)
        XCTAssertEqual(d.state, .stretch)
    }

    func testReduceMotionAllowsOnlyWalkingAndPoses() {
        let d = farDriver(500)
        d.brain.reduceMotion = true
        var seen = Set<CatState>()
        var top = 0.0, spin = 0.0, lift = 0.0
        d.onFrame = {
            seen.insert(d.state)
            top = max(top, d.brain.speed)
            spin = max(spin, abs(d.brain.frame.pose.spin))
            lift = max(lift, d.brain.frame.pose.lift)
        }
        d.click()
        d.scroll(300)
        d.run(6)
        d.shake(count: 4, length: 100)
        d.run(1)
        XCTAssertTrue(seen.contains(.dizzy))
        XCTAssertTrue(seen.isDisjoint(with: [.roll, .pounce, .crouch]), "\(seen)")
        XCTAssertLessThanOrEqual(top, Tuning.runSpeed * 0.75 * 0.96 + 1)
        XCTAssertEqual(spin, 0)
        XCTAssertEqual(lift, 0, accuracy: 0.5)
    }

    func testTurningReduceMotionOnStopsARoll() {
        let d = Driver()
        d.scroll(300)
        d.run(0.3)
        d.brain.reduceMotion = true
        d.run(0.1)
        XCTAssertEqual(d.state, .sit)
        XCTAssertEqual(d.brain.frame.pose.spin, 0)
    }

    // MARK: First launch

    func testStepsOutFromUnderTheIconThenGoesToThePointer() {
        let d = Driver()
        let door = SIMD2(1200.0, 40.0)
        d.brain.enter(from: door, at: d.time)
        XCTAssertEqual(d.brain.position, door)
        XCTAssertLessThan(d.brain.scale, 0.4)
        var top = 0.0
        d.onFrame = { top = max(top, d.brain.speed) }
        d.run(2.4)
        XCTAssertLessThan(abs(d.brain.position.x - door.x), 2)
        XCTAssertGreaterThan(d.brain.position.y, door.y + 100)
        XCTAssertLessThanOrEqual(top, Tuning.runSpeed * 0.75 * 0.96 + 1)
        d.run(4)
        XCTAssertLessThan(abs(d.brain.position.x - d.pointer.x), 80)
        XCTAssertEqual(d.brain.scale, 0.96, accuracy: 0.01)
    }

    // MARK: Frame rate

    func testMovingWakesTheFrameRateOnlyWhenNotForcedAsleep() {
        let asleep = Driver()
        asleep.run(40)
        asleep.move(by: 5, 0)
        XCTAssertEqual(asleep.brain.preferredFPS, Tuning.activeFPS)

        let forced = Driver()
        forced.brain.setForcedSleep(true, at: forced.time)
        forced.run(5)
        forced.move(by: 5, 0)
        XCTAssertEqual(forced.brain.preferredFPS, Tuning.sleepingFPS)
    }

    func testFrameRateDropsWithTheState() {
        let d = Driver()
        d.run(1.6)
        XCTAssertEqual(d.brain.preferredFPS, Tuning.sittingFPS)
        d.move(by: 300, 0)
        d.run(0.3)
        XCTAssertEqual(d.brain.preferredFPS, Tuning.activeFPS)
        d.run(40)
        XCTAssertEqual(d.state, .sleep)
        XCTAssertEqual(d.brain.preferredFPS, Tuning.sleepingFPS)
    }

    func testSurvivesSlowFrames() {
        let d = Driver()
        d.move(by: 400, 0)
        var t = d.time
        for _ in 0..<40 {
            t += 0.2
            d.brain.update(to: t)
        }
        XCTAssertTrue(d.brain.position.x.isFinite)
        XCTAssertEqual(d.brain.position.x, d.pointer.x - StandingSpot.offset(scale: 0.96), accuracy: 2)
        XCTAssertLessThan(abs(d.brain.frame.pose.ear), 2)
    }
}
