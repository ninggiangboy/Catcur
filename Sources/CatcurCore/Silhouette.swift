import Foundation

/// A screen-space capsule with a radius at each end.
public struct Capsule: Equatable {
    public var x1, y1, r1, x2, y2, r2: Double

    public init(_ x1: Double, _ y1: Double, _ r1: Double, _ x2: Double, _ y2: Double, _ r2: Double) {
        self.x1 = x1
        self.y1 = y1
        self.r1 = r1
        self.x2 = x2
        self.y2 = y2
        self.r2 = r2
    }
}

struct Bounds {
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9

    mutating func add(_ c: Capsule) {
        x0 = min(x0, c.x1 - c.r1, c.x2 - c.r2)
        x1 = max(x1, c.x1 + c.r1, c.x2 + c.r2)
        y0 = min(y0, c.y1 - c.r1, c.y2 - c.r2)
        y1 = max(y1, c.y1 + c.r1, c.y2 + c.r2)
    }
}

/// Smooth union of every limb on a coarse grid, traced as one outline.
/// The grids are allocated once and reused every frame.
public final class Silhouette {
    static let n = 76
    static let cell = 2.3

    private var body = [Float](repeating: 99, count: n * n)
    private var tail = [Float](repeating: 99, count: n * n)
    /// Indexed by grid edge: node index * 2, plus 1 for a vertical edge.
    private var next = [Int32](repeating: -1, count: n * n * 2)
    private var points = [SIMD2<Double>](repeating: .zero, count: n * n * 2)
    private var hasPoint = [Bool](repeating: false, count: n * n * 2)
    private var run: [SIMD2<Double>] = []

    public init() {
        run.reserveCapacity(1024)
    }

    /// `bodyLimbs` and `tailLimbs` are lists of limbs; each limb is a union of capsules.
    public func trace(_ g: Canvas, bodyLimbs: [[Capsule]], tailLimbs: [[Capsule]]) {
        let n = Self.n, cell = Self.cell
        var bounds = Bounds()
        for limb in bodyLimbs { for c in limb { bounds.add(c) } }
        for limb in tailLimbs { for c in limb { bounds.add(c) } }
        let ox = (bounds.x0 + bounds.x1) / 2 - Double(n) * cell / 2
        let oy = (bounds.y0 + bounds.y1) / 2 - Double(n) * cell / 2

        field(&body, bodyLimbs, ox, oy, 9)
        field(&tail, tailLimbs, ox, oy, 12)
        for i in 0..<(n * n) where tail[i] < body[i] { body[i] = tail[i] }

        for i in 0..<next.count {
            next[i] = -1
            hasPoint[i] = false
        }

        for j in 0..<(n - 1) {
            for i in 0..<(n - 1) {
                let a = j * n + i, b = a + 1, c = b + n, d = a + n
                let m = (body[a] < 0 ? 1 : 0) | (body[b] < 0 ? 2 : 0) | (body[c] < 0 ? 4 : 0) | (body[d] < 0 ? 8 : 0)
                if m == 0 || m == 15 { continue }
                let corner = (a, b, c, d)
                var ids = (0, 0, 0, 0)
                var inside = (false, false, false, false)
                var count = 0
                func visit(_ p: Int, _ q: Int) {
                    if (body[p] < 0) == (body[q] < 0) { return }
                    let id = edge(p, q, ox, oy)
                    let flag = body[p] < 0
                    switch count {
                    case 0: ids.0 = id; inside.0 = flag
                    case 1: ids.1 = id; inside.1 = flag
                    case 2: ids.2 = id; inside.2 = flag
                    default: ids.3 = id; inside.3 = flag
                    }
                    count += 1
                }
                visit(corner.0, corner.1)
                visit(corner.1, corner.2)
                visit(corner.2, corner.3)
                visit(corner.3, corner.0)
                // Walk with the inside on one hand: leave through in-to-out edges.
                if count == 2 {
                    if inside.0 { next[ids.0] = Int32(ids.1) } else { next[ids.1] = Int32(ids.0) }
                } else if count == 4 {
                    if inside.0 {
                        next[ids.0] = Int32(ids.1)
                        next[ids.2] = Int32(ids.3)
                    } else {
                        next[ids.1] = Int32(ids.2)
                        next[ids.3] = Int32(ids.0)
                    }
                }
            }
        }

        g.beginPath()
        for start in 0..<next.count where next[start] >= 0 {
            run.removeAll(keepingCapacity: true)
            var z = start
            while next[z] >= 0 {
                run.append(points[z])
                let following = Int(next[z])
                next[z] = -1
                z = following
            }
            if run.count < 6 { continue }
            let p0 = run[run.count - 1], p1 = run[0]
            g.move((p0.x + p1.x) / 2, (p0.y + p1.y) / 2)
            for i in 0..<run.count {
                let a = run[i], b = run[(i + 1) % run.count]
                g.quad(a.x, a.y, (a.x + b.x) / 2, (a.y + b.y) / 2)
            }
            g.closePath()
        }
    }

