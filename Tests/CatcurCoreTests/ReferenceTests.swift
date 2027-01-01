import XCTest
@testable import CatcurCore

/// Compares the Swift port with calls recorded from docs/design/source/catcur.js.
final class ReferenceTests: XCTestCase {
    private static let reference: [String: Any] = {
        let url = Bundle.module.url(forResource: "reference", withExtension: "json", subdirectory: "Fixtures")!
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
    }()

    private func entries(_ key: String) -> [[String: Any]] {
        Self.reference[key] as! [[String: Any]]
    }

    func testPosesMatch() {
        for entry in entries("poses") {
            let name = PoseName(rawValue: entry["name"] as! String)!
            let t = entry["t"] as! Double
            let expected = entry["pose"] as! [String: Any]
            let pose = PoseLibrary.pose(name, t)
            let actual: [String: [Double]] = [
                "hip": [pose.hip.x, pose.hip.y, pose.hip.z], "chest": [pose.chest.x, pose.chest.y, pose.chest.z],
                "hipR": [pose.hipR], "chestR": [pose.chestR],
                "head": [pose.head.x, pose.head.y, pose.head.z], "look": [pose.look.x, pose.look.y, pose.look.z],
                "fl": [pose.fl.x, pose.fl.y, pose.fl.z], "fr": [pose.fr.x, pose.fr.y, pose.fr.z],
                "bl": [pose.bl.x, pose.bl.y, pose.bl.z], "br": [pose.br.x, pose.br.y, pose.br.z],
                "tail": [pose.tail[0], pose.tail[1], pose.tail[2], pose.tail[3]],
                "lift": [pose.lift], "spin": [pose.spin], "ear": [pose.ear], "eye": [pose.eye], "happy": [pose.happy],
                "dizzy": [pose.dizzy], "zzz": [pose.zzz], "wind": [pose.wind], "pupil": [pose.pupil],
                "mouth": [pose.mouth], "heart": [pose.heart], "ball": [pose.ball], "wrap": [pose.wrap],
            ]
            XCTAssertEqual(Set(expected.keys), Set(actual.keys))
            for (key, values) in actual {
                let raw = expected[key]!
                let want = (raw as? [Double]) ?? [raw as! Double]
                for (a, b) in zip(values, want) {
                    XCTAssertEqual(a, b, accuracy: 0.01, "\(name) t=\(t) \(key)")
                }
            }
        }
    }

    func testDrawingCallsMatch() {
        let drawer = CatDrawer()
        for entry in entries("draws") {
            let name = PoseName(rawValue: entry["name"] as! String)!
            let t = entry["t"] as! Double, yaw = entry["yaw"] as! Double
            let recorder = RecordingCanvas()
            drawer.draw(recorder, PoseLibrary.pose(name, t), DrawOptions(x: 100, y: 150, scale: 0.96, yaw: yaw, time: t))
            assertSame(recorder.ops, entry["ops"] as! [[Any]], "\(name) t=\(t) yaw=\(yaw)")
        }
    }

    func testLaserCallsMatch() {
        for entry in entries("lasers") {
            let trail = (entry["trail"] as! [[Double]]).map { TrailPoint(SIMD2($0[0], $0[1]), age: $0[2]) }
            let recorder = RecordingCanvas()
            LaserDrawing.draw(recorder, x: 100, y: 90, scale: entry["scale"] as! Double, trail: trail, sinceClick: entry["click"] as? Double)
            assertSame(recorder.ops, entry["ops"] as! [[Any]], "laser scale=\(entry["scale"]!)")
        }
    }

    private func assertSame(_ actual: [RecordingCanvas.Op], _ expected: [[Any]], _ label: String, file: StaticString = #filePath, line: UInt = #line) {
        for (index, (a, e)) in zip(actual, expected).enumerated() {
            let name = e[0] as! String
            let values = e.dropFirst().map { ($0 as! NSNumber).doubleValue }
            if a.name != name || a.values.count != values.count || zip(a.values, values).contains(where: { abs($0 - $1) > 0.01 }) {
                XCTFail("\(label) op \(index): got \(a.name) \(a.values), want \(name) \(values)", file: file, line: line)
                return
            }
        }
        XCTAssertEqual(actual.count, expected.count, label, file: file, line: line)
    }
}
