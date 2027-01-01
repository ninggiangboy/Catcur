import CoreGraphics
import Foundation

public enum CatState: String, CaseIterable {
    case sit, arrived, notice, move, loaf, sleep, stretch, groom, yawn, tilt
    case swatL, swatR, crouch, stalk, pounce, roll, purr, dizzy

    /// Reaction priority: dizzy, roll, pounce, swat, purr, stalk, then the base states.
    public var priority: Int {
        switch self {
        case .dizzy: return 6
        case .roll: return 5
        case .pounce, .crouch: return 4
        case .swatL, .swatR: return 3
        case .purr: return 2
        case .stalk: return 1
        default: return 0
        }
    }

    var isSwat: Bool { self == .swatL || self == .swatR }

    var idleActionTime: Double? {
        switch self {
        case .groom: return Tuning.groomTime
        case .yawn: return Tuning.yawnTime
        case .tilt: return Tuning.tiltTime
        case .stretch: return Tuning.stretchTime
        default: return nil
        }
    }

    /// How quickly the current pose approaches the target pose.
    var blendRate: Double {
        switch self {
        case .move, .pounce: return 26
        case .arrived: return 11
        case .sit: return 9
        case .loaf: return 4.5
        case .sleep: return 3.5
        case .swatL, .swatR: return 34
        case .stalk, .crouch: return 15
        case .roll: return 20
        case .dizzy: return 13
        case .stretch, .yawn, .purr: return 9
        case .groom, .tilt: return 10
        case .notice: return 14
        }
    }

    /// How much the eyes and head follow the laser dot.
    var tracking: Double {
        switch self {
        case .sit, .notice, .arrived: return 1
        case .loaf: return 0.7
        case .stalk, .crouch, .tilt: return 0.8
        case .move: return 0.5
        case .swatL, .swatR: return 0.6
        default: return 0
        }
    }
}

public struct CatFrame {
    public var pose: Pose
    public var position: SIMD2<Double>
    public var yaw: Double
    public var scale: Double
}

/// The behavior state machine. Feed it pointer events with their times, then call `update`.
/// Coordinates are global and y-down.
public final class CatBrain {
    public private(set) var state = CatState.sit
    public var screens: [CGRect] = []
    public var reduceMotion = false {
        didSet {
            if reduceMotion && state == .roll {
                spin = 0
                rollSpeed = 0
                go(.sit)
            }
        }
    }
    /// Size scale: size in points divided by 100.
    public var baseScale = 0.96
    public private(set) var scale = 0.96
    public private(set) var forcedSleep = false
    public private(set) var menu: CGRect?
    public private(set) var pointer: SIMD2<Double>?
    /// The pointer shows the text cursor, so the user is on something to read or type in.
    public private(set) var isOverText = false
    public private(set) var isTyping = false

    private var motion = Locomotion()
    private var spot = StandingSpot()
    private var gestures = GestureDetector()
    private var idle: IdleScheduler

    private var now = 0.0
    private var started = false
    /// Time spent in the current state.
    private var clip = 0.0
    private var lastMove = 0.0
    private var lastSampleTime = 0.0
    private var textLostTime: Double?
    private var typingStart = SIMD2<Double>.zero

    private var paw = 0
    private var combo = 0
    private var stalkReady = 0.0
    private var purrReady = 0.0
    private var dizzyReady = 0.0
    private var leapFrom = SIMD2<Double>.zero
    private var leapTo = SIMD2<Double>.zero
    private var leapHeight = 0.0
    /// A reaction that arrived mid-leap and starts on landing.
    private var queued: CatState?
    private var wheelTime = -9.0
    private var rollSpeed = 0.0
    private var spin = 0.0
    private var entranceTarget = SIMD2<Double>.zero
    private var entranceEnd = -1.0

    private var current = PoseLibrary.pose(.sit, 0)
    private var look = V3.zero
    private var lean = 0.0
    private var lastSpeed = 0.0
    private var tail = Spring()
    private var ear = Spring()
    private var squash = Spring()
    private var shake = 0.0
    private var output = Pose()

    public init(seed: UInt64 = 1) {
        idle = IdleScheduler(seed: seed)
    }

    public var position: SIMD2<Double> { motion.position }
    public var speed: Double { motion.speed }

    public var frame: CatFrame {
        CatFrame(pose: output, position: motion.position, yaw: motion.yaw, scale: scale)
    }

