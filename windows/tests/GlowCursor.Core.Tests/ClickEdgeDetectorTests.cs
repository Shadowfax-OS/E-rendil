using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public class ClickEdgeDetectorTests
{
    [Fact]
    public void FirstFeedOnlySeeds()
    {
        var d = new ClickEdgeDetector();
        Assert.Empty(d.Feed(1)); // knop al ingedrukt bij start: geen spookklik
        Assert.Empty(d.Feed(1));
    }

    [Fact]
    public void HoldingProducesNoClick()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        Assert.Equal([Click.Left], d.Feed(1));
        Assert.Empty(d.Feed(1));
        Assert.Empty(d.Feed(1));
    }

    [Fact]
    public void LeftAndRight()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        Assert.Equal([Click.Left], d.Feed(1));
        Assert.Empty(d.Feed(0));
        Assert.Equal([Click.Right], d.Feed(2));
    }

    [Fact]
    public void BothAtOnce()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        Assert.Equal([Click.Left, Click.Right], d.Feed(3));
    }

    [Fact]
    public void SecondButtonWhileHoldingFirst()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        d.Feed(1);
        Assert.Equal([Click.Right], d.Feed(3));
    }

    [Fact]
    public void PressReleasePressIsTwoClicks()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        var clicks = 0;
        foreach (var p in new[] { 1, 0, 1 }) clicks += d.Feed(p).Count;
        Assert.Equal(2, clicks);
    }

    [Fact]
    public void ResetReseeds()
    {
        var d = new ClickEdgeDetector();
        d.Feed(0);
        d.Reset();
        Assert.Empty(d.Feed(1));
        Assert.Empty(d.Feed(0));
        Assert.Equal([Click.Left], d.Feed(1));
    }
}
