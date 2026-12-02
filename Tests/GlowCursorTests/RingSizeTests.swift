import Testing
import Foundation
@testable import GlowCursor

private func freshDefaults() -> UserDefaults {
    UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!
}

@Test func ringSizeTableValues() {
    let expected: [(RingSize, CGFloat, CGFloat, CGFloat)] = [
        (.S, 60, 3, 8), (.M, 90, 4, 12), (.L, 130, 5, 16), (.XL, 180, 6, 20),
    ]
    for (size, d, w, g) in expected {
        #expect(size.diameter == d)
        #expect(size.lineWidth == w)
        #expect(size.glowRadius == g)
    }
}

@Test func ringSizeNextCycles() {
    #expect(RingSize.S.next == .M)
    #expect(RingSize.M.next == .L)
    #expect(RingSize.L.next == .XL)
    #expect(RingSize.XL.next == .S)
}

@Test func legacyDiameterMigration() {
    #expect(RingSize.migrated(fromLegacyDiameter: 40) == .S)
    #expect(RingSize.migrated(fromLegacyDiameter: 60) == .S)
    #expect(RingSize.migrated(fromLegacyDiameter: 90) == .M)
    #expect(RingSize.migrated(fromLegacyDiameter: 75) == .M) // gelijke afstand → grotere
    #expect(RingSize.migrated(fromLegacyDiameter: 110) == .L) // gelijk tussen 90 en 130 → L
    #expect(RingSize.migrated(fromLegacyDiameter: 500) == .XL)
}

@Test func ringSizeDefaultsToM() {
    #expect(EffectsState(defaults: freshDefaults()).ringSize == .M)
}

@Test func ringSizePersists() {
    let d = freshDefaults()
    EffectsState(defaults: d).ringSize = .XL
    #expect(EffectsState(defaults: d).ringSize == .XL)
}

@Test func legacyKeyIsMigratedAndRemoved() {
    let d = freshDefaults()
    d.set(40.0, forKey: "ringDiameter")
    let s = EffectsState(defaults: d)
    #expect(s.ringSize == .S)
    #expect(d.object(forKey: "ringDiameter") == nil)
    #expect(d.string(forKey: "ringSize") == "S")
}

@Test func existingRingSizeWinsOverLegacyKey() {
    let d = freshDefaults()
    d.set("L", forKey: "ringSize")
    d.set(40.0, forKey: "ringDiameter")
    #expect(EffectsState(defaults: d).ringSize == .L)
}

@Test func unknownRingSizeStringFallsBackToM() {
    let d = freshDefaults()
    d.set("XXXL", forKey: "ringSize")
    #expect(EffectsState(defaults: d).ringSize == .M)
}