    // MARK: - Events

    /// Brings the state up to an event's time, so that what it starts is timed from the event.
    private func catchUp(to time: Double) {
        if started { update(to: time) }
    }

    public func pointerMoved(to point: SIMD2<Double>, at time: Double) {
        catchUp(to: time)
        guard let previous = pointer else {
            pointer = point
            lastSampleTime = time
            return
        }
        let delta = point - previous
        if delta == .zero { return }
        let dt = time - lastSampleTime
        pointer = point
        lastSampleTime = time
        if hypot(delta.x, delta.y) > 0.5 { lastMove = time }
        if isTyping && distance(point, typingStart) > Tuning.typingMoveDistance { isTyping = false }
        if forcedSleep || menu != nil {
            gestures.reset()
            return
        }
        gestures.move(dx: delta.x, dy: delta.y, dt: dt, at: time)
        detectShake(at: time)
    }

    private func detectShake(at time: Double) {
        let hard = gestures.hardSwings(at: time)
        if hard >= Tuning.dizzySwings && time >= dizzyReady {
            dizzyReady = time + Tuning.dizzyTime + Tuning.dizzyCooldown
            gestures.reset()
            if state == .pounce {
                queued = .dizzy
            } else if state != .dizzy {
                startDizzy()
            }
        } else if gestures.gentleSwings(at: time) >= Tuning.purrSwings && hard < 2 && time >= purrReady
                    && state.priority <= CatState.purr.priority {
            purrReady = time + Tuning.purrCooldown
            gestures.reset()
            motion.velocity = .zero
            go(.purr)
        }
    }

    /// Call with what the pointer shows now.
    public func setOverText(_ on: Bool, at time: Double) {
        catchUp(to: time)
        if on {
            isOverText = true
            textLostTime = nil
        } else if isOverText && textLostTime == nil {
            textLostTime = time
        }
    }

    /// A key was pressed: get out of the way until the pointer is used again.
    public func typed(at time: Double) {
        catchUp(to: time)
        guard !isTyping, !forcedSleep, menu == nil, let pointer else { return }
        isTyping = true
        typingStart = pointer
        // Typing is activity: a woken cat should not doze off again before it has moved.
        lastMove = time
        gestures.reset()
    }

    public func leftClick(at time: Double) {
        catchUp(to: time)
        lastMove = time
        isTyping = false
        if forcedSleep { return }
        // Choosing from a menu gets a tap from where the cat stands: a pounce would go under the menu.
        if menu != nil {
            if !state.isSwat { paw = 0 }
            combo = 0
            swat()
            return
        }
        // A swat or a pounce would land on the field being clicked.
        if isOverText { return }
        if state == .dizzy || state == .roll || state == .pounce { return }
        guard let target = standingTarget() else { return }
        if distance(target, motion.position) > Tuning.besideDistance {
            if reduceMotion || state == .crouch { return }
            if motion.speed > Tuning.fastRunSpeed { startLeap(to: target) } else { go(.crouch) }
        } else if state != .crouch {
            if !state.isSwat { paw = 0 }
            combo = 0
            swat()
        }
    }

    /// `delta` is the scroll distance in points; positive rolls toward the pointer.
    public func scroll(_ delta: Double, at time: Double) {
        if delta == 0 { return }
        catchUp(to: time)
        lastMove = time
        if forcedSleep || menu != nil || reduceMotion || state == .dizzy { return }
        wheelTime = time
        rollSpeed = max(-Tuning.rollMaxSpeed, min(Tuning.rollMaxSpeed, rollSpeed + delta * Tuning.scrollGain))
        if state == .pounce {
            if queued != .dizzy { queued = .roll }
        } else if state != .roll {
            startRoll()
        }
    }

    public func setMenu(_ rect: CGRect?, at time: Double) {
        catchUp(to: time)
        if rect != nil && menu == nil && !forcedSleep && state != .move && state != .sit && state != .arrived {
            rollSpeed = 0
            spin = 0
            combo = 0
            queued = nil
            motion.velocity = .zero
            go(.arrived)
        }
        if (rect == nil) != (menu == nil) {
            lastMove = time
            gestures.reset()
        }
        menu = rect
    }

