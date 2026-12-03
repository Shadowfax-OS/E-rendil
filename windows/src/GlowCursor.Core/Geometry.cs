namespace GlowCursor.Core;

/// <summary>Punt (DIP of fysieke pixels, afhankelijk van de context).</summary>
public readonly record struct PointD(double X, double Y);

public readonly record struct SizeD(double Width, double Height);

/// <summary>Rechthoek met halfopen randen (zoals CGRect.contains): MaxX/MaxY zelf liggen erbuiten.</summary>
public readonly record struct RectD(double X, double Y, double Width, double Height)
{
    public double MinX => X;
    public double MinY => Y;
    public double MaxX => X + Width;
    public double MaxY => Y + Height;
}

/// <summary>Integer-rechthoek in fysieke pixels (Win32-schermcoördinaten, oorsprong linksboven).</summary>
public readonly record struct RectI(int X, int Y, int Width, int Height)
{
    public int Right => X + Width;
    public int Bottom => Y + Height;

    public bool Contains(PointD p) => p.X >= X && p.X < Right && p.Y >= Y && p.Y < Bottom;
}
