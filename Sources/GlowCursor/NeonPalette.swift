import AppKit

/// Neon-palet in Display P3; namen, hex en migratiemap komen uit `shared/glowcursor-tokens.json`.
enum NeonPalette {
    static let entries: [(name: String, hex: String)] = [
        ("Neon Oranje", "#FF7A00"),
        ("Neon Roze", "#FF2EC4"),
        ("Cyber Cyaan", "#00E5FF"),
        ("Lime", "#A6FF00"),
        ("Elektrisch Blauw", "#2F6BFF"),
        ("Laser Rood", "#FF1F3D"),
        ("Neon Geel", "#FFE81A"),
        ("Ultraviolet", "#9D4DFF"),
    ]

    static let defaultName = "Neon Oranje"

    /// v1-kleurnamen → huidige namen.
    static let legacyColorMap: [String: String] = [
        "Oranje": "Neon Oranje", "Rood": "Laser Rood", "Geel": "Neon Geel",
        "Groen": "Lime", "Blauw": "Elektrisch Blauw", "Roze": "Neon Roze",
    ]

    /// "#RRGGBB" → componenten 0...1; nil bij ongeldige invoer.
    static func rgb(fromHex hex: String) -> (r: CGFloat, g: CGFloat, b: CGFloat)? {
        guard hex.count == 7, hex.hasPrefix("#"),
              let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        return (CGFloat((value >> 16) & 0xFF) / 255,
                CGFloat((value >> 8) & 0xFF) / 255,
                CGFloat(value & 0xFF) / 255)
    }

    static func color(named name: String) -> NSColor {
        let hex = entries.first(where: { $0.name == name })?.hex
            ?? entries.first(where: { $0.name == defaultName })!.hex
        let c = rgb(fromHex: hex)!
        return NSColor(displayP3Red: c.r, green: c.g, blue: c.b, alpha: 1)
    }

    /// Huidige naam ongewijzigd; v1-naam → nieuwe naam; anders de default.
    static func migrate(legacyName: String) -> String {
        if entries.contains(where: { $0.name == legacyName }) { return legacyName }
        return legacyColorMap[legacyName] ?? defaultName
    }

    /// Ringkern: 70% wit + 30% kleur, componentsgewijs in Display P3.
    static func coreColor(for color: NSColor) -> NSColor {
        // Patroon-/andere niet-RGB-kleuren hebben geen redComponent (ObjC-exceptie): val terug op sRGB, dan op de default.
        let c = color.usingColorSpace(.displayP3)
            ?? color.usingColorSpace(.sRGB)?.usingColorSpace(.displayP3)
            ?? Self.color(named: defaultName)
        return NSColor(displayP3Red: 0.7 + 0.3 * c.redComponent,
                       green: 0.7 + 0.3 * c.greenComponent,
                       blue: 0.7 + 0.3 * c.blueComponent,
                       alpha: 1)
    }
}