    public func setForcedSleep(_ on: Bool, at time: Double) {
        if on == forcedSleep { return }
        catchUp(to: time)
        forcedSleep = on
        motion.velocity = .zero
        queued = nil
        rollSpeed = 0
        spin = 0
        gestures.reset()
        lastMove = time
        if on {
            go(.sleep)
        } else {
            shake = 1
            go(.stretch)
        }
    }

    /// Puts the cat somewhere at once, for a display it cannot walk to.
    public func teleport(to point: SIMD2<Double>) {
        motion.position = point
        motion.velocity = .zero
        if !forcedSleep { go(.arrived) }
    }

    /// The first-launch entrance: the cat steps out from under a point and walks down.
    public func enter(from point: SIMD2<Double>, at time: Double) {
        motion.position = point
        scale = baseScale * 0.3
        entranceTarget = point + SIMD2(0, 150 * baseScale)
        entranceEnd = time + 2.5
        lastMove = time
        go(.move)
    }

    // MARK: - Time

    /// Advances to `time`, in steps no longer than a sixtieth of a second so springs stay stable.
    public func update(to time: Double) {
        if !started {
            started = true
            now = time
            lastMove = max(lastMove, time)
            step(1.0 / 60)
            return
        }
        if time <= now { return }
        var remaining = min(0.25, time - now)
        now = time - remaining
        while remaining > 1e-9 {
            let dt = min(remaining, 1.0 / 60)
            now += dt
            step(dt)
            remaining -= dt
        }
    }

    /// The rate the current state needs drawing at.
    public var preferredFPS: Int {
        let settled = tail.isSettled && ear.isSettled && squash.isSettled && shake == 0
            && abs(motion.yawVelocity) < 0.1 && abs(scale - targetScale) < 0.005
        let recentlyMoved = now - lastMove < 0.4
        if forcedSleep || state == .sleep {
            let waking = !forcedSleep && recentlyMoved
            return clip < 1.5 || !settled || waking ? Tuning.activeFPS : Tuning.sleepingFPS
        }
        if !settled || recentlyMoved { return Tuning.activeFPS }
        switch state {
        case .sit, .arrived, .groom, .yawn, .tilt: return Tuning.sittingFPS
        case .loaf: return clip < 1.2 ? Tuning.activeFPS : Tuning.sittingFPS
        default: return Tuning.activeFPS
        }
    }

    private var targetScale: Double {
        baseScale * (menu != nil ? Tuning.menuScale : isTyping ? Tuning.typingScale : 1)
    }

    private var clearingText: Bool { isOverText || isTyping }

    private func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { hypot(a.x - b.x, a.y - b.y) }

    private func standingTarget() -> SIMD2<Double>? {
        if now < entranceEnd { return entranceTarget }
        guard let pointer else { return nil }
        return spot.target(cat: motion.position, pointer: pointer, screen: StandingSpot.screen(containing: pointer, in: screens), menu: menu, scale: scale, clearOfText: clearingText)
    }

    private func go(_ next: CatState) {
        state = next
        clip = 0
        if next == .sit { idle.schedule(after: now) }
    }

    private func swat() {
        go(paw % 2 == 0 ? .swatL : .swatR)
        paw += 1
    }

    private func startLeap(to target: SIMD2<Double>) {
        let delta = target - motion.position
        let length = hypot(delta.x, delta.y)
        let k = length > Tuning.leapMaxDistance ? Tuning.leapMaxDistance / length : 1
        leapFrom = motion.position
        leapTo = motion.position + delta * k
        leapHeight = min(1, length * k / 200)
        motion.velocity = .zero
        go(.pounce)
    }

    private func startRoll() {
        spin = 0
        motion.velocity = .zero
        go(.roll)
    }

    private func startDizzy() {
        rollSpeed = 0
        spin = 0
        combo = 0
        motion.velocity = .zero
        go(.dizzy)
    }

    private func land(target: SIMD2<Double>) {
        squash.velocity += 5.5
        ear.velocity += 9
        combo = 0
        let next = queued
        queued = nil
        if next == .dizzy {
            startDizzy()
        } else if next == .roll {
            startRoll()
        } else if distance(target, motion.position) < Tuning.landingSwatDistance {
            paw = 0
            swat()
        } else {
            go(.move)
        }
    }

