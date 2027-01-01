/// A color with components in 0...255 and alpha in 0...1, matching the design's values.
public struct RGBA: Equatable {
    public var r: Double
    public var g: Double
    public var b: Double
    public var a: Double

    public init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init(hex: UInt32, a: Double = 1) {
        self.init(Double((hex >> 16) & 255), Double((hex >> 8) & 255), Double(hex & 255), a)
    }
}

public struct GradientStop {
    public var at: Double
    public var color: RGBA

    public init(_ at: Double, _ color: RGBA) {
        self.at = at
        self.color = color
    }
}

/// The drawing operations the cat and laser need, in a y-down coordinate space.
/// The path survives `fill` and `stroke` until the next `beginPath`.
public protocol Canvas: AnyObject {
    func save()
    func restore()
    func translate(_ x: Double, _ y: Double)
    func scale(_ x: Double, _ y: Double)
    func transform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double)
    func setAlpha(_ alpha: Double)
    func beginPath()
    func move(_ x: Double, _ y: Double)
    func line(_ x: Double, _ y: Double)
    func quad(_ cx: Double, _ cy: Double, _ x: Double, _ y: Double)
    func curve(_ c1x: Double, _ c1y: Double, _ c2x: Double, _ c2y: Double, _ x: Double, _ y: Double)
    /// Angles in radians; the arc runs in the direction of increasing angle.
    func arc(_ x: Double, _ y: Double, _ r: Double, _ start: Double, _ end: Double)
    func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double)
    func closePath()
    func fill(_ color: RGBA)
    func stroke(_ color: RGBA, width: Double)
    func clip()
    func fillLinear(from: SIMD2<Double>, to: SIMD2<Double>, _ stops: [GradientStop])
    func fillRadial(center: SIMD2<Double>, radius: Double, _ stops: [GradientStop])
}
