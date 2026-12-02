# GlowCursor v2 — ontwerpspecificatie

**Datum:** 2026-12-02
**Status:** akkoord 2026-12-02 — spike-resultaten mac in `docs/superpowers/notes/2026-12-spike-results.md`
**Bouwt voort op:** `docs/superpowers/specs/2026-08-31-glowcursor-design.md` (v1). Alles wat hier niet
genoemd wordt, blijft zoals in v1 (ESC-paniekknop, tekenmodus, menubar, schermdeling-beperking).

## 0. Open beslissingen (eerst afvinken, dan bouwen)

| # | Vraag | Voorstel (default als niemand iets zegt) |
|---|---|---|
| B1 | Ringmaten S/M/L/XL | ✅ **Besloten:** **S 60 · M 90 · L 130 · XL 180 pt** (diameter). M = default. |
| B2 | "Translucent" buiten de spotlight: dimmen of matglas (blur)? | ✅ **Besloten:** macOS `Dim` (default) + `Matglas`; Windows alleen `Dim` (zie §6.6). |
| B3 | Windows-techstack | ✅ **Besloten:** **C# / .NET 10 (LTS) + Win32 P/Invoke**, WinForms alleen voor tray-icoon en message loop. Aparte native port, geen gedeelde UI-code. Pure kern in een eigen `net10.0`-project, zodat de tests ook op de Mac draaien (§7.2). |
| B4 | Windows-sneltoetsen | ✅ **Besloten:** **Win+Alt+letter** (zie §7.4). Raycast blijft de losse Win-tik houden; Windows houdt Win+letter. Geen keyboard-hook nodig. |
| B5 | Klikdetectie | ✅ **Besloten (mac, Spike A):** **Polling** (nul permissies, past bij v1); Windows volgt na Spike C. Alleen als de spike (Taak 0) gemiste trackpad-taps laat zien: macOS `NSEvent.addGlobalMonitorForEvents(.leftMouseDown)`, Windows `WH_MOUSE_LL`. |
| B6 | Is de HP ProBook een werklaptop met beheer? | ✅ **Werklaptop, maar** zelf software installeren (o.a. Claude en Raycast) lukt zonder vragen → installatie per gebruiker in `%LOCALAPPDATA%` is in orde. Geen hooks op het toetsenbord, dus weinig kans op meldingen van de beveiligingssoftware. |

## 1. Doel v2

1. Grotere, schaalbare ring (S/M/L/XL).
2. Rijkere neon-look met echte glow.
3. Klikpuls bij elke muisklik.
4. Spotlight wordt een **instelbare (afgeronde) rechthoek**: binnen kraakhelder, buiten gedimd of matglas.
5. **Windows-versie** (doelmachine: HP ProBook, Windows 11 x64) met dezelfde functies en sneltoetslogica.

### Buiten scope v2

Keystroke-overlay, zoom/loep, configureerbare sneltoetsen, voorkeurenvenster, code-signing/notarisatie,
auto-updates, matglas op Windows, Linux.

## 2. Gedeelde bron van waarheid: `shared/glowcursor-tokens.json`

Beide platforms hebben dezelfde constanten. Om drift te voorkomen staat alles in één JSON-bestand dat
**alleen door de tests** wordt gelezen: de code heeft zijn eigen constanten, en een test per platform
controleert dat die exact gelijk zijn aan de JSON. Geen codegeneratie, geen runtime-afhankelijkheid.

