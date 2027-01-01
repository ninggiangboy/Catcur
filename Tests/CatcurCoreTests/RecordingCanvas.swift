import CatcurCore

/// Keeps every drawing call, for comparison and for measuring what would be painted.
final class RecordingCanvas: Canvas {
    struct Op {
        let name: String
        let values: [Double]
    }

    private(set) var ops: [Op] = []

    private func add(_ name: String, _ values: [Double] = []) {
        ops.append(Op(name: name, values: values))
    }

    private func components(_ c: RGBA) -> [Double] { [c.r, c.g, c.b, c.a] }
    private func flat(_ stops: [GradientStop]) -> [Double] { stops.flatMap { [$0.at] + components($0.color) } }

    func save() { add("save") }
    func restore() { add("restore") }
    func translate(_ x: Double, _ y: Double) { add("translate", [x, y]) }
    func scale(_ x: Double, _ y: Double) { add("scale", [x, y]) }
    func transform(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ e: Double, _ f: Double) { add("transform", [a, b, c, d, e, f]) }
    func setAlpha(_ alpha: Double) { add("alpha", [alpha]) }
    func beginPath() { add("beginPath") }
    func move(_ x: Double, _ y: Double) { add("move", [x, y]) }
    func line(_ x: Double, _ y: Double) { add("line", [x, y]) }
    func quad(_ cx: Double, _ cy: Double, _ x: Double, _ y: Double) { add("quad", [cx, cy, x, y]) }
    func curve(_ c1x: Double, _ c1y: Double, _ c2x: Double, _ c2y: Double, _ x: Double, _ y: Double) { add("curve", [c1x, c1y, c2x, c2y, x, y]) }
    func arc(_ x: Double, _ y: Double, _ r: Double, _ start: Double, _ end: Double) { add("arc", [x, y, r, start, end]) }
    func ellipse(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double) { add("ellipse", [x, y, rx, ry]) }
    func closePath() { add("closePath") }
    func fill(_ color: RGBA) { add("fill", components(color)) }
    func stroke(_ color: RGBA, width: Double) { add("stroke", components(color) + [width]) }
    func clip() { add("clip") }
    func fillLinear(from: SIMD2<Double>, to: SIMD2<Double>, _ stops: [GradientStop]) { add("fillLinear", [from.x, from.y, to.x, to.y] + flat(stops)) }
    func fillRadial(center: SIMD2<Double>, radius: Double, _ stops: [GradientStop]) { add("fillRadial", [center.x, center.y, radius] + flat(stops)) }
}
