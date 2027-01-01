import CatcurCore
import Foundation

/// Tracks the screen rectangle a drawing would paint, following the transform stack.
final class BoundsCanvas: Canvas {
    private struct Matrix {
        var a = 1.0, b = 0.0, c = 0.0, d = 1.0, e = 0.0, f = 0.0

        func apply(_ x: Double, _ y: Double) -> SIMD2<Double> { SIMD2(a * x + c * y + e, b * x + d * y + f) }

        func concatenating(_ m: Matrix) -> Matrix {
            Matrix(a: a * m.a + c * m.b, b: b * m.a + d * m.b, c: a * m.c + c * m.d, d: b * m.c + d * m.d,
                   e: a * m.e + c * m.f + e, f: b * m.e + d * m.f + f)
        }

        var magnitude: Double { max(hypot(a, b), hypot(c, d)) }
    }

    private var matrix = Matrix()
    private var stack: [Matrix] = []
    private var path: (minX: Double, minY: Double, maxX: Double, maxY: Double) = (.infinity, .infinity, -.infinity, -.infinity)
    private(set) var minX = Double.infinity, minY = Double.infinity, maxX = -Double.infinity, maxY = -Double.infinity

    private func point(_ x: Double, _ y: Double, radius: Double = 0) {
        let p = matrix.apply(x, y), r = radius * matrix.magnitude
        path = (min(path.minX, p.x - r), min(path.minY, p.y - r), max(path.maxX, p.x + r), max(path.maxY, p.y + r))
    }

    private func paint(_ grow: Double) {
        guard path.minX <= path.maxX else { return }
        minX = min(minX, path.minX - grow)
        minY = min(minY, path.minY - grow)
        maxX = max(maxX, path.maxX + grow)
        maxY = max(maxY, path.maxY + grow)
    }

    func save() { stack.append(matrix) }
    func restore() { matrix = stack.removeLast() }
    func translate(_ x: Double, _ y: Double) { matrix = matrix.concatenating(Matrix(e: x, f: y)) }
    func scale(_ x: Double, _ y: Double) { matrix = matrix.concatenating(Matrix(a: x, d: y)) }
    func transform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) {
        matrix = matrix.concatenating(Matrix(a: a, b: b, c: c, d: d, e: e, f: f))
    }
    func setAlpha(_ alpha: Double) {}
    func beginPath() { path = (.infinity, .infinity, -.infinity, -.infinity) }
    func move(_ x: Double, _ y: Double) { point(x, y) }
    func line(_ x: Double, _ y: Double) { point(x, y) }
    func quad(_ cx: Double, _ cy: Double, _ x: Double, _ y: Double) { point(cx, cy); point(x, y) }
    func curve(_ c1x: Double, _ c1y: Double, _ c2x: Double, _ c2y: Double, _ x: Double, _ y: Double) { point(c1x, c1y); point(c2x, c2y); point(x, y) }
    func arc(_ x: Double, _ y: Double, _ r: Double, _ start: Double, _ end: Double) { point(x, y, radius: r) }
    func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) { point(x, y, radius: max(rx, ry)) }
    func closePath() {}
    func fill(_ color: RGBA) { paint(0) }
    func stroke(_ color: RGBA, width: Double) { paint(width / 2 * matrix.magnitude) }
    func clip() {}
    func fillLinear(from: SIMD2<Double>, to: SIMD2<Double>, _ stops: [GradientStop]) { paint(0) }
    func fillRadial(center: SIMD2<Double>, radius: Double, _ stops: [GradientStop]) { paint(0) }
}
