import Testing
import Foundation
@testable import GlowCursor

/// Gedeelde loader voor `shared/glowcursor-tokens.json` (repo-root = twee mappen boven Tests/GlowCursorTests).
func loadTokens(file: String = #filePath) throws -> [String: Any] {
    let root = URL(fileURLWithPath: file)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let data = try Data(contentsOf: root.appendingPathComponent("shared/glowcursor-tokens.json"))
    return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
}

private func number(_ v: Any?) -> Double { (v as? NSNumber)?.doubleValue ?? .nan }

@Test func tokensRingSizesMatch() throws {
    let tokens = try loadTokens()
    let sizes = try #require(tokens["ringSizes"] as? [[String: Any]])
    #expect(sizes.map { $0["id"] as? String } == RingSize.allCases.map { $0.rawValue })
    for (json, size) in zip(sizes, RingSize.allCases) {
        #expect(number(json["diameter"]) == Double(size.diameter))
        #expect(number(json["lineWidth"]) == Double(size.lineWidth))
        #expect(number(json["glowRadius"]) == Double(size.glowRadius))
    }
    #expect(tokens["defaultRingSize"] as? String == RingSize.M.rawValue)
    #expect(EffectsState(defaults: UserDefaults(suiteName: "GlowCursorTests.\(UUID().uuidString)")!).ringSize.rawValue
            == tokens["defaultRingSize"] as? String)
}

@Test func tokensPaletteMatches() throws {
    let tokens = try loadTokens()
    let palette = try #require(tokens["palette"] as? [[String: String]])
    #expect(palette.count == NeonPalette.entries.count)
    for (json, entry) in zip(palette, NeonPalette.entries) {
        #expect(json["name"] == entry.name)
        #expect(json["hex"] == entry.hex)
    }
    #expect(tokens["defaultColor"] as? String == NeonPalette.defaultName)
}

@Test func tokensLegacyColorMapMatches() throws {
    let tokens = try loadTokens()
    let map = try #require(tokens["legacyColorMap"] as? [String: String])
    #expect(map.count == 6)
    for (old, new) in map {
        #expect(NeonPalette.migrate(legacyName: old) == new)
    }
    #expect(map == NeonPalette.legacyColorMap)
}

@Test func tokensClickPulseMatches() throws {
    let tokens = try loadTokens()
    let p = try #require(tokens["clickPulse"] as? [String: Any])
    #expect(number(p["durationMs"]) / 1000 == PulseLayer.duration)
    #expect(number(p["startScale"]) == Double(PulseLayer.startScale))
    #expect(number(p["endScale"]) == Double(PulseLayer.endScale))
    #expect(number(p["startOpacity"]) == Double(PulseLayer.startOpacity))
    #expect(number(p["endOpacity"]) == Double(PulseLayer.endOpacity))
    #expect(Int(number(p["rightClickRings"])) == PulseLayer.rightClickRings)
    #expect(number(p["rightClickRingGapMs"]) / 1000 == PulseLayer.rightClickRingGap)
    #expect(p["easing"] as? String == "easeOutCubic")
    #expect(PulseLayer.easeOutCubic == [0.33, 1, 0.68, 1])
}
