import AppKit
import ServiceManagement

final class MenuBarController: NSObject, NSMenuDelegate {
    private let state: EffectsState
    private let store: StrokeStore
    private let controller: OverlayController
    private let statusItem: NSStatusItem

    init(state: EffectsState, store: StrokeStore, controller: OverlayController) {
        self.state = state
        self.store = store
        self.controller = controller
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        statusItem.button?.image = NSImage(systemSymbolName: "cursorarrow.rays",
                                           accessibilityDescription: "GlowCursor")
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // Geen keyEquivalents op menu-items: de Carbon-hotkeys (HotKeyManager) zijn
        // app-globaal en zouden anders dubbel vuren wanneer de app toevallig actief is.
        // De sneltoets staat als hint in de titel.
        menu.addItem(toggleItem("Highlight-ring  (⌃⌥H)", on: state.ringEnabled, action: #selector(toggleRing)))
        menu.addItem(toggleItem("Spotlight  (⌃⌥S)", on: state.spotlightEnabled, action: #selector(toggleSpotlight)))
        menu.addItem(toggleItem("Tekenmodus  (⌃⌥D)", on: state.drawModeEnabled, action: #selector(toggleDraw)))
        menu.addItem(toggleItem("Klikpuls  (⌃⌥P)", on: state.clickPulseEnabled, action: #selector(toggleClickPulse)))
        menu.addItem(.separator())

        let colorMenu = NSMenu()
        for (name, _) in NeonPalette.entries {
            let item = NSMenuItem(title: name, action: #selector(pickColor(_:)), keyEquivalent: "")
            item.target = self
            item.image = Self.swatch(NeonPalette.color(named: name))
            item.state = (name == state.colorName) ? .on : .off
            colorMenu.addItem(item)
        }
        let colorItem = NSMenuItem(title: "Kleur", action: nil, keyEquivalent: "")
        colorItem.submenu = colorMenu
        menu.addItem(colorItem)

        let sizeMenu = NSMenu()
        for size in RingSize.allCases {
            let item = NSMenuItem(title: "\(size.rawValue) — \(Int(size.diameter)) pt", action: #selector(pickRingSize(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = size.rawValue
            item.state = (size == state.ringSize) ? .on : .off
            sizeMenu.addItem(item)
        }
        let sizeItem = NSMenuItem(title: "Ringmaat", action: nil, keyEquivalent: "")
        sizeItem.submenu = sizeMenu
        menu.addItem(sizeItem)
        menu.addItem(toggleItem("Contrastrand", on: state.contrastRimEnabled, action: #selector(toggleContrastRim)))

        menu.addItem(makeSpotlightSubmenuItem())

        menu.addItem(.separator())
        let undo = NSMenuItem(title: "Ongedaan maken  (⌃⌥Z)", action: #selector(undoStroke), keyEquivalent: "")
        undo.target = self
        menu.addItem(undo)
        let clear = NSMenuItem(title: "Wis annotaties  (⌃⌥C)", action: #selector(clearStrokes), keyEquivalent: "")
        clear.target = self
        menu.addItem(clear)

        menu.addItem(.separator())
        let login = NSMenuItem(title: "Start bij inloggen", action: #selector(toggleLoginItem), keyEquivalent: "")
        login.target = self
        login.state = Self.loginItemIsOn(SMAppService.mainApp.status) ? .on : .off
        menu.addItem(login)

        let quit = NSMenuItem(title: "Stop GlowCursor", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    /// Submenu "Spotlight": Stijl, Formaat, Rand, Dim-sterkte, Volg cursor, Gebied kiezen… + hint.
    func makeSpotlightSubmenuItem() -> NSMenuItem {
        let sub = NSMenu()

        let styleMenu = NSMenu()
        for (title, style) in [("Dim", SpotlightStyle.dim), ("Matglas", .frosted)] {
            let item = NSMenuItem(title: title, action: #selector(pickSpotlightStyle(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style.rawValue
            item.state = (style == state.spotlightStyle) ? .on : .off
            styleMenu.addItem(item)
        }
        sub.addItem(Self.submenuItem("Stijl", styleMenu))

        let sizeMenu = NSMenu()
        for preset in SpotlightPreset.allCases {
            let s = preset.size
            let item = NSMenuItem(title: "\(preset.rawValue) — \(Int(s.width))×\(Int(s.height)) pt",
                                  action: #selector(pickSpotlightPreset(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset.rawValue
            item.state = (state.spotlightSize == s) ? .on : .off
            sizeMenu.addItem(item)
        }
        sub.addItem(Self.submenuItem("Formaat", sizeMenu))

        sub.addItem(toggleItem("Rand", on: state.spotlightBorderEnabled, action: #selector(toggleSpotlightBorder)))

        let dimMenu = NSMenu()
        for level in SpotlightGeometry.dimLevels {
            let item = NSMenuItem(title: level.name, action: #selector(pickDim(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = NSNumber(value: Double(level.opacity))
            item.state = (level.opacity == state.dimOpacity) ? .on : .off
            dimMenu.addItem(item)
        }
        sub.addItem(Self.submenuItem("Dim-sterkte", dimMenu))

        sub.addItem(.separator())
        sub.addItem(toggleItem("Volg cursor",
                               on: !state.isPickingRegion
                                   && OverlayController.spotlightFollowsCursor(mode: state.spotlightMode,
                                                                               pinnedRect: state.pinnedRect),
                               action: #selector(followCursor)))
        sub.addItem(toggleItem("Gebied kiezen…  (⌃⌥A)", on: state.isPickingRegion, action: #selector(pickRegion)))
        let hint = NSMenuItem(title: "Formaat fijnregelen: ⌃⌥⇧ + pijltjes", action: nil, keyEquivalent: "")
        hint.isEnabled = false
        sub.addItem(hint)

        return Self.submenuItem("Spotlight", sub)
    }

    private static func submenuItem(_ title: String, _ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    /// Alleen `.enabled` telt als "aan"; `.requiresApproval` wacht nog op de gebruiker.
    static func loginItemIsOn(_ status: SMAppService.Status) -> Bool {
        status == .enabled
    }

    private func toggleItem(_ title: String, on: Bool, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.state = on ? .on : .off
        return item
    }

    @objc private func toggleRing() { state.ringEnabled.toggle() }
    @objc private func toggleSpotlight() { state.spotlightEnabled.toggle() }
    @objc private func toggleContrastRim() { state.contrastRimEnabled.toggle() }
    @objc private func toggleClickPulse() { state.clickPulseEnabled.toggle() }
    @objc private func toggleDraw() { state.drawModeEnabled.toggle() }

    private static func swatch(_ color: NSColor) -> NSImage {
        NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
    }

    @objc private func pickColor(_ sender: NSMenuItem) { state.colorName = sender.title }

    @objc private func pickRingSize(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let size = RingSize(rawValue: raw) { state.ringSize = size }
    }

    @objc private func pickDim(_ sender: NSMenuItem) {
        if let n = sender.representedObject as? NSNumber { state.dimOpacity = CGFloat(n.doubleValue) }
    }

    @objc private func pickSpotlightStyle(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let style = SpotlightStyle(rawValue: raw) {
            state.spotlightStyle = style
        }
    }

    @objc private func pickSpotlightPreset(_ sender: NSMenuItem) {
        if let raw = sender.representedObject as? String, let preset = SpotlightPreset(rawValue: raw) {
            state.spotlightSize = preset.size
        }
    }

    @objc private func toggleSpotlightBorder() { state.spotlightBorderEnabled.toggle() }

    @objc private func pickRegion() {
        state.spotlightEnabled = true
        state.isPickingRegion = true
    }

    @objc private func followCursor() {
        state.isPickingRegion = false
        state.pinnedRect = nil
        state.pinnedScreenID = nil
        state.spotlightMode = .follow
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            NSLog("GlowCursor: 'Start bij inloggen' wijzigen mislukt: \(error.localizedDescription)")
        }
        // Bij eerste keer registreren kan macOS goedkeuring vragen in Systeeminstellingen.
        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    @objc private func undoStroke() {
        if store.undoLast() {
            controller.redrawAnnotations()
        }
    }

    @objc private func clearStrokes() {
        store.clearAll()
        controller.redrawAnnotations()
    }
}
