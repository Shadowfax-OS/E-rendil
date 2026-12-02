import Testing
import AppKit
@testable import GlowCursor

@Test func hexParsing() {
    let c = NeonPalette.rgb(fromHex: "#FF7A00")
    #expect(c != nil)
    #expect(abs(c!.r - 1.0) < 0.0001)
    #expect(abs(c!.g - 122.0 / 255.0) < 0.0001)
    #expect(abs(c!.b - 0.0) < 0.0001)
    #expect(NeonPalette.rgb(fromHex: "FF7A00") == nil)
    #expect(NeonPalette.rgb(fromHex: "#GG7A00") == nil)
    #expect(NeonPalette.rgb(fromHex: "#FFF") == nil)
    #expect(NeonPalette.rgb(fromHex: "") == nil)
}

@Test func defaultIsNeonOranjeAndFirst() {
    #expect(NeonPalette.defaultName == "Neon Oranje")
    #expect(NeonPalette.entries.first?.name == "Neon Oranje")
    #expect(NeonPalette.entries.count == 8)
}

@Test func colorIsDisplayP3FromHex() {
    let c = NeonPalette.color(named: "Neon Oranje")
    #expect(c.colorSpace == NSColorSpace.displayP3)
    #expect(abs(c.redComponent - 1.0) < 0.001)
    #expect(abs(c.greenComponent - 122.0 / 255.0) < 0.001)
    #expect(abs(c.blueComponent - 0.0) < 0.001)
}

@Test func unknownColorNameFallsBackToDefault() {
    #expect(NeonPalette.color(named: "Paars???") == NeonPalette.color(named: NeonPalette.defaultName))
}

@Test func migratesAllLegacyNames() {
    let expected = ["Oranje": "Neon Oranje", "Rood": "Laser Rood", "Geel": "Neon Geel",
                    "Groen": "Lime", "Blauw": "Elektrisch Blauw", "Roze": "Neon Roze"]
    for (old, new) in expected {
        #expect(NeonPalette.migrate(legacyName: old) == new)
    }
}

@Test func migrateKeepsCurrentNamesAndDefaultsUnknown() {
    for entry in NeonPalette.entries {
        #expect(NeonPalette.migrate(legacyName: entry.name) == entry.name)
    }
    #expect(NeonPalette.migrate(legacyName: "Paars???") == "Neon Oranje")
    #expect(NeonPalette.migrate(legacyName: "") == "Neon Oranje")
}

@Test func coreColorIs70PercentWhitePlus30PercentColor() {
    let red = NSColor(displayP3Red: 1, green: 0, blue: 0, alpha: 1)
    let core = NeonPalette.coreColor(for: red).usingColorSpace(.displayP3)!
    #expect(abs(core.redComponent - 1.0) < 0.001)
    #expect(abs(core.greenComponent - 0.7) < 0.001)
    #expect(abs(core.blueComponent - 0.7) < 0.001)
    #expect(core.alphaComponent == 1)
}

@Test func coreColorSurvivesNonRGBColors() {
    let pattern = NSColor(patternImage: NSImage(size: NSSize(width: 2, height: 2)))
    for color in [pattern, NSColor.windowBackgroundColor] {
        let core = NeonPalette.coreColor(for: color).usingColorSpace(.displayP3)
        #expect(core != nil)
        #expect(core?.alphaComponent == 1)
    }
    // Patroonkleur valt terug op de standaardkleur.
    let fallback = NeonPalette.coreColor(for: pattern).usingColorSpace(.displayP3)!
    let expected = NeonPalette.coreColor(for: NeonPalette.color(named: NeonPalette.defaultName)).usingColorSpace(.displayP3)!
    #expect(abs(fallback.redComponent - expected.redComponent) < 0.001)
}
