# PodpiszPdf — informacje o aplikacji i historia

Stan na grudzień 2026 (wersja 4.3.0.2). Dokument zbiera w jednym miejscu: czym jest aplikacja, jak jest zbudowana
i wydawana, jak nad nią pracujemy, historię wersji z przyczynami poprawek oraz wnioski. Szczegóły techniczne
dla kolejnych sesji pracy są w [`CLAUDE.md`](../CLAUDE.md), wymagania w [`SPECYFIKACJA.md`](SPECYFIKACJA.md).

Do wersji 3.1.0.x program nazywał się **PodpisPdf**, od 3.2.0.0 — **PodpiszPdf** (także repozytorium).

---

## 1. Informacje o aplikacji

### Do czego służy

PodpiszPdf składa **kwalifikowany podpis elektroniczny** pod dokumentami PDF w formacie **PAdES Baseline B-T**
(podpis ze znacznikiem czasu, opcjonalnie B-LT z danymi OCSP/CRL) z **widoczną wizualizacją** na stronie.
Typowe zastosowanie: podpisywanie wniosków i pism w urzędzie — wybór pliku, certyfikatu, wskazanie miejsca
podpisu na podglądzie, PIN karty, gotowe. Podpisany plik domyślnie zastępuje oryginał (podpis dopisany
przyrostowo, wcześniejsze podpisy pozostają ważne); opcjonalnie zapis obok z przyrostkiem `_podpisany`.

Aplikacja sama nie czyni podpisu kwalifikowanym — jest nim, gdy klucz leży na kwalifikowanym urządzeniu
(karta Certum, KIR, SimplySign itp.), a certyfikat ma deklarację QcCompliance. Program to rozpoznaje
(znaczek „Kwalifikowany”) i ostrzega przed podpisem certyfikatem niekwalifikowanym.

### Środowisko

To aplikacja **na komputer** — nie ma własnych serwerów, bazy danych ani usługi. Korzysta z:

| Element | Adres / miejsce | Do czego |
|---|---|---|
| Serwer znacznika czasu (TSA) | domyślnie `http://time.certum.pl` (zmienny w ustawieniach; płatne TSA z loginem tylko przez `https://`) | znacznik czasu w każdym podpisie, czas na wizualizacji |
| OCSP/CRL wystawcy certyfikatu | z certyfikatu | tylko przy PAdES B-LT |
| GitHub Releases | `https://github.com/Orinoko357/PodpiszPdf/releases` (repozytorium publiczne) | instalatory i aktualizacje |
| GitHub Actions | przebieg `Build` (`.github/workflows/build.yml`), maszyny windows-latest, macos-latest, ubuntu-latest | budowa, testy, wydania |
| Środowisko GitHub `wydanie` | sekrety `KLUCZ_AKTUALIZACJI`; sekret repozytorium `CERTYFIKAT_PFX` | podpis aktualizacji, podpis pakietu menu Windows 11 |

Na komputerze użytkownika:

- **Windows 10 (1809+) / 11, 64-bit** — instalator `PodpiszPdf.msi` dla całego komputera (Program Files),
  ustawienia w `%APPDATA%\PodpiszPdf\config.json`, kopia logo obok. Certyfikaty z osobistego magazynu Windows
  (karty i SimplySign widoczne przez sterowniki producentów).
- **macOS 14+** (od 4.3) — obraz `PodpiszPdf-macOS-AppleSilicon.dmg` albo `-Intel.dmg`, ustawienia
  w `~/Library/Application Support/PodpiszPdf`, hasło TSA w pęku kluczy. Karta przez bibliotekę PKCS#11
  z oprogramowania karty (np. proCertum CardManager, OpenSC).

### Technologia

