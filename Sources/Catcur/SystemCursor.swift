import CoreGraphics
import Foundation

/// Hides the system cursor for the whole system. macOS has no public API for a background app
/// to do this, so the undocumented symbols are looked up at run time: if one is missing the
/// feature is unavailable rather than the app failing to start. The window server gives the
/// cursor back by itself when the process dies.
final class SystemCursor {
    private typealias ConnectionFunction = @convention(c) () -> Int32
    private typealias SetPropertyFunction = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
    private typealias VisibleFunction = @convention(c) () -> Int32

    private var hides = 0
    private let isVisibleFunction: VisibleFunction?
    let isAvailable: Bool

    init() {
        func symbol<T>(_ name: String, as type: T.Type) -> T? {
            let everywhere = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
            return dlsym(everywhere, name).map { unsafeBitCast($0, to: type) }
        }
        isVisibleFunction = symbol("CGCursorIsVisible", as: VisibleFunction.self)
        if let connection = symbol("_CGSDefaultConnection", as: ConnectionFunction.self),
           let setProperty = symbol("CGSSetConnectionProperty", as: SetPropertyFunction.self) {
            let id = connection()
            isAvailable = setProperty(id, id, "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
        } else {
            isAvailable = false
        }
    }

    var isHidden: Bool { hides > 0 }

    /// Nil when the system cannot say.
    var isVisible: Bool? { isVisibleFunction.map { $0() != 0 } }

    func setHidden(_ hidden: Bool) {
        guard isAvailable else { return }
        if hidden {
            // Other apps can bring the cursor back; hide it again, and count each time.
            if hides == 0 || isVisible == true {
                if CGDisplayHideCursor(CGMainDisplayID()) == .success { hides += 1 }
            }
        } else {
            while hides > 0 {
                CGDisplayShowCursor(CGMainDisplayID())
                hides -= 1
            }
        }
    }
}
