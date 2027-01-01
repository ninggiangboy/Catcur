import AppKit

/// What the app can tell about text entry without any permission: the shape of the pointer,
/// and how long ago a key was pressed. It never learns which key, or where the text cursor is.
enum TextSignals {
    private static let textShapes = [NSCursor.iBeam, NSCursor.iBeamCursorForVerticalLayout]
        .map { (size: $0.image.size, hotSpot: $0.hotSpot) }

    static var isPointerOverText: Bool {
        guard let cursor = NSCursor.currentSystem else { return false }
        return textShapes.contains { $0.size == cursor.image.size && $0.hotSpot == cursor.hotSpot }
    }

    static var secondsSinceKeyPress: Double {
        CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
    }

    /// A key pressed with Command or Control is a shortcut, not typing.
    static var isShortcutHeld: Bool {
        !CGEventSource.flagsState(.combinedSessionState).isDisjoint(with: [.maskCommand, .maskControl])
    }
}
