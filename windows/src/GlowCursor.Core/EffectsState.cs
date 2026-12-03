namespace GlowCursor.Core;

public enum SpotlightResize { Narrower, Wider, Shorter, Taller }

/// <summary>
/// Centrale toestand. Effecten (ring, spotlight, tekenmodus, gebied kiezen) starten altijd uit;
/// alleen voorkeuren gaan naar <see cref="Settings"/>. <see cref="Changed"/> vuurt bij elke wijziging
/// (ook als de waarde gelijk blijft, zoals de didSet op macOS).
/// </summary>
public sealed class EffectsState
{
    private readonly Settings _settings;

    public EffectsState(Settings settings) => _settings = settings;

    public event Action? Changed;

    private void Notify() => Changed?.Invoke();

    private void Persist()
    {
        _settings.Save();
        Notify();
    }

    private bool _ringEnabled;
    public bool RingEnabled { get => _ringEnabled; set { _ringEnabled = value; Notify(); } }

    private bool _spotlightEnabled;
    /// <summary>Spotlight uit (via elk pad) ruimt het vastgezette gebied en het kiezen op.</summary>
    public bool SpotlightEnabled
    {
        get => _spotlightEnabled;
        set
        {
            _spotlightEnabled = value;
            if (!value)
            {
                IsPickingRegion = false;
                SpotlightMode = SpotlightMode.Follow;
                PinnedRect = null;
                PinnedScreenId = null;
            }
            Notify();
        }
    }

    private bool _drawModeEnabled;
    /// <summary>Tekenmodus en gebied kiezen sluiten elkaar uit (elke kant zet de andere uit; geen recursie).</summary>
    public bool DrawModeEnabled
    {
        get => _drawModeEnabled;
        set
        {
            _drawModeEnabled = value;
            if (value && IsPickingRegion) IsPickingRegion = false;
            Notify();
        }
    }

    private bool _isPickingRegion;
    /// <summary>Gebied kiezen voor de vastgezette spotlight. Niet persistent.</summary>
    public bool IsPickingRegion
    {
        get => _isPickingRegion;
        set
        {
            _isPickingRegion = value;
            if (value && DrawModeEnabled) DrawModeEnabled = false;
            // Kiezen ⇒ spotlight aan (zet picking niet terug: spotlight aan ruimt niets op).
            if (value && !SpotlightEnabled) SpotlightEnabled = true;
            Notify();
        }
    }

    /// <summary>Verwerkt het einde van een sleepgebaar. <c>null</c> (te klein): blijf kiezen, geef false.</summary>
    public bool FinishPick(RectD? rect, long screenId)
    {
        if (rect is null) return false;
        PinnedRect = rect;
        PinnedScreenId = screenId;
        SpotlightMode = SpotlightMode.Pinned;
        IsPickingRegion = false;
        return true;
    }

    private SpotlightMode _spotlightMode = SpotlightMode.Follow;
    public SpotlightMode SpotlightMode { get => _spotlightMode; set { _spotlightMode = value; Notify(); } }

    private RectD? _pinnedRect;
    public RectD? PinnedRect { get => _pinnedRect; set { _pinnedRect = value; Notify(); } }

    private long? _pinnedScreenId;
    public long? PinnedScreenId { get => _pinnedScreenId; set { _pinnedScreenId = value; Notify(); } }

    public RingSize RingSize
    {
        get => _settings.RingSize;
        set { _settings.RingSize = value; Persist(); }
    }

    public bool ContrastRimEnabled
    {
        get => _settings.ContrastRimEnabled;
        set { _settings.ContrastRimEnabled = value; Persist(); }
    }

    public bool ClickPulseEnabled
    {
        get => _settings.ClickPulseEnabled;
        set { _settings.ClickPulseEnabled = value; Persist(); }
    }

    public double DimOpacity
    {
        get => _settings.DimOpacity;
        set { _settings.DimOpacity = value; Persist(); }
    }

    public SizeD SpotlightSize
    {
        get => _settings.SpotlightSize;
        set { _settings.SpotlightSize = value; Persist(); }
    }

    public bool SpotlightBorderEnabled
    {
        get => _settings.SpotlightBorderEnabled;
        set { _settings.SpotlightBorderEnabled = value; Persist(); }
    }

    public string ColorName
    {
        get => _settings.ColorName;
        set { _settings.ColorName = value; Persist(); }
    }

    public RgbD Color => NeonPalette.Color(ColorName);

    /// <summary>
    /// True zodra minstens één effect (ring, spotlight of tekenmodus) actief is; klikpuls telt niet mee.
    /// Stuurt of de bare-ESC paniekknop wordt afgevangen.
    /// </summary>
    public bool AnyEffectActive => RingEnabled || SpotlightEnabled || DrawModeEnabled;

    /// <summary>Nieuw spotlight-formaat na een resize-actie, geclamped op [minimum, scherm] (DIP).</summary>
    public static SizeD SpotlightSizeAfter(SpotlightResize action, SizeD size, SizeD screen)
    {
        const double step = SpotlightGeometry.ResizeStep;
        return action switch
        {
            SpotlightResize.Narrower => SpotlightGeometry.Resized(size, -step, 0, screen),
            SpotlightResize.Wider => SpotlightGeometry.Resized(size, step, 0, screen),
            SpotlightResize.Shorter => SpotlightGeometry.Resized(size, 0, -step, screen),
            SpotlightResize.Taller => SpotlightGeometry.Resized(size, 0, step, screen),
            _ => size,
        };
    }
}