| Warstwa | Technologia |
|---|---|
| Logika podpisu (`src/PodpiszPdf.Core`, .NET 8) | iText 9.3 + BouncyCastle (PAdES), PDFium 157 (podgląd stron, pakiety bblanchon.PDFium), Pkcs11Interop (karta w macOS), czcionka Arial z systemu / wbudowana Liberation Sans |
| Windows (`src/PodpiszPdf`, .NET 10) | WinUI 3 (Windows App SDK 1.8, bez pakietu MSIX), H.NotifyIcon (zasobnik), CommunityToolkit; instalator WiX 5 (`instalator/PodpiszPdf.wxs`); pakiet „sparse MSIX” menu Windows 11 (`pakiet/`) z serwerem COM |
| macOS (`src/PodpiszPdf.Mac`, .NET 10) | Avalonia 11.3 (Fluent), paczka `.app` i DMG (`instalator/macos`), podpis ad hoc |
| Testy (`tests/PodpiszPdf.Tests`) | xUnit, certyfikaty testowe RSA/ECDSA, lokalny serwer TSA, SoftHSM2 jako karta PKCS#11 |
| Narzędzia (`tools/`) | `PodpisTestowy` (podpis certyfikatem z PFX do weryfikacji formatu), `ikona` (generator ikony) |

### Role

- **Użytkownik (podpisujący)** — jedyna rola w programie: podpisuje, ustawia wygląd podpisu, logo, stanowisko,
  serwer TSA. Nie ma kont ani uprawnień w samym programie; dostęp do podpisu chroni karta i jej PIN.
- **Administrator komputera** — instalacja i aktualizacja MSI (dla całego komputera, zgoda UAC).
- **Właściciel repozytorium** (Orinoko357) — sekrety, zmiany przez PR, scalanie do `main`.
- **CI (GitHub Actions)** — buduje, testuje i publikuje wydania; jako jedyny ma dostęp do klucza podpisu aktualizacji.

### Ekrany

Windows (jedno okno z ramką stron):

- **Strona główna** — karta dokumentu (przeciągnij plik / wybierz, miniatura, liczba stron), lista certyfikatów
  (kwalifikowany / niekwalifikowany, wystawca, ważność), pasek aktualizacji, informacja o formacie i TSA,
  przyciski *Ustawienia* i *Podpisz…*.
- **Podgląd** — wszystkie strony z miniaturami, powiększenie; kliknięcie umieszcza podpis, przeciągnięcie
  rysuje go w innym rozmiarze, podpis można przesuwać, 8 uchwytów zmienia rozmiar z zachowaniem proporcji
  (rozmiar opisany jako wielkość imienia i nazwiska, 7–33 pt).
- **Ustawienia** — *Wizualizacja* (podgląd, motyw, stanowisko, logo, położenie domyślne), *Znacznik czasu*
  (adres, login, hasło, test, PAdES B-LT), *Program* (autostart, zasobnik, minimalizacja po podpisie,
  przyrostek pliku, menu kontekstowe, menu Windows 11, aplikacja domyślna, działanie po otwarciu PDF),
  *Informacje* (wersja, aktualizacje, licencja).
- **Okno „Podpisz / Przeglądaj”** — gdy PodpiszPdf jest domyślną aplikacją do PDF.
- **Ikona w zasobniku** (prawy przycisk) — *Otwórz*, *Podpisz plik PDF…*, *Ustawienia…*,
  *Ustaw jako domyślną aplikację do PDF…*, *Zakończ*.
- **Menu kontekstowe plików PDF** — „Podpisz w PodpiszPdf” (klasyczne i nowe menu Windows 11).

macOS: te same strony (główna, podgląd, ustawienia z dodatkową sekcją *Karta*) oraz okno PIN-u;
menu programu *Ustawienia…* (⌘,), *Plik → Otwórz PDF…* (⌘O); „Otwórz za pomocą → PodpiszPdf” w Finderze.

Wizualizacja podpisu: nagłówek „PODPISANO ELEKTRONICZNIE”, imię i nazwisko (pogrubione), stanowisko,
„Data: dd.MM.yyyy, HH:mm (UTC±hh:mm)”, opcjonalne logo; sześć motywów: Klasyczny, Czytelna hierarchia,
Linia oddzielająca logo, Akcent kolorystyczny, Data pod kreską, Pieczątka (bez logo).

### Bezpieczeństwo

- **Klucz prywatny nie opuszcza karty.** W Windows PIN wpisuje się w oknie sterownika karty (program go nie widzi).
  W macOS PIN wpisuje się w oknie programu i trafia tylko do biblioteki PKCS#11 karty — nie jest zapisywany,
  po podpisie program wylogowuje się z karty; przed ostatnią próbą ostrzega przed blokadą.
