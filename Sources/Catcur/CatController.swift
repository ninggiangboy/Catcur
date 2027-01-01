import AppKit
import CatcurCore
import QuartzCore

/// Connects the behavior to the windows, the pointer and the settings.
final class CatController {
    private let settings: Settings
    private let bench: Bench?
    private let brain = CatBrain(seed: UInt64.random(in: 0...UInt64.max))
    private let drawer = CatDrawer()
    private let cursor = SystemCursor()
    private let sounds = SoundPlayer()
    private let menus = MenuWindowDetector()
    private let catPanel = OverlayPanel(side: CatSize.medium.panel.side, level: .statusBar)
    private let catView = SurfaceView(frame: NSRect(x: 0, y: 0, width: CatSize.medium.panel.side, height: CatSize.medium.panel.side))
    private var clock: FrameClock!
    private var laser: LaserDot!
    private var input: PointerInput!
    private var statusMenu: StatusMenu!
    private var hotKey: HotKey?
    private var hiddenWatch: Timer?

    private var preferences: Preferences
    private var screenLocked = false
    private var displaysAsleep = false
    private var occluded = false
    /// On the first launch the cat stays unseen until the menu bar icon has its place.
    private var awaitingEntrance = false
    private var lastState = CatState.sit
    private var lastPointer = SIMD2<Double>.zero
    private var lastKeyTime = 0.0
    private var shapeCheckTime = 0.0
    private var lastShape: TextSignals.Shape?
    private var screenshotCheckUntil = 0.0
    /// The cat and the dot are off screen so that a screenshot can pick the windows under them.
    private var takingScreenshot = false
    private var screenshotWatch: Timer?

    init(settings: Settings, bench: Bench? = nil) {
        self.settings = settings
        self.bench = bench
        preferences = settings.preferences
    }

    private var pointerLocation: SIMD2<Double> {
        bench?.pointer(at: CACurrentMediaTime()) ?? Screens.flip(NSEvent.mouseLocation)
    }

    /// Whether the cat can be seen at all: shown, unlocked, awake displays, not covered and not
    /// in the way of a screenshot.
    private var isRunning: Bool {
        preferences.showCat && !screenLocked && !displaysAsleep && !occluded && !awaitingEntrance && !takingScreenshot
    }

    func start() {
        catPanel.contentView = catView
        clock = FrameClock(view: catView) { [weak self] in self?.tick() }
        laser = LaserDot { [weak self] in self?.pointerLocation ?? .zero }
        laser.onFrame = { [weak self] in self?.updateCursor() }
        statusMenu = StatusMenu(canHideCursor: cursor.isAvailable, preferences: { [weak self] in self?.preferences ?? Preferences() }) { [weak self] edit in
            self?.change(edit)
        }
        statusMenu.willOpen = { [weak self] in
            guard let self else { return }
            menus.checkAfterClick(at: pointerLocation)
        }
        menus.onChange = { [weak self] rect in
            guard let self else { return }
            brain.setMenu(rect, at: CACurrentMediaTime())
            wakeClock()
        }

        brain.screens = Screens.frames()
        applyReduceMotion()
        applyPreferences()
        placeCat()

        if bench == nil {
            input = PointerInput { [weak self] in self?.receive($0) }
            input.start()
            if cursor.isAvailable {
                hotKey = HotKey { [weak self] in self?.change { $0.setHideCursor(!$0.hideCursor) } }
            }
        }
        observe()
        lastKeyTime = CACurrentMediaTime() - TextSignals.secondsSinceKeyPress
        refreshRunning()
    }

    func stop() {
        cursor.setHidden(false)
    }

