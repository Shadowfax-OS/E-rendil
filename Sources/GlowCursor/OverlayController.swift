import AppKit

final class OverlayController: NSObject {
    private struct PanelBundle {
        let screenID: ScreenID
        let panel: OverlayPanel
        let spotlightLayer: SpotlightLayer
        let spotlightHost: PassthroughHostView
        let frostedView: FrostedSpotlightView
        let borderLayer: SpotlightBorderLayer
        let borderHost: PassthroughHostView
        let pulseLayer: PulseLayer
        let pulseHost: PassthroughHostView
        let ringLayer: RingLayer
        let ringHost: PassthroughHostView
        let annotationView: AnnotationView
    }

    private let state: EffectsState
    private let store: StrokeStore
    private let tracker: CursorTracker
    private var bundles: [PanelBundle] = []
    private var didPushCrosshair = false
    private var clickDetector = ClickEdgeDetector()

    /// Gemeld telkens als de "is er een effect actief"-status kan zijn veranderd.
    /// AppDelegate koppelt dit aan het dynamisch afvangen van de bare-ESC hotkey.
    var onActiveEffectsChanged: ((Bool) -> Void)?

    init(state: EffectsState, store: StrokeStore, tracker: CursorTracker) {
        self.state = state
        self.store = store
        self.tracker = tracker
        super.init()
        state.delegate = self
        tracker.delegate = self
    }

    func makeAnnotationView(screenID: ScreenID) -> AnnotationView {
        let view = AnnotationView(screenID: screenID, store: store, state: state)
        view.onEscape = { [weak self] in
            self?.resetAll()
        }
        return view
    }

