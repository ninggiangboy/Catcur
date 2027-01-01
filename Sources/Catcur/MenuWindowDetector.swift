import AppKit

/// Finds open menus by window layer and position. Reads no window names or contents,
/// so it needs no screen recording permission.
final class MenuWindowDetector {
    var onChange: ((CGRect?) -> Void)?
    var isEnabled = true {
        didSet { if !isEnabled { close() } }
    }

    private var tracked = Set<CGWindowID>()
    private var timer: Timer?
    private var current: CGRect?
    private static let menuLayer = Int(CGWindowLevelForKey(.popUpMenuWindow))
    /// A new menu must open this close to the click, so unrelated windows on the menu layer are ignored.
    private static let openingReach = 60.0
    /// From macOS 26 a menu's window reaches well past the menu that can be seen. Measured on
    /// macOS 27.2: 75 pt on every side, for context menus and menu bar menus of any size.
    private static let windowMargin: Double = {
        if #available(macOS 26, *) { return 75 }
        return 0
    }()

    var isOpen: Bool { current != nil }

    /// Call after a click: a menu takes a moment to appear.
    func checkAfterClick(at point: SIMD2<Double>) {
        guard isEnabled else { return }
        for delay in [0.05, 0.15, 0.35] {
            let check = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.read(click: point) }
            RunLoop.main.add(check, forMode: .common)
        }
    }

    /// The visible frame of every open menu.
    static func menuWindows() -> [(id: CGWindowID, frame: CGRect)] {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] else { return [] }
        return list.compactMap { info in
            guard info[kCGWindowLayer as String] as? Int == menuLayer,
                  let id = info[kCGWindowNumber as String] as? CGWindowID,
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let window = CGRect(dictionaryRepresentation: bounds),
                  (info[kCGWindowAlpha as String] as? Double ?? 1) > 0 else { return nil }
            let frame = window.insetBy(dx: windowMargin, dy: windowMargin)
            guard !frame.isNull, frame.width > 40, frame.width < 1200, frame.height > 20 else { return nil }
            return (id, frame)
        }
    }

    private func read(click: SIMD2<Double>?) {
        let windows = Self.menuWindows()
        tracked.formIntersection(windows.map(\.id))
        if let click {
            let reach = CGRect(x: click.x, y: click.y, width: 0, height: 0).insetBy(dx: -Self.openingReach, dy: -Self.openingReach)
            for window in windows where window.frame.intersects(reach) { tracked.insert(window.id) }
        }
        // Submenus open against a menu that is already tracked.
        var union = windows.filter { tracked.contains($0.id) }.reduce(CGRect.null) { $0.union($1.frame) }
        if !union.isNull {
            for window in windows where !tracked.contains(window.id) && window.frame.intersects(union.insetBy(dx: -12, dy: -12)) {
                tracked.insert(window.id)
                union = union.union(window.frame)
            }
        }
        let next: CGRect? = union.isNull ? nil : union
        if next != current {
            current = next
            onChange?(next)
        }
        if next != nil && timer == nil {
            let poll = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in self?.read(click: nil) }
            RunLoop.main.add(poll, forMode: .common)
            timer = poll
        } else if next == nil {
            timer?.invalidate()
            timer = nil
        }
    }

    private func close() {
        timer?.invalidate()
        timer = nil
        tracked.removeAll()
        if current != nil {
            current = nil
            onChange?(nil)
        }
    }
}
