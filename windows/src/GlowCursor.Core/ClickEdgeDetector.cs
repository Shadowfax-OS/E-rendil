namespace GlowCursor.Core;

public enum Click { Left, Right }

/// <summary>
/// Zet per tick een knop-bitmask (bit 0 = links, bit 1 = rechts) om in klikken (alleen los → ingedrukt).
/// De eerste feed na aanmaken of <see cref="Reset"/> seedt alleen, zodat een al ingedrukte knop
/// bij het starten van de tracker geen spookklik geeft.
/// </summary>
public sealed class ClickEdgeDetector
{
    private int? _previous;

    public IReadOnlyList<Click> Feed(int pressedButtons)
    {
        var previous = _previous;
        _previous = pressedButtons;
        if (previous is null) return [];
        var newly = pressedButtons & ~previous.Value;
        var clicks = new List<Click>(2);
        if ((newly & 1) != 0) clicks.Add(Click.Left);
        if ((newly & 2) != 0) clicks.Add(Click.Right);
        return clicks;
    }

    public void Reset() => _previous = null;
}
