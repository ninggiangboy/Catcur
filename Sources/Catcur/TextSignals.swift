import AppKit

/// What the app can tell about text entry without any permission: the shape of the pointer,
/// and how long ago a key was pressed. It never learns which key, or where the text cursor is.
enum TextSignals {
    /// Enough of a cursor to tell one from another.
    struct Shape: Equatable {
        let size: NSSize
        let hotSpot: NSPoint

        init(_ cursor: NSCursor) {
            size = cursor.image.size
            hotSpot = cursor.hotSpot
        }
    }

    private static let textShapes = [NSCursor.iBeam, NSCursor.iBeamCursorForVerticalLayout].map(Shape.init)

    static var pointerShape: Shape? { NSCursor.currentSystem.map(Shape.init) }

    static func isText(_ shape: Shape?) -> Bool { shape.map(textShapes.contains) ?? false }

    static var isPointerOverText: Bool { isText(pointerShape) }

    static var secondsSinceKeyPress: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
    }

    /// A key pressed with Command or Control is a shortcut, not typing.
    static var isShortcutHeld: Bool {
        !CGEventSource.flagsState(.combinedSessionState).isDisjoint(with: [.maskCommand, .maskControl])
    }
}
