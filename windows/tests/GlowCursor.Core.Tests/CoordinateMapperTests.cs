using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class CoordinateMapperTests
{
    // Win32-stijl: hoofdmonitor op (0,0), tweede monitor links met negatieve x.
    private static readonly CoordinateMapper.ScreenInfo Main = new(1, new RectI(0, 0, 1920, 1080), 1.0);
    private static readonly CoordinateMapper.ScreenInfo Left = new(2, new RectI(-2560, 200, 2560, 1440), 1.5);
    private static readonly CoordinateMapper.ScreenInfo[] Both = [Main, Left];

    [Fact]
    public void FindsScreenContainingPoint() =>
        Assert.Equal(2, CoordinateMapper.ScreenContaining(new PointD(-100, 500), Both)?.Id);

    [Fact]
    public void PointOnFarEdgeSnapsToNearestScreen()
    {
        // x == Right valt buiten de halfopen frame; dichtstbijzijnde is nog steeds de hoofdmonitor.
        Assert.Equal(1, CoordinateMapper.ScreenContaining(new PointD(1920, 500), Both)?.Id);
        Assert.Equal(1, CoordinateMapper.ScreenContaining(new PointD(800, 1080), Both)?.Id);
    }

    [Fact]
    public void PointFarOutsideGoesToNearest() =>
        Assert.Equal(2, CoordinateMapper.ScreenContaining(new PointD(-5000, 900), Both)?.Id);

    [Fact]
    public void LeftEdgeIsInsideAndTopEdgeIsInside() =>
        Assert.Equal(2, CoordinateMapper.ScreenContaining(new PointD(-2560, 200), Both)?.Id);

    [Fact]
    public void EmptyScreenListGivesNull() =>
        Assert.Null(CoordinateMapper.ScreenContaining(new PointD(0, 0), []));

    [Fact]
    public void ToLocalSubtractsScreenOrigin() =>
        Assert.Equal(new PointD(560, 500), CoordinateMapper.ToLocal(new PointD(-2000, 700), Left));

    [Theory]
    [InlineData(100, 1.0, 100)]
    [InlineData(100, 1.5, 150)]
    [InlineData(3, 1.5, 5)]     // 4.5 → 5 (van nul af, niet naar even)
    [InlineData(-3, 1.5, -5)]
    [InlineData(10.2, 1.25, 13)] // 12.75
    [InlineData(0, 2.0, 0)]
    public void ToPixelsRounds(double dip, double scale, int expected) =>
        Assert.Equal(expected, CoordinateMapper.ToPixels(dip, scale));

    [Fact]
    public void ToDipInvertsScale() => Assert.Equal(100, CoordinateMapper.ToDip(150, 1.5));
}
