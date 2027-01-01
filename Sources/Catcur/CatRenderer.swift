import CatcurCore
import CoreGraphics

/// Core Graphics behind the drawing code. Expects a context already set to y-down points.
final class CGCanvas: Canvas {
    static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

    private let context: CGContext
    private var path = CGMutablePath()

    init(_ context: CGContext) {
        self.context = context
        context.setLineCap(.round)
        context.setLineJoin(.round)
    }

    private func color(_ c: RGBA) -> CGColor {
        CGColor(srgbRed: c.r / 255, green: c.g / 255, blue: c.b / 255, alpha: c.a)
    }

    func save() { context.saveGState() }
    func restore() { context.restoreGState() }
    func translate(_ x: Double, _ y: Double) { context.translateBy(x: x, y: y) }
    func scale(_ x: Double, _ y: Double) { context.scaleBy(x: x, y: y) }
    func transform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) {
        context.concatenate(CGAffineTransform(a: a, b: b, c: c, d: d, tx: e, ty: f))
    }
    func setAlpha(_ alpha: Double) { context.setAlpha(alpha) }

    func beginPath() { path = CGMutablePath() }
    func move(_ x: Double, _ y: Double) { path.move(to: CGPoint(x: x, y: y)) }
    func line(_ x: Double, _ y: Double) { path.addLine(to: CGPoint(x: x, y: y)) }
    func quad(_ cx: Double, _ cy: Double, _ x: Double, _ y: Double) {
        path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
    }
    func curve(_ c1x: Double, _ c1y: Double, _ c2x: Double, _ c2y: Double, _ x: Double, _ y: Double) {
        path.addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: c1x, y: c1y), control2: CGPoint(x: c2x, y: c2y))
    }
    func arc(_ x: Double, _ y: Double, _ r: Double, _ start: Double, _ end: Double) {
        path.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: start, endAngle: end, clockwise: false)
    }
    func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) {
        path.addEllipse(in: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }
    func closePath() { path.closeSubpath() }

    func fill(_ c: RGBA) {
        context.addPath(path)
        context.setFillColor(color(c))
        context.fillPath()
    }

    func stroke(_ c: RGBA, width: Double) {
        context.addPath(path)
        context.setStrokeColor(color(c))
        context.setLineWidth(width)
        context.strokePath()
    }

    func clip() {
        context.addPath(path)
        context.clip()
    }

    private func gradient(_ stops: [GradientStop]) -> CGGradient? {
        CGGradient(colorsSpace: Self.colorSpace, colors: stops.map { color($0.color) } as CFArray, locations: stops.map { CGFloat($0.at) })
    }

    func fillLinear(from: SIMD2<Double>, to: SIMD2<Double>, _ stops: [GradientStop]) {
        guard let gradient = gradient(stops) else { return }
        context.saveGState()
        clip()
        context.drawLinearGradient(gradient, start: CGPoint(x: from.x, y: from.y), end: CGPoint(x: to.x, y: to.y),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        context.restoreGState()
    }

    func fillRadial(center: SIMD2<Double>, radius: Double, _ stops: [GradientStop]) {
        guard let gradient = gradient(stops) else { return }
        context.saveGState()
        clip()
        let c = CGPoint(x: center.x, y: center.y)
        context.drawRadialGradient(gradient, startCenter: c, startRadius: 0, endCenter: c, endRadius: radius, options: [])
        context.restoreGState()
    }
}
