using GlowCursor.Core;

namespace GlowCursor.Core.Tests;

public sealed class SettingsTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "GlowCursorTests-" + Guid.NewGuid());
    private string FilePath => Path.Combine(_dir, "sub", "settings.json");
    private readonly List<string> _log = [];

    public void Dispose()
    {
        if (Directory.Exists(_dir)) Directory.Delete(_dir, true);
    }

    private Settings Open() => new(FilePath, _log.Add);

    private void WriteRaw(string json)
    {
        Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);
        File.WriteAllText(FilePath, json);
    }

    [Fact]
    public void MissingFile_GivesDefaults_WithoutLogNoise()
    {
        var s = Open();
        AssertDefaults(s);
        Assert.Empty(_log);
    }

    [Fact]
    public void Save_CreatesDirectory_AndRoundtrips()
    {
        var s = Open();
        s.RingSize = RingSize.XL;
        s.ColorName = "Ultraviolet";
        s.ContrastRimEnabled = false;
        s.ClickPulseEnabled = false;
        s.DimOpacity = 0.75;
        s.SpotlightSize = new SizeD(800, 450);
        s.SpotlightBorderEnabled = false;
        s.Save();

        Assert.True(File.Exists(FilePath));
        var t = Open();
        Assert.Equal(RingSize.XL, t.RingSize);
        Assert.Equal("Ultraviolet", t.ColorName);
        Assert.False(t.ContrastRimEnabled);
        Assert.False(t.ClickPulseEnabled);
        Assert.Equal(0.75, t.DimOpacity);
        Assert.Equal(new SizeD(800, 450), t.SpotlightSize);
        Assert.False(t.SpotlightBorderEnabled);
    }

    [Theory]
    [InlineData("")]
    [InlineData("{ not json")]
    [InlineData("[1,2,3]")]
    [InlineData("null")]
    [InlineData("42")]
    public void CorruptFile_GivesDefaults_AndLogs(string content)
    {
        WriteRaw(content);
        var s = Open();
        AssertDefaults(s);
        Assert.NotEmpty(_log);
    }

    [Fact]
    public void UnknownValues_FallBackPerField()
    {
        WriteRaw("""
            { "ringSize": "XXXL", "colorName": "Paars???", "contrastRimEnabled": "ja",
              "clickPulseEnabled": 3, "dimOpacity": 7.5, "spotlightWidth": "x", "spotlightHeight": 300,
              "spotlightBorderEnabled": null }
            """);
        AssertDefaults(Open());
    }

    [Theory]
    [InlineData("\"ringSize\": 2")]
    [InlineData("\"ringSize\": \"m\"")]
    [InlineData("\"dimOpacity\": -0.1")]
    [InlineData("\"dimOpacity\": 1.01")]
    [InlineData("\"dimOpacity\": \"0.75\"")]
    [InlineData("\"colorName\": 42")]
    public void OutOfRangeOrWrongType_IsIgnored(string field)
    {
        WriteRaw("{ " + field + " }");
        AssertDefaults(Open());
    }

    [Fact]
    public void ValidFieldsSurvive_WhenOthersAreBroken()
    {
        WriteRaw("""{ "ringSize": "L", "colorName": 42, "dimOpacity": 0.35 }""");
        var s = Open();
        Assert.Equal(RingSize.L, s.RingSize);
        Assert.Equal("Neon Oranje", s.ColorName);
        Assert.Equal(0.35, s.DimOpacity);
    }

    [Fact]
    public void SpotlightSize_ClampsUpToMin_AndRejectsHalfOrAbsurd()
    {
        WriteRaw("""{ "spotlightWidth": 50, "spotlightHeight": 10 }""");
        Assert.Equal(new SizeD(120, 80), Open().SpotlightSize);

        WriteRaw("""{ "spotlightWidth": 900 }""");
        Assert.Equal(new SizeD(560, 340), Open().SpotlightSize);

        WriteRaw("""{ "spotlightWidth": 1e308, "spotlightHeight": 300 }""");
        Assert.Equal(new SizeD(560, 340), Open().SpotlightSize);
    }

    [Fact]
    public void Save_ToUnwritablePath_DoesNotThrow_AndLogs()
    {
        // Een bestand waar een map moet komen.
        Directory.CreateDirectory(_dir);
        var blocker = Path.Combine(_dir, "blocker");
        File.WriteAllText(blocker, "x");
        var s = new Settings(Path.Combine(blocker, "settings.json"), _log.Add);
        s.Save();
        Assert.NotEmpty(_log);
    }

    [Fact]
    public void DefaultPath_EndsInGlowCursorSettingsJson()
    {
        var p = Settings.DefaultPath;
        Assert.EndsWith(Path.Combine("GlowCursor", "settings.json"), p);
    }

    private static void AssertDefaults(Settings s)
    {
        Assert.Equal(RingSize.M, s.RingSize);
        Assert.Equal("Neon Oranje", s.ColorName);
        Assert.True(s.ContrastRimEnabled);
        Assert.True(s.ClickPulseEnabled);
        Assert.Equal(0.55, s.DimOpacity);
        Assert.Equal(new SizeD(560, 340), s.SpotlightSize);
        Assert.True(s.SpotlightBorderEnabled);
    }
}
