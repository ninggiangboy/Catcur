import Foundation

/// Colours every cat shares: its effects and shadow. A cat's own colours are in its coat.
public enum CatPalette {
    public static let ink = RGBA(hex: 0x1C1638)
    public static let collar = RGBA(hex: 0xFF5A5F)
    public static let star = RGBA(hex: 0xF6BE3B)
    public static let white = RGBA(hex: 0xFFFFFF)
    public static let shadow = RGBA(35, 42, 59, 0.16)
}

public struct DrawOptions {
    public var x = 0.0
    public var y = 0.0
    public var scale = 1.0
    public var yaw = 0.9
    public var time = 0.0
    public var shadow = true
    /// Border width outside the fill, in cat units.
    public var outline = 2.6
    public var look = CatLook()

    public init(x: Double = 0, y: Double = 0, scale: Double = 1, yaw: Double = 0.9, time: Double = 0, shadow: Bool = true, outline: Double = 2.6, look: CatLook = CatLook()) {
        self.x = x
        self.y = y
        self.scale = scale
        self.yaw = yaw
        self.time = time
        self.shadow = shadow
        self.outline = outline
        self.look = look
    }
}

/// Capsule with two radii: the hull of two circles.
func addCapsule(_ g: Canvas, _ c: Capsule, grow: Double = 0) {
    let r1 = c.r1 + grow, r2 = c.r2 + grow
    let dx = c.x2 - c.x1, dy = c.y2 - c.y1
    let d = hypot(dx, dy)
    if d <= abs(r1 - r2) + 0.01 {
        let first = r1 > r2
        let x = first ? c.x1 : c.x2, y = first ? c.y1 : c.y2
        g.move(x + max(r1, r2), y)
        g.arc(x, y, max(r1, r2), 0, 2 * .pi)
        return
    }
    let a = atan2(dy, dx), b = acos((r1 - r2) / d)
    g.move(c.x1 + cos(a + b) * r1, c.y1 + sin(a + b) * r1)
    g.arc(c.x1, c.y1, r1, a + b, a - b + 2 * .pi)
    g.arc(c.x2, c.y2, r2, a - b, a + b)
    g.closePath()
}

/// Draws one pose. Keeps its working buffers between frames.
public final class CatDrawer {
    private enum Part { case leg, paw, tail, torso, bib, collar, bell, bow, knot, head }

    private struct Group {
        var part: Part
        var fill: RGBA
        /// Whether the group shapes the outline.
        var outlined = false
        var edge: RGBA?
        var caps: [Capsule] = []
        var depth = 0.0
        var order = 0
        /// First capsule that gets the soft edge.
        var from = 0
    }

    private struct Segment {
        var a: V3
        var ra: Double
        var b: V3
        var rb: Double
    }

    private let silhouette = Silhouette()
    private var groups: [Group] = []
    private var bodyLimbs: [[Capsule]] = []
    private var tailLimbs: [[Capsule]] = []

    public init() {}

    private func group(_ part: Part, _ segments: [Segment], _ view: Projection, bias: Double, fill: RGBA, outlined: Bool = false, edge: RGBA? = nil, from: Int = 0) {
        var depth = 0.0
        var caps: [Capsule] = []
        caps.reserveCapacity(segments.count)
        for s in segments {
            let a = view.world(s.a), b = view.world(s.b)
            let pa = view.project(a), pb = view.project(b)
            depth += (view.depth(a) + view.depth(b)) / 2
            caps.append(Capsule(pa.x, pa.y, s.ra, pb.x, pb.y, s.rb))
        }
        groups.append(Group(part: part, fill: fill, outlined: outlined, edge: edge, caps: caps, depth: depth / Double(caps.count) + bias, order: groups.count, from: from))
    }

