# GlowCursor v2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Werk TDD: eerst de test, zien falen, dan implementeren.

**Goal:** GlowCursor uitbreiden met ringmaten S/M/L/XL, neon-glow-kleuren, een klikpuls en een instelbare rechthoekige spotlight (dim of matglas), en een Windows-versie bouwen met dezelfde functies.

**Architecture:** macOS blijft de bestaande Swift/AppKit-app in de repo-root; nieuwe logica gaat in pure, unit-testbare types (`RingSize`, `NeonPalette`, `ClickEdgeDetector`, `SpotlightGeometry`). Windows wordt een aparte native port in `windows/` (C#/.NET 10 + Win32 P/Invoke) met dezelfde pure kern. `shared/glowcursor-tokens.json` is de bron van waarheid voor alle constanten; tests op beide platforms controleren dat de code ermee overeenkomt.

**Tech Stack:** macOS — ongewijzigd t.o.v. v1 (Swift 6.3, taalmodus 5, SPM, AppKit, Core Animation, Carbon, Swift Testing, geen Xcode). Windows — .NET 10 SDK, C#, WinForms (alleen tray + message loop), Win32 via handgeschreven P/Invoke, xUnit voor tests.

**Spec:** `docs/superpowers/specs/2026-12-02-glowcursor-v2-design.md` — **lees §0 (open beslissingen) eerst.** Zijn B1–B6 niet expliciet beantwoord, gebruik dan de voorgestelde defaults.

## Global Constraints

- Alle v1-constraints blijven gelden (zie v1-plan), met deze aanpassingen:
  - `NSEvent.addGlobalMonitorForEvents` blijft verboden **tenzij** Taak 0 aantoont dat polling trackpad-taps mist én beslissing B5 dat goedkeurt.
  - `NSVisualEffectView` is toegestaan (alleen voor matglas-spotlight).
- Branch: `feature/glowcursor-v2`. Commit na elke taak met het aangegeven bericht.
- macOS-taken (1–8) draaien op de Mac. Windows-taken (9–18) bij voorkeur met Claude Code **op de ProBook zelf**; bouwen vanaf de Mac kan (`EnableWindowsTargeting=true`), maar elke Windows-taak eindigt met een handmatige check op Windows.
- Per-frame updates: mac altijd in `CATransaction` met `setDisableActions(true)`; Windows nooit een bitmap per frame opnieuw renderen voor de ring — alleen verplaatsen.
- Geen enkele functie mag de bestaande ESC-paniekknop-semantiek breken (`anyEffectActive` → ESC afvangen).
- Persistentie-migratie mag oude instellingen nooit laten crashen: onbekende waarden → default.

---

## Fase 0 — Voorbereiding

### Task 0: Spikes (wegwerpcode, niet mergen)

**Doel:** twee risico's meten vóór het echte werk.

- [ ] **Spike A — klikdetectie via polling (mac).** Tijdelijke debug-build: in `CursorTracker.tick` `NSEvent.pressedMouseButtons` uitlezen en per *los→ingedrukt*-overgang een teller ophogen + loggen. Test: 20 muisklikken, 20 trackpad-klikken, 20 snelle trackpad-**tikken** (tap-to-click aan). Noteer gemiste klikken per soort in `docs/superpowers/notes/2026-12-spike-results.md`.
- [ ] **Spike B — matglas in schermdeling (mac).** Minimal panel op `.screenSaver`-level met `NSVisualEffectView` (`.behindWindow`, `.hudWindow`) en `sharingType = .readOnly`. Deel volledig scherm in Teams (en Meet in de browser); bevestig met een tweede apparaat dat de blur zichtbaar is. Noteer resultaat.
- [ ] **Spike C — klikdetectie Windows (indien ProBook beschikbaar).** Kleine console-app met `GetAsyncKeyState`-polling op 60 Hz; zelfde 3×20-test op het touchpad. Noteer.
- [ ] **Spike D — Win+Alt-sneltoetsen naast Raycast (ProBook).** Console-app die alle combinaties uit spec §7.4 (incl. alternatieven) via `RegisterHotKey(MOD_WIN|MOD_ALT)` registreert en logt. Per combinatie noteren: (1) registratie gelukt; (2) reageert Windows er zelf óók op (datum/tijd-paneel, Game Bar, snappen); (3) opent Raycast na het loslaten van Win per ongeluk — zo ja, `VK_NONAME`-truc testen; (4) werkt het nog na vergrendelen en slaapstand. Leg per actie de definitieve toets vast.
- [ ] **Beslis** en leg vast in het notitiebestand: B5 (polling of monitor/hook) en of Matglas blijft. Pas spec §5/§6.4 aan als nodig.

Commit: `docs: v2 spike-resultaten klikdetectie en matglas`

---

### Task 1: Gedeelde tokens

**Files:**
- Create: `shared/glowcursor-tokens.json` (exact de JSON uit spec §2)
- Create: `shared/README.md` (één alinea: wat dit is, dat beide test-suites het lezen, dat wijzigen = beide platforms bijwerken)

**Interfaces:**
- Produces: tokensbestand op vast pad. Mac-tests lezen het via `#filePath` → `../../shared/glowcursor-tokens.json`; Windows-tests via een `<None Include=... CopyToOutputDirectory>` link in de testproject-csproj.

- [ ] Bestand aanmaken, valideren met `python3 -m json.tool`.

Commit: `feat(shared): gedeelde design-tokens voor v2`

---

## Fase 1 — macOS

### Task 2: `RingSize` + migratie

**Files:**
- Create: `Sources/GlowCursor/RingSize.swift`
- Modify: `Sources/GlowCursor/EffectsState.swift`, `Sources/GlowCursor/MenuBarController.swift`, `Sources/GlowCursor/OverlayController.swift` (gebruikt `state.ringSize.diameter`), `Sources/GlowCursor/HotKeyManager.swift` (⌃⌥R `.cycleRingSize`, **vóór** `.resetAll`), `Sources/GlowCursor/AppDelegate.swift` (actie afhandelen)
- Test: `Tests/GlowCursorTests/RingSizeTests.swift`, update `EffectsStateTests.swift`, `HotKeyManagerTests.swift`

**Interfaces:**
- Produces:
  ```swift
  enum RingSize: String, CaseIterable { case S, M, L, XL
      var diameter: CGFloat; var lineWidth: CGFloat; var glowRadius: CGFloat
      var next: RingSize                       // S→M→L→XL→S
      static func migrated(fromLegacyDiameter: Double) -> RingSize  // 40/60→S, 90→M, anders dichtstbijzijnd; gelijke afstand → grotere
  }
  // EffectsState: `var ringSize: RingSize` (sleutel "ringSize", default .M); `ringDiameter` verdwijnt.
  ```
- Migratie in `EffectsState.init`: bestaat `ringSize` niet maar `ringDiameter` wel → migreer, schrijf `ringSize`, `removeObject(forKey: "ringDiameter")`.

- [ ] Tests: tabelwaarden, `next`-cyclus, migratie 40→S, 60→S, 90→M, 75→M (gelijke afstand → grotere), 110→L (gelijk tussen 90 en 130 → L), 500→XL, persistentie, migratie verwijdert oude sleutel, default = M, onbekende `ringSize`-string → M.
- [ ] Menu "Ringmaat" met 4 items (`"M — 90 pt"`). Sneltoets ⌃⌥R loopt `next`; escape-id blijft correct.
- [ ] Bestaande tests die `ringDiameter == 60` verwachten aanpassen.

Commit: `feat(mac): ringmaten S/M/L/XL met migratie van ringDiameter`

---

### Task 3: Neon-palet + migratie

**Files:**
- Create: `Sources/GlowCursor/NeonPalette.swift`
- Modify: `EffectsState.swift` (palette/color(named:) verhuizen naar `NeonPalette`), `MenuBarController.swift`, `AnnotationView.swift`
- Test: `Tests/GlowCursorTests/NeonPaletteTests.swift`, `Tests/GlowCursorTests/TokensTests.swift`

**Interfaces:**
- Produces:
  ```swift
  enum NeonPalette {
      static let entries: [(name: String, hex: String)]        // volgorde = tokens
      static let defaultName = "Neon Oranje"
      static func color(named: String) -> NSColor              // Display P3 uit hex; onbekend → default
      static func migrate(legacyName: String) -> String        // legacyColorMap, onbekend → default
      static func coreColor(for: NSColor) -> NSColor           // 70% wit + 30% kleur (ringkern)
  }
  ```
- `EffectsState.init` migreert een opgeslagen v1-kleurnaam.

- [ ] Tests: hex-parsing, migratie alle 6 oude namen + onbekende naam, default.
- [ ] **TokensTests:** laad `shared/glowcursor-tokens.json`, vergelijk `RingSize`-tabel, palet (naam+hex+volgorde), defaults. Deze test-file breidt in Task 4 en 6 uit.
- [ ] Menu "Kleur": per item een klein gekleurd rondje als `NSImage` (16×16) zodat je de neon-tint ziet.

Commit: `feat(mac): neon-palet met Display P3 en kleurmigratie`

---

### Task 4: Neon-ringrendering

**Files:**
- Modify: `Sources/GlowCursor/RingLayer.swift` (van `CAShapeLayer` naar container-`CALayer` met sublagen)
- Modify: `Sources/GlowCursor/EffectsState.swift` (`contrastRimEnabled`, default true, persistent), `MenuBarController.swift` (toggle "Contrastrand")
- Test: `Tests/GlowCursorTests/RingLayerTests.swift`

**Interfaces:**
- `RingLayer.configure(size: RingSize, color: NSColor, contrastRim: Bool)` — bouwt sublagen (gloed, buis, kern, rand) **alleen bij wijziging**.
- `RingLayer.move(to center: CGPoint?)` — per frame, alleen `position` zetten (laag is gecentreerd rond eigen anchor); `nil` = verbergen.
- Gloed: `CAShapeLayer` met `shadowPath` = **omtrek** van het ringpad (`ringPath.copy(strokingWithWidth: 2 × lineWidth, lineCap: .round, lineJoin: .round, miterLimit: 0)`) — níet het ringpad zelf, want dat geeft een gloeiende schijf. `shadowRadius = glowRadius`, `shadowOpacity = 1`, `shadowOffset = .zero`, `shadowColor = kleur`, stroke 2× lijndikte, opacity 0,7.
- `OverlayController.applyCursorPosition` roept `move` aan; `syncFromState` roept `configure` aan.

- [ ] Tests (headless, layer-eigenschappen): configure maakt 4 sublagen (3 zonder rand), lijndiktes volgen `RingSize`, `move(nil)` verbergt, `move` verandert het pad níet (alleen positie), het middelpunt van de ring valt **buiten** de `shadowPath` van de gloedlaag (bewaakt de schijf-fout).
- [ ] Handmatig: S/M/L/XL op wit/zwart/foto; CPU in Activity Monitor < v1 + 2%.

Commit: `feat(mac): neon-glow ring met kern en contrastrand`

---

### Task 5: `ClickEdgeDetector` + klikpuls

**Files:**
- Create: `Sources/GlowCursor/ClickEdgeDetector.swift`, `Sources/GlowCursor/PulseLayer.swift`
- Modify: `CursorTracker.swift` (geeft per tick ook `pressedMouseButtons` door), `OverlayController.swift`, `EffectsState.swift` (`clickPulseEnabled`, persistent, default true), `HotKeyManager.swift` (`.toggleClickPulse` = ⌃⌥P), `MenuBarController.swift`, `AppDelegate.swift`
- Test: `Tests/GlowCursorTests/ClickEdgeDetectorTests.swift`, update `HotKeyManagerTests.swift`, `EffectsStateTests.swift`, `OverlayControllerTests.swift`

**Interfaces:**
- ```swift
  struct ClickEdgeDetector {
      enum Click: Equatable { case left, right }
      mutating func feed(pressedButtons: Int) -> [Click]   // alleen los→ingedrukt-overgangen; bit 0 = links, bit 1 = rechts
  }
  protocol CursorTrackerDelegate { func cursorTracker(_:, didMoveTo:, pressedButtons: Int) }  // signatuur uitbreiden
  ```
- `PulseLayer`: `CALayer` met dezelfde neon-opbouw (zonder rand); `play(at:size:color:delay:)` gebruikt **wél** expliciete `CABasicAnimation` (transform.scale + opacity, 380 ms, easeOut) en verwijdert zichzelf in de completion. Pool max 4 per panel.
- Tracker draait als `ringEnabled || spotlightEnabled || clickPulseEnabled`.
- **Let op HotKeyManager:** `action(forID:)` leunt op de volgorde van `HotKeyAction.allCases` en `.resetAll` moet als laatste blijven (escape-id). Voeg nieuwe cases **vóór** `.resetAll` toe en houd `defaultBindings` in dezelfde volgorde; de bestaande tests bewaken dit.
- `anyEffectActive` blijft `ring || spotlight || drawMode` (klikpuls telt niet mee).
- Geen pulsen zolang `drawModeEnabled` of gebied-kiezen actief is.

- [ ] Tests detector: geen klik bij vasthouden, links, rechts, beide tegelijk, los→vast→los→vast = 2 klikken.
- [ ] Tests state/hotkeys: persistentie, ⌃⌥P-binding, escape-id nog steeds correct, `anyEffectActive` negeert puls.
- [ ] Handmatig: checklist punt 2 van spec §8. Als Task 0 B5 = monitor: vervang polling-bron door `NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown])` + verifieer dat er **geen** TCC-prompt verschijnt.

Commit: `feat(mac): klikpuls met neon-ring, links/rechts onderscheid`

---

### Task 6: `SpotlightGeometry` (pure kern)

**Files:**
- Create: `Sources/GlowCursor/SpotlightGeometry.swift`
- Modify: `EffectsState.swift` (`spotlightMode: .follow/.pinned`, `spotlightSize: CGSize` persistent, `pinnedRect: CGRect?` + `pinnedScreenID` niet persistent, `spotlightStyle: .dim/.frosted` persistent, `spotlightBorderEnabled` persistent)
- Test: `Tests/GlowCursorTests/SpotlightGeometryTests.swift`, uitbreiding `TokensTests.swift`

**Interfaces:**
- ```swift
  enum SpotlightPreset: String, CaseIterable { case klein, middel, groot, breed; var size: CGSize }
  enum SpotlightGeometry {
      static func rect(centeredOn: CGPoint, size: CGSize) -> CGRect
      static func resized(_ size: CGSize, dw: CGFloat, dh: CGFloat, screen: CGSize) -> CGSize  // min 120×80, max = schermgrootte
      static func rect(fromDrag a: CGPoint, to b: CGPoint) -> CGRect?   // nil als kleiner dan min
      static func holePath(screenBounds: CGRect, hole: CGRect?, cornerRadius: CGFloat) -> CGPath  // even-odd
  }
  ```

- [ ] Tests: centreren, resize-grenzen (min/max), drag in alle 4 richtingen, te kleine drag → nil, holePath bevat gat (even-odd `contains` buiten/binnen), presets == tokens.

Commit: `feat(mac): spotlight-geometrie voor instelbare rechthoek`

---

### Task 7: Rechthoekige spotlight renderen (Dim + Matglas)

**Files:**
- Modify: `Sources/GlowCursor/SpotlightLayer.swift` (rechthoek-gat via `SpotlightGeometry.holePath`, `cornerRadius` uit tokens; `holeRadius` weg), `OverlayController.swift`
- Create: `Sources/GlowCursor/FrostedSpotlightView.swift` (`NSVisualEffectView`, `.behindWindow`, maskImage/laag-mask met hetzelfde pad, + dim 0,20 erboven) — **overslaan als Task 0 Matglas schrapt**
- Create: `Sources/GlowCursor/SpotlightBorderLayer.swift` (`CAShapeLayer`, stroke ringkleur 1,5 pt, 60%)
- Modify: `MenuBarController.swift` — submenu "Spotlight": Stijl (Dim/Matglas), Formaat (4 presets), Rand aan/uit, Dim-sterkte (bestaand, verhuist hierheen), "Volg cursor" / "Gebied kiezen… (⌃⌥A)"
- Modify: `HotKeyManager.swift` — ⌃⌥⇧←/→/↓/↑ (`.spotlightNarrower/.Wider/.Shorter/.Taller`); weer **vóór** `.resetAll` (⌃⌥R zit al in Task 2)
- Test: update `OverlayControllerTests.swift`, `HotKeyManagerTests.swift`

**Interfaces:**
- Laagvolgorde per panel wordt: spotlight (dim óf frosted) → spotlight-rand → annotaties → pulsen → ring.
- In `.follow`: per tick gat = `rect(centeredOn: cursorLocal, size: state.spotlightSize)`. In `.pinned`: gat alleen op `pinnedScreenID`, statisch; tick verplaatst alleen de ring.
- Frosted: bij stijlwissel view wisselen; maskpad per frame updaten binnen `CATransaction`.

- [ ] Tests: `layerCenter`-achtige pure helper voor "welk gat op welk scherm" (follow vs pinned, cursor op ander scherm), resize-hotkeys veranderen `spotlightSize` binnen grenzen.
- [ ] Handmatig: checklist 3, 4, 5 van spec §8.

Commit: `feat(mac): rechthoekige spotlight met dim/matglas en rand`

---

### Task 8: Spotlight-gebied kiezen + mac-afronding

**Files:**
- Modify: `AnnotationView.swift` (of nieuwe `RegionPickerView.swift` — voorkeur: aparte view, zelfde panel-mechaniek als tekenmodus), `OverlayController.swift`, `EffectsState.swift` (`isPickingRegion`, niet persistent; sluit tekenmodus uit), `HotKeyManager.swift` (⌃⌥A `.pickSpotlightRegion`)
- Modify: `README.md` (nieuwe sneltoetstabel, klikpuls, ringmaten, spotlight), `docs/superpowers/specs/2026-08-31-glowcursor-design.md` (bovenaan verwijzing naar v2)
- Test: `OverlayControllerTests.swift`

**Interfaces:**
- ⌃⌥A → `spotlightEnabled = true`, `isPickingRegion = true` → crosshair, slepen toont live rechthoek-gat, loslaten → `pinnedRect` + `pinnedScreenID`, `spotlightMode = .pinned`, picking uit. ESC tijdens picken = annuleren (spotlight blijft in vorige modus), **niet** de volledige paniekknop.
- `resetAll()` zet ook `isPickingRegion = false` en `spotlightMode = .follow`.

- [ ] Tests: picking ↔ tekenmodus wederzijds exclusief, resetAll, ESC-gedrag tijdens picking.
- [ ] Volledige handmatige checklist spec §8 op mac. `Scripts/test.sh` groen. `Scripts/install.sh` en upgrade-pad (checklist 8).

Commit: `feat(mac): spotlight-gebied vastzetten; docs v2`

---

## Fase 2 — Windows

### Task 9: Solution-scaffold + CI-bare build

**Files:** `windows/GlowCursor.Win.sln`, `windows/src/GlowCursor.Core/GlowCursor.Core.csproj` (classlib, `net10.0`, `Nullable enable`), `windows/src/GlowCursor.Win/GlowCursor.Win.csproj` (`WinExe`, `net10.0-windows`, `UseWindowsForms`, `Nullable enable`, `ApplicationManifest`, `EnableWindowsTargeting`, ProjectReference naar Core), `app.manifest` (PerMonitorV2, `asInvoker`), `Program.cs` (lege `ApplicationContext` + single-instance mutex `Local\GlowCursor`), `windows/tests/GlowCursor.Core.Tests/*.csproj` (xUnit, `net10.0`, link naar `shared/glowcursor-tokens.json`), `windows/global.json` (SDK-versie vastleggen), `windows/.gitignore`, root-`.gitignore` aanvullen (`bin/`, `obj/`).

**Let op .NET op de Mac:** daar staat SDK 11.0.100 zonder .NET 10-runtime. Bouwen voor `net10.0` kan met SDK 11; voor `dotnet test` is de .NET 10-runtime nodig (installeren, of in het testproject `RollForward=Major`). Kies één route en leg die vast in `windows/README.md`.

- [ ] `dotnet build` (hele solution, op Mac met `EnableWindowsTargeting`) en `dotnet test` (Core.Tests, ook op de Mac) groen (smoke test).
- [ ] App start op Windows, toont niets, tweede start sluit direct af.

Commit: `feat(win): solution-scaffold .NET 10`

---

### Task 10: Core-port (pure logica)

**Files:** `windows/src/GlowCursor.Core/{RingSize,Palette,ClickEdgeDetector,SpotlightGeometry,CoordinateMapper,StrokeStore,EffectsState,Settings}.cs` + tests per bestand in `windows/tests/GlowCursor.Core.Tests/` + `TokensTests.cs`.

**Interfaces:** 1-op-1 spiegel van de Swift-types (zelfde namen/semantiek). Verschillen:
- `EffectsState` raiset `event Action Changed`.
- `Settings` = JSON in `%APPDATA%\GlowCursor\settings.json` via `System.Text.Json`; pad injecteerbaar voor tests. Corrupt bestand → defaults + log.
- `CoordinateMapper` werkt in fysieke pixels + per-monitor schaalfactor (`ToPixels(dip, scale)`).
- `SpotlightGeometry.HoleRegionRects` levert de rechthoek + radius voor `CreateRoundRectRgn` (puur).

- [ ] Port alle mac-tests uit Task 2/3/5/6 naar xUnit; tokens-test groen.

Commit: `feat(win): platform-onafhankelijke kern met tests`

---

### Task 11: Native laag + OverlayThread

**Files:** `Native/NativeMethods.cs`, `Overlay/OverlayThread.cs`, `Overlay/OverlayWindowBase.cs`, `Overlay/LayeredBitmap.cs`

**Interfaces:**
- `NativeMethods`: `CreateWindowEx`, `RegisterClassEx`, `DefWindowProc`, `PeekMessage/TranslateMessage/DispatchMessage/WaitMessage`, `SetWindowPos`, `UpdateLayeredWindow`, `SetLayeredWindowAttributes`, `SetWindowRgn`, `CreateRoundRectRgn`, `CreateRectRgn`, `CombineRgn`, `DeleteObject`, `GetCursorPos`, `GetAsyncKeyState`, `MonitorFromPoint`, `GetDpiForMonitor`, `EnumDisplayMonitors`, `DwmFlush`, `SetWinEventHook`, `RegisterHotKey/UnregisterHotKey`, `CreateDIBSection`.
- `OverlayWindowBase`: maakt venster met ex-styles uit spec §7.3; `SetClickThrough(bool)`; `ReassertTopmost()`.
- `LayeredBitmap`: 32-bit premultiplied DIB, tekenen via `System.Drawing.Graphics` (AntiAlias), `Present(hwnd, screenPos)` via `UpdateLayeredWindow`.
- `OverlayThread`: STA-thread; loop = pomp → als actief `DwmFlush()` + `Tick` anders `WaitMessage()`. Thread-safe `Post(Action)` voor commando's vanaf de UI-thread (tray/hotkeys).

- [ ] Test-venster: een rood vierkant dat de cursor volgt op 60+ fps, click-through, niet in Alt-Tab, geen focusverlies in Kladblok tijdens typen.

Commit: `feat(win): native overlay-laag en render-thread`

---

### Task 12: Neon-ring Windows

**Files:** `Overlay/RingWindow.cs`, `Overlay/NeonRenderer.cs`

- `NeonRenderer.RenderRing(LayeredBitmap, RingSize, Color, scale, contrastRim)`: gloed benaderen met 10–14 concentrische strokes met afnemende alpha (geen echte blur nodig), dan buis, kern, rand — zelfde lagen als mac.
- `RingWindow`: rendert alleen bij maat/kleur/rand/DPI-wissel; per tick `SetWindowPos` (`SWP_NOSIZE | SWP_NOACTIVATE`). DPI = schaal van de monitor onder de cursor; bij wissel opnieuw renderen.

- [ ] Handmatig: checklist 1 en 5 op de ProBook (+ externe monitor op andere schaal).

Commit: `feat(win): neon-glow ring`

---

### Task 13: Klikpuls Windows

**Files:** `Overlay/PulseWindow.cs` (pool van 4)

- Detectie via `ClickEdgeDetector` met `GetAsyncKeyState(VK_LBUTTON/VK_RBUTTON) & 0x8000` per tick. Let op: links/rechts verwisseld als de gebruiker "primaire knop = rechts" heeft — gebruik `GetSystemMetrics(SM_SWAPBUTTON)`.
- Animatie op de OverlayThread-tick: per frame bitmap renderen (klein, max ~400×400) met schaal/opacity via easeOutCubic.
- Als Task 0 Spike C gemiste taps liet zien en B5 = hook: `WH_MOUSE_LL` op de OverlayThread, alleen `WM_LBUTTONDOWN/WM_RBUTTONDOWN` lezen, altijd direct `CallNextHookEx`.

- [ ] Handmatig: checklist 2 op het ProBook-touchpad.

Commit: `feat(win): klikpuls`

---

### Task 14: Spotlight Windows

**Files:** `Overlay/SpotlightWindow.cs` (per monitor), `Overlay/SpotlightBorderWindow.cs` (optioneel, mag naar v2.1 als het tegenvalt)

- Zwart venster, `LWA_ALPHA` = dim-niveau × 255; regio = monitor minus `CreateRoundRectRgn` (corner 2×radius, in pixels). Regio alleen opnieuw zetten als het gat echt verschuift (≥ 1 px).
- Follow/pinned-logica uit `Core`. Gebied kiezen: `AnnotationWindow`-mechaniek (Task 15) hergebruiken, of een tijdelijk niet-click-through transparant venster.

- [ ] Handmatig: checklist 3, 4 (Teams op Windows, volledig scherm delen), 6 (PowerPoint-diavoorstelling).

Commit: `feat(win): rechthoekige spotlight met regio-gat`

---

### Task 15: Tekenmodus Windows

**Files:** `Overlay/AnnotationWindow.cs`

- Per monitor full-screen per-pixel layered venster; alleen hertekenen bij streek-wijziging. Tekenmodus: `WS_EX_TRANSPARENT` uit, cursor = kruis (`IDC_CROSS`), `WM_LBUTTONDOWN/MOUSEMOVE/UP` → `StrokeStore`. Shift = marker-rechthoek (alpha 0,35). ESC in tekenmodus via hotkey (Task 16).

- [ ] Handmatig: tekenen over browser + PowerPoint; undo/wissen.

Commit: `feat(win): tekenmodus met freehand en marker`

---

### Task 16: Sneltoetsen, tray-menu, autostart

**Files:** `HotKeys.cs`, `GlowCursor.Core/HotKeyBindings.cs`, `TrayMenu.cs`, `Autostart.cs`, `Program.cs`

- `Core/HotKeyBindings` (puur): de tabel uit spec §7.4 met per actie primaire en alternatieve toets, zoals vastgelegd na Spike D; `id ↔ actie`-mapping.
- `HotKeys`: message-only venster op de UI-thread, `RegisterHotKey(MOD_WIN | MOD_ALT | MOD_NOREPEAT)`. Mislukt de primaire toets → alternatief proberen → mislukt dat ook: `NotifyIcon.ShowBalloonTip` met de bezette combinatie. ESC dynamisch registreren/afmelden op basis van `anyEffectActive` — **zelfde regel als mac**. Als Spike D het nodig vond: na elke afgehandelde hotkey `SendInput(VK_NONAME)` zodat Raycast/Start niet opent.
- `TrayMenu`: zelfde indeling als mac-menu (toggles met vinkjes en sneltoets-hint, Kleur met kleurrondjes, Ringmaat, Klikpuls, Spotlight-submenu, Ongedaan/Wissen, Start bij aanmelden, Stoppen). Tray-icoon: eenvoudig gegenereerd 16/32 px ring-icoon (`.ico` in Resources).
- `Autostart`: `HKCU\...\Run` waarde `GlowCursor` = pad naar exe; status uitlezen voor het vinkje.
- `WM_DISPLAYCHANGE`/`WM_DPICHANGED`/`WM_SETTINGCHANGE` → OverlayThread herbouwt alle vensters.
- Foreground-wissel (`SetWinEventHook EVENT_SYSTEM_FOREGROUND`) → `ReassertTopmost()` op alle overlays.

- [ ] Tests (Core): bindings-tabel compleet en zonder dubbele combinaties, primair→alternatief-keuze bij mislukte registratie, mapping hotkey-id → actie, ESC-registratie-beslissing als pure functie.
- [ ] Handmatig: checklist 7; Win+Alt-sneltoetsen werken in Word, browser en PowerPoint-diavoorstelling; Raycast opent nog op een losse Win-tik en níet na een GlowCursor-combinatie; Win+D, Win+R, Win+S en snappen werken nog; na vergrendelen + slaapstand werken de sneltoetsen nog.

Commit: `feat(win): sneltoetsen, tray-menu en autostart`

---

### Task 17: Publiceren + installeren

**Files:** `windows/scripts/publish.ps1`, `install.ps1`, `uninstall.ps1`, `windows/README.md`

- `publish.ps1`: `dotnet publish -c Release -r win-x64 --self-contained -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o windows/build`.
- `install.ps1` (geen admin): stopt lopende instantie, kopieert naar `%LOCALAPPDATA%\Programs\GlowCursor\`, Startmenu-snelkoppeling via `WScript.Shell`, vraagt "Start bij aanmelden? (J/N)", start de app.
- `uninstall.ps1`: proces stoppen, Run-sleutel weg, snelkoppeling weg, map weg; vraagt of `%APPDATA%\GlowCursor` (instellingen) ook weg mag.
- README: installeren in 3 stappen, SmartScreen-uitleg, "PowerShell-scripts uitvoeren" (`powershell -ExecutionPolicy Bypass -File install.ps1`), sneltoetstabel, schermdeling-beperking.

- [ ] Schone installatie op de ProBook vanaf een ZIP; herstart → draait automatisch (als gekozen); uninstall laat niets achter.

Commit: `feat(win): publish- en installscripts`

---

## Fase 3 — Afronding

### Task 18: Pariteitscheck en release

- [ ] Volledige handmatige checklist spec §8 op **beide** platforms; resultaten in `docs/superpowers/notes/2026-12-v2-checklist.md`.
- [ ] Root-`README.md`: kop "macOS" en "Windows", link naar `windows/README.md`, gezamenlijke functielijst en sneltoets-tabel per platform.
- [ ] Laat een aparte review-agent (die de code niet schreef) de diff tegen deze spec checken.
- [ ] Merge `feature/glowcursor-v2` → `main`, tag `v2.0.0`; GitHub-release met `GlowCursor-mac.zip` (uit `Scripts/bundle.sh`) en `GlowCursor-win-x64.zip` (exe + install/uninstall-scripts).

Commit: `docs: v2 release-notes en pariteitscheck`
