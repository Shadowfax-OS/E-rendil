# shared/

`glowcursor-tokens.json` is de bron van waarheid voor alle constanten van GlowCursor v2: ringmaten,
neon-palet, klikpuls en spotlight. De code leest dit bestand niet; beide platforms hebben hun eigen
constanten, en een tokens-test per platform (Swift Testing op macOS, xUnit voor `windows/`) controleert
dat die exact gelijk zijn aan deze JSON. Wijzig je hier iets, werk dan **beide** platforms bij, anders
worden de tests rood. Zie spec §2 (`docs/superpowers/specs/2026-12-02-glowcursor-v2-design.md`).
