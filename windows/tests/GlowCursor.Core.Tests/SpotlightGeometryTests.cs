using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class SpotlightGeometryTests
{
    private static readonly SizeD Screen = new(1000, 700);

    [Fact]
    public void CentersRect()
    {
        Assert.Equal(new RectD(400, 250, 200, 100),
            SpotlightGeometry.RectCenteredOn(new PointD(500, 300), new SizeD(200, 100)));
        // geen clamping
        var off = SpotlightGeometry.RectCenteredOn(new PointD(0, 0), new SizeD(200, 100));
        Assert.Equal(new PointD(-100, -50), new PointD(off.X, off.Y));
    }

    [Fact]
    public void ResizeGrowsAndShrinks()
    {
        var s = new SizeD(400, 300);
        Assert.Equal(new SizeD(440, 340), SpotlightGeometry.Resized(s, 40, 40, Screen));
        Assert.Equal(new SizeD(360, 260), SpotlightGeometry.Resized(s, -40, -40, Screen));
    }

    [Fact]
    public void ResizeClampsAtMinAndScreen()
    {
        var s = new SizeD(130, 90);
        Assert.Equal(new SizeD(120, 80), SpotlightGeometry.Resized(s, -400, -400, Screen));
        Assert.Equal(Screen, SpotlightGeometry.Resized(s, 5000, 5000, Screen));
    }

    [Fact]
    public void ResizeMinWinsOnTinyScreen() =>
        Assert.Equal(new SizeD(120, 80),
            SpotlightGeometry.Resized(new SizeD(300, 300), 0, 0, new SizeD(100, 50)));

    [Fact]
    public void DragNormalisesInAllDirections()
    {
        var expected = new RectD(100, 200, 300, 150);
        (PointD, PointD)[] corners =
        [
            (new(100, 200), new(400, 350)),
            (new(400, 350), new(100, 200)),
            (new(100, 350), new(400, 200)),
            (new(400, 200), new(100, 350)),
        ];
        foreach (var (a, b) in corners) Assert.Equal(expected, SpotlightGeometry.RectFromDrag(a, b));
    }

    [Fact]
    public void DragTooSmallIsNull()
    {
        Assert.Null(SpotlightGeometry.RectFromDrag(new(0, 0), new(119, 200)));
        Assert.Null(SpotlightGeometry.RectFromDrag(new(0, 0), new(200, 79)));
        Assert.NotNull(SpotlightGeometry.RectFromDrag(new(0, 0), new(120, 80)));
    }

    [Fact]
    public void CornerRadiusClampsToHalfSmallestSide()
    {
        Assert.Equal(14, SpotlightGeometry.ClampedCornerRadius(400, 300, 14));
        Assert.Equal(20, SpotlightGeometry.ClampedCornerRadius(100, 40, 500));
        Assert.Equal(0, SpotlightGeometry.ClampedCornerRadius(100, 40, -5));
        Assert.Equal(0, SpotlightGeometry.ClampedCornerRadius(0, 0, 14));
    }

    [Fact]
    public void PresetDefaults()
    {
        Assert.Equal(SpotlightPreset.Middel, SpotlightGeometry.DefaultPreset);
        Assert.Equal(new SizeD(560, 340), SpotlightPreset.Middel.Size());
    }

    private static CoordinateMapper.ScreenInfo Monitor(double scale, int w = 1920, int h = 1080) =>
        new(1, new RectI(100, 50, w, h), scale);

    [Fact]
    public void HoleRegion_Scale1_IsIdentity()
    {
        var r = SpotlightGeometry.HoleRegionRects(Monitor(1.0), new RectD(300, 200, 400, 300), 14);
        Assert.Equal(new RectI(0, 0, 1920, 1080), r.MonitorRect); // monitor-lokaal, niet globaal
        Assert.Equal(new RectI(300, 200, 400, 300), r.HoleRect);
        Assert.Equal(28, r.EllipseWidth);
        Assert.Equal(28, r.EllipseHeight);
    }

    [Fact]
    public void HoleRegion_Scale1_5_RoundsEachEdgeAwayFromZero()
    {
        // 10.5→15.75→16 · 20→30 · 110.5→165.75→166 · 70→105: breedte 150, hoogte 75
        var r = SpotlightGeometry.HoleRegionRects(Monitor(1.5, 2880, 1620), new RectD(10.5, 20, 100, 50), 14);
        Assert.Equal(new RectI(0, 0, 2880, 1620), r.MonitorRect);
        Assert.Equal(new RectI(16, 30, 150, 75), r.HoleRect);
        Assert.Equal(42, r.EllipseWidth); // 2 × 14 × 1.5
        Assert.Equal(42, r.EllipseHeight);
    }

    [Fact]
    public void HoleRegion_HalfPixelRoundsUp()
    {
        // x = 3 DIP × 1.5 = 4.5 → 5 (banker's rounding zou 4 geven); rechterrand 3+10=13 × 1.5 = 19.5 → 20
        var r = SpotlightGeometry.HoleRegionRects(Monitor(1.5), new RectD(3, 0, 10, 10), 0);
        Assert.Equal(new RectI(5, 0, 15, 15), r.HoleRect);
        Assert.Equal(0, r.EllipseWidth);
    }

    [Fact]
    public void HoleRegion_RadiusClampedToHalfSmallestPixelSide()
    {
        // 100×40 DIP @1.5 = 150×60 px → radius max 30 → ellips 60
        var r = SpotlightGeometry.HoleRegionRects(Monitor(1.5), new RectD(0, 0, 100, 40), 500);
        Assert.Equal(60, r.EllipseWidth);
        Assert.Equal(60, r.EllipseHeight);
    }

    [Fact]
    public void HoleRegion_FractionalRadiusRounds()
    {
        // 14 × 1.25 = 17.5 → ellips 35
        var r = SpotlightGeometry.HoleRegionRects(Monitor(1.25), new RectD(0, 0, 400, 300), 14);
        Assert.Equal(35, r.EllipseWidth);
    }
}
