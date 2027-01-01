import Foundation

public struct TrailPoint: Equatable {
    public var position: SIMD2<Double>
    /// 0 when just laid down, 1 when it disappears.
    public var age: Double

    public init(_ position: SIMD2<Double>, age: Double) {
        self.position = position
        self.age = age
    }
}

/// Hot core on the pointer's hot spot, a glow that melts away, a light streak when moving, a flash on click.
public enum LaserDrawing {
    static let clickDuration = 0.32

    private static func red(_ a: Double) -> RGBA { RGBA(255, 24, 58, a) }

    /// `trail` lists the newest point last. `sinceClick` is nil when there was no recent click.
    public static func draw(_ g: Canvas, x: Double, y: Double, scale k: Double, trail: [TrailPoint] = [], sinceClick: Double? = nil) {
        drawTrail(g, x: x, y: y, scale: k, trail: trail)
        drawDot(g, x: x, y: y, scale: k, sinceClick: sinceClick)
    }

    public static func drawTrail(_ g: Canvas, x: Double, y: Double, scale k: Double, trail: [TrailPoint]) {
        let m = trail.count
        if m <= 2 { return }

        /// One tapered ribbon, so overlapping segments never show.
        func streak(_ width: Double, _ alpha: Double) {
            var left: [SIMD2<Double>] = []
            var right: [SIMD2<Double>] = []
            var length = 0.0
            for i in 0..<m {
                let p0 = trail[max(0, i - 1)].position, p1 = trail[min(m - 1, i + 1)].position
                let dx = p1.x - p0.x, dy = p1.y - p0.y
                var d = hypot(dx, dy)
                if d == 0 { d = 1 }
                let h = width * k * pow(Double(i) / Double(m - 1), 1.3)
                let v = trail[i].position
                if i > 0 { length += hypot(v.x - trail[i - 1].position.x, v.y - trail[i - 1].position.y) }
                left.append(SIMD2(v.x - dy / d * h, v.y + dx / d * h))
                right.append(SIMD2(v.x + dy / d * h, v.y - dx / d * h))
            }
            if length < 2 { return }
            g.beginPath()
            for (n, v) in (left + right.reversed()).enumerated() {
                if n == 0 { g.move(v.x, v.y) } else { g.line(v.x, v.y) }
            }
            g.closePath()
            g.fillLinear(from: trail[0].position, to: SIMD2(x, y), [
                GradientStop(0, RGBA(255, 30, 60, 0)), GradientStop(1, RGBA(255, 30, 60, alpha)),
            ])
        }
        streak(4.2, 0.16)
        streak(2.1, 0.75)
    }

    /// The dot does not change between clicks, so the app renders it once and reuses the image.
    public static func drawDot(_ g: Canvas, x: Double, y: Double, scale k: Double, sinceClick: Double? = nil) {
        let c = sinceClick ?? 9
        let hit = c < clickDuration ? 1 - c / clickDuration : 0
        let radius = 11 * k * (1 + hit * 0.35)

        func blob(_ r: Double, _ stops: [GradientStop]) {
            g.beginPath()
            g.arc(x, y, r, 0, 2 * .pi)
            g.fillRadial(center: SIMD2(x, y), radius: r, stops)
        }
        let glow = [0.6, 0.5, 0.33, 0.2, 0.11, 0.05, 0.015, 0]
        blob(radius, glow.enumerated().map { GradientStop(Double($0.offset) / 7, red($0.element)) })
        if hit > 0 {
            let e = 1 - hit * hit
            g.beginPath()
            g.arc(x, y, (5 + 9 * e) * k, 0, 2 * .pi)
            g.stroke(RGBA(255, 45, 72, 0.7 * hit), width: 1.1 * k * hit)
        }
        let core = 3.3 * k * (1 - 0.2 * hit)
        blob(core * 1.75, [
            GradientStop(0, RGBA(255, 170, 182, 0.4)),
            GradientStop(0.55, RGBA(255, 170, 182, 0.34)),
            GradientStop(1, RGBA(255, 205, 212, 0)),
        ])
        blob(core * 1.12, [
            GradientStop(0, RGBA(hex: 0xFFC9D0)),
            GradientStop(0.22, RGBA(hex: 0xFF8093)),
            GradientStop(0.5, RGBA(hex: 0xFF2A48)),
            GradientStop(0.84, RGBA(hex: 0xF60F35)),
            GradientStop(1, RGBA(246, 15, 53, 0)),
        ])
    }
}

/// Recent pointer positions, as a light streak that fades in 0.14 s.
public struct LaserTrail {
    private var samples: [(position: SIMD2<Double>, time: Double)] = []

    public init() {}

    public var isEmpty: Bool { samples.isEmpty }

    public mutating func add(_ position: SIMD2<Double>, at time: Double) {
        if samples.last?.position != position { samples.append((position, time)) }
    }

    public mutating func clear() { samples.removeAll(keepingCapacity: true) }

    /// Live points, oldest first, no farther than `trailMaxReach` from the newest one.
    public mutating func points(at time: Double) -> [TrailPoint] {
        samples.removeAll { time - $0.time >= Tuning.trailTime }
        guard let head = samples.last?.position else { return [] }
        var result: [TrailPoint] = []
        for sample in samples.reversed() {
            let dx = sample.position.x - head.x, dy = sample.position.y - head.y
            let distance = hypot(dx, dy)
            let age = (time - sample.time) / Tuning.trailTime
            if distance > Tuning.trailMaxReach {
                let previous = result.last?.position ?? head
                // Stop on the circle, between the last point inside it and this one.
                let px = previous.x - head.x, py = previous.y - head.y
                let sx = dx - px, sy = dy - py
                let a = sx * sx + sy * sy, b = 2 * (px * sx + py * sy), c = px * px + py * py - Tuning.trailMaxReach * Tuning.trailMaxReach
                let u = (-b + max(0, b * b - 4 * a * c).squareRoot()) / (2 * a)
                result.append(TrailPoint(SIMD2(head.x + px + sx * u, head.y + py + sy * u), age: age))
                break
            }
            result.append(TrailPoint(sample.position, age: age))
        }
        return result.reversed()
    }
}
