import AppKit

protocol EffectsStateDelegate: AnyObject {
    func effectsStateDidChange(_ state: EffectsState)
}

final class EffectsState {
    weak var delegate: EffectsStateDelegate?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.string(forKey: "ringSize") {
            ringSize = RingSize(rawValue: raw) ?? .M
        } else if let legacy = defaults.object(forKey: "ringDiameter") as? Double {
            let migrated = RingSize.migrated(fromLegacyDiameter: legacy)
            ringSize = migrated
            defaults.set(migrated.rawValue, forKey: "ringSize")
            defaults.removeObject(forKey: "ringDiameter")
        } else {
            ringSize = .M
        }
        contrastRimEnabled = defaults.object(forKey: "contrastRimEnabled") as? Bool ?? true
        clickPulseEnabled = defaults.object(forKey: "clickPulseEnabled") as? Bool ?? true
        dimOpacity = CGFloat(defaults.object(forKey: "dimOpacity") as? Double ?? 0.55)
        if let stored = defaults.string(forKey: "colorName") {
            let migrated = NeonPalette.migrate(legacyName: stored)
            colorName = migrated
            if migrated != stored { defaults.set(migrated, forKey: "colorName") }
        } else {
            colorName = NeonPalette.defaultName
        }
    }

    var ringEnabled = false { didSet { notify() } }
    var spotlightEnabled = false { didSet { notify() } }
    var drawModeEnabled = false { didSet { notify() } }

    var ringSize: RingSize {
        didSet { defaults.set(ringSize.rawValue, forKey: "ringSize"); notify() }
    }
    var contrastRimEnabled: Bool {
        didSet { defaults.set(contrastRimEnabled, forKey: "contrastRimEnabled"); notify() }
    }
    var clickPulseEnabled: Bool {
        didSet { defaults.set(clickPulseEnabled, forKey: "clickPulseEnabled"); notify() }
    }
    var dimOpacity: CGFloat {
        didSet { defaults.set(Double(dimOpacity), forKey: "dimOpacity"); notify() }
    }
    var colorName: String {
        didSet { defaults.set(colorName, forKey: "colorName"); notify() }
    }

    var color: NSColor { NeonPalette.color(named: colorName) }

    /// True zodra minstens één effect (ring, spotlight of tekenmodus) actief is.
    /// Stuurt of de bare-ESC paniekknop wordt afgevangen.
    var anyEffectActive: Bool { ringEnabled || spotlightEnabled || drawModeEnabled }

    private func notify() { delegate?.effectsStateDidChange(self) }
}
