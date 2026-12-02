import Testing
import ServiceManagement
import Foundation
@testable import GlowCursor

@Test func loginItemIsOnOnlyWhenServiceEnabled() {
    #expect(MenuBarController.loginItemIsOn(.enabled) == true)
    #expect(MenuBarController.loginItemIsOn(.notRegistered) == false)
    #expect(MenuBarController.loginItemIsOn(.requiresApproval) == false)
    #expect(MenuBarController.loginItemIsOn(.notFound) == false)
}

@Test @MainActor func spotlightSubmenuHasFiveSections() {
    let state = EffectsState(defaults: UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!)
    let store = StrokeStore()
    let overlay = OverlayController(state: state, store: store, tracker: CursorTracker())
    let menu = MenuBarController(state: state, store: store, controller: overlay)
    let item = menu.makeSpotlightSubmenuItem()
    let items = item.submenu?.items ?? []
    #expect(item.title == "Spotlight")
    #expect(items.filter { !$0.isSeparatorItem }.map(\.title).prefix(4) == ["Stijl", "Formaat", "Rand", "Dim-sterkte"])
    #expect(items.contains { $0.title == "Volg cursor" && $0.state == .on })
    #expect(items.last?.isEnabled == false)
    let formaat = items.first { $0.title == "Formaat" }?.submenu?.items ?? []
    #expect(formaat.count == 4)
    #expect(formaat.filter { $0.state == .on }.map(\.title) == ["Middel — 560×340 pt"])
}