```json
{
  "ringSizes": [
    { "id": "S",  "diameter": 60,  "lineWidth": 3, "glowRadius": 8  },
    { "id": "M",  "diameter": 90,  "lineWidth": 4, "glowRadius": 12 },
    { "id": "L",  "diameter": 130, "lineWidth": 5, "glowRadius": 16 },
    { "id": "XL", "diameter": 180, "lineWidth": 6, "glowRadius": 20 }
  ],
  "defaultRingSize": "M",
  "palette": [
    { "name": "Neon Oranje",       "hex": "#FF7A00" },
    { "name": "Neon Roze",         "hex": "#FF2EC4" },
    { "name": "Cyber Cyaan",       "hex": "#00E5FF" },
    { "name": "Lime",              "hex": "#A6FF00" },
    { "name": "Elektrisch Blauw",  "hex": "#2F6BFF" },
    { "name": "Laser Rood",        "hex": "#FF1F3D" },
    { "name": "Neon Geel",         "hex": "#FFE81A" },
    { "name": "Ultraviolet",       "hex": "#9D4DFF" }
  ],
  "defaultColor": "Neon Oranje",
  "legacyColorMap": {
    "Oranje": "Neon Oranje", "Rood": "Laser Rood", "Geel": "Neon Geel",
    "Groen": "Lime", "Blauw": "Elektrisch Blauw", "Roze": "Neon Roze"
  },
  "clickPulse": {
    "durationMs": 380, "startScale": 0.6, "endScale": 1.9,
    "startOpacity": 1.0, "endOpacity": 0.0, "easing": "easeOutCubic",
    "rightClickRings": 2, "rightClickRingGapMs": 90
  },
  "spotlight": {
    "presets": [
      { "id": "Klein",  "width": 360,  "height": 220 },
      { "id": "Middel", "width": 560,  "height": 340 },
      { "id": "Groot",  "width": 800,  "height": 450 },
      { "id": "Breed",  "width": 1100, "height": 240 }
    ],
    "defaultPreset": "Middel",
    "resizeStep": 40, "minWidth": 120, "minHeight": 80,
    "cornerRadius": 14, "borderWidth": 1.5, "borderOpacity": 0.6,
    "dimLevels": { "Licht": 0.35, "Middel": 0.55, "Sterk": 0.75 },
    "frostedDim": 0.20
  }
}
```

Eenheden: **pt op macOS = DIP op Windows** (1 DIP = 1 px bij 100% schaal). Windows vermenigvuldigt met
de DPI-schaal van de monitor waarop het effect staat.

## 3. Ringmaten (Must)

- Ringmaat wordt een enum `RingSize { S, M, L, XL }` in plaats van een vrij getal.
- Persistentie onder nieuwe sleutel `ringSize` ("S"/"M"/"L"/"XL"). Default `M` (90 pt).
- **Migratie** van v1-sleutel `ringDiameter`: 40 of 60 → `S`, 90 → `M`, anders dichtstbijzijnde maat;
  bij gelijke afstand (bijv. 75) wint de **grotere** maat. Daarna `ringDiameter` verwijderen.
- Lijndikte en glow schalen mee volgens de tokens (grotere ring = dikkere buis, bredere gloed).
- Menu "Ringmaat" met S/M/L/XL (titel bijv. `M — 90 pt`). Sneltoets **⌃⌥R** loopt S→M→L→XL→S.

## 4. Neon-ringkleuren (Must)

### Kleuren
Het palet uit §2 vervangt het systeempalet. macOS mag de kleuren als **Display P3** aanmaken met
dezelfde hex-waarden (iets verzadigder op P3-schermen); Windows gebruikt sRGB. Annotaties en
marker-rechthoeken gebruiken hetzelfde palet. Oude opgeslagen kleurnamen migreren via `legacyColorMap`.

### Neon-opbouw van de ring (van onder naar boven)
1. **Gloed** — brede streek (2× lijndikte) in de kleur, sterk vervaagd (glowRadius), opacity ≈ 0,7.
   Let op (mac): een laagschaduw volgt de *vorm* van `shadowPath`. Het ringpad zelf is een gevulde ellips
   en geeft dus een gloeiende schijf; gebruik de omtrek ervan (`path.copy(strokingWithWidth:)`).
2. **Buis** — de eigenlijke ring, volle kleur, lijndikte uit de tokens.
3. **Kern** — dunne lichte lijn (≈ 35% van lijndikte), kleur = 70% wit + 30% ringkleur. Dit geeft het
   "neonbuis"-effect.
4. **Contrastrand** (optie, default aan) — 1 pt donkere omlijning (zwart, 25%) aan de buitenkant, zodat
   de ring ook op witte dia's zichtbaar blijft.

Prestatie: de ring wordt per frame alleen **verplaatst**, nooit opnieuw opgebouwd. Opbouw alleen bij
wijziging van maat of kleur.

## 5. Klikpuls (Must)

- Bij **linksklik**: één ring in de huidige kleur, start op `startScale × ringdiameter`, groeit naar
  `endScale ×` in 380 ms, ease-out, vervaagt naar 0. Zelfde neon-opbouw als de ring, maar zonder
  contrastrand.
- Bij **rechtsklik**: twee ringen kort na elkaar (90 ms tussenruimte) — herkenbaar verschil voor publiek.
- Pulsen zijn onafhankelijk: snel klikken = meerdere pulsen tegelijk (pool van max. 4 per scherm).
- **Eigen toggle** "Klikpuls" (menu + **⌃⌥P**), persistent, default **aan**. Werkt ook als de ring uit
  staat. ESC-paniekknop zet hem niet uit (het is een voorkeur, geen actief effect) — maar
  `anyEffectActive` telt hem ook niet mee, zodat ESC niet onnodig wordt afgevangen.
