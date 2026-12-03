using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class StrokeStoreTests
{
    private static Stroke S(double x) =>
        new(new Freehand([new PointD(x, 0), new PointD(x, 10)]), "Neon Oranje");

    [Fact]
    public void StrokesAreSeparatedPerScreen()
    {
        var store = new StrokeStore();
        store.Add(S(1), 1);
        store.Add(S(2), 2);
        Assert.Equal([S(1)], store.Strokes(1));
        Assert.Equal([S(2)], store.Strokes(2));
    }

    [Fact]
    public void UndoRemovesGloballyLastStroke()
    {
        var store = new StrokeStore();
        store.Add(S(1), 1);
        store.Add(S(2), 2);
        Assert.True(store.UndoLast());
        Assert.Empty(store.Strokes(2));
        Assert.Equal([S(1)], store.Strokes(1));
    }

    [Fact]
    public void UndoOnEmptyStoreReturnsFalse() => Assert.False(new StrokeStore().UndoLast());

    [Fact]
    public void ClearAllEmptiesEverything()
    {
        var store = new StrokeStore();
        store.Add(S(1), 1);
        store.Add(S(2), 2);
        store.ClearAll();
        Assert.True(store.IsEmpty);
        Assert.Empty(store.Strokes(1));
    }

    [Fact]
    public void FreehandEqualityIsStructural_MarkerRectToo()
    {
        Assert.Equal(S(1), S(1));
        Assert.NotEqual(S(1), S(2));
        Assert.Equal(new MarkerRect(new RectD(1, 2, 3, 4)), new MarkerRect(new RectD(1, 2, 3, 4)));
    }
}
