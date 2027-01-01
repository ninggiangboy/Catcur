import Foundation

/// Turns the skeleton to face `yaw` and projects it with a fixed camera pitch.
/// Yaw 0 faces right on screen, π/2 faces the viewer.
public struct Projection {
    public static let pitch = 0.42
    static let sinP = sin(pitch)
    static let cosP = cos(pitch)

    let cosYaw: Double
    let sinYaw: Double
    let cosSpin: Double
    let sinSpin: Double
    let lift: Double

    public init(yaw: Double, spin: Double = 0, lift: Double = 0) {
        cosYaw = cos(yaw)
        sinYaw = sin(yaw)
        cosSpin = cos(spin)
        sinSpin = sin(spin)
        self.lift = lift
    }

    /// Rotates a direction by the roll spin, then by the heading.
    public func rotate(_ v: V3) -> V3 {
        let x = v.x * cosSpin + v.z * sinSpin
        let z = -v.x * sinSpin + v.z * cosSpin
        return V3(x * cosYaw - v.y * sinYaw, x * sinYaw + v.y * cosYaw, z)
    }

    /// Local point to world point. Rolling turns around the height of the body's middle.
    public func world(_ v: V3) -> V3 {
        var q = rotate(V3(v.x, v.y, v.z - 26))
        q.z += 26 + lift
        return q
    }

    public func project(_ w: V3) -> SIMD2<Double> {
        SIMD2(w.x, w.y * Self.sinP - w.z * Self.cosP)
    }

    /// Larger is closer to the viewer.
    public func depth(_ w: V3) -> Double {
        w.y * Self.cosP + w.z * Self.sinP
    }
}