    public func draw(_ g: Canvas, _ pose: Pose, _ o: DrawOptions) {
        let shape = o.look.kind.shape, coat = o.look.coat
        var p = pose
        p.hipR *= shape.bodyScale
        p.chestR *= shape.bodyScale
        let view = Projection(yaw: o.yaw, spin: p.spin, lift: p.lift)
        let t = o.time
        let cy = cos(o.yaw)
        groups.removeAll(keepingCapacity: true)

        // Legs: the upper part melts into the body, only the lower part gets a soft edge.
        let legs: [(paw: V3, joint: V3, side: Double, along: Double)] = [
            (p.fl, p.chest, -6, 2), (p.fr, p.chest, 6, 2), (p.bl, p.hip, -8, -1), (p.br, p.hip, 8, -1),
        ]
        for leg in legs {
            let paw = leg.paw, j = leg.joint
            let top = V3(j.x + leg.along, j.y + leg.side, j.z - 5)
            let mid = top + (paw - top) * 0.5
            let ankle = top + (paw - top) * 0.8
            let toe = paw + V3(1, 0, 0) * 3.2
            let w = shape.legScale
            group(.leg, [
                Segment(a: top, ra: 6.6 * w, b: mid, rb: 5.4 * w),
                Segment(a: mid, ra: 5.4 * w, b: paw, rb: 5 * w),
                Segment(a: paw, ra: 5 * w, b: toe, rb: 5.4 * w),
            ], view, bias: 0, fill: coat.fur, outlined: true, from: 1)
            group(.paw, [
                Segment(a: ankle + (paw - ankle) * 0.6, ra: 4.4 * w, b: paw, rb: 4.4 * w),
                Segment(a: paw, ra: 4.4 * w, b: toe, rb: 4.8 * w),
            ], view, bias: 1.5, fill: coat.paw, edge: coat.fur)
        }

        // Tail: long and tapering.
        var q = p.hip + V3(-1, 0, 0.1) * (p.hipR * 0.7)
        var pitch = p.tail[0]
        let turn = 1 + (max(-1, min(1, cy * 3)) - 1) * p.wrap
        var yaw = p.tail[2] * turn
        var tail: [Segment] = []
        let count = shape.tailSegments, length = shape.tailSegmentLength
        // The whole tail curves as much as the original's, whatever its number of segments.
        let bend = 9 / Double(count)
        // A thick tail stays higher, so that it does not sink through the floor.
        let floor = 5 + shape.tailPlume * 0.8
        func plume(_ i: Int) -> Double { shape.tailPlume * sin(.pi * Double(i) / Double(count)) }
        tail.reserveCapacity(count)
        for i in 0..<count {
            let prev = q
            q = V3(q.x - cos(pitch) * cos(yaw) * length, q.y + cos(pitch) * sin(yaw) * length, max(floor, q.z + sin(pitch) * length))
            pitch += p.tail[1] * (i > count - 4 ? -2 : 1) * bend
            yaw += p.tail[3] * turn * bend
            let thinning = Double(i) * shape.tailTaper
            tail.append(Segment(a: prev, ra: shape.tailRadius - thinning + plume(i), b: q, rb: shape.tailRadius - shape.tailTaper - thinning + plume(i + 1)))
        }
        group(.tail, tail, view, bias: -2, fill: coat.tail ?? coat.fur, outlined: true)

        // Body and neck in one piece.
        let h = p.head, r = shape.headRadius
        let neck = p.chest + (h - p.chest) * 0.62
        var torso = [
            Segment(a: p.hip, ra: p.hipR, b: p.chest, rb: p.chestR),
            Segment(a: p.chest, ra: p.chestR, b: neck, rb: 10),
        ]
        if shape.isFluffy {
            torso.append(Segment(a: p.chest + V3(5, 0, 1), ra: p.chestR * 0.95, b: p.chest + V3(11, 0, -9), rb: 3))
        }
        group(.torso, torso, view, bias: 0, fill: coat.fur, outlined: true)

        // A pale chest, shrinking away as the cat turns its side or back.
        if let bib = coat.bib, !(p.ball > 0.5) {
            let facing = min(1, (view.depth(view.rotate(V3(1, 0, 0))) - 0.15) * 2.5)
            if facing > 0 {
                let top = p.chest + V3(9, 0, 1), bottom = p.chest + V3(11, 0, -8)
                group(.bib, [Segment(a: top, ra: 7.5 * facing, b: bottom, rb: 3.5 * facing)], view, bias: 3, fill: bib)
            }
        }

        // Head frame.
        let hy = p.look.x, hp = p.look.y, hr = p.look.z
        let forward = V3(cos(hp) * cos(hy), cos(hp) * sin(hy), sin(hp))
        let side0 = V3(-sin(hy), cos(hy), 0)
        let up0 = V3(-sin(hp) * cos(hy), -sin(hp) * sin(hy), cos(hp))
        let side = side0 * cos(hr) + up0 * sin(hr)
        let up = up0 * cos(hr) - side0 * sin(hr)
        func head(_ f: Double, _ l: Double, _ u: Double) -> V3 { h + forward * f + side * l + up * u }

        // Thin collar with a bell.
        var axis = h - p.chest
        let axisLength = (axis * axis).sum().squareRoot()
        axis /= axisLength == 0 ? 1 : axisLength
        let nape = p.chest + axis * (axisLength == 0 ? 0.1 : axisLength * 0.1)
        var e1 = V3(axis.z, 0, -axis.x)
        var e1Length = hypot(e1.x, e1.z)
        if e1Length == 0 { e1Length = 1 }
        e1 = V3(e1.x / e1Length, 0, e1.z / e1Length)
        let e2 = V3(0, 1, 0)
        func ring(_ a: Double, _ radius: Double = 12) -> V3 { nape + e1 * (cos(a) * radius) + e2 * (sin(a) * radius) }

        let center = view.depth(view.world(nape))
        if shape.accessory != .none && !(p.ball > 0.5) {
            var front: [Segment] = []
            front.reserveCapacity(24)
            for i in 0..<24 {
                let a = ring(Double(i) / 24 * 2 * .pi)
                if view.depth(view.world(a)) >= center - 0.5 {
                    front.append(Segment(a: a, ra: 2.5, b: ring(Double(i + 1) / 24 * 2 * .pi), rb: 2.5))
                }
            }
            if !front.isEmpty {
                group(.collar, front, view, bias: 4, fill: coat.collar)
            }
        }
        let bell = ring(0, 13.5)
        if view.depth(view.world(bell)) > center && !(p.ball > 0.5) {
            let low = bell + V3(0, 0, 1) * -3.2
            if shape.accessory == .bell {
                group(.bell, [Segment(a: low, ra: 3, b: low, rb: 3)], view, bias: 6, fill: coat.bell, edge: coat.fur)
            } else if shape.accessory == .bow {
                let knot = bell + V3(1.5, 0, -2)
                group(.bow, [
                    Segment(a: knot, ra: 1.8, b: knot + V3(0, -8.5, 0.5), rb: 5),
                    Segment(a: knot, ra: 1.8, b: knot + V3(0, 8.5, 0.5), rb: 5),
                ], view, bias: 6, fill: coat.collar, edge: coat.fur)
                group(.knot, [Segment(a: knot, ra: 2.8, b: knot, rb: 2.8)], view, bias: 6.5, fill: coat.bell)
            }
        }

        // Head: wide cheeks, tall ears flowing out of the skull.
        let base = shape.earBase, tip = shape.earTip
        func earTip(_ k: Double) -> V3 { head(tip.x - p.ear * 15, k * (tip.y + p.ear * 4), tip.z - p.ear * 13) }
        let ears: [Segment] = [-1.0, 1.0].map { k in
            Segment(a: head(base.x, k * base.y, base.z), ra: shape.earBaseRadius, b: earTip(k), rb: shape.earTipRadius)
        }
        let cheek = shape.cheek
        var skullAndHair = [
            Segment(a: head(0, -4.5, 0), ra: r, b: head(0, 4.5, 0), rb: r),
            Segment(a: head(cheek.x, -cheek.y, cheek.z), ra: shape.cheekRadius, b: head(cheek.x, cheek.y, cheek.z), rb: shape.cheekRadius),
        ]
        if shape.isFluffy {
            for k in [-1.0, 1.0] {
                skullAndHair.append(Segment(a: head(0, k * 16, -8), ra: 9, b: head(-2, k * 35, -11), rb: 0.8))
                skullAndHair.append(Segment(a: head(0, k * 13, -13), ra: 8, b: head(-1, k * 27, -24), rb: 0.8))
                skullAndHair.append(Segment(a: earTip(k), ra: shape.earTipRadius, b: earTip(k) + up * 9 + side * (k * 4), rb: 0.5))
            }
        }
        group(.head, ears + skullAndHair, view, bias: 6, fill: coat.fur, outlined: true)

        g.save()
        g.translate(o.x, o.y)
        g.scale(o.scale, o.scale)
        if o.shadow {
            let h0 = view.world(p.hip), c0 = view.world(p.chest)
            let k = 1 - min(0.4, p.lift / 30)
            g.save()
            g.translate(3, 2)
            g.scale(1, 0.42)
            g.beginPath()
            addCapsule(g, Capsule(h0.x, h0.y * Projection.sinP / 0.42, p.hipR * 1.25 * k, c0.x, c0.y * Projection.sinP / 0.42, p.chestR * 1.35 * k))
            g.fill(CatPalette.shadow)
            g.restore()
        }
        groups.sort { $0.depth != $1.depth ? $0.depth < $1.depth : $0.order < $1.order }

        bodyLimbs.removeAll(keepingCapacity: true)
        tailLimbs.removeAll(keepingCapacity: true)
        for group in groups where group.outlined {
            switch group.part {
            case .tail: tailLimbs.append(group.caps)
            case .head:
                bodyLimbs.append([group.caps[0]])
                bodyLimbs.append([group.caps[1]])
                bodyLimbs.append(Array(group.caps[2...]))
            case .torso:
                bodyLimbs.append(group.caps)
                tailLimbs.append([group.caps[0]])
            default: bodyLimbs.append(group.caps)
            }
        }
        silhouette.trace(g, bodyLimbs: bodyLimbs, tailLimbs: tailLimbs)
        g.stroke(coat.rim, width: o.outline * 2)
        g.fill(coat.fur)

        let headWorld = view.world(h)
        let fw = view.rotate(forward), lw = view.rotate(side), uw = view.rotate(up)
        func facing(_ v: V3) -> Double { view.depth(v) }

        for group in groups {
            if let edge = group.edge {
                g.beginPath()
                for c in group.caps[group.from...] { addCapsule(g, c, grow: 0.8) }
                g.fill(edge)
            }
            for c in group.caps {
                g.beginPath()
                addCapsule(g, c)
                g.fill(group.fill)
            }
            if group.part == .tail {
                if let stripe = coat.stripe {
                    for i in stride(from: 1, to: group.caps.count - 2, by: 2) {
                        let c = group.caps[i]
                        func along(_ u: Double) -> (Double, Double, Double) { (c.x1 + (c.x2 - c.x1) * u, c.y1 + (c.y2 - c.y1) * u, c.r1 + (c.r2 - c.r1) * u) }
                        let a = along(0.25), b = along(0.75)
                        g.beginPath()
                        addCapsule(g, Capsule(a.0, a.1, a.2, b.0, b.1, b.2), grow: -0.3)
                        g.fill(stripe)
                    }
                }
                g.beginPath()
                // A plume's tip is narrower than the plume, or it reads as a spot seen end-on.
                for c in group.caps.suffix(2) { addCapsule(g, c, grow: -0.9 - shape.tailPlume * 0.45) }
                g.fill(coat.tip)
            }
            if group.part != .head { continue }

            if let color = coat.ear {
                g.beginPath()
                for c in group.caps[0..<2] { addCapsule(g, c) }
                g.fill(color)
            }
            if facing(fw) > 0 {
                for e in ears {
                    let a = view.project(view.world(e.a + (e.b - e.a) * 0.3))
                    let b = view.project(view.world(e.a + (e.b - e.a) * 0.84))
                    g.beginPath()
                    addCapsule(g, Capsule(a.x, a.y, 4.8 * shape.innerEarScale, b.x, b.y, 1.4 * shape.innerEarScale))
                    g.fill(coat.innerEar)
                }
            }
            let skull = [group.caps[2], group.caps[3]]
            func skullPath() {
                g.beginPath()
                for c in skull { addCapsule(g, c) }
            }
            skullPath()
            g.fill(coat.fur)
            g.save()
            skullPath()
            g.clip()

            /// Maps a flat face feature onto the head's surface, if that spot faces the viewer.
            func decal(_ azimuth: Double, _ elevation: Double, _ body: () -> Void) {
                let ca = cos(azimuth), sa = sin(azimuth), ce = cos(elevation), se = sin(elevation)
                func m(_ a: Double, _ b: Double, _ d: Double) -> V3 { fw * a + lw * b + uw * d }
                let normal = m(ce * ca, ce * sa, se)
                if facing(normal) < 0.03 { return }
                let t1 = view.project(m(-sa, ca, 0))
                let t2 = view.project(m(-se * ca, -se * sa, ce))
                let origin = view.project(headWorld + normal * r + lw * (sa * 4.5))
                g.save()
                g.transform(t1.x, t1.y, -t2.x, -t2.y, origin.x, origin.y)
                body()
                g.restore()
            }
            func ellipse(_ x: Double, _ y: Double, _ a: Double, _ b: Double, _ color: RGBA) {
                g.beginPath()
                g.ellipse(x, y, a, b)
                g.fill(color)
            }
            func line(_ width: Double, color: RGBA = coat.line, _ path: () -> Void) {
                g.beginPath()
                path()
                g.stroke(color, width: width)
            }
            // Markings lie under the face.
            if let mask = coat.mask {
                for k in [-1.0, 1.0] { decal(k * 0.42, -0.1) { ellipse(0, 0, 10.5, 11, mask) } }
                decal(0, -0.28) { ellipse(0, 0, 13, 12, mask) }
            }
            if let muzzle = coat.muzzle {
                decal(0, -0.42) { ellipse(0, 0, 11.5, 8.5, muzzle) }
            }
            if let stripe = coat.stripe {
                for azimuth in [0, Double.pi] {
                    decal(azimuth, 0.68) {
                        line(2.8, color: stripe) {
                            for x in [-6.5, 0, 6.5] {
                                g.move(x, x == 0 ? -8 : -5)
                                g.line(x * 0.8, x == 0 ? 4 : 2)
                            }
                        }
                    }
                }
                for k in [-1.0, 1.0] {
                    decal(k * 1.15, -0.12) {
                        line(2.4, color: stripe) {
                            for y in [-2.5, 3] {
                                g.move(-5 * k, y)
                                g.line(5 * k, y + 1)
                            }
                        }
                    }
                }
            }
            for k in [-1.0, 1.0] {
                decal(k * 0.5, -0.03) {
                    if p.dizzy > 0.5 {
                        line(1.8) {
                            for i in 0...28 {
                                let radius = Double(i) * 0.23, a = Double(i) * 0.52 + t * 7
                                if i == 0 { g.move(cos(a) * radius, sin(a) * radius) } else { g.line(cos(a) * radius, sin(a) * radius) }
                            }
                        }
                    } else if p.happy > 0.5 {
                        line(2.3) { g.arc(0, 3, 5.6, .pi * 1.12, .pi * 1.88) }
                    } else if p.eye < 0.25 {
                        line(2.3) { g.arc(0, -2.4, 5.6, .pi * 0.12, .pi * 0.88) }
                    } else {
                        let height = 8.4 * p.eye, u = p.pupil, s = shape.eyeScale
                        ellipse(0, 0, 7.2 * s, height * s, k < 0 ? coat.leftEye : coat.rightEye)
                        ellipse(0, 0.1, (2.8 + u * 1.5) * s, (6 + u * 0.9) * p.eye * s, coat.ink)
                        ellipse(-2, -3 * p.eye, 1.9, 2 * p.eye, CatPalette.white)
                    }
                }
            }
            decal(0, -0.27) {
                g.beginPath()
                g.move(-2.1, -1.1)
                g.quad(0, -1.9, 2.1, -1.1)
                g.quad(1.4, 1.1, 0, 1.4)
                g.quad(-1.4, 1.1, -2.1, -1.1)
                g.fill(coat.nose)
            }
            if p.mouth > 0.15 {
                decal(0, -0.5) { ellipse(0, 0.6, 3.4, 5 * p.mouth, coat.nose) }
            } else {
                decal(0, -0.42) {
                    line(1.2, color: coat.muzzle == nil ? coat.line : coat.muzzleLine) {
                        g.move(-3.2, -0.7)
                        g.quad(-1.6, 1.5, 0, -0.7)
                        g.quad(1.6, 1.5, 3.2, -0.7)
                    }
                }
            }
            g.restore()
        }

        drawEffects(g, p, view.project(headWorld), t)
        g.restore()
    }

