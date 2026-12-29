# PodpiszPdf — wskazówki dla Claude

Aplikacja WinUI 3 (Windows App SDK, .NET 10; logika w `PodpiszPdf.Core` na .NET 8) do kwalifikowanego podpisu PAdES plików PDF,
od 4.3 także na macOS (`src/PodpiszPdf.Mac`, Avalonia 11, .NET 10).
Do wersji 3.1.0.x program nazywał się **PodpisPdf** (stąd CN=PodpisPdf certyfikatu pakietu menu — zostaje do czasu
certyfikatu Certum; `Instalacja.PrzeniesZeStarejNazwy` przenosi ustawienia i usuwa starą integrację). Opis projektu,
wymagania, audyt, lista testów z kartą i historia: `docs/podpiszpdf-informacje-i-historia.md`. Rozmowa z użytkownikiem po polsku.

## Zasady pracy

- Projekt opisuje tylko plik `docs/podpiszpdf-informacje-i-historia.md`; aktualizuj go przy każdej zmianie.
  Nie twórz osobnych plików z opisem, specyfikacją, audytem ani testami (`README.md` to tylko wizytówka).
- Po każdej zmianie w kodzie agent prosi Carlę (audytorka kodu) o opinię i drobny audyt: link do PR lub commita,
  zakres zmiany, wyniki testów. Uwagi przyjęte przez agenta są poprawiane i wysyłane ponownie; spór po drugim
  stanowisku rozstrzyga Mateusz.
- Po zielonym świetle od Carli agent sam otwiera i scala PR do `main`, bez osobnej zgody Mateusza. Bez zielonego
  światła PR zostaje otwarty. PR może być otwarty już przed audytem (link dla Carli); zielone światło dotyczy
  scalenia. Wydanie nowej wersji nadal zatwierdza właściciel w środowisku `wydanie`.

## Wydania — obowiązkowo po każdej zmianie programu

Każda zmiana, która wpływa na `PodpiszPdf.exe` (kod w `src/`, zasoby, zależności), kończy się nowym wydaniem
w GitHub **Releases** — bez pytania użytkownika:

1. Podnieś `<Version>` w `src/PodpiszPdf/PodpiszPdf.csproj` (ostatnia liczba +1, np. `1.0.0.3` → `1.0.0.4`).
   Wyższy numer jest konieczny: kopia programu w `%APPDATA%\PodpiszPdf` (autostart) aktualizuje się tylko
   z nowszej wersji. Większa nowa funkcja może podnieść numer bardziej (np. użytkownik zażyczył sobie 1.5).
2. Uruchom testy (`dotnet test tests/PodpiszPdf.Tests`), zatwierdź i wypchnij zmiany na gałąź roboczą.
3. Przebieg `Build` (po pushu) buduje i testuje instalator, a gdy `<Version>` nie ma jeszcze znacznika
   `v<wersja>`, zadanie `wydanie` (środowisko GitHub `wydanie`) **czeka na zatwierdzenie przez użytkownika**
   („Review deployments” → „Approve”). Poproś go o to po zakończeniu budowania. Po zatwierdzeniu zadanie
   podpisuje aktualizację (`PodpiszPdf.msi.sig`, sekret `KLUCZ_AKTUALIZACJI`), tworzy znacznik, wydanie
   z `PodpiszPdf.msi` (i obrazami DMG dla macOS z zadania `macos`) w tym repozytorium — stąd program pobiera aktualizacje.
   (Wypychanie znaczników z sesji Claude Code bywa zablokowane — dlatego wydanie tworzy GitHub Actions;
   ręczne `workflow_dispatch` działa tylko dla workflowów z gałęzi `main`.)
4. Sprawdź, że wydanie istnieje i ma plik `PodpiszPdf.msi`, i podaj użytkownikowi link.

Zmiany niewpływające na program (tylko dokumentacja, `CLAUDE.md`) nie wymagają wydania.

