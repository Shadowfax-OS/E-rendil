import Testing
import AppKit
import Foundation
@testable import GlowCursor

private func freshState() -> EffectsState {
    EffectsState(defaults: UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!)
}

private let rectA = CGRect(x: 100, y: 100, width: 300, height: 200)
private let rectB = CGRect(x: 10, y: 20, width: 150, height: 90)

// MARK: wederzijdse uitsluiting

@Test func pickingTurnsDrawModeOff() {
    let s = freshState()
    s.drawModeEnabled = true
    s.isPickingRegion = true
    #expect(s.isPickingRegion)
    #expect(!s.drawModeEnabled)
}

@Test func drawModeTurnsPickingOff() {
    let s = freshState()
    s.isPickingRegion = true
    s.drawModeEnabled = true
    #expect(s.drawModeEnabled)
    #expect(!s.isPickingRegion)
}

@Test func pickingTurnsSpotlightOn() {
    let s = freshState()
    #expect(!s.spotlightEnabled)
    s.isPickingRegion = true
    #expect(s.isPickingRegion)
    #expect(s.spotlightEnabled)
    #expect(s.anyEffectActive) // ESC wordt dus afgevangen
}

@Test func pickingWithSpotlightAlreadyOnStaysOn() {
    let s = freshState()
    s.spotlightEnabled = true
    s.isPickingRegion = true
    #expect(s.isPickingRegion && s.spotlightEnabled)
    s.spotlightEnabled = false
    #expect(!s.isPickingRegion)
}

@Test func pickingIsNotPersistent() {
    let defaults = UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!
    let s = EffectsState(defaults: defaults)
    s.isPickingRegion = true
    #expect(EffectsState(defaults: defaults).isPickingRegion == false)
}

// MARK: spotlight uit / resetAll

@Test func spotlightOffClearsPickingModeAndPinned() {
    let s = freshState()
    s.spotlightEnabled = true
    s.pinnedRect = rectA; s.pinnedScreenID = 3; s.spotlightMode = .pinned
    s.isPickingRegion = true
    s.spotlightEnabled = false
    #expect(!s.isPickingRegion)
    #expect(s.spotlightMode == .follow)
    #expect(s.pinnedRect == nil)
    #expect(s.pinnedScreenID == nil)
}

@Test @MainActor func resetAllClearsPickingAndPinned() {
    let s = freshState()
    let c = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    s.spotlightEnabled = true
    s.pinnedRect = rectA; s.pinnedScreenID = 3; s.spotlightMode = .pinned
    s.isPickingRegion = true
    c.resetAll()
    #expect(!s.isPickingRegion)
    #expect(s.spotlightMode == .follow)
    #expect(s.pinnedRect == nil)
    #expect(s.pinnedScreenID == nil)
}

// MARK: drag-einde

@Test func finishPickWithRectPinsAndStopsPicking() {
    let s = freshState()
    s.spotlightEnabled = true
    s.isPickingRegion = true
    let done = s.finishPick(rect: rectA, screenID: 7)
    #expect(done)
    #expect(s.pinnedRect == rectA)
    #expect(s.pinnedScreenID == 7)
    #expect(s.spotlightMode == .pinned)
    #expect(!s.isPickingRegion)
    #expect(s.spotlightEnabled)
}

@Test func finishPickWithNilKeepsPicking() {
    let s = freshState()
    s.spotlightEnabled = true
    s.isPickingRegion = true
    let done = s.finishPick(rect: nil, screenID: 7)
    #expect(!done)
    #expect(s.isPickingRegion)
    #expect(s.pinnedRect == nil)
    #expect(s.spotlightMode == .follow)
}

// MARK: ESC

@Test func escapeActionTruthTable() {
    #expect(OverlayController.escapeAction(isPickingRegion: true) == .cancelPicking)
    #expect(OverlayController.escapeAction(isPickingRegion: false) == .resetAll)
}

@Test @MainActor func escapeWhilePickingCancelsOnly() {
    let s = freshState()
    let c = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    s.ringEnabled = true
    s.spotlightEnabled = true
    s.pinnedRect = rectA; s.pinnedScreenID = 3; s.spotlightMode = .pinned
    s.isPickingRegion = true
    c.handleEscape()
    #expect(!s.isPickingRegion)
    #expect(s.spotlightEnabled)
    #expect(s.ringEnabled)
    #expect(s.spotlightMode == .pinned)
    #expect(s.pinnedRect == rectA)
    c.handleEscape() // nu niet meer aan het kiezen: paniekknop
    #expect(!s.spotlightEnabled)
    #expect(!s.ringEnabled)
    #expect(s.pinnedRect == nil)
}

