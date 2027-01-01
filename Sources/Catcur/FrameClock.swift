import AppKit
import QuartzCore

/// A display link that keeps running while menus are open, at a chosen rate.
final class FrameClock: NSObject {
    private var link: CADisplayLink!
    private let onFrame: () -> Void
    private(set) var rate = 0

    init(view: NSView, onFrame: @escaping () -> Void) {
        self.onFrame = onFrame
        super.init()
        link = view.displayLink(target: self, selector: #selector(fire))
        link.add(to: .main, forMode: .common)
    }

    var isPaused: Bool {
        get { link.isPaused }
        set { if link.isPaused != newValue { link.isPaused = newValue } }
    }

    func setRate(_ fps: Int) {
        if fps == rate { return }
        rate = fps
        let f = Float(fps)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: f, maximum: f, preferred: f)
    }

    @objc private func fire() { onFrame() }
}
