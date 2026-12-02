import Testing
import Foundation
import CoreGraphics
@testable import GlowCursor

private let screen = CGSize(width: 1000, height: 700)

@Test func spotlightCentersRect() {
    let r = SpotlightGeometry.rect(centeredOn: CGPoint(x: 500, y: 300), size: CGSize(width: 200, height: 100))
    #expect(r == CGRect(x: 400, y: 250, width: 200, height: 100))
    // geen clamping
    let off = SpotlightGeometry.rect(centeredOn: .zero, size: CGSize(width: 200, height: 100))
    #expect(off.origin == CGPoint(x: -100, y: -50))
}

@Test func spotlightResizeGrowsAndShrinks() {
    let s = CGSize(width: 400, height: 300)
    #expect(SpotlightGeometry.resized(s, dw: 40, dh: 40, screen: screen) == CGSize(width: 440, height: 340))
    #expect(SpotlightGeometry.resized(s, dw: -40, dh: -40, screen: screen) == CGSize(width: 360, height: 260))
}

@Test func spotlightResizeClampsAtMinAndScreen() {
    let s = CGSize(width: 130, height: 90)
    #expect(SpotlightGeometry.resized(s, dw: -400, dh: -400, screen: screen) == CGSize(width: 120, height: 80))
    #expect(SpotlightGeometry.resized(s, dw: 5000, dh: 5000, screen: screen) == screen)
}

@Test func spotlightResizeMinWinsOnTinyScreen() {
    let tiny = CGSize(width: 100, height: 50)
    #expect(SpotlightGeometry.resized(CGSize(width: 300, height: 300), dw: 0, dh: 0, screen: tiny)
            == CGSize(width: 120, height: 80))
}