@Test @MainActor func pickerEscapeRoutesThroughEscapeAction() {
    let s = freshState()
    let c = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    s.spotlightEnabled = true
    s.ringEnabled = true
    s.isPickingRegion = true
    let view = c.makeRegionPickerView(screenID: 1)
    view.onEscape?()
    #expect(!s.isPickingRegion)
    #expect(s.spotlightEnabled)
    #expect(s.ringEnabled)
}

// MARK: preview-gat

private func hole(screen: ScreenID, picking: Bool, preview: (screenID: ScreenID, rect: CGRect?)?,
                  mode: SpotlightMode = .follow, pinned: CGRect? = nil, pinnedScreen: ScreenID? = nil,
                  cursor: CGPoint? = CGPoint(x: 500, y: 300)) -> CGRect? {
    OverlayController.spotlightHole(screenID: screen, cursorLocal: cursor, enabled: true, mode: mode,
                                    size: CGSize(width: 560, height: 340), pinnedRect: pinned,
                                    pinnedScreenID: pinnedScreen, picking: picking, pickPreview: preview)
}

@Test func pickingWithoutPreviewHasNoHoleAnywhere() {
    #expect(hole(screen: 1, picking: true, preview: nil) == nil)
    #expect(hole(screen: 2, picking: true, preview: nil, cursor: nil) == nil)
}

@Test func pickingPreviewShowsOnlyOnItsScreen() {
    #expect(hole(screen: 1, picking: true, preview: (1, rectA)) == rectA)
    #expect(hole(screen: 2, picking: true, preview: (1, rectA)) == nil)
}

@Test func pickingPreviewWithNilRectHasNoHole() {
    #expect(hole(screen: 1, picking: true, preview: (1, nil)) == nil)
}

@Test func pickingOverridesPinnedAndFollow() {
    #expect(hole(screen: 1, picking: true, preview: (1, rectB), mode: .pinned, pinned: rectA, pinnedScreen: 1) == rectB)
    #expect(hole(screen: 1, picking: true, preview: nil, mode: .pinned, pinned: rectA, pinnedScreen: 1) == nil)
}

@Test func notPickingIgnoresPreview() {
    let h = hole(screen: 1, picking: false, preview: (1, rectB), mode: .pinned, pinned: rectA, pinnedScreen: 1)
    #expect(h == rectA)
}

// MARK: follows-helper, pulsen

@Test func spotlightFollowsCursorRule() {
    #expect(OverlayController.spotlightFollowsCursor(mode: .follow, pinnedRect: nil))
    #expect(OverlayController.spotlightFollowsCursor(mode: .follow, pinnedRect: rectA))
    #expect(OverlayController.spotlightFollowsCursor(mode: .pinned, pinnedRect: nil))
    #expect(!OverlayController.spotlightFollowsCursor(mode: .pinned, pinnedRect: rectA))
}

@Test func noPulsesWhilePicking() {
    #expect(!OverlayController.shouldPlayPulse(clickPulseEnabled: true, drawModeEnabled: false, isPickingRegion: true))
    #expect(OverlayController.shouldPlayPulse(clickPulseEnabled: true, drawModeEnabled: false, isPickingRegion: false))
}

// MARK: hotkey

@Test func pickRegionBindingIsControlOptionA() {
    let b = HotKeyManager.defaultBindings.first { $0.action == .pickSpotlightRegion }
    #expect(b?.keyCode == 0x00)
    #expect(b?.modifiers == 0x1800)
}

@Test func resetAllStaysLastAndEscapeStillMapsToIt() {
    #expect(HotKeyAction.allCases.last == .resetAll)
    #expect(HotKeyAction.allCases[HotKeyAction.allCases.count - 2] == .pickSpotlightRegion)
    #expect(HotKeyManager.action(forID: HotKeyManager.escapeHotKeyID) == .resetAll)
    #expect(HotKeyManager.action(forID: UInt32(HotKeyManager.defaultBindings.count)) == .pickSpotlightRegion)
}

// MARK: RegionPickerView

@MainActor private func makePicker() -> (RegionPickerView, NSView) {
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 800, height: 600))
    let v = RegionPickerView(screenID: 1)
    v.frame = container.bounds
    container.addSubview(v)
    return (v, container)
}