    private func step(_ dt: Double) {
        clip += dt
        scale += (targetScale - scale) * (1 - exp(-dt * (menu != nil || isTyping ? 16 : 9)))
        if let lost = textLostTime, now - lost >= Tuning.textCursorLinger {
            isOverText = false
            textLostTime = nil
        }

        let target = standingTarget() ?? motion.position
        let delta = target - motion.position
        let dist = hypot(delta.x, delta.y)
        let quiet = now - lastMove
        let mouse = pointer
        let covers = mouse.map { abs($0.x - motion.position.x) < 50 * scale + 4 && $0.y > motion.position.y - 100 * scale && $0.y < motion.position.y + 12 * scale } ?? false
        let exact = menu != nil || clearingText
        let away = dist > (exact ? Tuning.menuFollowDistance : Tuning.followStart) || (covers && menu == nil)
        let faceMouse = mouse.map { $0.x >= motion.position.x } ?? (cos(motion.yaw) >= 0)
        gestures.decay(dt)

        decide(target: target, dist: dist, quiet: quiet, away: away)
        let goalYaw = move(target: target, dist: dist, covers: covers, faceMouse: faceMouse, dt: dt)
        turn(goalYaw: goalYaw, delta: delta, dist: dist, faceMouse: faceMouse, dt: dt)
        animate(goalYaw: goalYaw, dt: dt)
    }

    private func decide(target: SIMD2<Double>, dist: Double, quiet: Double, away: Bool) {
        if forcedSleep { return }
        let calm = state == .sit || state == .loaf || state == .groom || state == .yawn || state == .tilt
        if calm && away {
            go(.notice)
            return
        }
        switch state {
        case .notice:
            if clip > Tuning.noticeTime { go(away ? .move : .sit) }
        case .sleep:
            // Typing next to a sleeping cat wakes it too, so that it can move out of the way.
            if quiet < 0.1 || (clearingText && away) {
                shake = 1
                go(.stretch)
            }
        case .stretch:
            if clip > Tuning.stretchTime { go(.sit) }
        case .groom, .yawn, .tilt:
            if startStalkIfDrifting() { break }
            if quiet > Tuning.loafAfterStill {
                go(.loaf)
            } else if clip > (state.idleActionTime ?? 0) {
                go(.sit)
            }
        case .sit:
            if startStalkIfDrifting() { break }
            if quiet > Tuning.loafAfterStill {
                go(.loaf)
            } else if menu == nil && now > idle.nextTime && quiet > Tuning.idleActionStillness {
                go(idle.pick())
            }
        case .loaf:
            if quiet > Tuning.sleepAfterStill { go(.sleep) }
        case .stalk, .crouch:
            if clip > (state == .crouch ? Tuning.crouchTime : Tuning.stalkTime) {
                if dist > Tuning.besideDistance && !reduceMotion {
                    startLeap(to: target)
                } else if dist > Tuning.besideDistance {
                    combo = 0
                    go(.move)
                } else {
                    paw = 0
                    combo = state == .stalk ? 1 : 0
                    swat()
                }
            }
        case .swatL, .swatR:
            if clip > Tuning.swatTime {
                if combo > 0 {
                    combo -= 1
                    swat()
                } else {
                    go(away ? .move : .sit)
                }
            }
        case .purr:
            if clip > Tuning.purrTime { go(away ? .move : .sit) }
        case .dizzy:
            if clip > Tuning.dizzyTime {
                shake = 1
                go(.sit)
            }
        case .arrived:
            if clip > Tuning.sitAfterArriving {
                go(.sit)
            } else if away {
                go(.move)
            }
        case .move, .pounce, .roll:
            break
        }
    }

    /// A sitting cat, idle actions included, hunts a pointer that drifts gently.
    private func startStalkIfDrifting() -> Bool {
        guard gestures.drift > Tuning.stalkDriftDistance, now >= stalkReady, menu == nil, !clearingText, pointer != nil else { return false }
        stalkReady = now + Tuning.stalkCooldown
        gestures.resetDrift()
        combo = 2
        go(.stalk)
        return true
    }

