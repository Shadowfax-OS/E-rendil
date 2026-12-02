# GlowCursor v2 — resultaten Taak 0 (spikes)

**Datum:** 2026-12-02 · **Machine:** MacBook Air (60 Hz) · Spikecode was wegwerpcode, niet in de repo.

## Spike A — klikdetectie via polling (mac)

Methode: `NSEvent.pressedMouseButtons` per display-frame (zoals de app), naast een referentietelling via
`NSEvent.addGlobalMonitorForEvents(.leftMouseDown, .rightMouseDown)`.

| Soort | Echt | Polling | Gemist |
|---|---|---|---|
| Links (muis + trackpad indrukken) | 24 | 24 | 0 |
| Rechts | 3 | 3 | 0 |

- Polling draaide op ~60 Hz; geen enkele klik gemist.
- **Trackpad-tikken niet gemeten:** tap-to-click staat uit op deze Mac (alleen indrukken registreert een klik).
  Het risico uit spec §5 (tik korter dan één frame) speelt hier dus niet.
- De globale muis-monitor gaf **geen** toestemmingsmelding (geen TCC-prompt). De uitwijkroute van B5 is op de
  Mac dus ook zonder permissies, mocht polling later toch tekortschieten.

## Spike B — matglas (mac)

Methode: panel op `.screenSaver`-level, `NSVisualEffectView` (`.behindWindow`, `.hudWindow`), 20% dim, rechthoekig
gat 560×340 met radius 14, `sharingType = .readOnly`.

- Matglas en het scherpe gat zijn lokaal goed zichtbaar.
- **HDMI naar een groter scherm:** matglas is daar ook zichtbaar.
- **Nog open:** zichtbaarheid in een Teams/Meet-volledig-schermdeling (HDMI is spiegelen, geen schermopname).
  Wordt gecontroleerd in checklist punt 4 (Task 7).

## Beslissingen

- **B5: polling** (default). Geen gemiste klikken; tap-to-click wordt op de Mac niet gebruikt.
- **Matglas blijft** in scope. Valt de Teams-check in Task 7 tegen, dan wordt het "alleen lokaal zichtbaar".
- Spike C en D (ProBook) volgen bij de Windows-fase.
