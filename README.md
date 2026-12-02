# GlowCursor

Gratis cursor-highlighter voor macOS — voor live presentaties en screensharing.
Systeembreed: highlight-ring in neon-kleuren, klikpuls, rechthoekige spotlight
en live schermannotaties. Nul permissies nodig (geen Accessibility, geen Screen Recording).

## Sneltoetsen

| Toets | Actie |
|---|---|
| ⌃⌥H | Highlight-ring aan/uit |
| ⌃⌥R | Ringmaat doorlopen: S → M → L → XL |
| ⌃⌥P | Klikpuls aan/uit |
| ⌃⌥S | Spotlight aan/uit |
| ⌃⌥A | Spotlight-gebied kiezen (slepen = vastzetten) |
| ⌃⌥⇧ + pijltjes | Spotlight-formaat fijnregelen: ←/→ breedte, ↓/↑ hoogte (±40 pt) |
| ⌃⌥D | Tekenmodus aan/uit (slepen = tekenen, ⇧+slepen = marker-rechthoek) |
| ⌃⌥Z | Laatste streek ongedaan maken |
| ⌃⌥C | Alle annotaties wissen |
| ESC | Tijdens gebied kiezen: annuleert alleen het kiezen. Anders: alles uit |

Kleur, ringmaat, contrastrand, spotlight-stijl en -formaat stel je in via het menubar-icoon.

**ESC = paniekknop.** Eén druk zet elk actief effect uit en wist de tekeningen —
terug naar de kale muiscursor. ESC wordt alléén afgevangen zolang er een effect
actief is; staat alles uit, dan werkt ESC overal gewoon normaal. Ben je net een
gebied aan het kiezen, dan annuleert ESC alleen dat en blijft de spotlight staan.

## Ring, kleur en klikpuls

- **Ringmaten:** S (60 pt), M (90 pt, standaard), L (130 pt), XL (180 pt) — via het
  menu of ⌃⌥R.
- **Neon-kleuren:** acht neon-kleuren met een echte gloed (Neon Oranje, Neon Roze,
  Cyber Cyaan, Lime, Elektrisch Blauw, Laser Rood, Neon Geel, Ultraviolet).
  De **contrastrand** (aan/uit in het menu) houdt de ring zichtbaar op lichte en
  donkere achtergronden.
- **Klikpuls:** bij elke muisklik golft er een ring uit; rechtsklik geeft een dubbele
  puls. Niet tijdens tekenmodus of gebied kiezen.

## Spotlight

Een afgeronde rechthoek waarbinnen het beeld kraakhelder blijft; daarbuiten is het
gedimd of matglas.

- **Volgen** (standaard): de rechthoek hangt aan de cursor. Formaat via het menu
  (Klein, Middel, Groot, Breed) of fijn met ⌃⌥⇧ + pijltjes; het formaat wordt bewaard.
- **Vastgezet gebied:** ⌃⌥A of menu **Gebied kiezen…** — de cursor wordt een
  crosshair, sleep een rechthoek (live zie je het gat) en laat los. Te kleine
  rechthoek: opnieuw slepen. Het gebied blijft staan tot de spotlight uit gaat of je
  in het menu **Volg cursor** kiest. Tijdens kiezen staat de tekenmodus uit.
- **Stijl:** *Dim* (standaard; sterkte Licht / Middel / Sterk) of *Matglas*.
- **Rand:** dunne lijn in de ringkleur rond de rechthoek, aan/uit in het menu.
- Met meerdere schermen heeft alleen het scherm met de cursor (volgen) of met het
  gekozen gebied een gat; de andere schermen zijn volledig gedimd.

## Starten

    Scripts/install.sh

Bouwt de app en zet 'm in `/Applications`, zodat Spotlight/Raycast 'm als gewone
app vinden. Open 'm daarna één keer en zet in het menubalk-menu **Start bij
inloggen** aan — dan draait GlowCursor voortaan vanzelf op de achtergrond.

> "Start bij inloggen" werkt alleen vanuit een echte app-bundle in `/Applications`
> (via `SMAppService`), niet vanuit `swift run`.

## Belangrijk: schermdeling

De effecten zijn zichtbaar wanneer je je **volledige scherm** deelt (Teams,
Zoom, Meet). Deel je slechts één **venster**, dan ziet je publiek de effecten
niet — de overlay is technisch een apart venster. Dit geldt voor alle tools
van dit type.

## Bouwen (geen Xcode nodig, wel Command Line Tools)

    Scripts/bundle.sh

Resultaat: `build/GlowCursor.app`. `Scripts/install.sh` bouwt hetzelfde en
kopieert direct naar `/Applications`.
Ontwikkelen: `swift run` · Tests: `Scripts/test.sh`

Let op: bare `swift test` bouwt wél maar draait **nul** tests op deze
CLT-only setup (geen Xcode) — gebruik altijd `Scripts/test.sh`.
