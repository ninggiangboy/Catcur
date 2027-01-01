import AppKit

/// Mouse events from every app. Global monitors for mouse events need no permission;
/// the local one covers this app's own menu.
final class PointerInput {
    enum Event {
        case moved
        case leftClick
        case otherClick
        case scroll(Double)
    }

    private var monitors: [Any] = []
    private let handler: (Event) -> Void

    init(handler: @escaping (Event) -> Void) {
        self.handler = handler
    }

    func start() {
        let mask: NSEvent.EventTypeMask = [
            .mouseMoved, .leftMouseDown, .rightMouseDown, .otherMouseDown,
            .leftMouseDragged, .rightMouseDragged, .otherMouseDragged, .scrollWheel,
        ]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] in self?.receive($0) }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            self?.receive(event)
            return event
        }) {
            monitors.append(local)
        }
    }

    private func receive(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            // Control-click opens a context menu; it is not a left click.
            handler(event.modifierFlags.contains(.control) ? .otherClick : .leftClick)
        case .rightMouseDown, .otherMouseDown:
            handler(.otherClick)
        case .scrollWheel:
            // A mouse wheel reports lines, a trackpad reports points.
            let delta = Double(event.scrollingDeltaY) * (event.hasPreciseScrollingDeltas ? 1 : 40)
            handler(.scroll(-delta))
        default:
            handler(.moved)
        }
    }
}
