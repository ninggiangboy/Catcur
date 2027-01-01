import AppKit
import CatcurCore

/// Plays `Sounds/<name>` from the app bundle. A sound with no file is silent.
final class SoundPlayer {
    private var sounds: [String: NSSound] = [:]

    init() {
        for name in ["pounce", "swat", "purr", "dizzy", "wake"] {
            for type in ["caf", "wav", "aiff", "m4a"] {
                guard let url = Bundle.main.url(forResource: name, withExtension: type, subdirectory: "Sounds"),
                      let sound = NSSound(contentsOf: url, byReference: true) else { continue }
                sounds[name] = sound
                break
            }
        }
    }

    func play(for state: CatState) {
        let name: String
        switch state {
        case .pounce: name = "pounce"
        case .swatL, .swatR: name = "swat"
        case .purr: name = "purr"
        case .dizzy: name = "dizzy"
        case .stretch: name = "wake"
        default: return
        }
        guard let sound = sounds[name] else { return }
        sound.stop()
        sound.play()
    }
}