- In tekenmodus: geen puls (klikken = tekenen).
- **Detectie, nul permissies:** in de bestaande frame-tick `NSEvent.pressedMouseButtons` (mac) /
  `GetAsyncKeyState(VK_LBUTTON/VK_RBUTTON)` (Windows) uitlezen en de overgang *los → ingedrukt* detecteren
  (pure functie `ClickEdgeDetector`, unit-getest). De cursor-tick draait zolang ring, spotlight **of**
  klikpuls aan staat.
- **Risico:** een trackpad-tik kan korter duren dan één frame (8–16 ms) en dan gemist worden. Taak 0
  meet dit. Valt het tegen → beslissing B5.

## 6. Rechthoekige spotlight (Must)

### 6.1 Vorm
Afgeronde rechthoek (cornerRadius 14 pt). Binnenkant: **geen enkele laag** (kraakhelder, 100% origineel
beeld). Rand: optionele dunne lijn in de ringkleur (1,5 pt, 60%) — "Spotlight-rand" in het menu, default aan.
Geen zachte overgang (feather) — het moet scherp zijn.

### 6.2 Twee modi
| Modus | Gedrag |
|---|---|
| **Volgen** (default) | Rechthoek gecentreerd op de cursor, beweegt mee. |
| **Vastgezet gebied** | Gebruiker trekt een rechthoek (⌃⌥A of menu "Gebied kiezen…"): crosshair, slepen, loslaten = vastgezet. ESC tijdens kiezen = annuleren. Het gebied blijft staan tot spotlight uit gaat of je terugschakelt naar Volgen. |

Kiezen gebruikt hetzelfde mechanisme als tekenmodus (panel tijdelijk niet click-through, `canBecomeKey`).
Tijdens kiezen staat de tekenmodus uit; ze sluiten elkaar uit.

### 6.3 Instellen van de grootte (modus Volgen)
- Menu "Spotlight-formaat": Klein / Middel / Groot / Breed (presets uit tokens).
- Fijnregelen: **⌃⌥⇧←/→** breedte −/+ 40 pt, **⌃⌥⇧↓/↑** hoogte −/+ 40 pt, begrensd door min-waarden en
  het scherm. Breedte/hoogte worden bewaard (`spotlightWidth`, `spotlightHeight`).
- Bewust **geen** scroll-wiel-resize: dat vraagt een globale event-monitor.

### 6.4 Buiten de rechthoek
- Stijl **Dim**: zoals v1 (zwart, opacity Licht/Middel/Sterk), maar met rechthoekig gat.
- Stijl **Matglas** (macOS): `NSVisualEffectView` met `blendingMode = .behindWindow`, material `.hudWindow`
  (of `.fullScreenUI`), plus een lichte dim (`frostedDim` 0,20) erbovenop voor leesbaarheid; gemaskeerd met
  hetzelfde gat. Geen schermopname-permissie nodig: de blur doet de WindowServer, de app leest geen pixels.
- **Te verifiëren in Taak 0:** dat de matglas-blur zichtbaar is in een Teams/Zoom/Meet-volledig-schermdeling.
  Zo niet: Matglas schrappen of als "alleen lokaal zichtbaar" markeren.

### 6.5 Meerdere schermen
Ongewijzigd t.o.v. v1: alleen het scherm met de cursor (Volgen) of met het gekozen gebied (Vastgezet) heeft
een gat; andere schermen zijn volledig gedimd.

### 6.6 Windows
Dim met rechthoekig gat via vensterregio (zie §7.3). Matglas op Windows is alleen mogelijk via
ongedocumenteerde DWM-API's of schermopname → bewust buiten scope v2.

## 7. Windows-port

### 7.1 Uitgangspunten (spiegel van v1-randvoorwaarden)
- Windows 10 22H2+ / Windows 11, x64. Doelmachine HP ProBook.
- **Geen admin-rechten** nodig, geen driver, geen service.
- Geen leesbewerkingen op schermpixels, geen keyboard-hooks.
- Geen externe runtime-dependencies behalve .NET 10; tests mogen xUnit gebruiken.
- Zelfde functies, menu-indeling, paniekknop-logica en tokens als macOS.

