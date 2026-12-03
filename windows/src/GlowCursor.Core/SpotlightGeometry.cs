namespace GlowCursor.Core;

public enum SpotlightPreset { Klein, Middel, Groot, Breed }

public enum SpotlightMode { Follow, Pinned }

public readonly record struct DimLevel(string Name, double Opacity);

/// <summary>
/// Rechthoek en hoekradius voor <c>CreateRoundRectRgn</c>, allemaal in fysieke pixels relatief aan de monitor.
/// Regio = <see cref="MonitorRect"/> RGN_DIFF <see cref="HoleRect"/> (gat met <see cref="EllipseWidth"/> × <see cref="EllipseHeight"/>).
/// </summary>
public readonly record struct HoleRegion(RectI MonitorRect, RectI HoleRect, int EllipseWidth, int EllipseHeight);

/// <summary>Pure geometrie voor de rechthoekige spotlight (DIP; Win32 heeft een y-as naar beneden).</summary>
public static class SpotlightGeometry
{
    public static readonly SpotlightPreset DefaultPreset = SpotlightPreset.Middel;
    public static readonly SizeD MinSize = new(120, 80);
    public const double ResizeStep = 40;
    public const double CornerRadius = 14;
    public const double BorderWidth = 1.5;
    public const double BorderOpacity = 0.6;
    public static readonly IReadOnlyList<DimLevel> DimLevels =
    [
        new("Licht", 0.35),
        new("Middel", 0.55),
        new("Sterk", 0.75),
    ];
    public const double DefaultDimOpacity = 0.55;

    public static SizeD Size(this SpotlightPreset preset) => preset switch
    {
        SpotlightPreset.Klein => new SizeD(360, 220),
        SpotlightPreset.Middel => new SizeD(560, 340),
        SpotlightPreset.Groot => new SizeD(800, 450),
        SpotlightPreset.Breed => new SizeD(1100, 240),
        _ => throw new ArgumentOutOfRangeException(nameof(preset)),
    };

    public static RectD RectCenteredOn(PointD p, SizeD size) =>
        new(p.X - size.Width / 2, p.Y - size.Height / 2, size.Width, size.Height);

    /// <summary>Clamp per dimensie op [min, scherm]; bij een scherm kleiner dan min wint min.</summary>
    public static SizeD Resized(SizeD size, double dw, double dh, SizeD screen) =>
        new(Math.Max(MinSize.Width, Math.Min(size.Width + dw, screen.Width)),
            Math.Max(MinSize.Height, Math.Min(size.Height + dh, screen.Height)));

    /// <summary>Genormaliseerde sleeprechthoek; null als die kleiner is dan <see cref="MinSize"/>.</summary>
    public static RectD? RectFromDrag(PointD a, PointD b)
    {
        var r = new RectD(Math.Min(a.X, b.X), Math.Min(a.Y, b.Y), Math.Abs(a.X - b.X), Math.Abs(a.Y - b.Y));
        return r.Width >= MinSize.Width && r.Height >= MinSize.Height ? r : null;
    }

    /// <summary>Hoekradius begrensd op de helft van de kleinste zijde, niet negatief.</summary>
    public static double ClampedCornerRadius(double width, double height, double radius) =>
        Math.Max(0, Math.Min(radius, Math.Min(width, height) / 2));

    /// <summary>
    /// Pixel-rechthoeken voor de vensterregio van één monitor. <paramref name="holeLocalDip"/> is relatief
    /// aan de linkerbovenhoek van de monitor, in DIP. Randen worden afzonderlijk afgerond (van nul af),
    /// zodat het gat niet een pixel verspringt van breedte; de radius wordt op de pixelmaat geclamped.
    /// </summary>
    public static HoleRegion HoleRegionRects(CoordinateMapper.ScreenInfo screen, RectD holeLocalDip, double cornerRadiusDip)
    {
        var scale = screen.Scale;
        var left = CoordinateMapper.ToPixels(holeLocalDip.MinX, scale);
        var top = CoordinateMapper.ToPixels(holeLocalDip.MinY, scale);
        var right = CoordinateMapper.ToPixels(holeLocalDip.MaxX, scale);
        var bottom = CoordinateMapper.ToPixels(holeLocalDip.MaxY, scale);
        var hole = new RectI(left, top, right - left, bottom - top);
        var radius = ClampedCornerRadius(hole.Width, hole.Height, cornerRadiusDip * scale);
        var ellipse = (int)Math.Round(2 * radius, MidpointRounding.AwayFromZero);
        return new HoleRegion(new RectI(0, 0, screen.Frame.Width, screen.Frame.Height), hole, ellipse, ellipse);
    }
}