@Test func spotlightDragNormalisesInAllDirections() {
    let expected = CGRect(x: 100, y: 200, width: 300, height: 150)
    let corners = [(CGPoint(x: 100, y: 200), CGPoint(x: 400, y: 350)),
                   (CGPoint(x: 400, y: 350), CGPoint(x: 100, y: 200)),
                   (CGPoint(x: 100, y: 350), CGPoint(x: 400, y: 200)),
                   (CGPoint(x: 400, y: 200), CGPoint(x: 100, y: 350))]
    for (a, b) in corners { #expect(SpotlightGeometry.rect(fromDrag: a, to: b) == expected) }
}

@Test func spotlightDragTooSmallIsNil() {
    #expect(SpotlightGeometry.rect(fromDrag: .zero, to: CGPoint(x: 119, y: 200)) == nil)
    #expect(SpotlightGeometry.rect(fromDrag: .zero, to: CGPoint(x: 200, y: 79)) == nil)
    #expect(SpotlightGeometry.rect(fromDrag: .zero, to: CGPoint(x: 120, y: 80)) != nil)
}

@Test func spotlightHolePathEvenOdd() {
    let bounds = CGRect(x: 0, y: 0, width: 1000, height: 700)
    let hole = CGRect(x: 300, y: 200, width: 400, height: 300)
    let path = SpotlightGeometry.holePath(screenBounds: bounds, hole: hole, cornerRadius: 14)
    #expect(path.contains(CGPoint(x: 500, y: 350), using: .evenOdd) == false)
    #expect(path.contains(CGPoint(x: 50, y: 50), using: .evenOdd) == true)
    let none = SpotlightGeometry.holePath(screenBounds: bounds, hole: nil, cornerRadius: 14)
    #expect(none.contains(CGPoint(x: 500, y: 350), using: .evenOdd) == true)
    #expect(none.contains(CGPoint(x: 50, y: 50), using: .evenOdd) == true)
}

@Test func spotlightHolePathClampsCornerRadius() {
    let bounds = CGRect(x: 0, y: 0, width: 1000, height: 700)
    let hole = CGRect(x: 300, y: 200, width: 100, height: 40)
    // radius 500 wordt 20 (helft van de kleinste zijde): hoek buiten de afronding, midden binnen het gat
    let path = SpotlightGeometry.holePath(screenBounds: bounds, hole: hole, cornerRadius: 500)
    #expect(path.contains(CGPoint(x: 350, y: 220), using: .evenOdd) == false)
    #expect(path.contains(CGPoint(x: 301, y: 201), using: .evenOdd) == true)
}

@Test func spotlightPresetDefaults() {
    #expect(SpotlightPreset.defaultPreset == .middel)
    #expect(SpotlightPreset.middel.size == CGSize(width: 560, height: 340))
}

@Test func tokensSpotlightMatches() throws {
    let tokens = try loadTokens()
    let s = try #require(tokens["spotlight"] as? [String: Any])
    func num(_ v: Any?) -> Double { (v as? NSNumber)?.doubleValue ?? .nan }
    let presets = try #require(s["presets"] as? [[String: Any]])
    #expect(presets.map { $0["id"] as? String } == SpotlightPreset.allCases.map { $0.rawValue })
    for (json, p) in zip(presets, SpotlightPreset.allCases) {
        #expect(num(json["width"]) == Double(p.size.width))
        #expect(num(json["height"]) == Double(p.size.height))
    }
    #expect(s["defaultPreset"] as? String == SpotlightPreset.defaultPreset.rawValue)
    #expect(num(s["resizeStep"]) == Double(SpotlightGeometry.resizeStep))
    #expect(num(s["minWidth"]) == Double(SpotlightGeometry.minSize.width))
    #expect(num(s["minHeight"]) == Double(SpotlightGeometry.minSize.height))
    #expect(num(s["cornerRadius"]) == Double(SpotlightGeometry.cornerRadius))
    #expect(num(s["borderWidth"]) == Double(SpotlightGeometry.borderWidth))
    #expect(num(s["borderOpacity"]) == Double(SpotlightGeometry.borderOpacity))
    #expect(num(s["frostedDim"]) == Double(SpotlightGeometry.frostedDim))
    let levels = try #require(s["dimLevels"] as? [String: Double])
    var mine: [String: Double] = [:]
    for l in SpotlightGeometry.dimLevels { mine[l.name] = Double(l.opacity) }
    #expect(levels == mine)
    #expect(SpotlightGeometry.dimLevels.map { $0.name } == ["Licht", "Middel", "Sterk"])
}

@Test func spotlightStateDefaults() {
    let s = EffectsState(defaults: spotDefaults())
    #expect(s.spotlightSize == CGSize(width: 560, height: 340))
    #expect(s.spotlightStyle == .dim)
    #expect(s.spotlightBorderEnabled == true)
    #expect(s.spotlightMode == .follow)
    #expect(s.pinnedRect == nil)
    #expect(s.pinnedScreenID == nil)
}

@Test func spotlightStatePersists() {
    let d = spotDefaults()
    let s = EffectsState(defaults: d)
    s.spotlightSize = CGSize(width: 800, height: 450)
    s.spotlightStyle = .frosted
    s.spotlightBorderEnabled = false
    s.spotlightMode = .pinned
    s.pinnedRect = CGRect(x: 1, y: 2, width: 300, height: 200)
    let t = EffectsState(defaults: d)
    #expect(t.spotlightSize == CGSize(width: 800, height: 450))
    #expect(t.spotlightStyle == .frosted)
    #expect(t.spotlightBorderEnabled == false)
    #expect(t.spotlightMode == .follow)
    #expect(t.pinnedRect == nil)
    #expect(t.pinnedScreenID == nil)
}

@Test func spotlightStateLoadClampsAndFallsBack() {
    let d = spotDefaults()
    d.set(50.0, forKey: "spotlightWidth"); d.set(10.0, forKey: "spotlightHeight")
    d.set("bogus", forKey: "spotlightStyle")
    let s = EffectsState(defaults: d)
    #expect(s.spotlightSize == CGSize(width: 120, height: 80))
    #expect(s.spotlightStyle == .dim)
    let d2 = spotDefaults()
    d2.set(900.0, forKey: "spotlightWidth")
    #expect(EffectsState(defaults: d2).spotlightSize == CGSize(width: 560, height: 340))
    let d3 = spotDefaults()
    d3.set("x", forKey: "spotlightWidth"); d3.set(300.0, forKey: "spotlightHeight")
    #expect(EffectsState(defaults: d3).spotlightSize == CGSize(width: 560, height: 340))
}

@Test func spotlightStateNotifies() {
    let s = EffectsState(defaults: spotDefaults())
    let spy = SpotSpy(); s.delegate = spy
    s.spotlightSize = CGSize(width: 300, height: 200)
    s.spotlightStyle = .frosted
    s.spotlightBorderEnabled = false
    s.spotlightMode = .pinned
    s.pinnedRect = .zero
    #expect(spy.count == 5)
}

private func spotDefaults() -> UserDefaults { UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")! }

private final class SpotSpy: EffectsStateDelegate {
    var count = 0
    func effectsStateDidChange(_ state: EffectsState) { count += 1 }
}
