import Foundation

func wrapAngle(_ a: Double) -> Double { atan2(sin(a), cos(a)) }

/// Position, momentum and heading.
public struct Locomotion {
    public var position = SIMD2<Double>(0, 0)
    public var velocity = SIMD2<Double>(0, 0)
    public var yaw = 1.05
    public var yawVelocity = 0.0
    /// Distance walked, in strides, so the feet do not slide.
    public var stridePhase = 0.0

    public var speed: Double { hypot(velocity.x, velocity.y) }

    /// Accelerates toward `target` and brakes on a curve. Returns true on arrival.
    public mutating func run(to target: SIMD2<Double>, maxSpeed: Double, dt: Double) -> Bool {
        let delta = target - position
        let distance = hypot(delta.x, delta.y)
        let wanted = min(maxSpeed, (2 * Tuning.braking * distance).squareRoot())
        let heading = distance > 0 ? delta / distance : .zero
        let gain = 1 - exp(-dt * (wanted < speed ? 18 : 6.5))
        velocity += (heading * wanted - velocity) * gain
        if distance < 3 || speed * dt >= distance {
            position = target
            velocity = .zero
            return true
        }
        position += velocity * dt
        return false
    }

    /// How far the gait has blended from walking (0) to running (1).
    public func runBlend(scale: Double) -> Double {
        ease((speed / scale - Tuning.runSpeed * 0.75) / (Tuning.runSpeed * 0.7))
    }

    public mutating func advanceStride(scale: Double, dt: Double) {
        stridePhase += speed * dt / ((58 + 92 * runBlend(scale: scale)) * scale)
    }

    /// The head turns first; the body follows on a spring.
    public mutating func turn(to goal: Double, stiffness: Double, dt: Double) {
        yawVelocity += (wrapAngle(goal - yaw) * stiffness - yawVelocity * stiffness.squareRoot() * 1.75) * dt
        yaw += yawVelocity * dt
    }
}
