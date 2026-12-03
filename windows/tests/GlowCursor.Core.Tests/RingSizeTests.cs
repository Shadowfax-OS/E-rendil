using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class RingSizeTests
{
    [Theory]
    [InlineData(RingSize.S, 60, 3, 8)]
    [InlineData(RingSize.M, 90, 4, 12)]
    [InlineData(RingSize.L, 130, 5, 16)]
    [InlineData(RingSize.XL, 180, 6, 20)]
    public void TableValues(RingSize size, double diameter, double lineWidth, double glow)
    {
        Assert.Equal(diameter, size.Diameter());
        Assert.Equal(lineWidth, size.LineWidth());
        Assert.Equal(glow, size.GlowRadius());
    }

    [Fact]
    public void NextCycles()
    {
        Assert.Equal(RingSize.M, RingSize.S.Next());
        Assert.Equal(RingSize.L, RingSize.M.Next());
        Assert.Equal(RingSize.XL, RingSize.L.Next());
        Assert.Equal(RingSize.S, RingSize.XL.Next());
    }

    [Fact]
    public void DefaultIsM() => Assert.Equal(RingSize.M, RingSizes.Default);

    [Theory]
    [InlineData("S", true, RingSize.S)]
    [InlineData("XL", true, RingSize.XL)]
    [InlineData("XXXL", false, RingSize.M)]
    [InlineData("xl", false, RingSize.M)]
    [InlineData("2", false, RingSize.M)]
    [InlineData("", false, RingSize.M)]
    [InlineData(null, false, RingSize.M)]
    public void TryParse(string? text, bool ok, RingSize expected)
    {
        Assert.Equal(ok, RingSizes.TryParse(text, out var size));
        Assert.Equal(expected, size);
    }
}