- **Hasło TSA** zaszyfrowane DPAPI (Windows) lub w pęku kluczy (macOS); login wymaga `https://`.
- **Aktualizacje podpisane niezależnie od GitHuba** — ECDSA P-256 nad „wersja + plik + SHA-256”
  (`PodpisAktualizacji.cs`), dwa wbudowane klucze publiczne (główny i zapasowy offline). Bez ważnego podpisu
  i zgodnej sumy SHA-256 program nie instaluje aktualizacji; plik jest blokowany przed odczytem do czasu
  uruchomienia msiexec. Klucz prywatny jest tylko w sekrecie środowiska `wydanie` (nigdy w repozytorium
  ani w rozmowie).
- **Logo SVG** nie pobiera zasobów z sieci ani z udziałów (ochrona przed wyciekiem skrótu hasła NTLM).
- **Sprawdzanie dokumentu przed podpisem**: certyfikacja „bez zmian” (DocMDP P=1), ograniczenia autora
  (hasło właściciela), uszkodzona tabela xref, PDF/A-1 — z czytelnymi komunikatami zamiast uszkodzenia podpisów.
- **Ważność certyfikatu** sprawdzana w chwili podpisu (program działa tygodniami w zasobniku).
- Pakiet menu Windows 11 podpisany certyfikatem `CN=PodpisPdf` dodawanym przez instalator do „Zaufanych osób”
  (do czasu certyfikatu Certum do podpisu kodu); wersja dla macOS bez podpisu Apple Developer ID.
- Pełny audyt z października 2026 i stan napraw: [`AUDYT-2026-10.md`](AUDYT-2026-10.md).

### Sposób aktualizacji

- **Windows**: program raz na dobę (i co 6 godzin w zasobniku) czyta listę wydań repozytorium
  `Orinoko357/PodpiszPdf` i wybiera najwyższą wersję ze znacznikiem `v<numer>` (pomija stare wydania weryfikatora
  `weryfikator-v…`, robocze i przedpremierowe). Pasek *Dostępna nowa wersja* → *Zaktualizuj teraz*: pobranie
  `PodpiszPdf.msi`, sprawdzenie podpisu `.sig` i sumy `.sha256`, instalacja (UAC), ponowne uruchomienie z kodem
  wyniku msiexec. Ręcznie: *Ustawienia → Informacje → Sprawdź teraz*.
- **macOS**: to samo sprawdzanie; program pokazuje odnośnik do obrazu DMG dla swojego procesora (bez samoczynnej
  instalacji).
- **Ważne:** wersje do 4.3.0.0 szukały aktualizacji w osobnym repozytorium `PodpiszPdf-wydania`, które nie jest
  już dostępne, a 4.3.0.1 korzystała z `releases/latest`, które mogło wskazać wydanie weryfikatora. Z tych wersji
  trzeba **raz zainstalować ręcznie** 4.3.0.2 lub nowszą; dalej aktualizacje działają same.

---

## 2. Sposób pracy

### Gałęzie

| Gałąź | Rola |
|---|---|
| `main` | gałąź główna; zmiany trafiają przez pull request i scalenie |
| `sophie-work-in-progress` | gałąź robocza (od 29.12.2026); z niej idą pull requesty do `main` |
| `zrzuty-ekranu` | nie jest gałęzią pracy — przebieg `Build` tworzy ją od nowa po każdym wypchnięciu (zrzuty ekranu programu dla Windows w obu motywach) |

