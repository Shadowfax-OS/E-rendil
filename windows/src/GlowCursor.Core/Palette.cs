namespace GlowCursor.Core;

public readonly record struct NeonColor(string Name, string Hex);

/// <summary>sRGB-componenten 0...1.</summary>
public readonly record struct RgbD(double R, double G, double B);

/// <summary>Neon-palet in sRGB (Windows kent geen Display P3); namen en hex komen uit <c>shared/glowcursor-tokens.json</c>.</summary>
public static class NeonPalette
{
    public static readonly IReadOnlyList<NeonColor> Entries =
    [
        new("Neon Oranje", "#FF7A00"),
        new("Neon Roze", "#FF2EC4"),
        new("Cyber Cyaan", "#00E5FF"),
        new("Lime", "#A6FF00"),
        new("Elektrisch Blauw", "#2F6BFF"),
        new("Laser Rood", "#FF1F3D"),
        new("Neon Geel", "#FFE81A"),
        new("Ultraviolet", "#9D4DFF"),
    ];

    public const string DefaultName = "Neon Oranje";

    public static bool IsKnown(string? name) => Entries.Any(e => e.Name == name);

    /// <summary>"#RRGGBB" → componenten 0...1; null bij ongeldige invoer.</summary>
    public static RgbD? RgbFromHex(string? hex)
    {
        if (hex is not { Length: 7 } || hex[0] != '#') return null;
        for (var i = 1; i < 7; i++)
        {
            if (!Uri.IsHexDigit(hex[i])) return null;
        }
        var value = Convert.ToInt32(hex[1..], 16);
        return new RgbD(((value >> 16) & 0xFF) / 255.0, ((value >> 8) & 0xFF) / 255.0, (value & 0xFF) / 255.0);
    }

    /// <summary>Kleur bij de naam; onbekende naam → standaardkleur.</summary>
    public static RgbD Color(string? name)
    {
        var entry = Entries.FirstOrDefault(e => e.Name == name);
        var hex = entry.Hex ?? Entries.First(e => e.Name == DefaultName).Hex;
        return RgbFromHex(hex)!.Value;
    }

    /// <summary>Huidige naam ongewijzigd, anders de standaardnaam.</summary>
    public static string Normalize(string? name) => IsKnown(name) ? name! : DefaultName;

    /// <summary>Ringkern: 70% wit + 30% kleur, componentsgewijs.</summary>
    public static RgbD CoreColor(RgbD c) => new(0.7 + 0.3 * c.R, 0.7 + 0.3 * c.G, 0.7 + 0.3 * c.B);
}
