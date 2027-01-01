/// A damped spring for the parts that settle after the body.
public struct Spring {
    public var value = 0.0
    public var velocity = 0.0

    public init() {}

    public mutating func step(to target: Double, stiffness: Double, damping: Double, dt: Double) {
        velocity += ((target - value) * stiffness - velocity * damping) * dt
        value += velocity * dt
    }

    public var isSettled: Bool { abs(value) < 0.01 && abs(velocity) < 0.05 }
}
