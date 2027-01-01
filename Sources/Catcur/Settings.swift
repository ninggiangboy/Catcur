import CatcurCore
import Foundation

/// The menu's choices, kept in user defaults.
final class Settings {
    private enum Key: String {
        case showCat, putToSleep, size, laserDot, hideCursor, shrinkOnMenu, sound, cat, coats, hasLaunched
    }

    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        let defaults = Preferences()
        store.register(defaults: [
            Key.showCat.rawValue: defaults.showCat,
            Key.putToSleep.rawValue: defaults.putToSleep,
            Key.size.rawValue: defaults.size.rawValue,
            Key.laserDot.rawValue: defaults.laserDot,
            Key.hideCursor.rawValue: defaults.hideCursor,
            Key.shrinkOnMenu.rawValue: defaults.shrinkOnMenu,
            Key.sound.rawValue: defaults.sound,
        ])
    }

    var preferences: Preferences {
        get {
            func bool(_ key: Key) -> Bool { store.bool(forKey: key.rawValue) }
            return Preferences(
                showCat: bool(.showCat), putToSleep: bool(.putToSleep),
                size: CatSize(rawValue: store.string(forKey: Key.size.rawValue) ?? "") ?? .medium,
                laserDot: bool(.laserDot), hideCursor: bool(.hideCursor),
                shrinkOnMenu: bool(.shrinkOnMenu), sound: bool(.sound),
                cat: CatKind(rawValue: store.string(forKey: Key.cat.rawValue) ?? "") ?? .catcur,
                coats: coats)
        }
        set {
            func set(_ value: Any, _ key: Key) { store.set(value, forKey: key.rawValue) }
            set(newValue.showCat, .showCat)
            set(newValue.putToSleep, .putToSleep)
            set(newValue.size.rawValue, .size)
            set(newValue.laserDot, .laserDot)
            set(newValue.hideCursor, .hideCursor)
            set(newValue.shrinkOnMenu, .shrinkOnMenu)
            set(newValue.sound, .sound)
            set(newValue.cat.rawValue, .cat)
            set(Dictionary(uniqueKeysWithValues: newValue.coats.map { ($0.key.rawValue, $0.value) }), .coats)
        }
    }

    private var coats: [CatKind: String] {
        let saved = store.dictionary(forKey: Key.coats.rawValue) as? [String: String] ?? [:]
        return Dictionary(uniqueKeysWithValues: saved.compactMap { name, coat in CatKind(rawValue: name).map { ($0, coat) } })
    }

    var hasLaunched: Bool {
        get { store.bool(forKey: Key.hasLaunched.rawValue) }
        set { store.set(newValue, forKey: Key.hasLaunched.rawValue) }
    }
}
