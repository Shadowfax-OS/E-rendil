using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public sealed class EffectsStateTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "GlowCursorTests-" + Guid.NewGuid());
    private string FilePath => Path.Combine(_dir, "settings.json");

    public void Dispose()
    {
        if (Directory.Exists(_dir)) Directory.Delete(_dir, true);
    }

    private Settings NewSettings() => new(FilePath, _ => { });
    private EffectsState NewState() => new(NewSettings());

    private static int Count(EffectsState s, Action act)
    {
        var n = 0;
        s.Changed += () => n++;
        act();
        return n;
    }

    [Fact]
    public void DefaultsStartCorrect()
    {
        var s = NewState();
        Assert.False(s.RingEnabled);
        Assert.False(s.SpotlightEnabled);
        Assert.False(s.DrawModeEnabled);
        Assert.False(s.IsPickingRegion);
        Assert.Equal(RingSize.M, s.RingSize);
        Assert.Equal(0.55, s.DimOpacity);
        Assert.Equal("Neon Oranje", s.ColorName);
        Assert.Equal(new SizeD(560, 340), s.SpotlightSize);
        Assert.True(s.SpotlightBorderEnabled);
        Assert.True(s.ClickPulseEnabled);
        Assert.True(s.ContrastRimEnabled);
        Assert.Equal(SpotlightMode.Follow, s.SpotlightMode);
        Assert.Null(s.PinnedRect);
        Assert.Null(s.PinnedScreenId);
    }

    [Fact]
    public void EffectsStartOff_EvenIfSettingsFileSaysOtherwise()
    {
        Directory.CreateDirectory(_dir);
        File.WriteAllText(FilePath, """{ "ringEnabled": true, "spotlightEnabled": true, "drawModeEnabled": true }""");
        var s = NewState();
        Assert.False(s.AnyEffectActive);
    }

    [Fact]
    public void PreferencesPersist_EffectsAndPinnedDoNot()
    {
        var s1 = NewState();
        s1.RingSize = RingSize.L;
        s1.DimOpacity = 0.75;
        s1.ColorName = "Elektrisch Blauw";
        s1.ContrastRimEnabled = false;
        s1.SpotlightSize = new SizeD(800, 450);
        s1.SpotlightBorderEnabled = false;
        s1.RingEnabled = true;
        s1.SpotlightMode = SpotlightMode.Pinned;
        s1.PinnedRect = new RectD(1, 2, 300, 200);

        var s2 = NewState();
        Assert.Equal(RingSize.L, s2.RingSize);
        Assert.Equal(0.75, s2.DimOpacity);
        Assert.Equal("Elektrisch Blauw", s2.ColorName);
        Assert.False(s2.ContrastRimEnabled);
        Assert.Equal(new SizeD(800, 450), s2.SpotlightSize);
        Assert.False(s2.SpotlightBorderEnabled);
        Assert.False(s2.RingEnabled);
        Assert.Equal(SpotlightMode.Follow, s2.SpotlightMode);
        Assert.Null(s2.PinnedRect);
    }

    [Fact]
    public void ClickPulseDefaultsOnAndPersists()
    {
        var s1 = NewState();
        Assert.True(s1.ClickPulseEnabled);
        s1.ClickPulseEnabled = false;
        Assert.False(NewState().ClickPulseEnabled);
    }

    [Fact]
    public void ChangedFiresOnEveryChange()
    {
        var s = NewState();
        Assert.Equal(3, Count(s, () => { s.RingEnabled = true; s.SpotlightEnabled = true; s.RingSize = RingSize.S; }));
    }

    [Fact]
    public void ChangedFiresForEachSpotlightPreference()
    {
        var s = NewState();
        var n = Count(s, () =>
        {
            s.SpotlightSize = new SizeD(300, 200);
            s.SpotlightBorderEnabled = false;
            s.SpotlightMode = SpotlightMode.Pinned;
            s.PinnedRect = new RectD(0, 0, 0, 0);
        });
        Assert.Equal(4, n);
    }

    [Fact]
    public void AnyEffectActive_ReflectsTheThreeToggles()
    {
        var s = NewState();
        Assert.False(s.AnyEffectActive);
        s.RingEnabled = true;
        Assert.True(s.AnyEffectActive);
        s.RingEnabled = false;
        Assert.False(s.AnyEffectActive);
        s.SpotlightEnabled = true;
        Assert.True(s.AnyEffectActive);
        s.SpotlightEnabled = false;
        s.DrawModeEnabled = true;
        Assert.True(s.AnyEffectActive);
        s.RingEnabled = true;
        s.SpotlightEnabled = true;
        s.DrawModeEnabled = false;
        Assert.True(s.AnyEffectActive);
    }

    [Fact]
    public void AnyEffectActive_IgnoresPreferencesAndClickPulse()
    {
        var s = NewState();
        s.RingSize = RingSize.L;
        s.ColorName = "Elektrisch Blauw";
        s.DimOpacity = 0.75;
        s.ClickPulseEnabled = true;
        Assert.False(s.AnyEffectActive);
    }

    [Fact]
    public void DisablingSpotlight_ClearsPickingModeAndPinned()
    {
        var s = NewState();
        s.SpotlightEnabled = true;
        s.FinishPick(new RectD(10, 10, 300, 200), 7);
        Assert.Equal(SpotlightMode.Pinned, s.SpotlightMode);
        s.IsPickingRegion = true;
        s.SpotlightEnabled = false;
        Assert.False(s.IsPickingRegion);
        Assert.Equal(SpotlightMode.Follow, s.SpotlightMode);
        Assert.Null(s.PinnedRect);
        Assert.Null(s.PinnedScreenId);
    }

    [Fact]
    public void PickingAndDrawMode_ExcludeEachOther()
    {
        var s = NewState();
        s.DrawModeEnabled = true;
        s.IsPickingRegion = true;
        Assert.False(s.DrawModeEnabled);
        Assert.True(s.IsPickingRegion);
        s.DrawModeEnabled = true;
        Assert.False(s.IsPickingRegion);
        Assert.True(s.DrawModeEnabled);
    }

    [Fact]
    public void Picking_SwitchesSpotlightOn()
    {
        var s = NewState();
        s.IsPickingRegion = true;
        Assert.True(s.SpotlightEnabled);
        Assert.True(s.IsPickingRegion);
    }

    [Fact]
    public void FinishPick_NullRect_KeepsPicking()
    {
        var s = NewState();
        s.IsPickingRegion = true;
        Assert.False(s.FinishPick(null, 1));
        Assert.True(s.IsPickingRegion);
        Assert.Equal(SpotlightMode.Follow, s.SpotlightMode);
        Assert.Null(s.PinnedRect);
    }

    [Fact]
    public void FinishPick_Pins_AndStopsPicking()
    {
        var s = NewState();
        s.IsPickingRegion = true;
        var r = new RectD(10, 20, 300, 200);
        Assert.True(s.FinishPick(r, 9));
        Assert.Equal(r, s.PinnedRect);
        Assert.Equal(9L, s.PinnedScreenId);
        Assert.Equal(SpotlightMode.Pinned, s.SpotlightMode);
        Assert.False(s.IsPickingRegion);
        Assert.True(s.SpotlightEnabled);
    }

    [Fact]
    public void OddColorName_FallsBackForColorLookup()
    {
        var s = NewState();
        s.ColorName = "Paars???";
        Assert.Equal(NeonPalette.Color("Neon Oranje"), s.Color);
    }

    [Theory]
    [InlineData(SpotlightResize.Narrower, 360, 300)]
    [InlineData(SpotlightResize.Wider, 440, 300)]
    [InlineData(SpotlightResize.Shorter, 400, 260)]
    [InlineData(SpotlightResize.Taller, 400, 340)]
    public void SpotlightSizeAfter_StepsOneDimension(SpotlightResize action, double w, double h)
    {
        var result = EffectsState.SpotlightSizeAfter(action, new SizeD(400, 300), new SizeD(1000, 700));
        Assert.Equal(new SizeD(w, h), result);
    }

    [Fact]
    public void SpotlightSizeAfter_ClampsToScreenAndMin()
    {
        Assert.Equal(new SizeD(1000, 300),
            EffectsState.SpotlightSizeAfter(SpotlightResize.Wider, new SizeD(990, 300), new SizeD(1000, 700)));
        Assert.Equal(new SizeD(120, 300),
            EffectsState.SpotlightSizeAfter(SpotlightResize.Narrower, new SizeD(130, 300), new SizeD(1000, 700)));
    }
}