## Budowanie i testy

- Testy (Linux i Windows): `dotnet test tests/PodpiszPdf.Tests` — logika podpisu na certyfikatach testowych
  z lokalnym serwerem znacznika czasu, renderowanie przez PDFium.
- `src/PodpiszPdf` (WinUI 3, XAML) kompiluje się tylko na Windows (kompilator XAML) — sprawdzenie w GitHub Actions.
  Jedno okno (`OknoGlowne`) z ramką stron: `StronaGlowna`, `StronaPodgladu`, `StronaUstawien`.
- Publikacja: `dotnet publish src/PodpiszPdf -c Release -r win-x64 -p:Platform=x64` → folder programu; z niego
  CI buduje instalator MSI (WiX 5, `instalator/PodpiszPdf.wxs`, dla całego komputera, Program Files, certyfikat
  menu Windows 11 do „Zaufanych osób”). Nie wracać do trybu „jeden plik exe” — na części komputerów WinUI
  nie znajdowało wtedy zasobów („XAML parsing failed”). Wersja MSI: X.Y.(Z*1000+W).
- CI testuje instalator (instalacja, `--sprawdz`, zwykły start, certyfikat, odinstalowanie) i zwykły start
  z zainstalowanym w systemie Windows App Runtime.
- CI uruchamia `PodpiszPdf.exe --sprawdz` (test startu) i `--zrzuty <folder>` (zrzuty stron w obu motywach);
  zrzuty trafiają na gałąź `zrzuty-ekranu` (pobranie: `git fetch origin zrzuty-ekranu`).

## macOS (4.3)

- `src/PodpiszPdf.Mac`: Avalonia 11.3 (Fluent), jedno okno (`OknoGlowne`) ze stronami `StronaGlowna`, `StronaPodgladu`
  (logika 8 uchwytów jak w Windows — zmiany wprowadzać w obu), `StronaUstawien`; `OknoPin`. Wersja czytana z
  `src/PodpiszPdf/PodpiszPdf.csproj` (jeden numer dla obu systemów).
- Karta: `PodpiszPdf.Core/KartaPkcs11.cs` (Pkcs11Interop; .NET w macOS nie widzi certyfikatów z kart w pęku kluczy).
  PIN w oknie programu, `CKA_ALWAYS_AUTHENTICATE` obsłużone (`Sign` z PIN-em kontekstowym). Testy: `KartaPkcs11Testy`
  na SoftHSM2 (Linux: `apt install softhsm2`, macOS: `brew install softhsm`; bez niego testy karty nic nie sprawdzają).
- Lokalnie (tylko .NET 8): `dotnet build src/PodpiszPdf.Mac -p:Net8=true`; zrzuty bez okna:
  `src/PodpiszPdf.Mac/bin/Debug/net8.0/PodpiszPdf --zrzuty <folder>` (Avalonia.Headless + Skia) — oglądać przed wypchnięciem.
  Ustaw `AVALONIA_TELEMETRY_OPTOUT=1` (telemetria budowania Avalonii jest blokowana przez proxy).
- CI (zadanie `macos`, macos-latest): testy, `dotnet publish -r osx-arm64/osx-x64`, `instalator/macos/zbuduj-app.sh`
  (Info.plist, ikona `PodpiszPdf.icns`, podpis ad hoc, DMG), `--sprawdz` i `--zrzuty` z zamontowanego obrazu
  (artefakt `Zrzuty-ekranu-macOS`). Bez podpisu Apple Developer ID / notaryzacji (certyfikat Certum nie działa w macOS).

## Integracja z Windows (3.0)

