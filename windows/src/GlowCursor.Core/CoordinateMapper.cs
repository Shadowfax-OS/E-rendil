namespace GlowCursor.Core;

/// <summary>
/// Monitor-wiskunde in fysieke pixels (Win32: oorsprong linksboven, geen y-flip).
/// Geometrie elders in Core is in DIP; <see cref="ToPixels"/> met de schaalfactor van de monitor overbrugt dat.
/// </summary>
public static class CoordinateMapper
{
    /// <param name="Id">Monitor-identiteit (bijv. HMONITOR).</param>
    /// <param name="Frame">Monitorrechthoek in fysieke virtuele-schermpixels.</param>
    /// <param name="Scale">DPI-schaalfactor (1.0 = 96 dpi, 1.5 = 144 dpi).</param>
    public readonly record struct ScreenInfo(long Id, RectI Frame, double Scale);

    /// <summary>Dichtstbijzijnde hele pixel; .5 rondt van nul af (niet naar even).</summary>
    public static int ToPixels(double dip, double scale) => (int)Math.Round(dip * scale, MidpointRounding.AwayFromZero);

    public static double ToDip(double pixels, double scale) => pixels / scale;

    /// <summary>Monitor die het punt bevat; anders de dichtstbijzijnde; null zonder monitors.</summary>
    public static ScreenInfo? ScreenContaining(PointD point, IReadOnlyList<ScreenInfo> screens)
    {
        foreach (var s in screens)
        {
            if (s.Frame.Contains(point)) return s;
        }
        ScreenInfo? best = null;
        var bestDistance = double.PositiveInfinity;
        foreach (var s in screens)
        {
            var d = SquaredDistance(point, s.Frame);
            if (d < bestDistance) { best = s; bestDistance = d; }
        }
        return best;
    }

    /// <summary>Globaal pixelpunt → pixelpunt relatief aan de linkerbovenhoek van de monitor.</summary>
    public static PointD ToLocal(PointD point, ScreenInfo screen) =>
        new(point.X - screen.Frame.X, point.Y - screen.Frame.Y);

    private static double SquaredDistance(PointD p, RectI r)
    {
        var dx = Math.Max(Math.Max(r.X - p.X, 0), p.X - r.Right);
        var dy = Math.Max(Math.Max(r.Y - p.Y, 0), p.Y - r.Bottom);
        return dx * dx + dy * dy;
    }
}