    private func placeCat() {
        let now = CACurrentMediaTime()
        let pointer = pointerLocation
        lastPointer = pointer
        brain.teleport(to: pointer + SIMD2(-StandingSpot.offset(scale: preferences.size.scale), 30 * preferences.size.scale))
        brain.pointerMoved(to: pointer, at: now)
        if bench == nil && !settings.hasLaunched {
            settings.hasLaunched = true
            awaitingEntrance = true
            // The status item gets its place on the menu bar after a few turns of the run loop.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self else { return }
                if let door = FirstLaunch.doorstep(under: statusMenu.item) {
                    brain.enter(from: door, at: CACurrentMediaTime())
                }
                awaitingEntrance = false
                refreshRunning()
            }
        }
    }

    // MARK: - Input

    private func receive(_ event: PointerInput.Event) {
        let now = CACurrentMediaTime()
        let pointer = pointerLocation
        switch event {
        case .moved:
            brain.pointerMoved(to: pointer, at: now)
            laser.wake()
        case .leftClick:
            brain.pointerMoved(to: pointer, at: now)
            brain.setOverText(TextSignals.isPointerOverText, at: now)
            brain.leftClick(at: now)
            laser.click(at: now)
            menus.checkAfterClick(at: pointer)
        case .otherClick:
            menus.checkAfterClick(at: pointer)
            laser.wake()
        case .scroll(let delta):
            brain.scroll(delta, at: now)
        }
        wakeClock()
    }

    /// Draws at once when the cat needs a faster clock, so reactions do not wait for the next slow frame.
    private func wakeClock() {
        if isRunning && brain.preferredFPS > clock.rate { tick() }
    }

    // MARK: - Frames

    private func tick() {
        let now = CACurrentMediaTime()
        let pointer = pointerLocation
        if pointer != lastPointer {
            lastPointer = pointer
            brain.pointerMoved(to: pointer, at: now)
            laser.wake()
        }
        if bench == nil { watchSignals(at: now) }
        if takingScreenshot {
            refreshRunning()
            return
        }
        brain.update(to: now)
        if brain.state != lastState {
            lastState = brain.state
            if preferences.sound { sounds.play(for: lastState) }
        }
        draw()
        clock.setRate(brain.preferredFPS)
        updateCursor()
    }

    /// Polled rather than observed: neither signal sends events without a permission.
    private func watchSignals(at now: Double) {
        let keyTime = now - TextSignals.secondsSinceKeyPress
        if keyTime > lastKeyTime + 0.02 {
            lastKeyTime = keyTime
            if TextSignals.isShortcutHeld {
                // Screenshot mode is usually entered by a shortcut, before the pointer moves.
                screenshotCheckUntil = now + 2
            } else {
                brain.typed(at: now)
            }
        }
        // Reading the pointer's shape costs more, so it is read less often while the cat is calm.
        if now - shapeCheckTime >= (clock.rate >= Tuning.activeFPS || now < screenshotCheckUntil ? 0.1 : 0.5) {
            shapeCheckTime = now
            let shape = TextSignals.pointerShape
            brain.setOverText(TextSignals.isText(shape), at: now)
            // Screenshot mode brings its own pointer, so the window list is read only around a
            // change of shape or a shortcut. The overlay may appear a moment later.
            if shape != lastShape {
                lastShape = shape
                screenshotCheckUntil = max(screenshotCheckUntil, now + 1)
            }
            if now < screenshotCheckUntil && ScreenshotOverlay.isOnScreen { leaveForScreenshot() }
        }
    }

    private func leaveForScreenshot() {
        takingScreenshot = true
        let watch = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self, !ScreenshotOverlay.isOnScreen else { return }
            screenshotWatch?.invalidate()
            screenshotWatch = nil
            takingScreenshot = false
            lastShape = nil
            // Keys that drove the screenshot are not typing.
            lastKeyTime = CACurrentMediaTime() - TextSignals.secondsSinceKeyPress
            refreshRunning()
        }
        RunLoop.main.add(watch, forMode: .common)
        screenshotWatch = watch
    }

    private func draw() {
        let started = CACurrentMediaTime()
        let frame = brain.frame
        let panel = preferences.size.panel
        let backing = Screens.backingScale(at: frame.position)
        let left = ((frame.position.x - panel.anchor.x) * backing).rounded(.down) / backing
        let top = ((frame.position.y - panel.anchor.y) * backing).rounded(.down) / backing
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let origin = Screens.windowOrigin(left: left, top: top, height: panel.side)
        if catPanel.frame.origin != origin { catPanel.setFrameOrigin(origin) }
        catView.render(scale: backing) { context in
            drawer.draw(CGCanvas(context), frame.pose, DrawOptions(
                x: frame.position.x - left, y: frame.position.y - top,
                scale: frame.scale, yaw: frame.yaw, time: started, look: preferences.look))
        }
        CATransaction.commit()
        bench?.record(frameTime: CACurrentMediaTime() - started)
    }

    private func updateCursor() {
        let dotOnScreen = isRunning && laser.isRunning && laser.panel.occlusionState.contains(.visible)
        let hide = bench == nil && preferences.shouldHideCursor(dotOnScreen: dotOnScreen)
        cursor.setHidden(hide)
    }

    // MARK: - Settings and system state

    private func change(_ edit: (inout Preferences) -> Void) {
        edit(&preferences)
        settings.preferences = preferences
        applyPreferences()
        refreshRunning()
        statusMenu.refresh()
    }

    private func applyPreferences() {
        let panel = preferences.size.panel
        if catPanel.frame.width != panel.side {
            catPanel.setContentSize(NSSize(width: panel.side, height: panel.side))
        }
        brain.baseScale = preferences.size.scale
        brain.setForcedSleep(preferences.putToSleep, at: CACurrentMediaTime())
        menus.isEnabled = preferences.shrinkOnMenu
        laser.scale = preferences.hideCursor ? Tuning.hiddenCursorLaserScale : 1
        laser.frameRate = preferences.hideCursor ? 120 : Tuning.activeFPS
    }

    private func applyReduceMotion() {
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        brain.reduceMotion = reduce
        laser.showsTrail = !reduce
    }

    /// Starts or stops drawing to match what is visible, and keeps the cursor safe.
    private func refreshRunning() {
        if preferences.showCat && !screenLocked && !displaysAsleep && !awaitingEntrance && !takingScreenshot {
            if !catPanel.isVisible { catPanel.orderFrontRegardless() }
        } else {
            catPanel.orderOut(nil)
        }
        let running = isRunning
        clock.isPaused = !running
        laser.isRunning = running && preferences.laserDot
        if running { tick() } else { updateCursor() }
        watchWhileCovered(occluded && preferences.showCat && !screenLocked && !displaysAsleep)
    }

    /// A fullscreen app hides the panels. If the pointer goes to another display, the cat follows it there.
    private func watchWhileCovered(_ covered: Bool) {
        if !covered {
            hiddenWatch?.invalidate()
            hiddenWatch = nil
        } else if hiddenWatch == nil {
            let watch = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self else { return }
                let pointer = pointerLocation
                if Screens.index(at: pointer) != Screens.index(at: brain.position) {
                    brain.teleport(to: pointer + SIMD2(-StandingSpot.offset(scale: brain.scale), 30 * brain.scale))
                    draw()
                    catPanel.orderFrontRegardless()
                }
            }
            watch.tolerance = 0.2
            RunLoop.main.add(watch, forMode: .common)
            hiddenWatch = watch
        }
    }

    private func observe() {
        let center = NotificationCenter.default
        center.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: catPanel, queue: .main) { [weak self] _ in
            guard let self, catPanel.isVisible else { return }
            // A menu can cover the panel; the cat must keep moving to get out of its way.
            occluded = !catPanel.occlusionState.contains(.visible) && !menus.isOpen
            refreshRunning()
        }
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            Screens.reload()
            brain.screens = Screens.frames()
            laser.redraw()
            wakeClock()
        }

        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.displaysAsleep = true
            self?.refreshRunning()
        }
        workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.displaysAsleep = false
            self?.refreshRunning()
        }
        workspace.addObserver(forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            // Give the cursor back until the dot is confirmed on the new Space.
            self?.cursor.setHidden(false)
        }
        workspace.addObserver(forName: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.applyReduceMotion()
        }

        let distributed = DistributedNotificationCenter.default()
        distributed.addObserver(forName: Notification.Name("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = true
            self?.refreshRunning()
        }
        distributed.addObserver(forName: Notification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            self?.screenLocked = false
            self?.refreshRunning()
        }
    }
}
