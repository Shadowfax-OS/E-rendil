import Testing
import AppKit
import Foundation
@testable import GlowCursor

private func freshDefaults() -> UserDefaults {
    UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!
}

private final class Spy: EffectsStateDelegate {
    var count = 0
    func effectsStateDidChange(_ state: EffectsState) { count += 1 }
}

@Test func defaultsStartCorrect() {
    let s = EffectsState(defaults: freshDefaults())
    #expect(s.ringEnabled == false)
    #expect(s.spotlightEnabled == false)
    #expect(s.drawModeEnabled == false)
    #expect(s.ringSize == .M)
    #expect(s.dimOpacity == 0.55)
    #expect(s.colorName == "Neon Oranje")
}

@Test func settingsPersistAcrossInstances() {
    let d = freshDefaults()
    let s1 = EffectsState(defaults: d)
    s1.ringSize = .L
    s1.dimOpacity = 0.75
    s1.colorName = "Elektrisch Blauw"
    s1.ringEnabled = true // mag NIET persisten
    let s2 = EffectsState(defaults: d)
    #expect(s2.ringSize == .L)
    #expect(s2.dimOpacity == 0.75)
    #expect(s2.colorName == "Elektrisch Blauw")
    #expect(s2.ringEnabled == false)
}

@Test func delegateFiresOnEveryChange() {
    let s = EffectsState(defaults: freshDefaults())
    let spy = Spy()
    s.delegate = spy
    s.ringEnabled = true
    s.spotlightEnabled = true
    s.ringSize = .S
    #expect(spy.count == 3)
}

@Test func legacyColorNameIsMigratedOnInit() {
    let d = freshDefaults()
    d.set("Blauw", forKey: "colorName")
    let s = EffectsState(defaults: d)
    #expect(s.colorName == "Elektrisch Blauw")
    #expect(d.string(forKey: "colorName") == "Elektrisch Blauw")
}

@Test func oddStoredColorNameFallsBackWithoutCrash() {
    let d = freshDefaults()
    d.set("Paars???", forKey: "colorName")
    #expect(EffectsState(defaults: d).colorName == "Neon Oranje")
    let d2 = freshDefaults()
    d2.set(42, forKey: "colorName")
    #expect(EffectsState(defaults: d2).colorName == "Neon Oranje")
}

@Test func absentColorNameIsNotWritten() {
    let d = freshDefaults()
    _ = EffectsState(defaults: d)
    #expect(d.object(forKey: "colorName") == nil)
}

@Test func anyEffectActiveReflectsTheThreeToggles() {
    let s = EffectsState(defaults: freshDefaults())
    #expect(s.anyEffectActive == false)

    s.ringEnabled = true
    #expect(s.anyEffectActive == true)
    s.ringEnabled = false
    #expect(s.anyEffectActive == false)

    s.spotlightEnabled = true
    #expect(s.anyEffectActive == true)
    s.spotlightEnabled = false

    s.drawModeEnabled = true
    #expect(s.anyEffectActive == true)

    s.ringEnabled = true
    s.spotlightEnabled = true
    s.drawModeEnabled = false
    #expect(s.anyEffectActive == true) // ring + spotlight nog aan
}

@Test func anyEffectActiveIgnoresPreferenceChanges() {
    let s = EffectsState(defaults: freshDefaults())
    s.ringSize = .L
    s.colorName = "Elektrisch Blauw"
    s.dimOpacity = 0.75
    #expect(s.anyEffectActive == false)
}

@Test func clickPulseDefaultsOnAndPersists() {
    let d = freshDefaults()
    let s1 = EffectsState(defaults: d)
    #expect(s1.clickPulseEnabled == true)
    s1.clickPulseEnabled = false
    #expect(EffectsState(defaults: d).clickPulseEnabled == false)
}

@Test func anyEffectActiveIgnoresClickPulse() {
    let s = EffectsState(defaults: freshDefaults())
    s.clickPulseEnabled = true
    #expect(s.anyEffectActive == false)
}

@Test func nonFiniteStoredSpotlightSizeFallsBackToDefault() {
    let preset = SpotlightPreset.defaultPreset.size
    for (w, h) in [(Double.nan, 300.0), (400.0, Double.nan), (Double.infinity, 300.0), (400.0, -Double.infinity)] {
        let d = freshDefaults()
        d.set(w, forKey: "spotlightWidth"); d.set(h, forKey: "spotlightHeight")
        #expect(EffectsState(defaults: d).spotlightSize == preset)
    }
}

@Test func halfStoredSpotlightSizeFallsBackToDefault() {
    let d = freshDefaults()
    d.set(300.0, forKey: "spotlightHeight")
    #expect(EffectsState(defaults: d).spotlightSize == SpotlightPreset.defaultPreset.size)
}
