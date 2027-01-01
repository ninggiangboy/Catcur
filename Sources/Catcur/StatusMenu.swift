import AppKit
import CatcurCore

/// The menu bar icon and its menu: the app's only interface.
final class StatusMenu: NSObject, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    var preferences: () -> Preferences
    var change: (@escaping (inout Preferences) -> Void) -> Void
    var willOpen: (() -> Void)?

    private let showCat = NSMenuItem()
    private let sleep = NSMenuItem()
    private let catMenu = NSMenu()
    private let coatMenu = NSMenu()
    private let sizeMenu = NSMenu()
    private var catItems: [CatKind: NSMenuItem] = [:]
    private let laser = NSMenuItem()
    private let hideCursor = NSMenuItem()
    private let shrink = NSMenuItem()
    private let sound = NSMenuItem()
    private let login = NSMenuItem()
    private var sizeItems: [CatSize: NSMenuItem] = [:]
    private let canHideCursor: Bool

    init(canHideCursor: Bool, preferences: @escaping () -> Preferences, change: @escaping (@escaping (inout Preferences) -> Void) -> Void) {
        self.canHideCursor = canHideCursor
        self.preferences = preferences
        self.change = change
        super.init()

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        func add(_ entry: NSMenuItem, _ title: String, _ action: Selector, to target: NSMenu) {
            entry.title = title
            entry.action = action
            entry.target = self
            target.addItem(entry)
        }
        add(showCat, NSLocalizedString("Show Cat", comment: ""), #selector(toggleShow), to: menu)
        add(sleep, NSLocalizedString("Put Cat to Sleep", comment: ""), #selector(toggleSleep), to: menu)
        menu.addItem(.separator())
        let cat = NSMenuItem(title: NSLocalizedString("Cat", comment: ""), action: nil, keyEquivalent: "")
        cat.submenu = catMenu
        menu.addItem(cat)
        for kind in CatKind.allCases {
            let entry = NSMenuItem()
            entry.representedObject = kind.rawValue
            add(entry, NSLocalizedString("cat.\(kind.rawValue)", comment: ""), #selector(pickCat), to: catMenu)
            catItems[kind] = entry
        }
        let coat = NSMenuItem(title: NSLocalizedString("Color", comment: ""), action: nil, keyEquivalent: "")
        coat.submenu = coatMenu
        menu.addItem(coat)
        let size = NSMenuItem(title: NSLocalizedString("Size", comment: ""), action: nil, keyEquivalent: "")
        size.submenu = sizeMenu
        menu.addItem(size)
        let titles: [CatSize: String] = [
            .small: NSLocalizedString("Small", comment: ""),
            .medium: NSLocalizedString("Medium", comment: ""),
            .large: NSLocalizedString("Large", comment: ""),
        ]
        for value in CatSize.allCases {
            let entry = NSMenuItem()
            entry.representedObject = value.rawValue
            add(entry, titles[value]!, #selector(pickSize), to: sizeMenu)
            sizeItems[value] = entry
        }
        add(laser, NSLocalizedString("Laser Dot", comment: ""), #selector(toggleLaser), to: menu)
        add(hideCursor, NSLocalizedString("Hide System Cursor", comment: ""), #selector(toggleCursor), to: menu)
        hideCursor.keyEquivalent = "c"
        hideCursor.keyEquivalentModifierMask = [.control, .option, .command]
        add(shrink, NSLocalizedString("Shrink When a Menu Opens", comment: ""), #selector(toggleShrink), to: menu)
        add(sound, NSLocalizedString("Sound", comment: ""), #selector(toggleSound), to: menu)
        menu.addItem(.separator())
        add(login, NSLocalizedString("Launch at Login", comment: ""), #selector(toggleLogin), to: menu)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: NSLocalizedString("Quit", comment: ""), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
        item.menu = menu
        item.button?.setAccessibilityLabel("Catcur")
        refresh()
    }

    func refresh() {
        let p = preferences()
        func mark(_ entry: NSMenuItem, _ on: Bool) { entry.state = on ? .on : .off }
        mark(showCat, p.showCat)
        mark(sleep, p.putToSleep)
        mark(laser, p.laserDot)
        mark(hideCursor, p.hideCursor)
        hideCursor.isEnabled = canHideCursor
        mark(shrink, p.shrinkOnMenu)
        mark(sound, p.sound)
        mark(login, LoginItem.isOn)
        for (size, entry) in sizeItems { mark(entry, size == p.size) }
        for (kind, entry) in catItems {
            mark(entry, kind == p.cat)
            entry.image = Self.thumbnail(CatLook(kind, coat: p.coats[kind]))
        }
        // Each cat has its own colors, so the list is rebuilt for the one on screen.
        coatMenu.removeAllItems()
        for coat in p.cat.coats {
            let entry = NSMenuItem(title: NSLocalizedString("coat.\(coat.id)", comment: ""), action: #selector(pickCoat), keyEquivalent: "")
            entry.target = self
            entry.representedObject = coat.id
            entry.image = Self.swatch(coat)
            mark(entry, coat == p.look.coat)
            coatMenu.addItem(entry)
        }
        item.button?.image = Self.icon(!p.showCat ? .hidden : p.putToSleep ? .asleep : .showing)
    }

    func menuNeedsUpdate(_ menu: NSMenu) { refresh() }
    func menuWillOpen(_ menu: NSMenu) { willOpen?() }

    @objc private func toggleShow() { change { $0.showCat.toggle() } }
    @objc private func toggleSleep() { change { $0.putToSleep.toggle() } }
    @objc private func toggleLaser() { change { $0.setLaserDot(!$0.laserDot) } }
    @objc private func toggleCursor() { change { $0.setHideCursor(!$0.hideCursor) } }
    @objc private func toggleShrink() { change { $0.shrinkOnMenu.toggle() } }
    @objc private func toggleSound() { change { $0.sound.toggle() } }
    @objc private func toggleLogin() {
        LoginItem.set(!LoginItem.isOn)
        refresh()
    }
    @objc private func pickCat(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let kind = CatKind(rawValue: raw) else { return }
        change { $0.cat = kind }
    }
    @objc private func pickCoat(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        change { $0.setCoat(id) }
    }
    @objc private func pickSize(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let size = CatSize(rawValue: raw) else { return }
        change { $0.size = size }
    }

    /// The cat sitting, so it can be picked by its looks.
    private static func thumbnail(_ look: CatLook) -> NSImage {
        NSImage(size: NSSize(width: 34, height: 34), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            CatDrawer().draw(CGCanvas(g), PoseLibrary.pose(.sit, 0.5), DrawOptions(
                x: 18, y: 29, scale: 0.27, yaw: 1.25, time: 0.5, shadow: false, look: look))
            return true
        }
    }

    /// A dot in the coat's colors: its fur, ringed with its point or outline color.
    private static func swatch(_ coat: CatCoat) -> NSImage {
        func color(_ c: RGBA) -> NSColor { NSColor(srgbRed: c.r / 255, green: c.g / 255, blue: c.b / 255, alpha: c.a) }
        return NSImage(size: NSSize(width: 14, height: 14), flipped: false) { rect in
            let dot = NSBezierPath(ovalIn: rect.insetBy(dx: 1.5, dy: 1.5))
            color(coat.fur).setFill()
            dot.fill()
            dot.lineWidth = coat.mask == nil ? 1.5 : 3
            color(coat.mask ?? coat.rim).setStroke()
            dot.stroke()
            return true
        }
    }

    enum IconState { case showing, asleep, hidden }

    /// The 18 pt cat head from the design, as a template image.
    static func icon(_ state: IconState) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            g.setAlpha(state == .hidden ? 0.45 : 1)
            g.beginTransparencyLayer(auxiliaryInfo: nil)
            g.setFillColor(CGColor(gray: 0, alpha: 1))
            let head = CGMutablePath()
            head.move(to: CGPoint(x: 2.6, y: 2.9))
            head.addCurve(to: CGPoint(x: 4.3, y: 2.1), control1: CGPoint(x: 2.6, y: 2.0), control2: CGPoint(x: 3.6, y: 1.6))
            head.addLine(to: CGPoint(x: 7, y: 4.2))
            // The crown between the ears: radius 9 from (7, 4.2) to (11, 4.2).
            let center = CGPoint(x: 9, y: 4.2 + (81.0 - 4).squareRoot())
            let half = asin(2.0 / 9)
            head.addArc(center: center, radius: 9, startAngle: -.pi / 2 - half, endAngle: -.pi / 2 + half, clockwise: false)
            head.addLine(to: CGPoint(x: 13.7, y: 2.1))
            head.addCurve(to: CGPoint(x: 15.4, y: 2.9), control1: CGPoint(x: 14.4, y: 1.6), control2: CGPoint(x: 15.4, y: 2.0))
            head.addLine(to: CGPoint(x: 15.4, y: 9.5))
            head.addCurve(to: CGPoint(x: 9, y: 15.5), control1: CGPoint(x: 15.4, y: 13.2), control2: CGPoint(x: 12.5, y: 15.5))
            head.addCurve(to: CGPoint(x: 2.6, y: 9.5), control1: CGPoint(x: 5.5, y: 15.5), control2: CGPoint(x: 2.6, y: 13.2))
            head.closeSubpath()
            g.addPath(head)
            g.fillPath()
            // Eyes are cut out, so the template keeps them clear.
            g.setBlendMode(.clear)
            switch state {
            case .showing:
                for x in [6.6, 11.4] { g.fillEllipse(in: CGRect(x: x - 1.1, y: 9.5, width: 2.2, height: 2.2)) }
            case .asleep:
                g.setLineWidth(1.2)
                g.setLineCap(.round)
                for x in [5.3, 10.1] {
                    g.move(to: CGPoint(x: x, y: 10.3))
                    g.addQuadCurve(to: CGPoint(x: x + 2.6, y: 10.3), control: CGPoint(x: x + 1.3, y: 11.6))
                }
                g.strokePath()
            case .hidden:
                break
            }
            g.endTransparencyLayer()
            return true
        }
        image.isTemplate = true
        return image
    }
}
