import XCTest
@testable import CatcurCore

final class LaserTrailTests: XCTestCase {
    func testPointsExpireAfterTheTrailTime() {
        var trail = LaserTrail()
        trail.add(SIMD2(0, 0), at: 1)
        trail.add(SIMD2(10, 0), at: 1.05)
        XCTAssertEqual(trail.points(at: 1.1).count, 2)
        XCTAssertEqual(trail.points(at: 1.17).count, 1)
        XCTAssertEqual(trail.points(at: 1.2).count, 0)
    }

    func testTrailStaysWithinReachOfTheDot() {
        var trail = LaserTrail()
        for i in 0..<6 { trail.add(SIMD2(Double(i) * 40, Double(i) * 30), at: 1 + Double(i) * 0.016) }
        let points = trail.points(at: 1.09)
        let head = points.last!.position
        XCTAssertEqual(points.count, 3)
        XCTAssertEqual(points.first!.position.x - head.x, -44.8, accuracy: 0.01)
        XCTAssertEqual(points.first!.position.y - head.y, -33.6, accuracy: 0.01)
    }
}