- Aktualizacje: `PodpiszPdf.Core/Aktualizacje.cs` czyta `releases/latest` publicznego repo programu `Orinoko357/PodpiszPdf`
  (wymaga `PodpiszPdf.msi`, `PodpiszPdf.msi.sha256` i `PodpiszPdf.msi.sig` w wydaniu; aktualizacja uruchamia msiexec).
  Osobne repozytorium `PodpiszPdf-wydania` nie jest już używane (od 4.3.0.1) — wersje do 4.3.0.0 szukały aktualizacji tam.
  Od 4.3.0.2 lista wydań, nie `releases/latest`: w repo są też wydania weryfikatora (`weryfikator-v…`) — liczą się tylko znaczniki `v<numer>`.
- Podpis aktualizacji (`PodpiszPdf.Core/PodpisAktualizacji.cs`): ECDSA P-256 nad „wersja + plik + SHA-256”; program
  ma wbudowane klucze publiczne (główny + zapasowy offline) i bez ważnego podpisu nie instaluje aktualizacji.
  Klucz prywatny główny tylko w sekrecie środowiska `wydanie` — nigdy w repozytorium ani w rozmowie.
- Menu Windows 11: pakiet `pakiet/AppxManifest.xml` (sparse, podpis sekretem `CERTYFIKAT_PFX`, CN=PodpisPdf) osadzany
  w programie, rejestrowany automatycznie przy starcie z zewnętrzną lokalizacją = folder programu; serwer COM `-Embedding` (`SerwerMenu.cs`). Okno WinUI **nie może** mieć tożsamości pakietu (nie znajduje
  wtedy zasobów) — dlatego `app.manifest` nie ma elementu `<msix>`, a serwer menu uruchamia program przez Eksplorator.
- Bez PublishTrimmed: przycinanie zepsuło zwykły start (XAML parsing failed). CI testuje zwykły start, nie tylko `--sprawdz`.
- PDFium wywoływane bezpośrednio (`DokumentPdf.Pdfium`), na jednym wątku; biblioteka natywna z pakietów `bblanchon.PDFium.Win32` (pdfium.dll) i `bblanchon.PDFium.Linux` (libpdfium.so, testy).

## Wizualizacja podpisu

Motywy (`MotywWizualizacji`, wybór w ustawieniach „Wygląd podpisu”) różnią się tylko wyglądem, treść jest ta sama
(data zawsze „Data: dd.MM.yyyy, HH:mm (UTC±hh:mm)”): Klasyczny (opis niżej), Hierarchia (data 7 pt szara, stanowisko
9 pt czarne), Linia (jak Hierarchia + pionowa kreska przy logo), Akcent (nazwisko granatowe),
DataPodKreska (data 6,5 pt pod poziomą kreską), Pieczatka (stanowisko 8 pt ciemnoszare nad imieniem i nazwiskiem, tekst wyśrodkowany, bez logo — nawet gdy ustawione). Nagłówek we wszystkich motywach: „PODPISANO ELEKTRONICZNIE”
6,5 pt szary, z rozstrzeleniem.
Klasyczny: Arial (z `C:\Windows\Fonts`, zastępczo wbudowana Liberation Sans): imię i nazwisko 11 pt, data 8 pt czarna,
stanowisko 7–9 pt. Rozmiar prostokąta wynika z treści (`Wizualizacja.Rozmiar(dane)`, bez stałego 85 × 25 mm);
na podglądzie można go narysować w innym rozmiarze — rozmiar to wielkość imienia i nazwiska (7–33 pt, skokami 0,5 pt,
`Wizualizacja.ZaokraglijSkale`), reszta skaluje się proporcjonalnie (`MiejscePodpisu.Skala` = pt / 11). Bez ramki, przezroczyste tło. Kolejność: nagłówek „PODPISANO ELEKTRONICZNIE”,
imię i nazwisko (zawsze pogrubione), stanowisko (Enter = podział wiersza), data bez sekund. Logo po lewej,
wyrównane do góry i dołu bloku tekstu; SVG/PDF zostają wektorowe, PNG/JPG w oryginalnej rozdzielczości.
Zmiany wyglądu sprawdzaj na wyrenderowanym podglądzie (np. `pdftoppm`) przed wypchnięciem.
