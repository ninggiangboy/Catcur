import CatcurCore
import CoreGraphics

/// Drives a brain in 1/60 s frames, the way the app does.
final class Driver {
    let brain = CatBrain(seed: 7)
    private(set) var time = 100.0
    private(set) var pointer: SIMD2<Double>
    var onFrame: (() -> Void)?

    static let screen = CGRect(x: 0, y: 0, width: 1440, height: 900)

    /// Starts with the cat already sitting beside the pointer.
    init(pointer: SIMD2<Double> = SIMD2(720, 450), scale: Double = 0.96, screens: [CGRect] = [screen]) {
        self.pointer = pointer
        brain.screens = screens
        brain.baseScale = scale
        brain.teleport(to: SIMD2(pointer.x - (50 * scale + 16), pointer.y + 30 * scale))
        brain.pointerMoved(to: pointer, at: time)
        brain.update(to: time)
        run(1.3)
        // A nudge, so that stillness is counted from here.
        move(by: 1, 0, after: 0)
        move(by: -1, 0, after: 0)
        run(0.05)
    }

    var state: CatState { brain.state }

    func run(_ seconds: Double) {
        let end = time + seconds
        while time < end - 1e-9 {
            time = min(end, time + 1.0 / 60)
            brain.update(to: time)
            onFrame?()
        }
    }

    /// Runs until the state is reached, and returns how long that took.
    @discardableResult
    func run(until state: CatState, limit: Double = 10) -> Double? {
        let start = time
        while time - start < limit {
            if brain.state == state { return time - start }
            run(1.0 / 60)
        }
        return brain.state == state ? time - start : nil
    }

    /// Delivers a movement event without drawing a frame.
    func move(by dx: Double, _ dy: Double, after gap: Double = 1.0 / 60) {
        time += gap
        pointer += SIMD2(dx, dy)
        brain.pointerMoved(to: pointer, at: time)
    }

    func move(to point: SIMD2<Double>) {
        move(by: point.x - pointer.x, point.y - pointer.y)
    }

    func click() { brain.leftClick(at: time) }
    func scroll(_ delta: Double) { brain.scroll(delta, at: time) }

    /// Left-right shake: `count` direction changes, each after a swing of `length`.
    func shake(count: Int, length: Double, gap: Double = 0.1) {
        var direction = 1.0
        for _ in 0...count {
            move(by: direction * length, 0, after: gap)
            direction = -direction
            run(1.0 / 240)
        }
    }

    /// Moves gently up and down near the cat for `distance` points without horizontal turns.
    func drift(_ distance: Double) {
        var left = distance
        var direction = 1.0
        while left > 0 {
            let d = min(9, left)
            move(by: 0, direction * d, after: 1.0 / 240)
            direction = -direction
            left -= d
        }
        run(1.0 / 60)
    }
}
