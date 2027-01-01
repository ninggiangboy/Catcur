import AppKit
import CatcurCore
import QuartzCore

/// The laser dot in its own small panel, which follows the pointer.
/// Redraws only while the pointer moves, clicks or leaves a trail.
final class LaserDot {
    static let side = 128.0

    let panel = OverlayPanel(side: LaserDot.side, level: NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1))
    let view = SurfaceView(frame: NSRect(x: 0, y: 0, width: LaserDot.side, height: LaserDot.side))
    private var clock: FrameClock!
    private var trail = LaserTrail()
    private var drawn: SIMD2<Double>?
    private var clickTime = -9.0
    private var ringDrawn = false
    private var trailDrawn = false
    private var sprite: (image: CGImage, scale: Double, backing: Double)?
    private static let spriteSide = 24.0

    var showsTrail = true
    var scale = 1.0 { didSet { if scale != oldValue { redraw() } } }
    /// 120 while the system cursor is hidden, 60 otherwise.
    var frameRate = 60 { didSet { clock.setRate(frameRate) } }
    var pointer: () -> SIMD2<Double>
    var onFrame: (() -> Void)?

    init(pointer: @escaping () -> SIMD2<Double>) {
        self.pointer = pointer
        panel.contentView = view
        clock = FrameClock(view: view) { [weak self] in self?.tick() }
        clock.setRate(frameRate)
        clock.isPaused = true
    }

    var isRunning = false {
        didSet {
            if isRunning == oldValue { return }
            if isRunning {
                redraw()
                panel.orderFrontRegardless()
            } else {
                clock.isPaused = true
                panel.orderOut(nil)
                trail.clear()
            }
        }
    }

    func wake() {
        if isRunning { clock.isPaused = false }
    }

    func click(at time: Double) {
        clickTime = time
        wake()
    }

    func redraw() {
        drawn = nil
        if isRunning {
            tick()
            clock.isPaused = false
        }
    }

    private func tick() {
        let time = CACurrentMediaTime()
        let mouse = pointer()
        if showsTrail { trail.add(mouse, at: time) }
        let points = showsTrail ? trail.points(at: time) : []
        let sinceClick = time - clickTime
        let ring = sinceClick < Tuning.clickRingTime
        let hasTrail = points.count > 2
        defer { onFrame?() }
        // A finished ring or trail needs one more frame to wipe it.
        if mouse == drawn && !ring && !hasTrail && !ringDrawn && !trailDrawn {
            if points.count <= 1 { clock.isPaused = true }
            return
        }
        drawn = mouse
        ringDrawn = ring
        trailDrawn = hasTrail
        draw(mouse, points, ring ? sinceClick : nil)
    }

    private func draw(_ mouse: SIMD2<Double>, _ points: [TrailPoint], _ sinceClick: Double?) {
        let backing = Screens.backingScale(at: mouse)
        let left = ((mouse.x - Self.side / 2) * backing).rounded(.down) / backing
        let top = ((mouse.y - Self.side / 2) * backing).rounded(.down) / backing
        let local = points.map { TrailPoint(SIMD2($0.position.x - left, $0.position.y - top), age: $0.age) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        panel.setFrameOrigin(Screens.windowOrigin(left: left, top: top, height: Self.side))
        let x = mouse.x - left, y = mouse.y - top
        let shown = view.render(scale: backing) { context in
            let canvas = CGCanvas(context)
            LaserDrawing.drawTrail(canvas, x: x, y: y, scale: scale, trail: local)
            if sinceClick == nil, let image = dotImage(backing: backing) {
                // Snapped to whole pixels so the image is copied, not resampled.
                let side = Self.spriteSide * scale
                let cornerX = ((x - side / 2) * backing).rounded() / backing
                let cornerY = ((y - side / 2) * backing).rounded() / backing
                context.draw(image, in: CGRect(x: cornerX, y: cornerY, width: Double(image.width) / backing, height: Double(image.height) / backing))
            } else {
                LaserDrawing.drawDot(canvas, x: x, y: y, scale: scale, sinceClick: sinceClick)
            }
        }
        CATransaction.commit()
        // A skipped frame must be drawn again, even if nothing moves.
        if !shown { drawn = nil }
    }

    private func dotImage(backing: Double) -> CGImage? {
        if let sprite, sprite.scale == scale, sprite.backing == backing { return sprite.image }
        let pixels = Int((Self.spriteSide * scale * backing).rounded(.up))
        let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGCanvas.colorSpace, bitmapInfo: info) else { return nil }
        context.scaleBy(x: backing, y: backing)
        // The dot is symmetric, so the flipped view context draws this image correctly either way up.
        let center = Double(pixels) / backing / 2
        LaserDrawing.drawDot(CGCanvas(context), x: center, y: center, scale: scale)
        guard let image = context.makeImage() else { return nil }
        sprite = (image, scale, backing)
        return image
    }
}