    func rebuildPanels() {
        tracker.stop() // dwing herbinding van de display-link aan het huidige NSScreen.main af (schermwijziging/slaap)
        bundles.forEach { $0.panel.close() }
        bundles = []
        store.clearAll()

        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { continue }
            let screenID = ScreenID(truncating: number)
            let panel = OverlayPanel(screen: screen)
            let container = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))
            container.wantsLayer = true

            let spotlightLayer = SpotlightLayer()
            spotlightLayer.frame = container.bounds
            spotlightLayer.contentsScale = screen.backingScaleFactor
            let spotlightHost = PassthroughHostView(hosting: spotlightLayer)
            spotlightHost.frame = container.bounds
            spotlightHost.autoresizingMask = [.width, .height]
            container.addSubview(spotlightHost)

            let frostedView = FrostedSpotlightView(frame: container.bounds)
            frostedView.autoresizingMask = [.width, .height]
            frostedView.setContentsScale(screen.backingScaleFactor)
            container.addSubview(frostedView)

            let borderLayer = SpotlightBorderLayer()
            borderLayer.frame = container.bounds
            borderLayer.contentsScale = screen.backingScaleFactor
            let borderHost = PassthroughHostView(hosting: borderLayer)
            borderHost.frame = container.bounds
            borderHost.autoresizingMask = [.width, .height]
            container.addSubview(borderHost)

            let annotationView = makeAnnotationView(screenID: screenID)
            annotationView.frame = container.bounds
            annotationView.autoresizingMask = [.width, .height]
            container.addSubview(annotationView)

            let pulseLayer = PulseLayer()
            pulseLayer.frame = container.bounds
            pulseLayer.contentsScale = screen.backingScaleFactor
            let pulseHost = PassthroughHostView(hosting: pulseLayer)
            pulseHost.frame = container.bounds
            pulseHost.autoresizingMask = [.width, .height]
            container.addSubview(pulseHost)

            let ringLayer = RingLayer()
            ringLayer.frame = container.bounds
            ringLayer.contentsScale = screen.backingScaleFactor
            let ringHost = PassthroughHostView(hosting: ringLayer)
            ringHost.frame = container.bounds
            ringHost.autoresizingMask = [.width, .height]
            container.addSubview(ringHost)

            panel.contentView = container
            panel.orderFrontRegardless()

            bundles.append(PanelBundle(screenID: screenID, panel: panel,
                                       spotlightLayer: spotlightLayer, spotlightHost: spotlightHost,
                                       frostedView: frostedView,
                                       borderLayer: borderLayer, borderHost: borderHost,
                                       pulseLayer: pulseLayer, pulseHost: pulseHost,
                                       ringLayer: ringLayer, ringHost: ringHost,
                                       annotationView: annotationView))
        }
        syncFromState()
    }

    func redrawAnnotations() {
        bundles.forEach { $0.annotationView.needsDisplay = true }
    }

    /// Paniekknop: alle effecten uit en alle annotaties weg — terug naar de kale cursor.
    func resetAll() {
        state.ringEnabled = false
        state.spotlightEnabled = false
        state.drawModeEnabled = false
        store.clearAll()
        redrawAnnotations()
    }

    private func syncFromState() {
        let needsTracking = state.ringEnabled || state.spotlightEnabled || state.clickPulseEnabled
        if needsTracking {
            if !tracker.isRunning { clickDetector.reset() }
            tracker.start()
        } else {
            tracker.stop()
        }

        for b in bundles {
            b.panel.ignoresMouseEvents = !state.drawModeEnabled
            b.panel.allowsKey = state.drawModeEnabled
            b.panel.acceptsMouseMovedEvents = state.drawModeEnabled
            b.annotationView.isDrawModeActive = state.drawModeEnabled
            let vis = Self.spotlightVisibility(enabled: state.spotlightEnabled, style: state.spotlightStyle,
                                               border: state.spotlightBorderEnabled)
            b.spotlightHost.isHidden = !vis.dim
            b.frostedView.isHidden = !vis.frosted
            b.borderHost.isHidden = !vis.border
            b.pulseHost.isHidden = !state.clickPulseEnabled
            b.ringHost.isHidden = !state.ringEnabled
            b.spotlightLayer.dimOpacity = state.dimOpacity
            b.ringLayer.configure(size: state.ringSize, color: state.color, contrastRim: state.contrastRimEnabled)
        }

        if state.drawModeEnabled, !didPushCrosshair {
            NSCursor.crosshair.push()
            didPushCrosshair = true
        } else if !state.drawModeEnabled, didPushCrosshair {
            NSCursor.pop()
            didPushCrosshair = false
        }

        applyCursorPosition(NSEvent.mouseLocation, includeSpotlight: true)
        if state.drawModeEnabled { makeKeyPanelOnMainScreen() }
        redrawAnnotations()
        onActiveEffectsChanged?(state.anyEffectActive)
    }

    private func makeKeyPanelOnMainScreen() {
        let mainNumber = (NSScreen.main?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)
            .map { ScreenID(truncating: $0) }
        let bundle = bundles.first(where: { $0.screenID == mainNumber }) ?? bundles.first
        guard let bundle else { return }
        bundle.panel.makeKey()
        bundle.panel.makeFirstResponder(bundle.annotationView)
    }

    /// Pure core: middelpunt voor de ring-/spotlight-laag. `nil` = laag verbergen —
    /// óf het effect staat uit, óf de cursor zit op een ander scherm. Zonder de
    /// `effectEnabled`-guard tekent een late `applyCursorPosition` de ring terug ná
    /// het uitzetten (bug: cirkel blijft achter op de ESC-locatie).
    static func layerCenter(cursorLocal: CGPoint?, effectEnabled: Bool) -> CGPoint? {
        effectEnabled ? cursorLocal : nil
    }

    /// Welk gat hoort op welk scherm? `nil` = geen gat (spotlight uit, of in `.follow` zit de cursor
    /// op een ander scherm, of in `.pinned` is dit niet het vastgezette scherm: volledig dimmen).
    /// `.pinned` zonder rect valt terug op `.follow`.
    static func spotlightHole(screenID: ScreenID, cursorLocal: CGPoint?, enabled: Bool, mode: SpotlightMode,
                              size: CGSize, pinnedRect: CGRect?, pinnedScreenID: ScreenID?) -> CGRect? {
        guard enabled else { return nil }
        if mode == .pinned, let pinnedRect {
            return screenID == pinnedScreenID ? pinnedRect : nil
        }
        return cursorLocal.map { SpotlightGeometry.rect(centeredOn: $0, size: size) }
    }

    /// Welke spotlight-lagen zichtbaar zijn: dim óf matglas (stijl), rand los.
    static func spotlightVisibility(enabled: Bool, style: SpotlightStyle, border: Bool)
        -> (dim: Bool, frosted: Bool, border: Bool) {
        (dim: enabled && style == .dim, frosted: enabled && style == .frosted, border: enabled && border)
    }

    /// Volgt het gat de cursor? Alleen dan raakt de per-frame tick de spotlight-lagen.
    private var spotlightFollowsCursor: Bool {
        state.spotlightMode == .follow || state.pinnedRect == nil
    }

    /// Pulsen alleen als klikpuls aan staat en er niet getekend wordt.
    static func shouldPlayPulse(clickPulseEnabled: Bool, drawModeEnabled: Bool) -> Bool {
        clickPulseEnabled && !drawModeEnabled
    }

    private func playPulses(for clicks: [ClickEdgeDetector.Click], at global: CGPoint) {
        let infos = bundles.map { CoordinateMapper.ScreenInfo(id: $0.screenID, frame: $0.panel.frame) }
        guard let target = CoordinateMapper.screen(containing: global, screens: infos),
              let bundle = bundles.first(where: { $0.screenID == target.id }) else { return }
        let local = CoordinateMapper.toLocal(global, in: target)
        for click in clicks {
            let rings = click == .right ? PulseLayer.rightClickRings : 1
            for i in 0..<rings {
                bundle.pulseLayer.play(at: local, size: state.ringSize, color: state.color,
                                       delay: Double(i) * PulseLayer.rightClickRingGap)
            }
        }
    }

    private func applyCursorPosition(_ global: CGPoint, includeSpotlight: Bool) {
        let infos = bundles.map { CoordinateMapper.ScreenInfo(id: $0.screenID, frame: $0.panel.frame) }
        let target = CoordinateMapper.screen(containing: global, screens: infos)
        for b in bundles {
            var local: CGPoint?
            if let target, b.screenID == target.id {
                local = CoordinateMapper.toLocal(global, in: target)
            }
            b.ringLayer.move(to: Self.layerCenter(cursorLocal: local, effectEnabled: state.ringEnabled))
            if includeSpotlight { applySpotlight(to: b, cursorLocal: local) }
        }
    }

    private func applySpotlight(to b: PanelBundle, cursorLocal: CGPoint?) {
        let hole = Self.spotlightHole(screenID: b.screenID, cursorLocal: cursorLocal, enabled: state.spotlightEnabled,
                                      mode: state.spotlightMode, size: state.spotlightSize,
                                      pinnedRect: state.pinnedRect, pinnedScreenID: state.pinnedScreenID)
        let vis = Self.spotlightVisibility(enabled: state.spotlightEnabled, style: state.spotlightStyle,
                                           border: state.spotlightBorderEnabled)
        if vis.dim { b.spotlightLayer.update(hole: hole) }
        if vis.frosted { b.frostedView.update(hole: hole) }
        if vis.border { b.borderLayer.update(hole: hole, color: state.color) }
    }
}

extension OverlayController: EffectsStateDelegate {
    func effectsStateDidChange(_ state: EffectsState) { syncFromState() }
}

extension OverlayController: CursorTrackerDelegate {
    func cursorTracker(_ tracker: CursorTracker, didMoveTo globalPoint: CGPoint, pressedButtons: Int) {
        let spotlightTick = state.spotlightEnabled && spotlightFollowsCursor
        if state.ringEnabled || spotlightTick { applyCursorPosition(globalPoint, includeSpotlight: spotlightTick) }
        let clicks = clickDetector.feed(pressedButtons: pressedButtons)
        if !clicks.isEmpty,
           Self.shouldPlayPulse(clickPulseEnabled: state.clickPulseEnabled, drawModeEnabled: state.drawModeEnabled) {
            playPulses(for: clicks, at: globalPoint)
        }
    }
}
