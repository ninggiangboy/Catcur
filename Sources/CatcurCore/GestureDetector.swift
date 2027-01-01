import Foundation

/// Reads gentle drifting and left-right shaking from pointer movement.
public struct GestureDetector {
    /// Length of gentle movement accumulated recently.
    public private(set) var drift = 0.0
    private var direction = 0.0
    private var swing = 0.0
    private var turns: [(time: Double, length: Double)] = []

    public init() {}

    public mutating func move(dx: Double, dy: Double, dt: Double, at time: Double) {
        let distance = hypot(dx, dy)
        if distance / max(dt, 1.0 / 240) < Tuning.gentleSpeed { drift += distance }
        let newDirection: Double = dx > 0 ? 1 : dx < 0 ? -1 : 0
        if newDirection != 0 && newDirection != direction {
            if swing > Tuning.smallestSwing { turns.append((time, swing)) }
            swing = 0
            direction = newDirection
        }
        swing += abs(dx)
        turns.removeAll { time - $0.time >= Tuning.purrWindow }
    }

    public mutating func decay(_ dt: Double) {
        drift = max(0, drift - dt * Tuning.driftDecay)
    }

    public func hardSwings(at time: Double) -> Int {
        turns.filter { time - $0.time < Tuning.dizzyWindow && $0.length > Tuning.hardSwing }.count
    }

    public func gentleSwings(at time: Double) -> Int {
        turns.filter { time - $0.time < Tuning.purrWindow && $0.length <= Tuning.hardSwing }.count
    }

    public mutating func resetDrift() { drift = 0 }

    public mutating func reset() {
        drift = 0
        turns.removeAll()
    }
}