Porządki 29.12.2026: wszystko scalono do `main`, a pozostałe gałęzie usunięto: `claude/work-in-progress` (`fdd6dcc`),
`claude/new-session-sznvwc` (`86ef15d`), `zrzuty-weryfikator` (`fb0d520`) i ówczesną `zrzuty-ekranu` (`122eb82`);
odtworzenie: `git push origin <SHA>:refs/heads/<gałąź>`.
Weryfikator ma od 28.12.2026 własne repozytorium [`Orinoko357/weryfikator`](https://github.com/Orinoko357/weryfikator);
jego stare wydania `weryfikator-v1.0.0.0`–`v1.2.0.0` zostały w wydaniach PodpiszPdf (program je pomija).

### Wersje

- Jeden numer dla obu systemów: `<Version>` w `src/PodpiszPdf/PodpiszPdf.csproj` (wersja dla macOS czyta go
  z tego pliku). Każda zmiana programu = nowa wersja (ostatnia liczba +1; większa funkcja — wyższy numer).
  Zmiany tylko w dokumentacji nie podbijają wersji.
- Wersja MSI ma trzy liczby: `X.Y.(Z·1000+W)` (Windows porównuje tylko trzy pierwsze części).
- Znacznik `v<wersja>` i wydanie tworzy CI (zadanie `wydanie`), gdy wersja z projektu nie ma jeszcze znacznika —
  wypychanie znaczników z sesji bywa zablokowane.

### Kontrole przed wysłaniem zmian

1. `dotnet test tests/PodpiszPdf.Tests` (Linux/Windows/macOS; testy karty wymagają SoftHSM2).
2. Wersja dla macOS lokalnie: `dotnet build src/PodpiszPdf.Mac -p:Net8=true` i zrzuty bez okna
   (`--zrzuty <folder>`) — obejrzeć przed wypchnięciem. Zmiany wyglądu podpisu sprawdzać na wyrenderowanym
   podglądzie.
3. WinUI kompiluje się tylko na Windows — sprawdza to CI.
4. Po wypchnięciu przebieg `Build`:
   - **Windows**: testy, pakiet menu Windows 11, publikacja, `--sprawdz` (próbny podpis w gotowym exe), zwykły
     start (także z zainstalowanym Windows App Runtime), zrzuty ekranu, instalator MSI, test instalatora
     (aktualizacja z ostatniego wydania, start, menu, certyfikat, otwarcie PDF, odinstalowanie), suma SHA-256;
   - **macOS**: testy z SoftHSM, `.app` i DMG dla Apple Silicon i Intela, `--sprawdz` i `--zrzuty` z zamontowanego
     obrazu;
   - **wydanie**: podpis aktualizacji, wydanie z MSI, DMG i sumami, kontrola, że jest to najnowsze wydanie
     PodpiszPdf z kompletem plików.
5. Po wydaniu: sprawdzenie, że wydanie istnieje i ma `PodpiszPdf.msi`; link dla użytkownika.

---

## 3. Historia wersji

Repozytorium nie ma pliku `CHANGELOG.md` — historia poniżej powstała z gita, wydań GitHub i rozmów w sesjach.
Numery PR: **#1** (PodpisPdf 3.0, scalony 10.10.2026), **#2** (PodpisPdf 3.1, scalony 11.10.2026),
**#3** (ten dokument wraz z wersjami 3.1.0.4–4.3.0.2, które wcześniej były wydawane prosto z gałęzi roboczej).
Wersje bez osobnego PR są oznaczone gałęzią i commitem.

### 1.x — pierwsza aplikacja (WinForms), 10.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 1.0.0.0 | Podpis PAdES B-T z wizualizacją (WinForms + iText 9); podgląd stron z wyborem miejsca; logo SVG/PDF/PNG/JPG; zasobnik i menu kontekstowe | #1 (`f70ba22`, `02b38ed`) |
| 1.0.0.1–1.0.0.4 | Logo wektorowe, kopia logo w ustawieniach, wydania z GitHub Actions, autostart z kopii w AppData, wizualizacja 85 × 25 mm, szybszy start | #1 |
| 1.5.0.0 / 1.5.0.1 | Rysowanie podpisu na podglądzie w wybranym rozmiarze; ikona Fluent 2 | #1 |

Poprawki w tym okresie:

- **Zgłoszenie:** wizualizacja z długim stanowiskiem zmniejszała cały tekst. **Przyczyna:** dopasowanie całego
  bloku do stałego prostokąta. **Naprawa:** zawijanie stanowiska, ręczny podział Enterem (`03f8242`, `918fbdf`). PR #1.
- **Zgłoszenie:** sporadyczne błędy wizualizacji przy równoległym podglądzie i podpisie. **Przyczyna:** wspólny
  obiekt czcionki iText między wątkami. **Naprawa:** nowa czcionka dla każdego dokumentu (`63fb698`). PR #1.

### 2.x — WinUI 3, 10.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 2.0.0.0 | Interfejs WinUI 3 (Windows App SDK, .NET 10), Fluent 2, tryb ciemny | #1 (`ab40375`) |
| 2.0.0.1 | PDFium na jednym stałym wątku | #1 (`709314d`) |

- **Zgłoszenie:** sporadyczne awarie podglądu. **Przyczyna:** PDFium nie jest bezpieczny wątkowo, wywołania
  z różnych wątków. **Naprawa:** wszystkie wywołania na jednym wątku (`709314d`). PR #1.

### 3.0 — integracja z Windows, 10.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 3.0.0.0 | Aplikacja domyślna dla PDF (okno Podpisz/Przeglądaj), automatyczne aktualizacje, menu kontekstowe Windows 11 (sparse MSIX + COM) | #1 (`7cee72f`) |
| 3.0.0.1 | Wydanie z podpisanym pakietem menu i w repozytorium aktualizacji | #1 |
| 3.0.0.2 | Mniejszy exe (bez modułów AI/ML/widżetów), samotest `--sprawdz` | #1 |
| 3.0.0.3 | Bez przycinania kodu | PR #2 (`deb6513`) |
| 3.0.0.4 | Naprawa startu jednego pliku exe | PR #2 (`2a9480e`) |

- **Zgłoszenie:** pozycja w menu Windows 11 uruchamiała okno bez zasobów. **Przyczyna:** okno WinUI z tożsamością
  pakietu nie znajduje zasobów. **Naprawa:** okno bez tożsamości, plik przekazywany przez Eksplorator i potok
  (`9360edb`). PR #1.
- **Zgłoszenie:** awarie 0xC0000005 przy zamykaniu dokumentu w podglądzie. **Przyczyna:** warstwa Docnet przekazywała
  PDFium tymczasową strukturę formularza, zwalnianą przed końcem pracy. **Naprawa:** bezpośrednie wywołania PDFium
  z trwałą strukturą (`1f0b918`). PR #1.
- **Zgłoszenie:** „XAML parsing failed” przy starcie u użytkowników. **Przyczyna:** przycinanie kodu (PublishTrimmed)
  usuwało typy XAML, a w trybie „jeden plik exe” WinUI nie znajdowało zasobów. **Naprawa:** bez przycinania
  (`deb6513`), potem katalog bazowy środowiska (`2a9480e`), ostatecznie instalator MSI zamiast jednego pliku (3.1).
  PR #2. Od tej pory CI testuje zwykły start, nie tylko `--sprawdz`.

### 3.1 — instalator MSI, 10–12.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 3.1.0.0 | Instalator MSI dla całego komputera | PR #2 (`730353c`) |
| 3.1.0.1 | Test aktualizacji przez MSI i szybkiego wydania | PR #2 |
| 3.1.0.2 | Wizualizacja Arialem, rozmiar wynikający z treści | PR #2 (`d561b6a`) |
| 3.1.0.3 | Opcja „Minimalizuj po podpisaniu” | PR #2 (`631ea47`) |
| 3.1.0.4 | Podpis aktualizacji niezależny od GitHuba (audyt S1, etap 1) | PR #2 (`952a22a`) |

- **Zgłoszenie:** „Miało się wydawać szybciej.” **Przyczyna:** wydanie budowało instalator drugi raz.
  **Naprawa:** wydanie z gotowego, przetestowanego artefaktu, automatycznie po udanym Build (`18aeacb`, `22ab892`). PR #2.
- **Zgłoszenie:** test instalatora w CI przerywany błędem 403. **Przyczyna:** limit zapytań API bez logowania
  na wspólnym adresie runnera. **Naprawa:** zapytania z tokenem (`e77b179`). PR #2.
- **Zgłoszenie:** audyt bezpieczeństwa (S1). **Przyczyna:** aktualizacja ufała tylko sumie z tego samego wydania.
  **Naprawa:** podpis ECDSA kluczem spoza repozytorium, weryfikowany w programie (`952a22a`). PR #2.

### 3.2 — poprawki z audytu, nowa nazwa, 11.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 3.2.0.0 | Nowa nazwa **PodpiszPdf**; PDFium 157 z pakietów bblanchon (zamiast Docnet/PDFium 110); poprawki audytu C1–C10, A2–A10, A12, A13, S4–S7, S9, S10 | #3 (`e9e69ef`, `e627e9e`, `f8633ea`, `a9756ab`) |
| 3.2.0.1 | Podpisany plik domyślnie zastępuje oryginał (przyrostek opcjonalny) | #3 (`807903e`) |

Poprawki z audytu (szczegóły w `AUDYT-2026-10.md`), wszystkie w PR #3:

- **C1/C2** PDF/A z logo PNG/JPG lub przezroczystym — logo na białym tle / komunikat zamiast nieważnego PDF/A.
- **C3** jeden wadliwy certyfikat blokował całą listę — pomijany pojedynczo.
- **C4** dokument certyfikowany „bez zmian” — czytelny komunikat zamiast unieważnienia certyfikacji.
- **C5** uszkodzona tabela xref — podpis naprawionej kopii (bez wcześniejszych podpisów) lub komunikat.
- **C6/C7** logo PDF znikało / z obróconą stroną było przycinane — poprawne odczytanie zasobów i obrotu.
- **C8** CropBox większy niż MediaBox — położenie liczone z części wspólnej (tak jak PDFium).
- **C9** znaki spoza Ariala znikały z nazwiska — błąd z listą znaków.
- **C10** PDF z samym hasłem właściciela — komunikat o ograniczeniach autora.
- **S4** przestarzały PDFium 110 — PDFium 157. **S5** logo SVG pobierało zasoby z zewnątrz — zablokowane.
  **S6** hasło TSA po HTTP — wymóg HTTPS. **S7** podmiana instalatora przed uruchomieniem — blokada pliku
  i ponowna suma. **S9** ważność certyfikatu sprawdzana przy podpisie.
- **A2–A6, A8–A10, A12, A13** ustawienia nadpisywane starszymi, kilka plików naraz, dwa podpisy naraz, nieudana
  aktualizacja zostawiała bez programu, ślady po odinstalowaniu i inne — poprawione w aplikacji i instalatorze.
  **A7** (podwójne wydanie tej samej wersji) i **S10** (nazwa gałęzi w skrypcie CI) — poprawione w CI.
  Nie naprawione: S1 etap 2, S2, S3, S8, A1 (pominięte — jedna instalacja), A11, podpis na stronach obróconych.

### 4.0–4.2 — wygląd podpisu i podgląd, 11–12.10.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 4.0.0.0 | Motywy wizualizacji (Klasyczny, Hierarchia, Linia, Akcent, Data pod kreską); „Ustawienia…” w menu zasobnika | #3 (`96e2ae6`) |
| 4.0.0.1 | Nagłówek „PODPISANO ELEKTRONICZNIE” we wszystkich motywach | #3 (`98fb9ac`) |
| 4.0.0.2 | Ta sama treść daty („Data: …”) we wszystkich motywach; rozmiar jako wielkość imienia i nazwiska | #3 (`4937c08`) |
| 4.1.0.0 / 4.1.0.1 | Motyw „Pieczątka”; zwarta pieczątka bez logo | #3 (`d3c31b1`, `e262f73`) |
| 4.1.0.2–4.1.0.4 | Próba ograniczenia tłumaczeń WinUI do pl/en — wycofana | #3 (`7022c0a`, `fafc9e8`, `65116a7`) |
| 4.2.0.0 | Jeden tryb wskazywania podpisu, 8 uchwytów, zawsze 11 pt na start | #3 (`b9f9f9f`) |

- **Zgłoszenie:** „Czy folder z aplikacją musi mieć 446 obiektów?” — usunięcie tłumaczeń innych niż pl/en.
  **Skutek:** po aktualizacji program nie startował („ClassFactory cannot supply requested class”). **Przyczyna:**
  WinUI wymaga swoich plików `.mui` przy `Application.Start`. **Naprawa:** wycofanie zmiany (4.1.0.4); CI pokazuje
  teraz dziennik zdarzeń .NET przy błędzie startu (`fafc9e8`). PR #3.
- **Zgłoszenie:** „ŚLĄSKIEGO” wpisane z klawiatury pokazywało się jako „śLĄSKIEGO”. **Przyczyna:** stan klawiatury
  w uruchomionym programie (wklejony tekst był poprawny). **Naprawa:** ponowne uruchomienie programu — bez zmian w kodzie.
- **Zgłoszenie:** dwie zakładki przy podpisie („kliknij” / „narysuj”) niepotrzebnie się różnią. **Naprawa:** jeden
  tryb, 8 uchwytów, przesuwanie, zawsze 11 pt na start (`b9f9f9f`). PR #3.

### 4.3 — macOS, 18.10–2.12.2026

| Wersja | Zmiany | PR / commit |
|---|---|---|
| 4.3.0.0 | **PodpiszPdf dla macOS** (Avalonia), karta przez PKCS#11 z PIN-em w oknie programu, hasło TSA w pęku kluczy, otwieranie z Findera; obrazy DMG w wydaniu | #3 (`be57320` … `4abbac3`) |
| 4.3.0.1 | „Ustaw jako domyślną aplikację do PDF…” w menu ikony w zasobniku; aktualizacje z wydań głównego repozytorium | #3 (`bea6f33`, `9fa18cd`) |
| 4.3.0.2 | Aktualizacje z listy wydań z pominięciem wydań weryfikatora | #3 (`26b2c36`) |

- **Zgłoszenie (CI macOS):** testy padały — „This platform does not support loading with EphemeralKeySet”.
  **Przyczyna:** macOS nie obsługuje kluczy tylko w pamięci. **Naprawa:** tymczasowy pęk kluczy w macOS
  (`KluczeTymczasowe`, `e051179`), klucze testowe eksportowalne (`4304bb9`). PR #3.
- **Zgłoszenie (CI macOS):** proces testów kończył się awarią po wszystkich testach. **Przyczyna:** wielokrotne
  wczytywanie i zwalnianie biblioteki PKCS#11 (C_Initialize/C_Finalize, dlclose) — źle znoszą to SoftHSM
  i wiele sterowników kart. **Naprawa:** biblioteka wczytywana raz na cały czas pracy programu (`4abbac3`);
  zapobiegawczo praca nad PDF na wątkach z dużym stosem (macOS daje 512 KB, `23d961b`). PR #3.
- **Zgłoszenie:** test instalatora w CI nie pobierał poprzedniego wydania (404). **Przyczyna:** repozytorium
  `PodpiszPdf-wydania` przestało być dostępne. **Naprawa:** na życzenie użytkownika aktualizacje z wydań
  głównego, publicznego repozytorium; CI bez kopii w repozytorium wydań (`9fa18cd`). PR #3.
- **Zgłoszenie:** „Gdy klikam sprawdź aktualizacje, to mi wywala, że nie ma żadnej aktualizacji” (dwukrotnie).
  **Przyczyny:** (1) wersje ≤ 4.3.0.0 pytały niedostępne repozytorium, a błąd 404 traktowały jak „brak wydań”;
  (2) w repozytorium są też wydania `weryfikator-v…` — gdy któreś było najnowsze, `releases/latest` nie wskazywało
  PodpiszPdf. **Naprawa:** lista wydań i najwyższy znacznik `v<numer>` (bez roboczych i przedpremierowych),
  niedostępne repozytorium zgłaszane jako błąd, to samo w wersji dla macOS i w CI (`26b2c36`). Z wersji
  ≤ 4.3.0.1 jednorazowa ręczna instalacja 4.3.0.2. PR #3.

### Weryfikator w osobnym repozytorium, 28.12.2026

- Weryfikator (narzędzie do sprawdzania podpisów, wcześniej rozwijane na gałęzi `weryfikator` tego repozytorium)
  przeniesiono z historią do własnego repozytorium [`Orinoko357/weryfikator`](https://github.com/Orinoko357/weryfikator);
  tam powstają jego kolejne wersje i wydania. Gałąź `weryfikator` usunięto z PodpiszPdf.
- Stare wydania `weryfikator-v1.0.0.0`–`v1.2.0.0` zostały w wydaniach PodpiszPdf; program je pomija (filtr
  znacznika `v<numer>` z 4.3.0.2), więc nie wpływają na aktualizacje. Bez zmian w kodzie i bez nowej wersji.

---

## 4. Wnioski

1. **Testować to, co dostaje użytkownik.** `--sprawdz` nie wykrył błędów startu WinUI — dopiero test zwykłego
   startu i instalatora (także z Windows App Runtime w systemie) je wyłapał. Każda optymalizacja rozmiaru
   (przycinanie, jeden plik, usuwanie tłumaczeń) psuła start i została wycofana.
2. **Aktualizacja to osobna funkcja do testowania.** Zmiana źródła aktualizacji (repozytorium wydań → główne
   repozytorium, `releases/latest` → lista) odcina wcześniejsze wersje — trzeba to zakomunikować i przewidzieć
   ręczną instalację. Błędy sieci nie mogą wyglądać jak „masz najnowszą wersję”. Wydania innego programu
   w tym samym repozytorium (weryfikator do 28.12.2026; jego stare wydania wciąż tu są) wymagają filtrowania
   wydań po znaczniku.
3. **Bezpieczeństwo przez niezależny podpis.** Podpis ECDSA aktualizacji kluczem spoza repozytorium chroni nawet
   przy przejętym koncie GitHub; klucz zapasowy offline pozwala go wymienić.
4. **Biblioteki natywne mają własne zasady:** PDFium tylko z jednego wątku i z trwałymi strukturami; PKCS#11
   wczytane raz; w macOS mały stos wątków i brak kluczy tylko w pamięci.
5. **Wygląd sprawdzać na obrazie.** Zmiany wizualizacji i interfejsu weryfikowane na wyrenderowanych zrzutach
   (CI: `zrzuty-ekranu`, macOS: `--zrzuty`), nie tylko w kodzie.
6. **Gałąź główna powinna nadążać.** Wydania 3.1.0.4–4.3.0.2 powstawały z gałęzi roboczej, a `main` stało na 3.1 —
   od grudnia 2026 zmiany trafiają do `main` przez PR, gałąź robocza jest po scaleniu wyrównywana do `main`.
7. **Otwarte sprawy:** podpis kodu certyfikatem Certum (zastąpienie `CN=PodpisPdf`, Authenticode MSI), podpis
   Apple Developer ID i notaryzacja dla macOS, zatwierdzanie wydań w środowisku `wydanie` i sekrety w CI
   (audyt S2, S3), podpis na stronach obróconych, test z prawdziwą kartą na macOS (`TESTY.md`, punkt 7).

### Dokumenty w repozytorium

| Plik | Zawartość |
|---|---|
| [`README.md`](../README.md) | opis programu dla użytkownika: instalacja, użycie, ustawienia, macOS, budowanie, wydania, licencje |
| [`CLAUDE.md`](../CLAUDE.md) | wskazówki dla sesji Claude Code: zasady wydań, budowanie, CI, macOS, integracja z Windows, wizualizacja |
| [`docs/SPECYFIKACJA.md`](SPECYFIKACJA.md) | wymagania: zakres, przebieg podpisu, certyfikaty, wizualizacja, ustawienia |
| [`docs/TESTY.md`](TESTY.md) | lista testów ręcznych z prawdziwą kartą (Windows i macOS) i weryfikacja podpisu |
| [`docs/AUDYT-2026-10.md`](AUDYT-2026-10.md) | audyt błędów i bezpieczeństwa z października 2026 i stan napraw |
| `docs/podpiszpdf-informacje-i-historia.md` | ten dokument |
| [`LICENSE`](../LICENSE) | GNU AGPL-3.0 |
| `src/PodpiszPdf.Core/Zasoby/LiberationSans-LICENSE.txt` | licencja czcionki Liberation Sans (SIL OFL 1.1) |
| `.github/workflows/build.yml` | CI: budowa, testy, instalator, macOS, wydanie (komentarze opisują każdy krok) |
| `instalator/PodpiszPdf.wxs`, `instalator/macos/` | instalator MSI (WiX 5), `Info.plist` i skrypt paczki `.app`/DMG |
| `pakiet/AppxManifest.xml` | pakiet menu kontekstowego Windows 11 |
