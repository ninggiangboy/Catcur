/// Every threshold from docs/requirements.md, in points and seconds, kept together for tuning.
public enum Tuning {
    // Follow
    public static let standingGap = 16.0
    /// Distance from the standing spot at which a resting cat starts to follow.
    public static let followStart = 60.0
    public static let noticeTime = 0.12
    public static let maxSpeed = 950.0
    public static let braking = 1700.0
    /// Walking blends into running around this speed, per unit of size scale.
    public static let runSpeed = 260.0

    // Rest
    public static let sitAfterArriving = 1.2
    public static let idleActionStillness = 1.5
    public static let idleActionGap = 2.5...6.0
    public static let loafAfterStill = 14.0
    public static let sleepAfterStill = 32.0
    public static let groomTime = 3.0
    public static let yawnTime = 1.7
    public static let tiltTime = 2.0
    public static let stretchTime = 1.1

    // Swat and pounce
    public static let besideDistance = 70.0
    public static let swatTime = 0.5
    public static let crouchTime = 0.32
    public static let leapTime = 0.4
    public static let leapMaxDistance = 340.0
    /// Above this speed a click pounces without crouching first.
    public static let fastRunSpeed = 200.0
    /// A leap that lands this close to the standing spot ends in a swat.
    public static let landingSwatDistance = 90.0

    // Stalk
    public static let stalkDriftDistance = 130.0
    /// Faster movement than this does not count as gentle.
    public static let gentleSpeed = 2400.0
    public static let driftDecay = 45.0
    public static let stalkTime = 0.95
    public static let stalkCooldown = 6.0

    // Roll
    public static let scrollEnd = 0.35
    public static let scrollGain = 2.2
    public static let rollMaxSpeed = 620.0
    public static let rollStopSpeed = 70.0
    public static let rollEdgeMargin = 70.0

    // Purr and dizzy
    public static let smallestSwing = 10.0
    /// Swings up to this length are gentle; longer ones are hard.
    public static let hardSwing = 60.0
    public static let purrSwings = 5
    public static let purrWindow = 1.2
    public static let purrTime = 2.6
    public static let purrCooldown = 4.0
    public static let dizzySwings = 4
    public static let dizzyWindow = 0.7
    public static let dizzyTime = 2.3
    /// Counted from the end of the dizzy spell.
    public static let dizzyCooldown = 7.0

    // Menus
    public static let menuScale = 0.45
    public static let menuFollowDistance = 14.0

    // Staying clear of text
    /// Space left between the pointer and the cat when it stands below or above the line.
    public static let textGap = 16.0
    /// How far the cat reaches above its feet, per unit of size scale.
    public static let catHeight = 100.0
    public static let typingScale = 0.45
    /// The pointer must move this far to end typing, so a palm on the trackpad does not.
    public static let typingMoveDistance = 8.0
    /// The cat stays aside this long after the pointer leaves text, so it does not bob.
    public static let textCursorLinger = 0.4

    // Frame rates
    public static let activeFPS = 60
    public static let sittingFPS = 15
    public static let sleepingFPS = 5

    // Laser
    public static let trailTime = 0.14
    public static let clickRingTime = 0.32
    public static let hiddenCursorLaserScale = 1.4
    /// The trail is cut here so that it stays inside the 128 pt laser panel.
    public static let trailMaxReach = 56.0
}