    /// Moves the feet. Returns the heading the motion asks for, if it asks for one.
    private func move(target: SIMD2<Double>, dist: Double, covers: Bool, faceMouse: Bool, dt: Double) -> Double? {
        var goalYaw: Double?
        if state == .move {
            var limit = Tuning.maxSpeed
            if reduceMotion || now < entranceEnd { limit = Tuning.runSpeed * 0.75 * scale }
            let delta = target - motion.position
            if dist > 10 { goalYaw = atan2(delta.y, delta.x) }
            if motion.run(to: target, maxSpeed: limit, dt: dt) { go(.arrived) }
            motion.advanceStride(scale: scale, dt: dt)
        } else if state != .pounce {
            motion.velocity = .zero
        }
        if state == .pounce {
            let u = min(1, clip / Tuning.leapTime)
            motion.position = leapFrom + (leapTo - leapFrom) * u
            goalYaw = atan2(leapTo.y - leapFrom.y, leapTo.x - leapFrom.x)
            if u >= 1 { land(target: target) }
        }
        if (state == .dizzy || state == .purr) && covers {
            motion.position += (target - motion.position) * (1 - exp(-dt * 3))
        }
        if state == .roll { roll(faceMouse: faceMouse, dt: dt) }
        return goalYaw
    }

    private func roll(faceMouse: Bool, dt: Double) {
        let stopping = now - wheelTime > Tuning.scrollEnd
        if stopping { rollSpeed *= exp(-dt * 5) }
        let screen = StandingSpot.screen(containing: motion.position, in: screens)
        let margin = Tuning.rollEdgeMargin
        let next = max(Double(screen.minX) + margin, min(Double(screen.maxX) - margin, motion.position.x + rollSpeed * dt * (faceMouse ? 1 : -1)))
        let offset = StandingSpot.offset(scale: scale)
        if pointer.map({ abs(next - $0.x) >= offset || abs(next - $0.x) > abs(motion.position.x - $0.x) }) ?? true {
            motion.position.x = next
        }
        spin += rollSpeed * dt / (25 * scale) * (abs(rollSpeed) < 60 ? 1.6 : 1)
        if stopping && abs(rollSpeed) < Tuning.rollStopSpeed {
            let full = (spin / (2 * .pi)).rounded() * 2 * .pi
            spin += (full - spin) * (1 - exp(-dt * 11))
            if abs(full - spin) < 0.08 {
                spin = 0
                rollSpeed = 0
                shake = 0.8
                go(.sit)
            }
        }
    }

    private func turn(goalYaw: Double?, delta: SIMD2<Double>, dist: Double, faceMouse: Bool, dt: Double) {
        if state == .dizzy && clip < 0.9 && !reduceMotion {
            motion.yawVelocity = 17 * (1 - clip / 0.9) + 1
            motion.yaw += motion.yawVelocity * dt
            return
        }
        let goal: Double
        if let goalYaw {
            goal = goalYaw
        } else {
            let rest = state == .sleep || state == .loaf ? 0.6 : 1.05
            switch state {
            case .stalk, .crouch:
                let far = dist > Tuning.besideDistance
                goal = atan2(far ? delta.y : 0.5, far ? delta.x : faceMouse ? 1 : -1)
            case .notice: goal = motion.yaw
            case .roll, .swatL, .swatR: goal = faceMouse ? 0.4 : .pi - 0.4
            default: goal = forcedSleep ? motion.yaw : faceMouse ? rest : .pi - rest
            }
        }
        motion.turn(to: goal, stiffness: state == .move || state == .pounce ? 130 : 60, dt: dt)
    }

