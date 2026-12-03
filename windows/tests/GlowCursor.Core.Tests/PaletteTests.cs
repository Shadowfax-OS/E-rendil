using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class PaletteTests
{
    [Fact]
    public void HexParsing()
    {
        var c = NeonPalette.RgbFromHex("#FF7A00");
        Assert.NotNull(c);
        Assert.Equal(1.0, c!.Value.R, 4);
        Assert.Equal(122.0 / 255.0, c.Value.G, 4);
        Assert.Equal(0.0, c.Value.B, 4);
        Assert.Null(NeonPalette.RgbFromHex("FF7A00"));
        Assert.Null(NeonPalette.RgbFromHex("#GG7A00"));
        Assert.Null(NeonPalette.RgbFromHex("#FFF"));
        Assert.Null(NeonPalette.RgbFromHex("#+F7A00"));
        Assert.Null(NeonPalette.RgbFromHex(""));
        Assert.Null(NeonPalette.RgbFromHex(null));
    }

    [Fact]
    public void DefaultIsNeonOranjeAndFirst()
    {
        Assert.Equal("Neon Oranje", NeonPalette.DefaultName);
        Assert.Equal("Neon Oranje", NeonPalette.Entries[0].Name);
        Assert.Equal(8, NeonPalette.Entries.Count);
    }

    [Fact]
    public void ColorComesFromHex()
    {
        var c = NeonPalette.Color("Neon Oranje");
        Assert.Equal(1.0, c.R, 3);
        Assert.Equal(122.0 / 255.0, c.G, 3);
        Assert.Equal(0.0, c.B, 3);
    }

    [Fact]
    public void UnknownColorNameFallsBackToDefault()
    {
        Assert.Equal(NeonPalette.Color(NeonPalette.DefaultName), NeonPalette.Color("Paars???"));
        Assert.Equal(NeonPalette.Color(NeonPalette.DefaultName), NeonPalette.Color(null));
    }

    [Fact]
    public void NormalizeKeepsKnownNamesAndDefaultsOthers()
    {
        foreach (var e in NeonPalette.Entries) Assert.Equal(e.Name, NeonPalette.Normalize(e.Name));
        Assert.Equal("Neon Oranje", NeonPalette.Normalize("Paars???"));
        Assert.Equal("Neon Oranje", NeonPalette.Normalize("Blauw")); // geen v1-migratie op Windows
        Assert.Equal("Neon Oranje", NeonPalette.Normalize(""));
        Assert.Equal("Neon Oranje", NeonPalette.Normalize(null));
    }

    [Fact]
    public void CoreColorIs70PercentWhitePlus30PercentColor()
    {
        var core = NeonPalette.CoreColor(new RgbD(1, 0, 0));
        Assert.Equal(1.0, core.R, 3);
        Assert.Equal(0.7, core.G, 3);
        Assert.Equal(0.7, core.B, 3);
    }
}
