import CoreGraphics

/// Whether the system is picking what to screenshot.
///
/// The panels sit under the pointer, so the window screenshot would pick one of them instead of the
/// window the user points at. Neither transparency nor window level makes it skip them, so they
/// have to leave the screen.
enum ScreenshotOverlay {
    /// The selection overlay sits far above every other app's windows. Reading owners and levels
    /// needs no permission.
    static var isOnScreen: Bool {
        guard let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return false }
        return windows.contains {
            $0[kCGWindowOwnerName as String] as? String == "screencapture" && ($0[kCGWindowLayer as String] as? Int ?? 0) > 1000
        }
    }
}