    private func animate(goalYaw: Double?, dt: Double) {
        let speed = motion.speed
        var runBlend = 0.0
        var goal: Pose
        switch state {
        case .move:
            runBlend = motion.runBlend(scale: scale)
            let gait = Pose.mix(PoseLibrary.pose(.walk, motion.stridePhase * 0.72), PoseLibrary.pose(.run, motion.stridePhase * 0.44), runBlend)
            goal = Pose.mix(PoseLibrary.pose(.idle, now), gait, min(1, speed / 70))
        case .notice:
            goal = PoseLibrary.pose(.sit, now)
            goal.pupil = 1
            goal.eye = 1
        case .pounce:
            goal = PoseLibrary.pose(.pounce, clip / Tuning.leapTime)
            goal.lift = 0
        case .arrived: goal = PoseLibrary.pose(.idle, now)
        case .crouch: goal = PoseLibrary.pose(.stalk, clip)
        case .sit: goal = PoseLibrary.pose(.sit, now)
        case .loaf: goal = PoseLibrary.pose(.loaf, now)
        case .sleep: goal = PoseLibrary.pose(.sleep, now)
        case .purr: goal = PoseLibrary.pose(.purr, clip)
        case .roll: goal = PoseLibrary.pose(.roll, clip)
        case .dizzy: goal = PoseLibrary.pose(.dizzy, clip)
        case .stretch: goal = PoseLibrary.pose(.stretch, clip)
        case .groom: goal = PoseLibrary.pose(.groom, clip)
        case .yawn: goal = PoseLibrary.pose(.yawn, clip)
        case .tilt: goal = PoseLibrary.pose(.tilt, clip)
        case .swatL: goal = PoseLibrary.pose(.swatL, clip)
        case .swatR: goal = PoseLibrary.pose(.swatR, clip)
        case .stalk: goal = PoseLibrary.pose(.stalk, clip)
        }
        goal.spin = 0

        // Eyes and head follow the dot.
        var turn = 0.0, tilt = 0.0
        if let pointer, state.tracking > 0, !forcedSleep {
            let hx = pointer.x - motion.position.x
            let hy = pointer.y - motion.position.y + 60 * scale
            turn = max(-0.95, min(0.95, wrapAngle(atan2(hy * 0.7 + 8, hx) - motion.yaw))) * state.tracking
            tilt = max(-0.3, min(0.4, -hy / 260)) * state.tracking
        }
        if state == .move {
            turn = goalYaw.map { max(-0.6, min(0.6, wrapAngle($0 - motion.yaw) * 0.8)) } ?? 0
            tilt = 0
        }
        // The head stays turned slightly toward the viewer, even when running away.
        if state != .sleep && state != .roll && !(state == .dizzy && clip < 0.9) {
            let heading = motion.yaw + turn
            turn += max(-1.05, min(1.05, wrapAngle(atan2(max(sin(heading), 0.55), cos(heading)) - heading)))
        }
        let lookGain = 1 - exp(-dt * (state == .notice ? 26 : 12))
        look.x += (turn - look.x) * lookGain
        look.y += (tilt - look.y) * lookGain

        current = Pose.mix(current, goal, 1 - exp(-dt * state.blendRate))
        var p = current

        // Secondary motion on top.
        let acceleration = max(-1, min(1, (speed - lastSpeed) / dt / 2600))
        lastSpeed = speed
        lean += (acceleration - lean) * (1 - exp(-dt * 12))
        tail.step(to: max(-1.1, min(1.1, -motion.yawVelocity * 0.13)), stiffness: 90, damping: 9, dt: dt)
        ear.step(to: runBlend * 0.15, stiffness: 260, damping: 13, dt: dt)
        squash.step(to: 0, stiffness: 420, damping: 24, dt: dt)
        shake = max(0, shake - dt * 1.7)
        p.look.x += look.x
        p.look.y += look.y
        p.tail[2] += tail.value
        p.tail[3] += tail.value * 0.13
        p.ear += max(-0.3, ear.value)
        if state == .move || state == .arrived {
            let braking = max(0, -lean), accelerating = max(0, lean)
            p.hip.z -= braking * 6
            p.hip.x -= braking * 4
            p.fl.x += braking * 11
            p.fr.x += braking * 11
            p.head.x -= braking * 6
            p.head.z += braking * 3
            p.tail[0] += braking * 0.7
            p.chest.z -= accelerating * 4
            p.head.x += accelerating * 5
            p.head.z -= accelerating * 4
            p.ear += accelerating * 0.25
        }
        if shake > 0 {
            let wobble = sin(now * 34) * shake
            p.look.x += wobble * 0.42
            p.look.z += wobble * 0.18
            p.ear += abs(wobble) * 0.6
        }
        let z = 1 - max(-0.12, min(0.3, squash.value))
        p.hip.z *= z
        p.chest.z *= z
        p.head.z *= z
        p.hipR *= 1 + (1 - z) * 0.35
        p.lift *= runBlend != 0 ? runBlend : state == .move ? 0 : 1
        if state == .pounce {
            let u = min(1, clip / Tuning.leapTime)
            p.lift = 4 * u * (1 - u) * (16 + 38 * leapHeight)
        }
        if state == .loaf && now.truncatingRemainder(dividingBy: 5) > 4.4 { p.eye = 0.05 }
        p.spin = state == .roll ? spin : 0
        output = p
    }
}
