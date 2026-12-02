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
        let preset = SpotlightPreset.defaultPreset.size
        if let w = defaults.object(forKey: "spotlightWidth") as? Double,
           let h = defaults.object(forKey: "spotlightHeight") as? Double,
           w.isFinite, h.isFinite {
            spotlightSize = CGSize(width: max(CGFloat(w), SpotlightGeometry.minSize.width),
                                   height: max(CGFloat(h), SpotlightGeometry.minSize.height))
        } else {
            spotlightSize = preset
        }
        spotlightStyle = defaults.string(forKey: "spotlightStyle").flatMap(SpotlightStyle.init(rawValue:)) ?? .dim
        spotlightBorderEnabled = defaults.object(forKey: "spotlightBorderEnabled") as? Bool ?? true
        if let stored = defaults.string(forKey: "colorName") {
            let migrated = NeonPalette.migrate(legacyName: stored)
            colorName = migrated
            if migrated != stored { defaults.set(migrated, forKey: "colorName") }
        } else {
            colorName = NeonPalette.defaultName
        }
    }

    var ringEnabled = false { didSet { notify() } }
    /// Spotlight uit (via elk pad) ruimt het vastgezette gebied en het kiezen op.
    var spotlightEnabled = false {
        didSet {
            if !spotlightEnabled {
                isPickingRegion = false
                spotlightMode = .follow
                pinnedRect = nil
                pinnedScreenID = nil
            }
            notify()
        }
    }
    /// Tekenmodus en gebied kiezen sluiten elkaar uit (elke kant zet de andere uit; geen recursie).
    var drawModeEnabled = false {
        didSet {
            if drawModeEnabled, isPickingRegion { isPickingRegion = false }
            notify()
        }
    }
    /// Gebied kiezen voor de vastgezette spotlight. Niet persistent.
    var isPickingRegion = false {
        didSet {
            if isPickingRegion, drawModeEnabled { drawModeEnabled = false }
            // Kiezen ⇒ spotlight aan (zet picking niet terug: spotlight aan ruimt niets op).
            if isPickingRegion, !spotlightEnabled { spotlightEnabled = true }
            notify()
        }
    }

    /// Verwerkt het einde van een sleepgebaar. `rect == nil` (te klein): blijf kiezen, geef false.
    @discardableResult
    func finishPick(rect: CGRect?, screenID: ScreenID) -> Bool {
        guard let rect else { return false }
        pinnedRect = rect
        pinnedScreenID = screenID
        spotlightMode = .pinned
        isPickingRegion = false
        return true
    }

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
    var spotlightMode: SpotlightMode = .follow { didSet { notify() } }
    var pinnedRect: CGRect? { didSet { notify() } }
    var pinnedScreenID: ScreenID? { didSet { notify() } }
    var spotlightSize: CGSize {
        didSet {
            defaults.set(Double(spotlightSize.width), forKey: "spotlightWidth")
            defaults.set(Double(spotlightSize.height), forKey: "spotlightHeight")
            notify()
        }
    }
    var spotlightStyle: SpotlightStyle {
        didSet { defaults.set(spotlightStyle.rawValue, forKey: "spotlightStyle"); notify() }
    }
    var spotlightBorderEnabled: Bool {
        didSet { defaults.set(spotlightBorderEnabled, forKey: "spotlightBorderEnabled"); notify() }
    }
    var colorName: String {
        didSet { defaults.set(colorName, forKey: "colorName"); notify() }
    }

    var color: NSColor { NeonPalette.color(named: colorName) }

    /// True zodra minstens één effect (ring, spotlight of tekenmodus) actief is.
    /// Stuurt of de bare-ESC paniekknop wordt afgevangen.
    var anyEffectActive: Bool { ringEnabled || spotlightEnabled || drawModeEnabled }

    /// Nieuw spotlight-formaat na een resize-hotkey; andere acties laten het formaat ongemoeid.
    static func spotlightSize(after action: HotKeyAction, size: CGSize, screen: CGSize) -> CGSize {
        let step = SpotlightGeometry.resizeStep
        switch action {
        case .spotlightNarrower: return SpotlightGeometry.resized(size, dw: -step, dh: 0, screen: screen)
        case .spotlightWider: return SpotlightGeometry.resized(size, dw: step, dh: 0, screen: screen)
        case .spotlightShorter: return SpotlightGeometry.resized(size, dw: 0, dh: -step, screen: screen)
        case .spotlightTaller: return SpotlightGeometry.resized(size, dw: 0, dh: step, screen: screen)
        default: return size
        }
    }

    private func notify() { delegate?.effectsStateDidChange(self) }
}
