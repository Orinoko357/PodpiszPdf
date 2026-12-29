# PodpiszPdf
Autor: Mateusz Kozielski

Aplikacja na Windows i macOS do składania **kwalifikowanego podpisu elektronicznego** pod dokumentami PDF
(PAdES Baseline B-T: podpis ze znacznikiem czasu i widoczną wizualizacją na stronie).

## Instalacja

- **Windows 10 (1809+) / 11, 64-bit:** pobierz `PodpiszPdf.msi` z zakładki
  [Releases](https://github.com/Orinoko357/PodpiszPdf/releases) i uruchom (instalacja dla całego komputera).
- **macOS 14+:** pobierz `PodpiszPdf-macOS-AppleSilicon.dmg` (M1–M4) albo `PodpiszPdf-macOS-Intel.dmg`, przeciągnij
  PodpiszPdf do folderu Aplikacje; przy pierwszym uruchomieniu: prawy przycisk → „Otwórz”.
- **Ze źródeł:** `dotnet publish src/PodpiszPdf -c Release -r win-x64 -p:Platform=x64 -o publish` (.NET 10 SDK, Windows).

## Dokumentacja

Pełny opis projektu (użycie, ustawienia, budowanie, wydania, specyfikacja, audyt, testy, historia):
[docs/podpiszpdf-informacje-i-historia.md](docs/podpiszpdf-informacje-i-historia.md).

Licencja: GNU AGPL-3.0, zob. [`LICENSE`](LICENSE). Copyright © 2026 Orinoko357.