@Test @MainActor func pickerHitTestOnlyWhenActive() {
    let (v, container) = makePicker()
    #expect(container.hitTest(NSPoint(x: 100, y: 100)) !== v)
    v.isActive = true
    #expect(container.hitTest(NSPoint(x: 100, y: 100)) === v)
    #expect(v.acceptsFirstResponder)
    v.isActive = false
    #expect(!v.acceptsFirstResponder)
}

@Test func clampedPickInsideScreenIsUnchanged() {
    let bounds = CGRect(x: 0, y: 0, width: 800, height: 600)
    #expect(RegionPickerView.clampedPick(from: CGPoint(x: 100, y: 100), to: CGPoint(x: 400, y: 300), in: bounds)
            == CGRect(x: 100, y: 100, width: 300, height: 200))
}

@Test func clampedPickIsClippedToScreen() {
    let bounds = CGRect(x: 0, y: 0, width: 800, height: 600)
    #expect(RegionPickerView.clampedPick(from: CGPoint(x: 600, y: 400), to: CGPoint(x: 1000, y: 800), in: bounds)
            == CGRect(x: 600, y: 400, width: 200, height: 200))
    #expect(RegionPickerView.clampedPick(from: CGPoint(x: -50, y: -50), to: CGPoint(x: 300, y: 250), in: bounds)
            == CGRect(x: 0, y: 0, width: 300, height: 250))
}

@Test func clampedPickTooSmallAfterClampingIsNil() {
    let bounds = CGRect(x: 0, y: 0, width: 800, height: 600)
    // 300 breed, maar slechts 50 pt op het scherm.
    #expect(RegionPickerView.clampedPick(from: CGPoint(x: 750, y: 100), to: CGPoint(x: 1050, y: 400), in: bounds) == nil)
    // Volledig buiten het scherm.
    #expect(RegionPickerView.clampedPick(from: CGPoint(x: 900, y: 100), to: CGPoint(x: 1200, y: 400), in: bounds) == nil)
}

private func keyEvent(_ code: UInt16) -> NSEvent {
    NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                     context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}",
                     isARepeat: false, keyCode: code)!
}

@Test @MainActor func pickerEscapeKeyCallsOnEscapeOnlyWhenActive() {
    let (v, _) = makePicker()
    var count = 0
    v.onEscape = { count += 1 }
    v.keyDown(with: keyEvent(53))
    #expect(count == 0)
    v.isActive = true
    v.keyDown(with: keyEvent(0))
    #expect(count == 0)
    v.keyDown(with: keyEvent(53))
    #expect(count == 1)
}

// MARK: controller-wiring

@Test @MainActor func pickerDragEndedPinsRegionAndStopsPicking() {
    let s = freshState()
    let c = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    s.isPickingRegion = true
    let view = c.makeRegionPickerView(screenID: 5)
    view.onDragEnded?(5, rectA)
    #expect(s.pinnedRect == rectA)
    #expect(s.pinnedScreenID == 5)
    #expect(s.spotlightMode == .pinned)
    #expect(!s.isPickingRegion)
}

@Test @MainActor func pickerDragEndedTooSmallKeepsPicking() {
    let s = freshState()
    let c = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    s.isPickingRegion = true
    let view = c.makeRegionPickerView(screenID: 5)
    view.onDragEnded?(5, nil)
    #expect(s.isPickingRegion)
    #expect(s.pinnedRect == nil)
}

@Test @MainActor func followCursorMenuActionStopsPickingAndUnpins() throws {
    let s = freshState()
    let overlay = OverlayController(state: s, store: StrokeStore(), tracker: CursorTracker())
    let menu = MenuBarController(state: s, store: StrokeStore(), controller: overlay)
    s.spotlightEnabled = true
    s.pinnedRect = rectA; s.pinnedScreenID = 3; s.spotlightMode = .pinned
    s.isPickingRegion = true
    let item = try #require(menu.makeSpotlightSubmenuItem().submenu?.items.first { $0.title == "Volg cursor" })
    let action = try #require(item.action)
    _ = try #require(item.target).perform(action, with: item)
    #expect(!s.isPickingRegion)
    #expect(s.pinnedRect == nil)
    #expect(s.pinnedScreenID == nil)
    #expect(s.spotlightMode == .follow)
    #expect(s.spotlightEnabled)
}
