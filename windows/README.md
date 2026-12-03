# GlowCursor voor Windows

C#/.NET 10. `GlowCursor.Core` (platformonafhankelijk, getest), `GlowCursor.Win` (WinExe), `tests/GlowCursor.Core.Tests` (xUnit).

## Bouwen
```
dotnet build windows/GlowCursor.Win.sln
```
Werkt op Windows (SDK 10) en op de Mac (SDK 11, dankzij `EnableWindowsTargeting` en `windows/global.json` met `rollForward: latestMajor`).

## Testen
```
dotnet test windows/GlowCursor.Win.sln
```
- **Windows (ProBook):** gebruikt de .NET 10-runtime, gewoon.
- **Mac:** alleen de .NET 11-runtime aanwezig. Het testproject heeft daarom `<RollForward>Major</RollForward>`, zodat de tests op runtime 11 draaien. Er hoeft niets geïnstalleerd te worden. Alleen het testproject rolt door; de app zelf niet.

De app starten en het tray/overlay-gedrag testen kan alleen op Windows.
