using System.Text.Json;

namespace GlowCursor.Core;

/// <summary>
/// Voorkeuren als JSON (<c>%APPDATA%\GlowCursor\settings.json</c>). Alleen voorkeuren: geen effect-aan/uit,
/// geen vastgezet gebied. Laden faalt nooit: ontbrekend, corrupt of ongeldig → standaardwaarde (per veld) + logregel.
/// </summary>
public sealed class Settings
{
    private const double MaxSpotlightDimension = 20000;

    private readonly string _path;
    private readonly Action<string> _log;

    public RingSize RingSize { get; set; } = RingSizes.Default;
    public string ColorName { get; set; } = NeonPalette.DefaultName;
    public bool ContrastRimEnabled { get; set; } = true;
    public bool ClickPulseEnabled { get; set; } = true;
    public double DimOpacity { get; set; } = SpotlightGeometry.DefaultDimOpacity;
    public SizeD SpotlightSize { get; set; } = SpotlightGeometry.DefaultPreset.Size();
    public bool SpotlightBorderEnabled { get; set; } = true;

    public static string DefaultPath { get; } = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "GlowCursor", "settings.json");

    /// <param name="path">Pad van het JSON-bestand; <c>null</c> = <see cref="DefaultPath"/>.</param>
    /// <param name="log">Ontvanger van logregels; <c>null</c> = <see cref="System.Diagnostics.Trace"/>.</param>
    public Settings(string? path = null, Action<string>? log = null)
    {
        _path = path ?? DefaultPath;
        _log = log ?? (m => System.Diagnostics.Trace.WriteLine("GlowCursor: " + m));
        Load();
    }

    private void Load()
    {
        if (!File.Exists(_path)) return;
        try
        {
            using var doc = JsonDocument.Parse(File.ReadAllText(_path));
            var root = doc.RootElement;
            if (root.ValueKind != JsonValueKind.Object)
            {
                _log($"settings.json is geen object; standaardwaarden gebruikt ({_path})");
                return;
            }
            if (Str(root, "ringSize") is { } rs && RingSizes.TryParse(rs, out var size)) RingSize = size;
            if (Str(root, "colorName") is { } cn && NeonPalette.IsKnown(cn)) ColorName = cn;
            if (Bool(root, "contrastRimEnabled") is { } rim) ContrastRimEnabled = rim;
            if (Bool(root, "clickPulseEnabled") is { } pulse) ClickPulseEnabled = pulse;
            if (Num(root, "dimOpacity") is { } dim && dim >= 0 && dim <= 1) DimOpacity = dim;
            if (Num(root, "spotlightWidth") is { } w && Num(root, "spotlightHeight") is { } h
                && w > 0 && h > 0 && w <= MaxSpotlightDimension && h <= MaxSpotlightDimension)
            {
                SpotlightSize = new SizeD(Math.Max(w, SpotlightGeometry.MinSize.Width),
                                          Math.Max(h, SpotlightGeometry.MinSize.Height));
            }
            if (Bool(root, "spotlightBorderEnabled") is { } border) SpotlightBorderEnabled = border;
        }
        catch (Exception e) when (e is JsonException or IOException or UnauthorizedAccessException)
        {
            _log($"settings.json onleesbaar; standaardwaarden gebruikt: {e.Message}");
        }
    }

    /// <summary>Schrijft het bestand (maakt de map aan). Mislukt dit, dan wordt het gelogd; nooit een exception.</summary>
    public void Save()
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(_path)!);
            var data = new Dictionary<string, object>
            {
                ["ringSize"] = RingSize.ToString(),
                ["colorName"] = ColorName,
                ["contrastRimEnabled"] = ContrastRimEnabled,
                ["clickPulseEnabled"] = ClickPulseEnabled,
                ["dimOpacity"] = DimOpacity,
                ["spotlightWidth"] = SpotlightSize.Width,
                ["spotlightHeight"] = SpotlightSize.Height,
                ["spotlightBorderEnabled"] = SpotlightBorderEnabled,
            };
            var tmp = _path + ".tmp";
            File.WriteAllText(tmp, JsonSerializer.Serialize(data, new JsonSerializerOptions { WriteIndented = true }));
            File.Move(tmp, _path, overwrite: true);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException or NotSupportedException)
        {
            _log($"settings.json niet opgeslagen: {e.Message}");
        }
    }

    private static string? Str(JsonElement o, string key) =>
        o.TryGetProperty(key, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;

    private static bool? Bool(JsonElement o, string key) =>
        o.TryGetProperty(key, out var v) && v.ValueKind is JsonValueKind.True or JsonValueKind.False ? v.GetBoolean() : null;

    private static double? Num(JsonElement o, string key) =>
        o.TryGetProperty(key, out var v) && v.ValueKind == JsonValueKind.Number && v.TryGetDouble(out var d)
        && double.IsFinite(d) ? d : null;
}
