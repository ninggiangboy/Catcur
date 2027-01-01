import CoreGraphics
import XCTest
@testable import CatcurCore

/// Nothing the cat draws may leave its panel.
final class PanelFitTests: XCTestCase {
    private struct Reach {
        var left = 0.0, right = 0.0, up = 0.0, down = 0.0

        mutating func add(_ canvas: BoundsCanvas, feet: SIMD2<Double>) {
            left = max(left, feet.x - canvas.minX)
            right = max(right, canvas.maxX - feet.x)
            up = max(up, feet.y - canvas.minY)
            down = max(down, canvas.maxY - feet.y)
        }
    }

    private func assertFits(_ reach: Reach, _ size: CatSize, _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let panel = size.panel
        print("\(label) \(size): left \(Int(reach.left.rounded(.up))) right \(Int(reach.right.rounded(.up))) up \(Int(reach.up.rounded(.up))) down \(Int(reach.down.rounded(.up)))")
        XCTAssertLessThanOrEqual(reach.left, panel.anchor.x, "\(label) \(size) left", file: file, line: line)
        XCTAssertLessThanOrEqual(reach.right, panel.side - panel.anchor.x, "\(label) \(size) right", file: file, line: line)
        XCTAssertLessThanOrEqual(reach.up, panel.anchor.y, "\(label) \(size) up", file: file, line: line)
        XCTAssertLessThanOrEqual(reach.down, panel.side - panel.anchor.y, "\(label) \(size) down", file: file, line: line)
    }

    /// Extents grow in proportion to the scale, so the poses are drawn once at scale 1.
    func testEveryPoseFitsInEveryDirection() {
        let drawer = CatDrawer()
        var unit = Reach()
        for name in PoseName.allCases {
            for step in 0..<14 {
                let t = Double(step) * 0.137
                for direction in 0..<12 {
                    let canvas = BoundsCanvas()
                    drawer.draw(canvas, PoseLibrary.pose(name, t), DrawOptions(yaw: Double(direction) * .pi / 6, time: t))
                    unit.add(canvas, feet: .zero)
                }
            }
        }
        for size in CatSize.allCases {
            let k = size.scale
            assertFits(Reach(left: unit.left * k, right: unit.right * k, up: unit.up * k, down: unit.down * k), size, "poses")
        }
    }

    /// The other cats are bigger or longer in places. Fewer samples keep the run short.
    func testEveryCatFitsInEveryDirection() {
        let drawer = CatDrawer()
        for kind in CatKind.allCases where kind != .catcur {
            // A coat with a chest patch draws the most.
            let coat = kind.coats.first { $0.bib != nil } ?? kind.coats[0]
            var unit = Reach()
            var widest = 0.0
            for name in PoseName.allCases {
                for step in 0..<5 {
                    let t = Double(step) * 0.383
                    for direction in 0..<8 {
                        let canvas = BoundsCanvas()
                        drawer.draw(canvas, PoseLibrary.pose(name, t), DrawOptions(yaw: Double(direction) * .pi / 4, time: t, look: CatLook(kind, coat: coat.id)))
                        unit.add(canvas, feet: .zero)
                        widest = max(widest, canvas.maxX - canvas.minX, canvas.maxY - canvas.minY)
                    }
                }
            }
            for size in CatSize.allCases {
                let k = size.scale
                assertFits(Reach(left: unit.left * k, right: unit.right * k, up: unit.up * k, down: unit.down * k), size, "\(kind) poses")
            }
            // The outline is traced on a grid 174.8 units wide, centered on the cat.
            XCTAssertLessThan(widest, 172, "\(kind)")
        }
    }

    /// The live cat adds leaps, landing squash, tail swing and effects on top of the poses.
    func testLiveBehaviorFits() {
        for size in CatSize.allCases { checkLive(.catcur, size) }
        // The large size has the least room for its scale.
        for kind in CatKind.allCases where kind != .catcur { checkLive(kind, .large) }
    }

    private func checkLive(_ kind: CatKind, _ size: CatSize) {
        let drawer = CatDrawer()
        var reach = Reach()
        let d = Driver(scale: size.scale)
        var frame = 0
        d.onFrame = {
            frame += 1
            if frame % 4 != 0 { return }
            let f = d.brain.frame
            let canvas = BoundsCanvas()
            drawer.draw(canvas, f.pose, DrawOptions(x: f.position.x, y: f.position.y, scale: f.scale, yaw: f.yaw, time: d.time, look: CatLook(kind)))
            reach.add(canvas, feet: f.position)
        }
        for target in [SIMD2(1300.0, 450.0), SIMD2(200, 450), SIMD2(700, 120), SIMD2(700, 850), SIMD2(1300, 100)] {
            d.move(to: target)
            d.run(0.5)
            d.click()
            d.run(2.5)
            d.click()
            d.run(0.7)
        }
        d.shake(count: 4, length: 100)
        d.run(3)
        d.shake(count: 5, length: 30, gap: 0.15)
        d.run(3)
        d.scroll(300)
        d.run(3)
        d.run(45)
        d.move(by: 3, 0)
        d.run(2)
        assertFits(reach, size, "\(kind) live")
    }
}
