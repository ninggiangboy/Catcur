/// The choices in the menu, and the rules that link them.
public struct Preferences: Equatable {
    public var showCat = true
    public var putToSleep = false
    public var size = CatSize.medium
    public private(set) var laserDot = true
    public private(set) var hideCursor = false
    public var shrinkOnMenu = true
    public var sound = false
    public var cat = CatKind.catcur
    /// The coat last chosen for each cat.
    public private(set) var coats: [CatKind: String] = [:]

    public init() {}

    /// The cat on screen.
    public var look: CatLook { CatLook(cat, coat: coats[cat]) }

    /// Chooses the coat of the current cat.
    public mutating func setCoat(_ id: String) { coats[cat] = id }

    public init(showCat: Bool, putToSleep: Bool, size: CatSize, laserDot: Bool, hideCursor: Bool, shrinkOnMenu: Bool, sound: Bool, cat: CatKind = .catcur, coats: [CatKind: String] = [:]) {
        self.showCat = showCat
        self.putToSleep = putToSleep
        self.size = size
        self.laserDot = laserDot || hideCursor
        self.hideCursor = hideCursor
        self.shrinkOnMenu = shrinkOnMenu
        self.sound = sound
        self.cat = cat
        self.coats = coats
    }

    /// Hiding the system cursor turns the laser dot on.
    public mutating func setHideCursor(_ on: Bool) {
        hideCursor = on
        if on { laserDot = true }
    }

    /// Turning the laser dot off brings the system cursor back.
    public mutating func setLaserDot(_ on: Bool) {
        laserDot = on
        if !on { hideCursor = false }
    }

    /// The screen must never be without both the cursor and the dot: the cursor may only
    /// be hidden while the dot is actually on screen.
    public func shouldHideCursor(dotOnScreen: Bool) -> Bool {
        hideCursor && laserDot && showCat && dotOnScreen
    }
}