    private func edge(_ a: Int, _ b: Int, _ ox: Double, _ oy: Double) -> Int {
        let n = Self.n
        let low = min(a, b)
        let id = low * 2 + (abs(b - a) == 1 ? 0 : 1)
        if !hasPoint[id] {
            hasPoint[id] = true
            let va = Double(body[a]), vb = Double(body[b])
            let t = va / (va - vb)
            let ax = Double(a % n), ay = Double(a / n), bx = Double(b % n), by = Double(b / n)
            points[id] = SIMD2(ox + (ax + (bx - ax) * t) * Self.cell, oy + (ay + (by - ay) * t) * Self.cell)
        }
        return id
    }

    /// Evaluates eight cells of a row at a time.
    private func field(_ grid: inout [Float], _ limbs: [[Capsule]], _ ox: Double, _ oy: Double, _ k: Double) {
        typealias Lane = SIMD8<Float>
        let n = Self.n, cell = Self.cell
        let pad = k + 4
        let blend = Float(k), quarter = Float(1 / (4 * k))
        let columns = Lane(0, 1, 2, 3, 4, 5, 6, 7)
        let zero = Lane(repeating: 0), one = Lane(repeating: 1), far = Lane(repeating: 99)
        grid.withUnsafeMutableBufferPointer { out in
            out.update(repeating: 99)
            let raw = UnsafeMutableRawPointer(out.baseAddress!)
            for limb in limbs {
                var bounds = Bounds()
                for c in limb { bounds.add(c) }
                let i0 = max(0, Int(((bounds.x0 - pad - ox) / cell).rounded(.down)))
                let i1 = min(n - 1, Int(((bounds.x1 + pad - ox) / cell).rounded(.up)))
                let j0 = max(0, Int(((bounds.y0 - pad - oy) / cell).rounded(.down)))
                let j1 = min(n - 1, Int(((bounds.y1 + pad - oy) / cell).rounded(.up)))
                if i0 > i1 || j0 > j1 { continue }
                limb.withUnsafeBufferPointer { caps in
                    for j in j0...j1 {
                        let y = oy + Double(j) * cell
                        var i = i0
                        while i <= i1 {
                            // The last block is pulled back to stay inside the row; its mask skips repeats.
                            let first = min(i, n - 8)
                            let column = columns + Float(first)
                            let wanted = (column .>= Float(i)) .& (column .<= Float(i1))
                            var d = far
                            for c in caps {
                                let px = column * Float(cell) + Float(ox - c.x1)
                                let py = Float(y - c.y1)
                                let dx = Float(c.x2 - c.x1), dy = Float(c.y2 - c.y1)
                                let length = dx * dx + dy * dy
                                var u = zero
                                if length > 0.01 { u = pointwiseMin(pointwiseMax((px * dx + py * dy) / length, zero), one) }
                                let ex = px - u * dx, ey = Lane(repeating: py) - u * dy
                                let v = (ex * ex + ey * ey).squareRoot() - Float(c.r1) - u * Float(c.r2 - c.r1)
                                d = pointwiseMin(d, v)
                            }
                            let address = raw + (j * n + first) * MemoryLayout<Float>.stride
                            let f = address.loadUnaligned(as: Lane.self)
                            let difference = f - d
                            let h = pointwiseMax(blend - pointwiseMax(difference, zero - difference), zero)
                            var result = f
                            result.replace(with: pointwiseMin(f, d) - h * h * quarter, where: wanted)
                            address.storeBytes(of: result, as: Lane.self)
                            i = first + 8
                        }
                    }
                }
            }
        }
    }
}
