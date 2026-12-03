# Overdracht Windows-fase (Mac → ProBook) — 3-12-2026

Plan: `docs/superpowers/plans/2026-12-02-glowcursor-v2.md` · Spec: `docs/superpowers/specs/2026-12-02-glowcursor-v2-design.md`.
De SDD-ledger (`.superpowers/sdd/…/progress.md`) staat niet in git; deze notitie draagt over wat de ProBook-sessie nodig heeft.
Start op de ProBook een nieuwe ledger in `.superpowers/sdd/2026-12-02-glowcursor-v2/progress.md` met als eerste regel
`# SDD ledger — plan: <absoluut pad naar het plan>` en neem de stand hieronder over.

## Stand

- Task 0–8 (mac) + opruimronde: complete (t/m `f331d16`, 147 Swift-tests).
- Task 9: complete (`f331d16..b1b81bf`, review clean) — scaffold `windows/`.
- Task 10: complete (`b1b81bf..3a753cc`, review clean, 99 xUnit-tests) — `GlowCursor.Core`.
- Volgende: **Task 11** (native laag + OverlayThread), daarna 12–18.

## Rulings die doorwerken in Task 11+

- **.NET:** `windows/global.json` = SDK `10.0.100` + `rollForward: latestMajor`. Alleen het testproject heeft
  `RollForward=Major` (voor de Mac); op Windows draait gewoon .NET 10. `TreatWarningsAsErrors` en `Nullable` overal aan.
- **Eenheden:** alle Core-geometrie in DIP (= mac-points). `CoordinateMapper.ToPixels(dip, scale)` / `ToDip`,
  `ScreenContaining` (met nearest-fallback), `ToLocal`; top-left origin, geen y-flip. Screen-ids zijn `long`.
- **Spotlight:** alleen Dim (geen matglas, spec §6.6). `SpotlightGeometry.HoleRegionRects(ScreenInfo, holeLocalDip, cornerRadiusDip)`
  geeft monitor-rect, gat-rect (pixels) en ellipsmaat (2 × radius) voor `CreateRoundRectRgn` + `CombineRgn RGN_DIFF`.
- **Resize:** Core-enum `SpotlightResize` (Narrower/Wider/Shorter/Taller); `HotKeyBindings` komt in Task 16 (na Spike D).
- **EffectsState:** `event Action? Changed`; effecten starten uit; `AnyEffectActive` = ring || spotlight || drawMode
  (klikpuls telt niet). Picking ↔ tekenmodus wederzijds exclusief; spotlight uit → picking uit, modus Volgen, pinned leeg.
  ESC tijdens picken = annuleren, niet alles uit.
- **Settings:** `%APPDATA%\GlowCursor\settings.json`, alleen voorkeuren, per veld gevalideerd (fout → default), atomisch opslaan.
- **Geen v1-migratie** op Windows (er bestaat geen Windows-v1).
- **Mac-semantiek om te spiegelen (T12–T15):** klikpuls-pool van 4, vol → oudste weg; tweede puls (rechtsklik) vertraagd en
  onzichtbaar tot start; easeOutCubic = (0.33, 1, 0.68, 1); `ClickEdgeDetector` seedt alleen bij eerste feed (geen spook-klik);
  te kleine drag bij gebied kiezen → blijft in picking.
- **Ring (spec §7.3):** bitmap alleen opnieuw renderen bij maat/kleur/DPI-wissel; per frame alleen `SetWindowPos`.

## Geparkeerde minors (Windows-opruimronde)

1. `Settings.Save` kan toch gooien: NaN/Inf in `DimOpacity`/`SpotlightSize` → `ArgumentException` uit `Serialize`
   (vanuit een property-setter); pad zonder map → `CreateDirectory("")`. Fix: `ArgumentException` in het filter
   of non-finite weigeren in de setters. **Eerste kandidaat.**
2. Load-doc belooft een logregel bij ongeldig veld/ontbrekend bestand; de code logt die niet.
3. `HoleRegionRects`: comment over afronding klopt niet; `AwayFromZero` is asymmetrisch rond 0 (1 px) → `Math.Floor(v + 0.5)`.
4. Klikpuls-tokentest vergelijkt JSON met literals en mist `startOpacity`/`endOpacity` → in **Task 13** vergelijken met de Windows-pulsconstanten.
5. `NeonPalette.Color` leunt op `default(NeonColor).Hex == null`.
6. Geen test "constructie schrijft geen bestand"; `.tmp` blijft staan als `Move` faalt.
7. (Task 9) `windows/.gitignore` dupliceert `bin/`/`obj/`; sln mapt x64/x86 → AnyCPU (eventueel `PlatformTarget x64` in Task 17).

## Handmatig open op de ProBook

- Task 9: app start, toont niets; tweede start sluit direct af (mutex `Local\GlowCursor`).
- Spike C (klikken/tikken touchpad) vóór Task 13; Spike D (Win+Alt naast Raycast, botsingen) vóór Task 16.

## ProBook opzetten

1. git, .NET 10 SDK (zonder admin: `dotnet-install.ps1 -Channel 10.0`), Claude Code.
2. `git clone https://github.com/Shadowfax-OS/E-rendil.git` en `git checkout feature/glowcursor-v2`.
3. `dotnet test windows\GlowCursor.Win.sln` → 99 groen. Daarna Task 11.
