using System.Text.Json;
using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

/// <summary>Elke constante in Core tegen <c>shared/glowcursor-tokens.json</c> (zelfde dekking als de mac-TokensTests).</summary>
public class TokensTests
{
    private static JsonElement Tokens()
    {
        var path = Path.Combine(AppContext.BaseDirectory, "glowcursor-tokens.json");
        return JsonDocument.Parse(File.ReadAllText(path)).RootElement;
    }

    [Fact]
    public void RingSizesMatch()
    {
        var t = Tokens();
        var sizes = t.GetProperty("ringSizes").EnumerateArray().ToList();
        var all = Enum.GetValues<RingSize>();
        Assert.Equal(all.Select(s => s.ToString()), sizes.Select(j => j.GetProperty("id").GetString()));
        foreach (var (json, size) in sizes.Zip(all))
        {
            Assert.Equal(json.GetProperty("diameter").GetDouble(), size.Diameter());
            Assert.Equal(json.GetProperty("lineWidth").GetDouble(), size.LineWidth());
            Assert.Equal(json.GetProperty("glowRadius").GetDouble(), size.GlowRadius());
        }
        Assert.Equal(t.GetProperty("defaultRingSize").GetString(), RingSizes.Default.ToString());
        Assert.Equal(t.GetProperty("defaultRingSize").GetString(),
            new EffectsState(new Settings(Path.Combine(Path.GetTempPath(), "gc-none-" + Guid.NewGuid(), "s.json"), _ => { })).RingSize.ToString());
    }

    [Fact]
    public void PaletteMatches()
    {
        var t = Tokens();
        var palette = t.GetProperty("palette").EnumerateArray().ToList();
        Assert.Equal(palette.Count, NeonPalette.Entries.Count);
        foreach (var (json, entry) in palette.Zip(NeonPalette.Entries))
        {
            Assert.Equal(json.GetProperty("name").GetString(), entry.Name);
            Assert.Equal(json.GetProperty("hex").GetString(), entry.Hex);
        }
        Assert.Equal(NeonPalette.DefaultName, t.GetProperty("defaultColor").GetString());
    }

    [Fact]
    public void SpotlightMatches()
    {
        var s = Tokens().GetProperty("spotlight");
        var presets = s.GetProperty("presets").EnumerateArray().ToList();
        var all = Enum.GetValues<SpotlightPreset>();
        Assert.Equal(all.Select(p => p.ToString()), presets.Select(j => j.GetProperty("id").GetString()));
        foreach (var (json, p) in presets.Zip(all))
        {
            Assert.Equal(json.GetProperty("width").GetDouble(), p.Size().Width);
            Assert.Equal(json.GetProperty("height").GetDouble(), p.Size().Height);
        }
        Assert.Equal(s.GetProperty("defaultPreset").GetString(), SpotlightGeometry.DefaultPreset.ToString());
        Assert.Equal(SpotlightGeometry.ResizeStep, s.GetProperty("resizeStep").GetDouble());
        Assert.Equal(s.GetProperty("minWidth").GetDouble(), SpotlightGeometry.MinSize.Width);
        Assert.Equal(s.GetProperty("minHeight").GetDouble(), SpotlightGeometry.MinSize.Height);
        Assert.Equal(SpotlightGeometry.CornerRadius, s.GetProperty("cornerRadius").GetDouble());
        Assert.Equal(SpotlightGeometry.BorderWidth, s.GetProperty("borderWidth").GetDouble());
        Assert.Equal(SpotlightGeometry.BorderOpacity, s.GetProperty("borderOpacity").GetDouble());

        var levels = s.GetProperty("dimLevels").EnumerateObject().ToDictionary(p => p.Name, p => p.Value.GetDouble());
        var mine = SpotlightGeometry.DimLevels.ToDictionary(l => l.Name, l => l.Opacity);
        Assert.Equal(levels, mine);
        Assert.Equal(["Licht", "Middel", "Sterk"], SpotlightGeometry.DimLevels.Select(l => l.Name));
        // Standaard-dim = het "Middel"-niveau.
        Assert.Equal(SpotlightGeometry.DefaultDimOpacity, levels["Middel"]);
    }

    [Fact]
    public void ClickPulseTokensArePresentForTheWinLayer()
    {
        // De puls-animatie zelf komt in GlowCursor.Win; Core heeft hier geen constanten voor.
        // Deze test bewaakt dat het bestand de waarden blijft leveren waar Win op leunt.
        var p = Tokens().GetProperty("clickPulse");
        Assert.Equal(380, p.GetProperty("durationMs").GetDouble());
        Assert.Equal(0.6, p.GetProperty("startScale").GetDouble());
        Assert.Equal(1.9, p.GetProperty("endScale").GetDouble());
        Assert.Equal("easeOutCubic", p.GetProperty("easing").GetString());
        Assert.Equal(2, p.GetProperty("rightClickRings").GetInt32());
        Assert.Equal(90, p.GetProperty("rightClickRingGapMs").GetDouble());
    }
}
