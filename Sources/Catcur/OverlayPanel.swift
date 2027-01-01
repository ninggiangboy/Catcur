import AppKit

/// A transparent window that floats over other apps, never takes focus and passes every click through.
final class OverlayPanel: NSPanel {
    init(side: Double, level: NSWindow.Level) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: side, height: side),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        isFloatingPanel = true
        self.level = level
        // `.fullScreenNone` is what keeps the panel out of fullscreen Spaces; without it a panel
        // that joins all Spaces shows over fullscreen apps too.
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// The cat may stand partly outside a screen.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// The app's core works in global y-down coordinates, as Core Graphics does.
/// The screen layout is read every frame, so it is kept until it changes.
enum Screens {
    private struct Layout {
        let primaryHeight: Double
        let frames: [CGRect]
        let scales: [Double]

        init() {
            let screens = NSScreen.screens
            let height = Double(screens.first?.frame.height ?? 0)
            primaryHeight = height
            frames = screens.map { CGRect(x: $0.frame.minX, y: height - $0.frame.maxY, width: $0.frame.width, height: $0.frame.height) }
            scales = screens.map { Double($0.backingScaleFactor) }
        }
    }

    private static var layout = Layout()

    /// Call when the displays change.
    static func reload() { layout = Layout() }

    static func flip(_ point: NSPoint) -> SIMD2<Double> {
        SIMD2(Double(point.x), layout.primaryHeight - Double(point.y))
    }

    static func frames() -> [CGRect] { layout.frames }

    static func index(at point: SIMD2<Double>) -> Int {
        let frames = layout.frames
        func distance(_ r: CGRect) -> Double {
            let dx = max(Double(r.minX) - point.x, 0, point.x - Double(r.maxX))
            let dy = max(Double(r.minY) - point.y, 0, point.y - Double(r.maxY))
            return dx * dx + dy * dy
        }
        return frames.indices.min { distance(frames[$0]) < distance(frames[$1]) } ?? 0
    }

    static func backingScale(at point: SIMD2<Double>) -> Double {
        let i = index(at: point)
        return layout.scales.indices.contains(i) ? layout.scales[i] : 2
    }

    static func windowOrigin(left: Double, top: Double, height: Double) -> NSPoint {
        NSPoint(x: left, y: layout.primaryHeight - top - height)
    }
}