### 7.2 Projectopbouw
```
windows/
  GlowCursor.Win.sln
  src/GlowCursor.Core/           (classlib, net10.0 — PLATFORM-ONAFHANKELIJK, unit-getest, ook op de Mac)
    EffectsState.cs  RingSize.cs  Palette.cs  ClickEdgeDetector.cs  HotKeyBindings.cs
    SpotlightGeometry.cs  CoordinateMapper.cs  StrokeStore.cs  Settings.cs
  src/GlowCursor.Win/            (WinExe, net10.0-windows, UseWindowsForms=true, verwijst naar Core)
    Program.cs                   ApplicationContext zonder hoofdvenster
    Native/NativeMethods.cs      handgeschreven P/Invoke (user32, gdi32, dwmapi)
    Overlay/
      OverlayThread.cs           eigen thread + message pump + DwmFlush-tick
      RingWindow.cs  PulseWindow.cs  SpotlightWindow.cs  AnnotationWindow.cs
      LayeredBitmap.cs           premultiplied-ARGB rendering + UpdateLayeredWindow
    HotKeys.cs  TrayMenu.cs  Autostart.cs
    app.manifest                 PerMonitorV2 DPI-awareness
  tests/GlowCursor.Core.Tests/   xUnit, net10.0, test alleen Core + tokens-check (draait op Mac én Windows)
  scripts/publish.ps1  install.ps1  uninstall.ps1
```
De macOS-code blijft in de root staan (geen verhuizing → `Scripts/*.sh` en `Package.swift` blijven werken).

### 7.3 Overlay-strategie Windows
Alle overlayvensters: `WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE`
(click-through, niet in Alt-Tab/taakbalk, steelt geen focus).

| Venster | Aanpak | Kosten per frame |
|---|---|---|
| **RingWindow** (1 globaal) | Klein venster (diameter + 2×glow), per-pixel alpha via `UpdateLayeredWindow`. Bitmap alleen opnieuw renderen bij maat/kleur/DPI-wissel. | Alleen `SetWindowPos` (verplaatsen) — goedkoop. |
| **PulseWindow** (pool van 4) | Klein layered venster, ~23 frames gerenderd tijdens de 380 ms animatie, daarna verborgen. | Alleen tijdens puls. |
| **SpotlightWindow** (1 per monitor) | Zwart, `SetLayeredWindowAttributes(LWA_ALPHA = dim)`, `SetWindowRgn` = monitor-rechthoek minus `CreateRoundRectRgn` (via `CombineRgn RGN_DIFF`). Rand via apart dun layered venster of overslaan in v2.0. | Alleen regio bijwerken als de cursor beweegt. |
| **AnnotationWindow** (1 per monitor) | Full-screen per-pixel layered; alleen hertekenen bij nieuwe streek. In tekenmodus/gebied-kiezen `WS_EX_TRANSPARENT` weghalen zodat het muisinput krijgt. | Alleen bij tekenen. |

- **Tick:** `OverlayThread` bezit alle overlayvensters en draait: berichten pompen → `DwmFlush()` (synchroon
  met vblank) → `GetCursorPos` + klikdetectie → vensters bijwerken. Thread slaapt (`WaitMessage`) als geen
  effect actief is → 0% CPU, net als op mac.
- **Topmost-strijd:** een PowerPoint-diavoorstelling is zelf topmost. Bij `EVENT_SYSTEM_FOREGROUND`
  (`SetWinEventHook`, geen permissie nodig) de overlays opnieuw `HWND_TOPMOST` zetten.
- **Schermdeling:** nooit `WDA_EXCLUDEFROMCAPTURE` gebruiken. Zelfde beperking als mac: zichtbaar bij delen
  van volledig scherm, niet bij delen van één venster.
- **DPI:** PerMonitorV2; bij monitorwissel van de cursor de ringbitmap opnieuw renderen op de nieuwe schaal.
  `WM_DISPLAYCHANGE` / `WM_DPICHANGED` → alles opnieuw opbouwen (equivalent van `rebuildPanels`).

### 7.4 Sneltoetsen Windows

**Basis: Win+Alt+letter** via `RegisterHotKey(MOD_WIN | MOD_ALT | MOD_NOREPEAT, …)` op een message-only
venster. Geen keyboard-hook nodig: `RegisterHotKey` ondersteunt de Windows-toets als modifier, vraagt geen
rechten en is voor beveiligingssoftware onverdacht.

- **Raycast-samenspel:** Raycast opent op een losse tik op de Win-toets. Bij Win+Alt+H zit er een andere toets
  tussen, dus Raycast hoort niet te openen. Te verifiëren in Spike D. Gaat het tóch open: na een eigen
  combinatie een dummy-toets (`VK_NONAME`, via `SendInput`) sturen — de bekende truc om
  "alleen Win getikt"-detectie af te breken.
