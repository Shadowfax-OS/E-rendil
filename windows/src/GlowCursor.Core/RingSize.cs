namespace GlowCursor.Core;

/// <summary>Ringmaat; waarden komen uit <c>shared/glowcursor-tokens.json</c> (<c>ringSizes</c>).</summary>
public enum RingSize { S, M, L, XL }

public static class RingSizes
{
    public static readonly RingSize Default = RingSize.M;

    public static double Diameter(this RingSize size) => size switch
    {
        RingSize.S => 60,
        RingSize.M => 90,
        RingSize.L => 130,
        RingSize.XL => 180,
        _ => throw new ArgumentOutOfRangeException(nameof(size)),
    };

    public static double LineWidth(this RingSize size) => size switch
    {
        RingSize.S => 3,
        RingSize.M => 4,
        RingSize.L => 5,
        RingSize.XL => 6,
        _ => throw new ArgumentOutOfRangeException(nameof(size)),
    };

    public static double GlowRadius(this RingSize size) => size switch
    {
        RingSize.S => 8,
        RingSize.M => 12,
        RingSize.L => 16,
        RingSize.XL => 20,
        _ => throw new ArgumentOutOfRangeException(nameof(size)),
    };

    /// <summary>S → M → L → XL → S</summary>
    public static RingSize Next(this RingSize size) => size == RingSize.XL ? RingSize.S : size + 1;

    /// <summary>Exacte naam ("S", "M", "L", "XL"); anders false. Geen numerieke strings of andere schrijfwijzen.</summary>
    public static bool TryParse(string? text, out RingSize size)
    {
        foreach (var candidate in Enum.GetValues<RingSize>())
        {
            if (text == candidate.ToString()) { size = candidate; return true; }
        }
        size = Default;
        return false;
    }
}
