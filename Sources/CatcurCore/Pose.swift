/// A point or direction in the cat's local space: x forward, y to the cat's right, z up.
public typealias V3 = SIMD3<Double>

/// One frame of the skeleton. A fixed-size value, so posing and blending never allocate.
public struct Pose: Equatable {
    public var hip = V3(-17, 0, 25)
    public var chest = V3(12, 0, 27)
    public var hipR = 15.0
    public var chestR = 13.5
    public var head = V3(23, 0, 57)
    public var look = V3(0, 0, 0)
    public var fl = V3(14, -9, 5)
    public var fr = V3(14, 9, 5)
    public var bl = V3(-19, -10, 5)
    public var br = V3(-19, 10, 5)
    /// Pitch, pitch bend per segment, yaw, yaw bend per segment.
    public var tail = SIMD4<Double>(1.05, 0.1, 0, 0)
    public var lift = 0.0
    public var spin = 0.0
    public var ear = 0.0
    public var eye = 1.0
    public var happy = 0.0
    public var dizzy = 0.0
    public var zzz = 0.0
    public var wind = 0.2
    public var pupil = 0.3
    public var mouth = 0.0
    public var heart = 0.0
    public var ball = 0.0
    public var wrap = 0.0

    public init() {}

    public static func mix(_ a: Pose, _ b: Pose, _ k: Double) -> Pose {
        func m(_ x: Double, _ y: Double) -> Double { x + (y - x) * k }
        func v(_ x: V3, _ y: V3) -> V3 { x + (y - x) * k }
        var o = Pose()
        o.hip = v(a.hip, b.hip)
        o.chest = v(a.chest, b.chest)
        o.hipR = m(a.hipR, b.hipR)
        o.chestR = m(a.chestR, b.chestR)
        o.head = v(a.head, b.head)
        o.look = v(a.look, b.look)
        o.fl = v(a.fl, b.fl)
        o.fr = v(a.fr, b.fr)
        o.bl = v(a.bl, b.bl)
        o.br = v(a.br, b.br)
        o.tail = a.tail + (b.tail - a.tail) * k
        o.lift = m(a.lift, b.lift)
        o.spin = m(a.spin, b.spin)
        o.ear = m(a.ear, b.ear)
        o.eye = m(a.eye, b.eye)
        o.happy = m(a.happy, b.happy)
        o.dizzy = m(a.dizzy, b.dizzy)
        o.zzz = m(a.zzz, b.zzz)
        o.wind = m(a.wind, b.wind)
        o.pupil = m(a.pupil, b.pupil)
        o.mouth = m(a.mouth, b.mouth)
        o.heart = m(a.heart, b.heart)
        o.ball = m(a.ball, b.ball)
        o.wrap = m(a.wrap, b.wrap)
        return o
    }
}