- **Mogelijke botsingen met Windows zelf** (te verifiëren in Spike D, per combinatie): Win+Alt+D (datum/tijd
  in de taakbalk), Win+Alt+R (Game Bar-opname), Win+Alt+pijltjes (snap-indeling in recente Windows 11-builds).
  Lukt `RegisterHotKey` voor zo'n combinatie niet, of reageert Windows er zelf ook op, dan geldt de
  alternatieve toets uit de tabel. Win+Alt+K (microfoon dempen in Teams-gesprekken) wordt bewust niet gebruikt.
- Mislukte registratie bij het opstarten → tray-melding met welke combinatie bezet is; functie blijft via het
  menu bereikbaar.

| Toets | Alternatief bij botsing | Actie |
|---|---|---|
| Win+Alt+H | — | Ring aan/uit |
| Win+Alt+S | — | Spotlight aan/uit |
| Win+Alt+A | — | Spotlight-gebied kiezen |
| Win+Alt+←/→/↑/↓ | Win+Alt+Shift+←/→/↑/↓ | Spotlight breedte/hoogte |
| Win+Alt+R | Win+Alt+M (maat) | Ringmaat rondgaan |
| Win+Alt+P | — | Klikpuls aan/uit |
| Win+Alt+D | Win+Alt+T (tekenen) | Tekenmodus |
| Win+Alt+Z / C | — | Undo / alles wissen |
| ESC | — | Paniekknop — alleen geregistreerd zolang een effect actief is (`UnregisterHotKey` daarna) |

### 7.5 Tray-menu, instellingen, autostart
- `NotifyIcon` met contextmenu, zelfde indeling als het mac-menubarmenu.
- Instellingen: `%APPDATA%\GlowCursor\settings.json` (alleen voorkeuren; effecten starten altijd uit,
  klikpuls-voorkeur wél bewaard).
- "Start bij aanmelden": `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` (geen admin).

### 7.6 Bouwen en installeren
- Bouwen: `dotnet publish -c Release -r win-x64 --self-contained -p:PublishSingleFile=true` → één
  `GlowCursor.exe` (~70 MB, geen .NET-installatie nodig op de ProBook). Bouwen kan ook vanaf de Mac
  (`EnableWindowsTargeting=true`), maar **testen moet op Windows**.
- `install.ps1`: kopieert naar `%LOCALAPPDATA%\Programs\GlowCursor\`, maakt Startmenu-snelkoppeling,
  vraagt of autostart aan moet. `uninstall.ps1` draait dat terug.
- Niet gesigneerd → SmartScreen toont "Windows heeft uw pc beschermd" → *Meer info* → *Toch uitvoeren*.
  Documenteren in README.

## 8. Teststrategie

### Geautomatiseerd
- **macOS (Swift Testing, `Scripts/test.sh`):** `RingSize`-tabel + migratie, paletmigratie,
  `ClickEdgeDetector`, `SpotlightGeometry` (rect rond cursor, resize met grenzen, preset-keuze, rect uit
  slepen), `EffectsState`-persistentie nieuwe sleutels, `anyEffectActive` negeert klikpuls,
  **tokens-test** (Swift-constanten == `shared/glowcursor-tokens.json`).
- **Windows (xUnit, `dotnet test`):** dezelfde set voor `Core/` + tokens-test + `CombineRgn`-geometrie
  (pure rechthoekberekening, niet de GDI-call zelf).

### Handmatige checklist (beide platforms)
1. Ring S/M/L/XL op wit, zwart en een foto — gloed zichtbaar, contrastrand helpt op wit.
2. Klikpuls: muisklik, trackpad-klik, **trackpad-tik** (10× snel achter elkaar, tel gemiste pulsen).
3. Spotlight Volgen + resize-sneltoetsen; Vastgezet gebied kiezen + ESC annuleren.
4. Matglas (mac) en Dim zichtbaar in Teams-volledig-schermdeling.
5. Twee monitoren met verschillende schaal (Windows: 100% + 150%) — ring blijft scherp en juiste maat.
6. Over PowerPoint-diavoorstelling (beide) en Keynote (mac) heen.
7. ESC-paniekknop zet alles uit; ESC werkt daarna weer normaal in andere apps.
8. Upgrade-pad mac: v1-installatie met kleur "Blauw" en 40 pt → na update "Elektrisch Blauw" en maat S.