    /// Zs, hearts and dizzy stars around the head.
    private func drawEffects(_ g: Canvas, _ p: Pose, _ hs: SIMD2<Double>, _ t: Double) {
        if p.zzz > 0.5 {
            for i in 0..<3 {
                let u = (t * 0.35 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                g.save()
                g.translate(hs.x + 26 + u * 14 + sin(u * 6) * 2, hs.y - 22 - u * 30)
                g.scale(0.55 + u * 0.55, 0.55 + u * 0.55)
                g.setAlpha(sin(u * .pi))
                for (color, width) in [(CatPalette.white, 7.0), (CatPalette.ink, 2.8)] {
                    g.beginPath()
                    g.move(-4, -5)
                    g.line(4, -5)
                    g.line(-4, 5)
                    g.line(4, 5)
                    g.stroke(color, width: width)
                }
                g.restore()
            }
        }
        if p.heart > 0.5 {
            for i in 0..<3 {
                let u = (t * 0.55 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                g.save()
                g.translate(hs.x + [-24.0, 4, 27][i] + sin(u * 7) * 3, hs.y - 30 - u * 24)
                g.scale(0.5 + u * 0.4, 0.5 + u * 0.4)
                g.setAlpha(sin(u * .pi))
                g.beginPath()
                g.move(0, 7)
                g.curve(-14, -3, -6, -12, 0, -5)
                g.curve(6, -12, 14, -3, 0, 7)
                g.stroke(CatPalette.ink, width: 5)
                g.fill(CatPalette.collar)
                g.restore()
            }
        }
        if p.dizzy > 0.5 {
            for i in 0..<3 {
                let a = t * 4 + Double(i) * 2.1, r1 = 5.6
                g.save()
                g.translate(hs.x + cos(a) * 28, hs.y - 33 + sin(a) * 7)
                g.beginPath()
                for j in 0..<10 {
                    let radius = j % 2 == 1 ? r1 * 0.48 : r1, b = Double(j) * .pi / 5 - .pi / 2
                    if j == 0 { g.move(cos(b) * radius, sin(b) * radius) } else { g.line(cos(b) * radius, sin(b) * radius) }
                }
                g.closePath()
                g.stroke(CatPalette.white, width: 4)
                g.fill(CatPalette.star)
                g.restore()
            }
        }
    }
}
