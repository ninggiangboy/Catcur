/// SplitMix64: small, fast and repeatable in tests.
public struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Picks when a sitting cat grooms, yawns or tilts its head, never the same one twice in a row.
public struct IdleScheduler {
    private var random: SeededRandom
    private var last: CatState?
    public private(set) var nextTime = 4.0

    public init(seed: UInt64) { random = SeededRandom(seed: seed) }

    public mutating func schedule(after time: Double) {
        nextTime = time + Double.random(in: Tuning.idleActionGap, using: &random)
    }

    public mutating func pick() -> CatState {
        let choices: [CatState] = [.groom, .tilt, .yawn, .tilt, .groom]
        let choice = choices.filter { $0 != last }.randomElement(using: &random)!
        last = choice
        return choice
    }
}
