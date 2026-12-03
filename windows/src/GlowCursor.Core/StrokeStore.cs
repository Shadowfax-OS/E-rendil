namespace GlowCursor.Core;

public abstract record StrokeKind;

public sealed record Freehand(IReadOnlyList<PointD> Points) : StrokeKind
{
    public bool Equals(Freehand? other) => other is not null && Points.SequenceEqual(other.Points);
    public override int GetHashCode()
    {
        var h = new HashCode();
        foreach (var p in Points) h.Add(p);
        return h.ToHashCode();
    }
}

public sealed record MarkerRect(RectD Rect) : StrokeKind;

public sealed record Stroke(StrokeKind Kind, string ColorName);

/// <summary>Tekenstreken per monitor; undo werkt globaal op de laatst toegevoegde streek.</summary>
public sealed class StrokeStore
{
    private readonly List<(long Screen, Stroke Stroke)> _entries = [];

    public bool IsEmpty => _entries.Count == 0;

    public void Add(Stroke stroke, long screen) => _entries.Add((screen, stroke));

    public bool UndoLast()
    {
        if (_entries.Count == 0) return false;
        _entries.RemoveAt(_entries.Count - 1);
        return true;
    }

    public void ClearAll() => _entries.Clear();

    public IReadOnlyList<Stroke> Strokes(long screen) =>
        _entries.Where(e => e.Screen == screen).Select(e => e.Stroke).ToList();
}
