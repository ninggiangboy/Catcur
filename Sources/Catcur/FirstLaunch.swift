import AppKit

/// On the first launch the cat steps out from under the menu bar icon, to show where the controls are.
enum FirstLaunch {
    /// The point just under the status item, in y-down coordinates.
    static func doorstep(under item: NSStatusItem) -> SIMD2<Double>? {
        guard let window = item.button?.window else { return nil }
        let point = Screens.flip(NSPoint(x: window.frame.midX, y: window.frame.minY))
        return point + SIMD2(0, 20)
    }
}
