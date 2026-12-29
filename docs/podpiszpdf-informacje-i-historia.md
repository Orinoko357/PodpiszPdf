# PodpiszPdf — informacje o aplikacji i historia

Stan na grudzień 2026 (wersja 4.3.0.2). **To jedyny plik opisujący projekt** — ten sam w repozytorium na GitHubie
i w notatkach lokalnych zespołu; aktualizujemy go przy każdej zmianie. Zbiera w jednym miejscu: czym jest aplikacja,
jak jest zbudowana i wydawana, jak nad nią pracujemy, historię wersji z przyczynami poprawek, wnioski, instrukcję
dla użytkownika, specyfikację, audyt z października 2026 i listę testów z prawdziwą kartą. Od 29.12.2026 zastępuje
dawne pliki `docs/SPECYFIKACJA.md`, `docs/AUDYT-2026-10.md`, `docs/TESTY.md` i opis z `README.md` (README jest teraz
krótką wizytówką). Instrukcja pracy dla sesji Claude Code jest w [`CLAUDE.md`](../CLAUDE.md); przy rozbieżności
z tym dokumentem ważniejsze są kod i `CLAUDE.md`, a dokument trzeba poprawić.

Do wersji 3.1.0.x program nazywał się **PodpisPdf**, od 3.2.0.0 — **PodpiszPdf** (także repozytorium).

---

## 1. Informacje o aplikacji

### Do czego służy

PodpiszPdf składa **kwalifikowany podpis elektroniczny** pod dokumentami PDF w formacie **PAdES Baseline B-T**
(podpis ze znacznikiem czasu, opcjonalnie B-LT z danymi OCSP/CRL) z **widoczną wizualizacją** na stronie.
Typowe zastosowanie: podpisywanie wniosków i pism w urzędzie — wybór pliku, certyfikatu, wskazanie miejsca
podpisu na podglądzie, PIN karty, gotowe (m.in. wnioski z SZUP z polem „Podpis kwalifikowany złożony poza systemem”). Podpisany plik domyślnie zastępuje oryginał (podpis dopisany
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
- Pełny audyt z października 2026 i stan napraw: [sekcja 7](#7-audyt-z-października-2026).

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

### Zasady

- **Projekt opisuje tylko ten plik; aktualizuj go przy każdej zmianie.** Kopia w repozytorium i kopia lokalna
  (notatki zespołu) mają być identyczne — po każdej zmianie aktualizujemy obie. Nie zakładamy osobnych plików
  z opisem, specyfikacją, audytem ani testami; `README.md` to tylko wizytówka, `CLAUDE.md` — instrukcja pracy.
- **Po każdej zmianie w kodzie agent prosi Carlę (audytorka kodu) o opinię i drobny audyt:** link do PR lub
  commita, zakres zmiany, wyniki testów. Uwagi przyjęte przez agenta są poprawiane i wysyłane ponownie; spór po
  drugim stanowisku rozstrzyga Mateusz.
- **Po zielonym świetle od Carli agent sam otwiera i scala PR do `main`,** bez osobnej zgody Mateusza. Bez
  zielonego światła PR zostaje otwarty. PR może być otwarty już przed audytem (link dla Carli); zielone światło
  dotyczy scalenia, nie wydania.
- Zmiany idą na gałąź roboczą `sophie-work-in-progress`, a do `main` tylko przez PR (zasada wyżej). Wydanie
  nowej wersji zatwierdza właściciel w środowisku `wydanie` — także wtedy, gdy `CLAUDE.md` każe wydawać po
  każdej zmianie programu bez pytania.

### Gałęzie

| Gałąź | Rola |
|---|---|
| `main` | gałąź główna; zmiany trafiają przez pull request i scalenie |
| `sophie-work-in-progress` | gałąź robocza (od 29.12.2026); z niej idą pull requesty do `main` |
| `zrzuty-ekranu` | nie jest gałęzią pracy — przebieg `Build` tworzy ją od nowa po każdym wypchnięciu (zrzuty ekranu programu dla Windows w obu motywach) |

Gałąź `zrzuty-ekranu` tworzy krok „Zrzuty ekranu na gałąź zrzuty-ekranu” w `build.yml` (`on: push` bez filtra
gałęzi): `git init -b zrzuty-ekranu` i `git push -f` przy każdym udanym budowaniu Windows z dowolnej gałęzi.
Po usunięciu wraca przy najbliższym wypchnięciu, a budowanie się przez to nie wyłoży. `build.yml` nie ma
`paths-ignore` ani odwołań do gałęzi Weryfikatora (zostały tylko komentarze o pomijaniu wydań `weryfikator-v…`).

Porządki 29.12.2026: wszystko scalono do `main`, a pozostałe gałęzie usunięto: `claude/work-in-progress` (`fdd6dcc`),
`claude/new-session-sznvwc` (`86ef15d`), `zrzuty-weryfikator` (`fb0d520`) i ówczesną `zrzuty-ekranu` (`122eb82`);
odtworzenie: `git push origin <SHA>:refs/heads/<gałąź>`. Pełne SHA usuniętych gałęzi:

| Gałąź | Ostatni commit | Uwagi |
|---|---|---|
| `claude/new-session-sznvwc` | `86ef15d6c4bd5a86448523beb8fe0a2f0a825e7e` | bez commitów spoza `main` |
| `claude/work-in-progress` | `fdd6dccdb0dca70b044824c60333beebd3551b31` | dawna gałąź robocza, scalona w PR #4 |
| `zrzuty-ekranu` | `122eb8247e7d5bdeb9baec97a69e1cfcbeecedb5` | same obrazki, nie scalane |
| `zrzuty-weryfikator` | `fb0d520c63286b443401b686c433952fea3d76ea` | same obrazki, nie scalane |
| `weryfikator` (usunięta 28.12.2026) | `be272125ff49cf480dfd4250a597895bcfb18bbd` | = wydanie `weryfikator-v1.2.0.0`, kod przeniesiony do repozytorium weryfikatora |

Gałęzie usuwa się zwykłym gitem (`git push origin --delete <gałąź>`); narzędzia GitHub MCP tego nie potrafią.
Token weryfikatora (`GITHUB_TOKEN_WERYFIKATOR`) nie ma prawa zapisu w tym repozytorium (błąd 403) — nie używać go tutaj.
Weryfikator ma od 28.12.2026 własne repozytorium [`Orinoko357/weryfikator`](https://github.com/Orinoko357/weryfikator);
jego stare wydania `weryfikator-v1.0.0.0`–`v1.2.0.0` zostały w wydaniach PodpiszPdf (program je pomija).

### Wersje

- Jeden numer dla obu systemów: `<Version>` w `src/PodpiszPdf/PodpiszPdf.csproj` (wersja dla macOS czyta go
  z tego pliku). Każda zmiana programu = nowa wersja (ostatnia liczba +1; większa funkcja — wyższy numer).
  Zmiany tylko w dokumentacji nie podbijają wersji.
- Wersja MSI ma trzy liczby: `X.Y.(Z·1000+W)` (Windows porównuje tylko trzy pierwsze części).
- Znacznik `v<wersja>` i wydanie tworzy CI (zadanie `wydanie`), gdy wersja z projektu nie ma jeszcze znacznika —
  wypychanie znaczników z sesji bywa zablokowane.

### Budowanie

Wymagane .NET 10 SDK (i .NET 8 dla testów) na Windows.

```
dotnet test tests/PodpiszPdf.Tests
dotnet publish src/PodpiszPdf -c Release -r win-x64 -p:Platform=x64 -o publish
```

Wynik: folder `publish` z programem (nie wymaga instalacji .NET ani Windows App SDK; Windows 10 1809+/11, 64-bit).
GitHub Actions buduje z niego instalator `PodpiszPdf.msi` (WiX 5, `instalator/PodpiszPdf.wxs`) przy każdym pushu
(artefakt **PodpiszPdf** w zakładce *Actions*). Publikacja pomija nieużywane moduły Windows App SDK (AI/ML, widżety).

macOS (Avalonia, .NET 10; kompiluje się też na Linuksie i Windows):

```
dotnet publish src/PodpiszPdf.Mac -c Release -r osx-arm64 -o publikacja   # albo osx-x64
instalator/macos/zbuduj-app.sh publikacja 4.3.0.0 PodpiszPdf.dmg            # tylko na macOS
```

GitHub Actions (zadanie `macos`) buduje oba obrazy DMG, uruchamia testy na macOS (z kartą programową SoftHSM)
i próbny podpis z zamontowanego obrazu.

Dodatkowo:

- Wersja dla macOS lokalnie (wystarczy .NET 8): `dotnet build src/PodpiszPdf.Mac -p:Net8=true`; zrzuty bez okna:
  `src/PodpiszPdf.Mac/bin/Debug/net8.0/PodpiszPdf --zrzuty <folder>`. Ustaw `AVALONIA_TELEMETRY_OPTOUT=1`
  (telemetria budowania Avalonii bywa blokowana przez proxy).
- Bez `PublishTrimmed`, bez trybu „jeden plik exe” i bez usuwania tłumaczeń WinUI — każda z tych optymalizacji
  psuła start programu (patrz historia 3.0 i 4.1).

### Struktura

| Katalog | Zawartość |
|---|---|
| `src/PodpiszPdf.Core` | Logika: wybór certyfikatów, podpis PAdES (iText 9 + BouncyCastle), wizualizacja, znacznik czasu, podgląd stron (PDFium), komunikaty błędów |
| `src/PodpiszPdf` | Interfejs WinUI 3 (Windows App SDK, .NET 10): strona główna, podgląd z wyborem miejsca, ustawienia, zasobnik, menu kontekstowe |
| `src/PodpiszPdf.Mac` | Interfejs dla macOS (Avalonia, .NET 10): te same strony, karta przez PKCS#11, PIN, pęk kluczy |
| `instalator/macos` | `Info.plist` i skrypt paczki `.app` + obraz DMG |
| `tests/PodpiszPdf.Tests` | Testy na certyfikatach testowych (RSA i ECDSA) z lokalnym serwerem znacznika czasu — bez karty i bez sieci; podpis przez PKCS#11 na karcie programowej SoftHSM2, gdy jest zainstalowana |
| `skrypty/` | `sprawdz-wydanie.sh`: kontrola przed wydaniem i po nim (sumy, podpis aktualizacji); test w `skrypty/testy/` |
| `tools/PodpisTestowy` | Narzędzie deweloperskie: podpis certyfikatem z pliku PFX do sprawdzenia formatu w Adobe/EU DSS |

Podpis próbny z certyfikatem testowym (wymaga dostępu do TSA):

```
dotnet run --project tools/PodpisTestowy -- utworz-pfx test.pfx haslo "Jan Kowalski"
dotnet run --project tools/PodpisTestowy -- podpisz wniosek.pdf test.pfx haslo
```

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
5. Po wydaniu: `skrypty/sprawdz-wydanie.sh po <wersja>` (komplet plików, sumy, podpis); link dla użytkownika.

### Wydania

Instalator `PodpiszPdf.msi` do pobrania jest w zakładce **Releases** repozytorium. Nowe wydanie powstaje automatycznie po udanym przebiegu *Build*,
gdy `<Version>` nie ma jeszcze znacznika `v<wersja>`; bierze gotowy, przetestowany instalator z tego przebiegu (bez ponownej
budowy). Dawny ręczny przebieg *Actions → Wydanie → Run workflow* opisany wcześniej w README już nie istnieje —
w repozytorium jest tylko `.github/workflows/build.yml`.

Numer wersji programu ustawia się w `src/PodpiszPdf/PodpiszPdf.csproj` (`<Version>`).

Wydanie powstaje w zadaniu `wydanie`, które czeka na zatwierdzenie w środowisku GitHub **`wydanie`**
(*Settings → Environments*, wymagany zatwierdzający: właściciel). Sekrety:

| Sekret | Gdzie | Do czego |
|---|---|---|
| `CERTYFIKAT_PFX` | repozytorium | Certyfikat CN=PodpisPdf (PFX w Base64; hasło zna właściciel, nie zapisujemy go w dokumentacji) do podpisu pakietu menu Windows 11. Bez niego wydanie nie zawiera pakietu menu. |
| `KLUCZ_AKTUALIZACJI` | środowisko `wydanie` | Klucz prywatny ECDSA P-256 (PEM) do podpisu aktualizacji. Klucz zapasowy — tylko offline. Bez klucza nie ma wydania. |

Każde wydanie zawiera `PodpiszPdf.msi`, `PodpiszPdf.msi.sha256`, `PodpiszPdf.msi.sig` (podpis sprawdzany przez
aktualizację), `PodpiszPdf.cer` oraz obrazy dla macOS `PodpiszPdf-macOS-AppleSilicon.dmg` i `PodpiszPdf-macOS-Intel.dmg`
(z sumami `.sha256`).

### Procedura wydania i aktualizacji

PodpiszPdf to program instalowany na komputerach użytkowników (Windows: MSI, macOS: DMG), wydawany przez GitHub
Actions. Nie ma serwera, więc nie ma też skryptu podmiany na serwerze. Procedura ma dwie części: wydanie (opiekun)
i aktualizacja u użytkownika. Skrypt `skrypty/sprawdz-wydanie.sh` sprawdza stan przed wydaniem i po nim. Niczego nie
wydaje ani nie zmienia na GitHubie.

Wymagania skryptu: bash, git, curl, openssl i python3 (Linux, macOS, WSL). Token GitHub jest opcjonalny (zmienna
`GH_TOKEN`, przy limicie zapytań API). Skrypt przekazuje go `curl` przez stdin, nigdy w poleceniu ani na ekranie.

**A. Wydanie (opiekun, z klonu repozytorium na gałęzi `main`)**

1. Zmiana programu jest scalona do `main` (PR), a `<Version>` w `src/PodpiszPdf/PodpiszPdf.csproj` podniesiona.
   `<Version>` ma zawsze cztery liczby bez zer wiodących (np. `4.3.0.3`): *Build* wpisuje ją dosłownie do
   znacznika i podpisanej wiadomości, a program sprawdza podpis z wersją czteroczęściową.
2. `skrypty/sprawdz-wydanie.sh przed` wykonuje `git pull --ff-only` (z `--proba` tylko `git fetch`, bez zmian).
   Następnie sprawdza czyste drzewo (błąd samego `git status` przerywa kontrolę) i gałąź `main`, wersję z repozytorium względem ostatniego wydania (tak jak program:
   znacznik `v<numer>`, bez `weryfikator-v…`, roboczych i przedpremierowych), brak znacznika `v<wersja>` i oba
   klucze publiczne (główny i zapasowy) w `PodpisAktualizacji.cs` z `origin/main`. Kończy się błędem, gdy wersja
   nie jest wyższa od wydanej, `<Version>` nie ma czterech liczb, odpowiedź API nie jest pełną listą wydań albo nie
   da się sprawdzić znaczników w `origin` (błąd połączenia to nie „brak znacznika”). Listę wydań pobiera ze
   wszystkich stron API (nagłówek `Link`, do 20 stron po 100 wydań). Zły JSON, obiekt błędu, wydanie bez
   `tag_name`, nieudane pobranie dowolnej strony albo więcej stron niż limit to błąd, a nie „brak wydań”.
3. Przebieg *Build* dla `main` musi być zielony (`build`, `macos`). Zadanie `wydanie` czeka na zatwierdzenie
   w środowisku `wydanie` (*Review deployments → Approve*, właściciel).
4. `skrypty/sprawdz-wydanie.sh po <wersja>` pobiera najnowsze wydanie (to, które zobaczy program) i sprawdza:
   - że jest to podana wersja;
   - komplet ośmiu plików;
   - miejsce na dysku;
   - sumy SHA-256 instalatora i obu DMG;
   - podpis `PodpiszPdf.msi.sig`, tak jak robi to program (klucz główny albo zapasowy). Klucze publiczne bierze
     z kodu wydanej wersji (znacznik `v<wersja>` z `origin`) i wypisuje znacznik i commit. Znacznik pobiera tylko
     do `FETCH_HEAD` (`git fetch --no-tags`), więc lokalnych znaczników nie zmienia; gdy lokalny znacznik o tej
     samej nazwie wskazuje inny commit, ostrzega i używa wersji z `origin`. Ostrzega też, gdy lokalny plik kluczy
     różni się od wydanego albo są niezatwierdzone zmiany; błąd `git status` lub `git diff` przerywa kontrolę.

   Z `--zachowaj` zostawia pliki w `~/kopie/podpiszpdf-v<wersja>`: instalator do instalacji ręcznej albo powrotu
   do tej wersji. Istniejącej kopii nie nadpisuje.
5. Oględziny na jednym komputerze z Windows (lista wypisana przez skrypt):
   - pasek aktualizacji i nowa wersja w *Ustawienia → Informacje*;
   - podpis próbny kartą;
   - zachowane ustawienia i działające menu kontekstowe;
   - na macOS odnośnik do nowego DMG i podpis.

**B. Aktualizacja u użytkownika**

- **Windows, zwykle:** program sam sprawdza wydania (raz na dobę, w zasobniku co 6 godzin). Pasek
  *Dostępna nowa wersja → Zaktualizuj teraz* pobiera MSI, sprawdza podpis i sumę, instaluje (UAC) i uruchamia
  program ponownie. Program wraca także po odmowie w UAC lub błędzie i pokazuje kod wyniku `msiexec`.
- **Windows, ręcznie albo na wielu komputerach (administrator):**
  1. Pobierz `PodpiszPdf.msi` i `.sha256` z *Releases* (albo z kopii `--zachowaj`).
  2. Sprawdź sumę poleceniem `certutil -hashfile PodpiszPdf.msi SHA256`.
  3. Zainstaluj: `msiexec /i PodpiszPdf.msi /qn /l*v instalacja.log`.

  Nowsza wersja zastępuje starszą (jeden wpis w *Aplikacjach*). Wersje do 4.3.0.1 wymagają jednej takiej instalacji
  ręcznej (patrz [Sposób aktualizacji](#sposób-aktualizacji)).
- **Kopia ustawień przed aktualizacją:** ustawienia i kopia logo są w `%APPDATA%\PodpiszPdf` (`config.json`,
  `logo.*`) i zostają także po odinstalowaniu. Przed aktualizacją na wielu komputerach albo przed powrotem
  do starszej wersji skopiuj ten folder, np.
  `robocopy "%APPDATA%\PodpiszPdf" "%USERPROFILE%\kopie\PodpiszPdf-RRRR-MM-DD" config.json logo.*`.
  Hasło do serwera znacznika czasu jest w `config.json` zaszyfrowane DPAPI. Kopię da się odczytać tylko na koncie
  tego samego użytkownika Windows. Na innym koncie trzeba wpisać hasło ponownie.
- **macOS:** program pokazuje odnośnik do DMG dla swojego procesora. Otwórz obraz i przeciągnij PodpiszPdf
  do *Aplikacji*, zastępując starą wersję.

**C. Powrót do poprzedniej wersji**

- Nieudana instalacja MSI wycofuje się sama (transakcja Windows Installer). Poprzednia wersja zostaje,
  a program uruchamia się z kodem błędu.
- Instalator nie instaluje starszej wersji na nowszej (`MajorUpgrade`). Żeby wrócić:
  1. Odinstaluj PodpiszPdf (*Aplikacje* albo `msiexec /x PodpiszPdf.msi /qn`).
  2. Zainstaluj poprzedni `PodpiszPdf.msi` z *Releases* albo z `~/kopie/podpiszpdf-v<wersja>`.
  3. W razie potrzeby przywróć kopię `%APPDATA%\PodpiszPdf`.
- Starsza wersja znów zaproponuje aktualizację do najnowszego wydania. Trwała naprawa to nowe wydanie z wyższym
  numerem: poprawka albo cofnięcie zmiany w kodzie. Usunięcie wydania nie cofa programu u tych, którzy już go
  zainstalowali (program instaluje tylko wyższy numer).
- macOS: pobierz starszy DMG z *Releases* (albo z `~/kopie/podpiszpdf-v<wersja>`), otwórz go i przeciągnij
  PodpiszPdf do *Aplikacji*, zastępując obecną wersję.

Elementy procedury serwerowej, których tu nie ma, bo nie mają odpowiednika w aplikacji instalowanej u użytkownika:
podmiana katalogów na serwerze, kopia bazy, uprawnienia plików, opcje `--przywroc` i `-y`.

Test skryptu (bez sieci, na atrapach w katalogu tymczasowym: sztuczne repozytorium, lista wydań, klucze testowe,
atrapy `curl` do sprawdzenia tokenu i stronicowania, atrapa `git` do błędów `ls-remote` i `status`):
`bash skrypty/testy/test-sprawdz-wydanie.sh`.

---

## 3. Historia wersji

Repozytorium nie ma pliku `CHANGELOG.md` — historia poniżej powstała z gita, wydań GitHub i rozmów w sesjach.
Numery PR: **#1** (PodpisPdf 3.0, scalony 10.10.2026), **#2** (PodpisPdf 3.1, scalony 11.10.2026),
**#3** (ten dokument wraz z wersjami 3.1.0.4–4.3.0.2, które wcześniej były wydawane prosto z gałęzi roboczej),
**#4** (opis Weryfikatora, scalony 29.12.2026), **#5** (gałąź robocza i jeden plik opisu, scalony 29.12.2026),
**#6** (procedura wydania i aktualizacji).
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

Poprawki z audytu (szczegóły w [sekcji 7](#7-audyt-z-października-2026)), wszystkie w PR #3:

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

### Porządki w repozytorium i dokumentacji, 28–29.12.2026

- 28.12: PR #3 scalił do `main` wersje 3.1.0.4–4.3.0.2 (wcześniej wydawane prosto z gałęzi roboczej) i ten dokument.
- 29.12: PR #4 (scalony, `main` na `813f6f1`, commit `fdd6dcc`) — poprawka opisu Weryfikatora: dokument opisywał go
  jako wydawany w tym repozytorium i nie wspominał o przeniesieniu ani usunięciu gałęzi `weryfikator`.
- 29.12: na polecenie Mateusza wszystko scalono do `main`, usunięto pozostałe gałęzie i założono gałąź roboczą
  `sophie-work-in-progress` (z `main` `813f6f1`). PR #5: tabela gałęzi (`1541f82`), usunięte gałęzie z SHA (`ac51ecc`).
- 29.12: zasada jednego pliku — treść `README.md` (poza wizytówką), `docs/SPECYFIKACJA.md`, `docs/AUDYT-2026-10.md`
  i `docs/TESTY.md` przeniesiona do tego dokumentu (sekcje 5–8), trzy pliki z `docs/` usunięte; w `CLAUDE.md`
  i tutaj zapisane zasady: jeden plik opisu i PR-y robione przez agenta za zgodą Mateusza. Opis ręcznego
  przebiegu „Wydanie” z README zastąpiony opisem faktycznego wydania automatycznego. Bez zmian w kodzie i bez
  nowej wersji. PR #5 scalony 29.12.2026 metodą merge (commit scalenia `91ad3b0`); `main` i
  `sophie-work-in-progress` mają po nim tę samą zawartość.

### Procedura wydania i aktualizacji, 29.12.2026

- Powstała procedura wydania i aktualizacji u użytkownika ([sekcja 2](#procedura-wydania-i-aktualizacji)). Jest
  wzorowana na procedurze aktualizacji intranetu, ale dopasowana do programu instalowanego u użytkownika. Nie ma
  podmiany na serwerze. Jest kontrola przed wydaniem i po nim, kopia ustawień, powrót do poprzedniej wersji
  i oględziny.
- Nowy skrypt `skrypty/sprawdz-wydanie.sh` (tryby `przed` i `po`) z testem `skrypty/testy/test-sprawdz-wydanie.sh`.
  Skrypt sprawdzono też na prawdziwym wydaniu v4.3.0.2: komplet plików, sumy i podpis aktualizacji kluczem
  głównym się zgadzają.
- Poprawki po audycie Carli (pierwsza runda): zły JSON lub obiekt błędu z API i błąd `git ls-remote` przerywają
  kontrolę zamiast udawać „brak wydań” albo „brak znacznika”; `<Version>` musi mieć cztery liczby; wymagane oba
  klucze; tryb `po` bierze klucze ze znacznika wydania; dokładniejszy powrót do starszej wersji w macOS.
- Poprawki po audycie Carli (druga runda): tryb `po` nie nadpisuje lokalnego znacznika (pobranie do `FETCH_HEAD`,
  ostrzeżenie przy rozbieżności); błąd `git status` przerywa kontrolę w obu trybach; wydanie bez tekstowego
  `tag_name` (np. `[{}]`) to błąd; lista wydań pobierana ze wszystkich stron API, a nieudana lub nadmiarowa
  strona to błąd. Testy na atrapach dla wszystkich trzech przypadków.
- Zasada PR zmieniona (29.12.2026): zamiast „PR za zgodą Mateusza” — po każdej zmianie w kodzie opinia i drobny
  audyt Carli, a po jej zielonym świetle agent sam scala PR do `main` (w `CLAUDE.md` i w sekcji 2).
- Bez zmian w programie, `build.yml` i wydaniach. Bez nowej wersji. PR #6.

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
   (audyt S2, S3; nie naprawione też S1 etap 2, S8, A11, a A1 pominięte świadomie), podpis na stronach obróconych
   (/Rotate), PDF z hasłem trzeba najpierw odbezpieczyć, test z prawdziwą kartą na macOS ([sekcja 8](#8-test-z-prawdziwą-kartą-kwalifikowaną), punkt 7).
8. **Do decyzji Mateusza:** czy stare wydania `weryfikator-v1.0.0.0`–`v1.2.0.0` zostają w wydaniach PodpiszPdf
   (program je pomija, więc to nie błąd); czy `build.yml` ma dalej tworzyć gałąź `zrzuty-ekranu` przy każdym
   wypchnięciu z dowolnej gałęzi.

### Dokumenty w repozytorium

| Plik | Zawartość |
|---|---|
| `docs/podpiszpdf-informacje-i-historia.md` | **ten dokument — jedyny opis projektu** (informacje, sposób pracy, historia, wnioski, instrukcja, specyfikacja, audyt, testy z kartą) |
| [`README.md`](../README.md) | wizytówka: nazwa, jedno zdanie, instalacja, odnośnik do tego dokumentu |
| [`CLAUDE.md`](../CLAUDE.md) | instrukcja pracy dla sesji Claude Code: zasady wydań, budowanie, CI, macOS, integracja z Windows, wizualizacja |
| [`LICENSE`](../LICENSE) | GNU AGPL-3.0 |
| `src/PodpiszPdf.Core/Zasoby/LiberationSans-LICENSE.txt` | licencja czcionki Liberation Sans (SIL OFL 1.1) |
| `skrypty/sprawdz-wydanie.sh` | kontrola wydania przed i po ([procedura](#procedura-wydania-i-aktualizacji)); test: `skrypty/testy/test-sprawdz-wydanie.sh` |
| `.github/workflows/build.yml` | CI: budowa, testy, instalator, macOS, wydanie (komentarze opisują każdy krok) |
| `instalator/PodpiszPdf.wxs`, `instalator/macos/` | instalator MSI (WiX 5), `Info.plist` i skrypt paczki `.app`/DMG |
| `pakiet/AppxManifest.xml` | pakiet menu kontekstowego Windows 11 |

---

## 5. Instrukcja dla użytkownika

Przeniesione z `README.md` (29.12.2026). Instalacja, użycie, ustawienia, ograniczenia i licencje.

### macOS

Od wersji 4.3 PodpiszPdf działa też na macOS 14 (Sonoma) i nowszym: obraz **PodpiszPdf-macOS-AppleSilicon.dmg**
(procesory M1–M4) albo **PodpiszPdf-macOS-Intel.dmg** z zakładki Releases. Otwórz obraz i przeciągnij PodpiszPdf
do folderu Aplikacje.

- **Pierwsze uruchomienie.** Program nie ma (jeszcze) podpisu Apple Developer ID, więc macOS go zablokuje.
  Kliknij PodpiszPdf prawym przyciskiem → „Otwórz” albo: Ustawienia systemowe → Prywatność i ochrona →
  „Otwórz mimo to”. Potrzebne tylko raz.
- **Karta.** macOS nie udostępnia programom certyfikatów z kart przez pęk kluczy, dlatego PodpiszPdf korzysta
  z biblioteki **PKCS#11** z oprogramowania karty (np. proCertum CardManager dla Certum, OpenSC). Program szuka jej
  w typowych miejscach; gdy lista certyfikatów jest pusta — *Ustawienia → Karta → Wskaż bibliotekę…*.
  PIN wpisuje się w okienku PodpiszPdf (czytnik z klawiaturą — na czytniku); program go nie zapisuje.
  Sterownik tylko dla procesorów Intel wymaga wersji dla Intela (działa przez Rosettę).
- **Otwieranie z Findera:** „Otwórz za pomocą → PodpiszPdf” albo przeciągnięcie pliku na ikonę w Docku — program
  od razu przechodzi do podpisu.
- Hasło do płatnego serwera znacznika czasu jest w pęku kluczy, ustawienia w
  `~/Library/Application Support/PodpiszPdf`.
- Aktualizacje: raz na dobę program sprawdza, czy jest nowsza wersja, i pokazuje odnośnik do obrazu DMG
  (bez samodzielnej instalacji).

### Jak używać

1. Zainstaluj program instalatorem `PodpiszPdf.msi` (z zakładki *Releases*; dla całego komputera, do
   `C:\Program Files\PodpiszPdf`, skrót w menu Start). Uruchom PodpiszPdf i przeciągnij plik PDF do okna (albo kliknij **Wybierz plik…**).
2. Wybierz certyfikat z listy (★ — certyfikat kwalifikowany).
3. Kliknij **Podpisz**. Otworzy się podgląd wszystkich stron dokumentu — **kliknij miejsce**, w którym ma
   się znaleźć podpis, albo **przeciągnij myszą**, aby narysować go w wybranym rozmiarze (proporcje są zawsze
   zachowane, rozmiar pokazywany jako wielkość imienia i nazwiska 7–33 pt, co 0,5 pt; na start zawsze 11 pt). Podpis
   można przesuwać, a 8 uchwytów na ramce (narożniki i środki boków) zmienia jego rozmiar. Zatwierdź przyciskiem **Podpisz**.
4. Wpisz PIN w oknie sterownika karty (program nie widzi PIN-u).
5. Podpisany dokument zastępuje oryginał (podpis dopisany do pliku). Opcjonalnie, w ustawieniach: zapis jako nowy plik obok oryginału, `wniosek.pdf` → `wniosek_podpisany.pdf`.

**Z Eksploratora Windows:** prawy przycisk myszy na pliku PDF → **Podpisz w PodpiszPdf** (w Windows 11:
*Pokaż więcej opcji*). Program otwiera od razu podgląd do wskazania miejsca podpisu. Jeśli program już działa
(np. w zasobniku), plik trafia do działającego okna.

**Ikona w zasobniku** (prawy przycisk): *Otwórz PodpiszPdf*, *Podpisz plik PDF…*, *Ustawienia…*,
*Ustaw jako domyślną aplikację do PDF…* (prowadzi do Ustawień Windows → Aplikacje domyślne) i *Zakończ*.

**Nowe menu Windows 11:** pozycja **Podpisz w PodpiszPdf** może być od razu w menu (bez *Pokaż więcej opcji*) —
*Ustawienia → Program → Nowe menu kontekstowe Windows 11 → Dodaj do menu*. Wymaga to certyfikatu PodpiszPdf
w magazynie *Zaufane osoby* komputera — dodaje go instalator MSI (w sieci firmowej można go też rozesłać zasadami
grupy — plik `PodpiszPdf.cer` jest w każdym wydaniu).
Technicznie: mały pakiet MSIX z „zawartością zewnętrzną” wskazujący na folder programu
oraz polecenie Eksploratora (IExplorerCommand) w samym `PodpiszPdf.exe`.

**Domyślna aplikacja dla PDF:** *Ustawienia → Program → Ustaw jako domyślną…* rejestruje PodpiszPdf jako aplikację
do PDF i otwiera *Ustawienia Windows → Aplikacje domyślne* (Windows nie pozwala programom ustawić się samodzielnie).
Dwuklik pliku PDF pokazuje wtedy okno **Podpisz / Przeglądaj** — *Przeglądaj* otwiera plik w Adobe Acrobat
(Reader), a gdy go nie ma — w aplikacji, która otwierała PDF wcześniej, albo w Microsoft Edge. Wybór można
zapamiętać (zmiana: *Ustawienia → Program → Po otwarciu pliku PDF*).

**Aktualizacje:** program raz dziennie sprawdza wydania tego repozytorium
([Releases](https://github.com/Orinoko357/PodpiszPdf/releases)) i informuje o nowej wersji
(pasek w oknie, powiadomienie z zasobnika). *Zaktualizuj teraz* pobiera instalator, sprawdza podpis wydania
(klucz PodpiszPdf spoza GitHuba — bez ważnego podpisu aktualizacja jest blokowana) i sumę SHA-256, instaluje
nową wersję i ją uruchamia. Ręcznie: *Ustawienia → Informacje → Sprawdź teraz*.

**Zasobnik systemowy:** zminimalizowane okno chowa się do ikony obok zegara. Dwuklik otwiera okno;
menu ikony: *Otwórz*, *Podpisz plik PDF…*, *Zakończ*.

Lista pokazuje certyfikaty z osobistego magazynu Windows, które mają klucz prywatny, są ważne
i służą do podpisu (*nonRepudiation*). Certyfikaty z kart i z SimplySign Desktop trafiają tam same,
gdy zainstalowany jest sterownik producenta.

> Program nie sprawia sam, że podpis jest kwalifikowany — kwalifikowany jest wtedy, gdy klucz leży na
> certyfikowanym urządzeniu (karta, SimplySign), a certyfikat jest kwalifikowany. Program zapisuje podpis
> w formacie zgodnym z normami UE (ETSI EN 319 142).

### Ustawienia

Okno **Ustawienia…**; zapis w `%APPDATA%\PodpiszPdf\config.json`:

| Ustawienie | Domyślnie |
|---|---|
| Stanowisko (na wizualizacji) | brak |
| Logo SVG/PDF (wektorowe) albo PNG/JPG (na wizualizacji); kopia zapisywana w `%APPDATA%\PodpiszPdf\logo.*` | brak |
| Położenie początkowe na podglądzie: strona (pierwsza / ostatnia / numer), narożnik, odległość od krawędzi [mm] | ostatnia strona, prawy dolny róg, 15 × 15 mm |
| Serwer znacznika czasu (TSA), login, hasło | `http://time.certum.pl`, bez logowania |
| PAdES B-LT (dołączenie OCSP/CRL do pliku) | wyłączone |
| Wygląd podpisu: klasyczny / czytelna hierarchia / linia oddzielająca logo / akcent kolorystyczny / data pod kreską / pieczątka | klasyczny |
| Zapis jako nowy plik z przyrostkiem (zamiast zastąpienia oryginału) | wyłączony |
| Przyrostek nazwy pliku wynikowego | `_podpisany` |
| Minimalizacja do zasobnika systemowego | włączona |
| Uruchamianie przy logowaniu do Windows (autostart) | wyłączone |
| „Podpisz w PodpiszPdf” w menu kontekstowym plików PDF | włączone |
| Pozycja w nowym menu kontekstowym Windows 11 | wyłączona |
| Po otwarciu pliku PDF (gdy PodpiszPdf jest aplikacją domyślną): pytaj / podpisuj / przeglądaj | pytaj |
| Codzienne sprawdzanie aktualizacji | włączone |
| Minimalizuj po podpisaniu (bez okienka z podsumowaniem; dymek w zasobniku) | wyłączone |

Wizualizacja jest pisana **Arialem**: imię i nazwisko 11 pt (pogrubione), nagłówek i data 8 pt, stanowisko 7–9 pt
(jak największe, byle nie szersze od pozostałych wierszy). Rozmiar prostokąta wynika z treści; rysując podpis
na podglądzie, można go powiększyć lub pomniejszyć (imię i nazwisko 7–33 pt) — reszta skaluje się proporcjonalnie. Bez ramki
i z przezroczystym tłem (nie zasłania formularza).
Logo wektorowe (SVG lub PDF — pierwsza strona) trafia do podpisu jako grafika wektorowa, ostra przy każdym
powiększeniu. Napisy w SVG najlepiej zamienić na krzywe (w SVG bez osadzonych czcionek użyta zostanie czcionka zastępcza).
Logo PNG/JPG jest osadzane w oryginalnej rozdzielczości, bez stratnej kompresji. Białe lub przezroczyste marginesy
w pliku logo są pomijane (przycięcie w PDF, obraz pozostaje nienaruszony), więc logo zajmuje całe dostępne miejsce.
Stanowisko można podzielić na wiersze klawiszem Enter; bez tego zawija się samo (najwyżej do dwóch wierszy).

**Instalacja i autostart.** Instalator MSI (dla całego komputera) umieszcza program w `C:\Program Files\PodpiszPdf`,
dodaje skrót w menu Start i certyfikat PodpiszPdf do magazynu *Zaufane osoby* komputera (dla nowego menu Windows 11).
Cicha instalacja, np. przez zasady grupy: `msiexec /i PodpiszPdf.msi /qn`; odinstalowanie w *Ustawieniach Windows → Aplikacje*
(usuwa też — dla odinstalowującego użytkownika — pozycje w menu kontekstowym, rejestrację aplikacji do PDF i autostart;
ustawienia w `%APPDATA%\PodpiszPdf` zostają).
Autostart to wpis `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` — program startuje zminimalizowany do zasobnika.
Kopia programu ze starszych wersji (`%APPDATA%\PodpiszPdf\PodpiszPdf.exe`) jest przy starcie usuwana.

Menu kontekstowe jest rejestrowane dla bieżącego użytkownika (`HKCU\Software\Classes\SystemFileAssociations\.pdf\shell\PodpiszPdf`),
bez uprawnień administratora; wpis wskazuje na zainstalowany program.

Hasło do TSA jest szyfrowane mechanizmem Windows DPAPI — odczyta je tylko ten sam użytkownik Windows.

**Data na wizualizacji.** Wizualizacja jest częścią podpisywanych danych, a znacznik czasu powstaje
dopiero po podpisie, więc tuż przed podpisem program pobiera aktualny czas z serwera znacznika czasu
(dodatkowe żądanie do TSA) i to on trafia na wizualizację; gdy serwer nie odpowie — czas komputera.
Wiążący czas zawsze zawiera znacznik czasu w podpisie.

### Ograniczenia

- Na stronach obróconych (/Rotate) nie można umieścić podpisu — podgląd na to nie pozwala.
- Pliki PDF zabezpieczone hasłem trzeba najpierw odbezpieczyć.

### Licencja

PodpiszPdf jest oprogramowaniem otwartym na licencji **GNU Affero General Public License v3.0** (AGPL-3.0),
pełny tekst w pliku [`LICENSE`](../LICENSE). Copyright © 2026 Orinoko357.
Kod źródłowy: https://github.com/Orinoko357/PodpiszPdf

Program jest dostarczany „tak jak jest”, bez żadnej gwarancji (zob. punkty 15–16 licencji).

#### Biblioteki i zasoby

- iText 9 — AGPL-3.0 (stąd licencja całego programu).
- PDFium (BSD/Apache 2.0, kompilacje bblanchon/pdfium-binaries, pakiety bblanchon.PDFium.*, Apache 2.0) — podgląd stron.
- Windows App SDK / WinUI 3, Windows Community Toolkit, H.NotifyIcon — MIT.
- Avalonia (wersja dla macOS) — MIT; Pkcs11Interop (karta przez PKCS#11) — Apache 2.0; czcionka Inter (zrzuty ekranu) — SIL OFL 1.1.
- Czcionka Arial z systemu Windows lub macOS; gdy jej brak — wbudowana Liberation Sans (metrycznie zgodna z Arialem), licencja SIL OFL 1.1, zob. `src/PodpiszPdf.Core/Zasoby/LiberationSans-LICENSE.txt`.

---

## 6. Specyfikacja

Przeniesione z `docs/SPECYFIKACJA.md` (29.12.2026), treść bez zmian.

Mała aplikacja na Windows do składania **kwalifikowanego podpisu elektronicznego** pod dokumentami **PDF**.
Podpis zawiera **znacznik czasu** i **widoczną wizualizację** na stronie dokumentu.

Typowe zastosowanie w SZUP: podpisywanie wniosków PDF z polem „Podpis kwalifikowany złożony poza systemem”.

---

### 1. Zakres

| Jest w zakresie | Poza zakresem |
|---|---|
| Podpisywanie plików PDF (PAdES) | Inne formaty (XAdES, CAdES, ASiC) |
| Znacznik czasu, zawsze dodawany | Podpis bez znacznika czasu |
| Widoczna wizualizacja podpisu | Weryfikacja podpisów |
| Certyfikaty z karty lub chmury widoczne w Windows | Obsługa kluczy z plików (.pfx) w wersji produkcyjnej |

**Ważne:** aplikacja sama nie sprawia, że podpis jest kwalifikowany. Kwalifikowany jest wtedy, gdy klucz prywatny leży na certyfikowanym urządzeniu (karta kryptograficzna albo usługa chmurowa, np. Certum, SimplySign, Szafir), a certyfikat jest kwalifikowany. Aplikacja ma zapisać podpis w formacie zgodnym z normami UE, żeby przeszedł weryfikację (weryfikator na gov.pl, Adobe Reader, EU DSS).

---

### 2. Jak to działa dla użytkownika

1. Użytkownik uruchamia `PodpiszPdf.exe` i przeciąga plik PDF do okna (albo wybiera go przyciskiem).
2. Wybiera certyfikat z listy.
3. Klika **Podpisz**; otwiera się podgląd wszystkich stron, na którym kliknięciem wskazuje miejsce podpisu.
4. Sterownik karty pokazuje własne okno do wpisania PIN-u. Aplikacja nie widzi PIN-u.
5. Aplikacja pobiera znacznik czasu i zapisuje podpisany dokument w miejsce oryginału (podpis dopisany przyrostowo). Opcjonalnie (ustawienia) jako nowy plik obok oryginału: `wniosek.pdf` → `wniosek_podpisany.pdf`.
6. Na koniec wyświetla komunikat o powodzeniu albo zrozumiały opis błędu, np. brak karty, zły PIN, serwer znacznika czasu niedostępny.

---

### 3. Wybór certyfikatu

- Źródłem jest **osobisty magazyn certyfikatów Windows** („Osobisty”). Trafiają tam certyfikaty z kart i z SimplySign Desktop, gdy sterownik producenta jest zainstalowany. Nie trzeba konfigurować bibliotek PKCS#11.
- Lista pokazuje tylko certyfikaty, które:
  - mają klucz prywatny,
  - są ważne w dniu podpisu,
  - służą do podpisu (użycie klucza *nonRepudiation*).
- Certyfikaty kwalifikowane (oznaczenie *QcCompliance* w certyfikacie) są wyróżnione na liście.
- Przy każdej pozycji widać imię i nazwisko, wystawcę i datę ważności.
- Aplikacja zapamiętuje ostatnio użyty certyfikat.

---

### 4. Podpis

| Parametr | Wartość |
|---|---|
| Format | **PAdES Baseline B-T** (ETSI EN 319 142), czyli podpis ze znacznikiem czasu |
| Skrót | SHA-256 |
| Algorytmy klucza | RSA i ECDSA (zależnie od karty) |
| Znacznik czasu | RFC 3161. Adres serwera (TSA) jest konfigurowalny, opcjonalnie z loginem i hasłem (kwalifikowane TSA są zwykle płatne) |
| Zapis | Przyrostowy, więc wcześniejsze podpisy w pliku pozostają ważne |

Opcjonalnie, do decyzji: poziom **B-LT**, czyli dołączenie do pliku danych OCSP/CRL, żeby podpis dało się zweryfikować także po latach.

---

### 5. Wizualizacja podpisu

Tekst czcionką Arial: imię i nazwisko 11 pt, nagłówek i data 8 pt, stanowisko 7–9 pt (dopasowane do szerokości pozostałych wierszy). Rozmiar prostokąta wynika z treści; na podglądzie można go narysować myszą w innym rozmiarze, pokazywanym jako wielkość imienia i nazwiska (7–33 pt, co 0,5 pt; reszta treści skaluje się proporcjonalnie, proporcje stałe), bez ramki i z przezroczystym tłem, w miejscu wskazanym kliknięciem na podglądzie. Zawiera:

| Element | Źródło | Obowiązkowy |
|---|---|---|
| **Nagłówek „PODPISANO ELEKTRONICZNIE”** (wersaliki, mniejszy, szary) | Stały tekst na samej górze, przed imieniem i nazwiskiem | tak |
| **Imię i nazwisko** (zawsze pogrubione) | Z certyfikatu (pola *GivenName* i *Surname*; jeśli ich brak, pole *CN*) | tak |
| **Stanowisko** | Wpisane w ustawieniach programu; Enter wymusza podział wiersza, bez tego zawija się samo do dwóch wierszy (gdy i to za mało — prostokąt się poszerza) | nie |
| **Logo** | Plik SVG lub PDF (wektorowe) albo PNG/JPG wskazany w ustawieniach; kopia zapisywana w folderze ustawień; grafika wektorowa pozostaje wektorowa, rastrowa w oryginalnej rozdzielczości; puste marginesy pomijane | nie |
| **Data i godzina** | Czas złożenia podpisu bez sekund (RRRR-MM-DD GG:MM), patrz uwaga niżej | tak |

Pusty element (np. brak logo) znika, a prostokąt dopasowuje się do reszty. Czcionka obsługuje polskie znaki (gdy w systemie brak Ariala — metrycznie zgodna Liberation Sans).

> **Uwaga o dacie:** wizualizacja jest częścią podpisywanych danych, a znacznik czasu powstaje dopiero po złożeniu podpisu. Dlatego na wizualizacji nie da się pokazać czasu identycznego z czasem znacznika. Proponowane rozwiązanie: tuż przed podpisem aplikacja pobiera aktualny czas z serwera znacznika czasu i to on trafia na wizualizację (jeśli serwer nie odpowie, używa zegara komputera). Różnica względem właściwego znacznika to zwykle kilka sekund, tyle ile trwa wpisanie PIN-u. Wiążący czas zawsze zawiera znacznik czasu w podpisie.

**Docelowy wygląd zostanie dopasowany do wzoru od użytkownika (do dostarczenia).**

---

### 6. Ustawienia programu

Zapisywane w pliku `%APPDATA%\PodpiszPdf\config.json` i edytowane w oknie „Ustawienia”:

- stanowisko (tekst, opcjonalny),
- logo (SVG, PDF, PNG lub JPG, opcjonalne) — kopia pliku zapisywana jako `%APPDATA%\PodpiszPdf\logo.*`,
- adres serwera znacznika czasu oraz opcjonalnie login i hasło,
- położenie początkowe wizualizacji na podglądzie: strona (pierwsza, ostatnia albo numer), narożnik i odległość od krawędzi,
- uruchamianie przy logowaniu do Windows (kopia programu w `%APPDATA%\PodpiszPdf`, aktualizowana przez nowszą wersję),
- minimalizacja do zasobnika systemowego, pozycja „Podpisz w PodpiszPdf” w menu kontekstowym plików PDF,
- zapis jako nowy plik z przyrostkiem zamiast zastąpienia oryginału (domyślnie wyłączony) i przyrostek (domyślnie `_podpisany`).

---

### 7. Technologia

- **C# / .NET 10, WinUI 3 (Windows App SDK, bez pakietu MSIX).** Wynikiem jest jeden plik `PodpiszPdf.exe` (self-contained), który nie wymaga instalacji .NET.
- **iText 9 + BouncyCastle** do podpisu PAdES. Licencja AGPL: przy użytku wewnętrznym albo udostępnieniu kodu źródłowego nie ma problemu.
- Dostęp do klucza przez mechanizmy kryptograficzne Windows (CNG/CSP), czyli przez sterownik producenta karty.
- System: Windows 10 lub 11, 64-bit.

---

### 8. Testy i odbiór

- Logika podpisu jest sprawdzana na **certyfikacie testowym** (plik PFX) bez karty.
- Podpisany plik musi przejść weryfikację w:
  - Adobe Acrobat Reader (podpis i znacznik czasu poprawne),
  - weryfikatorze EU DSS albo na gov.pl (format PAdES-BASELINE-T).
- Test z prawdziwą kartą kwalifikowaną wykonuje użytkownik według dostarczonej listy kroków.

---

### 9. Otwarte kwestie

1. **Wzór wizualizacji** — do dostarczenia przez użytkownika.
2. ~~**Położenie podpisu**~~ — rozstrzygnięte: wybór miejsca kliknięciem na podglądzie wszystkich stron.
3. **Serwer znacznika czasu** — który TSA (darmowy, np. Certum, czy kwalifikowany płatny z kontem)?
4. **Poziom B-LT** — czy jest potrzebny do archiwizacji?
5. **Jakich kart i usług używacie** (Certum, SimplySign, Szafir…)? Od tego zależy lista kroków do testów.

---

## 7. Audyt z października 2026

Przeniesione z `docs/AUDYT-2026-10.md` (29.12.2026), treść bez zmian. Tytuł oryginału: „Audyt PodpiszPdf 3.1.0.3 —
błędy i bezpieczeństwo (październik 2026)”.

Przegląd całego kodu: logika podpisu (`PodpiszPdf.Core`), aplikacja WinUI, instalator MSI, pakiet menu
Windows 11, CI. Bez zmian w programie — raport do decyzji.

Oznaczenia: **potwierdzone** = odtworzone próbą lub sprawdzone w kodzie/plikach; **prawdopodobne** =
wynika z analizy kodu, nie dało się odtworzyć bez Windows. Nakład: XS < 1 h, S ≈ 2–4 h, M ≈ 1 dzień, L > 1 dzień.

### Stan napraw (wersja 3.2.0.0 — PodpiszPdf)

Naprawione: C1–C10, A2–A6, A8–A10, A12, A13, S4 (PDFium 157), S5, S6, S7, S9, S10, A7; S1 etap 1 w kodzie
(podpis aktualizacji). Do zrobienia: S1 etap 2 (Authenticode — certyfikat Certum), S2/S3 (zatwierdzanie
wydań, sekrety), S8, A1 (pominięte — jedna instalacja), A11, obrócone strony.

### Podsumowanie

Sam podpis (PAdES, SHA-256, tryb dopisywania zachowujący wcześniejsze podpisy, PIN obsługiwany przez
sterownik karty, hasło TSA szyfrowane DPAPI, komunikacja jednej kopii programu tylko dla bieżącego
użytkownika) jest zrobiony poprawnie.

Największe ryzyka:

1. **Łańcuch aktualizacji** — instalator nie ma podpisu niezależnego od GitHuba, a wydanie powstaje
   automatycznie z pushu na dowolną gałąź. Przejęcie konta/tokenu = złośliwy instalator (z prawami
   administratora) na wszystkich komputerach, które klikną „Zaktualizuj”.
2. **Dokumenty, których nie da się podpisać** — PDF/A z logo PNG/JPG (częste w EZD), PDF z uszkodzoną
   tabelą xref (skanery), a jeden „nietypowy” certyfikat w magazynie blokuje całą listę certyfikatów.
3. **Stary PDFium** (2023) czyta niezaufane PDF-y w tym samym procesie, który podpisuje.

### Tabela priorytetów

| ID | Waga | Status | Problem | Nakład |
|---|---|---|---|---|
| S1 | Wysoka | potwierdzone | Aktualizacja bez podpisu Authenticode — jedynym zabezpieczeniem jest konto GitHub | L |
| S2 | Wysoka | potwierdzone | Automatyczne wydanie z każdej gałęzi, bez przeglądu i zatwierdzenia | XS |
| C1 | Wysoka | potwierdzone | PDF/A + logo PNG/JPG → podpis niemożliwy (`/Interpolate`) | XS |
| S3 | Średnia | potwierdzone | Sekrety CI widoczne dla wszystkich kroków; akcje przypięte tagiem | S |
| S4 | Średnia | potwierdzone | PDFium z 2023 r. (Chromium 110) czyta niezaufane PDF-y | S |
| C3 | Średnia | potwierdzone | Certyfikat z wielowartościowym RDN → pusta lista certyfikatów | XS |
| C4 | Średnia | potwierdzone | Podpis dokumentu certyfikowanego „bez zmian” (DocMDP P=1) bez ostrzeżenia | XS |
| C5 | Średnia | potwierdzone | PDF z uszkodzonym xref (skanery) → podpis niemożliwy | S |
| C6 | Średnia | potwierdzone | Logo PDF z dziedziczonymi zasobami znika z podpisu | XS |
| A1 | Średnia | potwierdzone | Wersje 3.0.x nigdy nie dostaną aktualizacji (szukają `PodpiszPdf.exe`) | S |
| A2 | Średnia | potwierdzone (a) | Zapis nieaktualnego obiektu ustawień nadpisuje nowsze („Zapamiętaj wybór” ginie) | S |
| A3 | Średnia | prawdopodobne | Kilka PDF-ów otwartych naraz → fałszywe „starsza wersja uruchomiona”, pliki giną | S |
| A4 | Średnia | prawdopodobne | Dwa równoległe przebiegi podpisu (wyścig w `Podpisz`) | XS |
| A5 | Średnia | potwierdzone | Anulowany/nieudany `msiexec` zostawia użytkownika bez programu i bez komunikatu | S |
| A6 | Średnia | potwierdzone | Odinstalowanie zostawia menu Windows 11, skojarzenie PDF, autostart | M |
| A7 | Średnia | prawdopodobne | CI: dwa przebiegi mogą wydać tę samą wersję dwa razy (różne MSI) | XS |
| C2 | Średnia | częściowo | PDF/A-1: logo z przezroczystością → błąd lub naruszenie normy | S |
| S5 | Niska | potwierdzone | Logo SVG pobiera zasoby z sieci (http, UNC → wyciek skrótu hasła NTLM) | XS |
| S6 | Niska | potwierdzone | Login/hasło TSA wysyłane po HTTP otwartym tekstem | XS |
| S7 | Niska | potwierdzone | TOCTOU: MSI i .cer w folderach użytkownika uruchamiane z elewacją | XS |
| S8 | Niska | potwierdzone | Certyfikat samopodpisany w „Zaufanych osobach” całego komputera | (z S1) |
| S9 | Niska | potwierdzone | Brak ponownego sprawdzenia ważności/kwalifikowalności certyfikatu przy podpisie | XS |
| C7–C10, A8–A13 | Niska | różne | Drobne błędy — opis niżej | XS–S |

### 1. Bezpieczeństwo

#### S1 · Wysoka — aktualizacja bez niezależnego podpisu — **etap 1 wdrożony w 3.1.0.4**
(podpis ECDSA wydania kluczem dostępnym tylko po zatwierdzeniu, weryfikacja w programie; razem z nim
S2 — zatwierdzanie wydań, A7 — jedno wydanie naraz, S7 — blokada pliku przed `msiexec`, S10. Etap 2 —
Authenticode — do decyzji.)
`Aktualizacje.cs`, `AktualizacjaProgramu.cs`, `build.yml` (MSI i exe niepodpisane).
`PodpiszPdf.msi` i `PodpiszPdf.msi.sha256` pochodzą z tego samego wydania w `PodpiszPdf-wydania`, więc suma
chroni tylko przed uszkodzeniem pliku, nie przed podmianą. MSI instaluje się dla całego komputera (UAC,
akcje jako SYSTEM), a okno UAC zawsze pokazuje „Nieznany wydawca”, więc podmiana jest nie do odróżnienia.
**Scenariusz:** przejęte konto Orinoko357 / `TOKEN_WYDANIA` / prawo pushu (S2) → wydanie v9.9 ze złośliwym
MSI → każdy komputer w ciągu doby pokazuje „Dostępna aktualizacja” → klik + zgoda UAC = kod jako SYSTEM na
stanowiskach z kartami kwalifikowanymi.
**Propozycja:** podpis Authenticode MSI i exe (np. Azure Trusted Signing ok. 10 USD/mies. albo certyfikat
OV), a program przed `msiexec` sprawdza podpis i przypina wydawcę. Tańsza alternatywa: podpis pliku sumy
kluczem Ed25519 trzymanym poza GitHubem (klucz publiczny w programie) — ale wtedy każde wydanie wymaga
ręcznego podpisu.

#### S2 · Wysoka — wydanie z każdej gałęzi bez zatwierdzenia
`build.yml` (`on: push` bez filtra; zadanie `wydanie` bez warunku gałęzi ani `environment`).
Push z podbitą wersją na dowolną gałąź od razu trafia do wszystkich użytkowników.
**Propozycja:** `environment: wydanie` z wymaganym zatwierdzeniem (1 kliknięcie w GitHub przed publikacją)
i/lub wydania tylko z `main` + ochrona gałęzi i 2FA. **Uwaga:** zmienia obecną procedurę „push = wydanie” —
do decyzji, czy wolisz wygodę, czy kontrolę (zatwierdzenie to kompromis: jedno kliknięcie w mailu/GitHubie).

#### S3 · Średnia — sekrety i akcje w CI
`CERTYFIKAT_PFX` i `TOKEN_WYDANIA` są w `env` całego zadania `build` — widzi je każdy krok, w tym
pakiety NuGet z celami MSBuild i akcje firm trzecich przypięte ruchomym tagiem (`softprops/action-gh-release@v3`
dostaje token wydań). Hasło PFX (`PodpiszPdf`) jest w pliku workflow. Zakres `TOKEN_WYDANIA` niesprawdzony.
**Propozycja:** sekrety tylko w krokach, które ich używają; akcje przypięte pełnym SHA; `TOKEN_WYDANIA` jako
fine-grained PAT tylko do `PodpiszPdf-wydania`; hasło PFX w osobnym sekrecie; `permissions` per zadanie.

#### S4 · Średnia — przestarzały PDFium
`Docnet.Core 2.6.0` dostarcza `pdfium.dll` 110.0.5445.0 (2023). Od tego czasu Chrome załatał wiele błędów
pamięci w PDFium (m.in. CVE-2024-5847, CVE-2024-7973). PDFium działa bez piaskownicy w procesie, który
podpisuje (bez JavaScriptu — mniejsza powierzchnia). Spreparowany „wniosek.pdf” mógłby dać wykonanie kodu
z prawami użytkownika. Wymaga dedykowanego exploita — mało prawdopodobne, ale poważne.
**Propozycja:** zamienić Docnet.Core na aktualne binaria PDFium (`bblanchon.PDFium.Win32`) — wywołania już są
bezpośrednie, więc to kilka godzin; aktualizować co kilka miesięcy.

#### S5 · Niska — logo SVG pobiera zasoby z zewnątrz (**potwierdzone próbą**)
`Logo.cs` (`SvgConverter.CreatePdf` bez ograniczeń). SVG z `<image href="http://…">` łączy się z tym
serwerem przy każdym podglądzie i podpisie; ścieżka `\\serwer\udział\…` wyśle skrót hasła Windows (NTLM).
Wymaga podsunięcia „oficjalnego logo.svg”. **Propozycja:** resolver zasobów dopuszczający tylko `data:`.

#### S6 · Niska — hasło TSA po HTTP
Domyślny TSA to `http://time.certum.pl`; przy podanym loginie iText wysyła go nagłówkiem Basic, czyli przy
http jawnym tekstem. Bez znaczenia dla darmowego TSA bez logowania. **Propozycja:** przy loginie wymagać https.

#### S7 · Niska — podmiana pliku przed uruchomieniem z elewacją
Suma MSI jest sprawdzana, potem plik leży w `%TEMP%` do uruchomienia `msiexec` z UAC; podobnie `.cer`
dla `certutil` (przycisk „Zainstaluj certyfikat”). Złośliwy program na koncie użytkownika mógłby podmienić
plik i uzyskać prawa administratora przy zgodzie UAC. **Propozycja:** trzymać plik otwarty z blokadą do
uruchomienia; usunąć przycisk certyfikatu (robi to MSI); docelowo rozwiązuje S1.

#### S8 · Niska — certyfikat CN=PodpisPdf w „Zaufanych osobach”
Ten sam klucz na wszystkich komputerach; kto ma PFX, może podpisać dowolny pakiet MSIX z pełnym zaufaniem
instalowany bez administratora. Wymaga wycieku sekretu (S3). **Propozycja:** po S1 podpisywać pakiet menu tym
samym certyfikatem publicznym i przestać dodawać certyfikat do magazynu.

#### S9 · Niska — ważność certyfikatu sprawdzana tylko przy budowie listy
Program w zasobniku działa tygodniami; certyfikat, który w tym czasie wygasł, nadal jest na liście.
Certyfikaty niekwalifikowane są dopuszczone (tylko niżej na liście). **Propozycja:** sprawdzić ważność
w chwili podpisu i ostrzec przy certyfikacie niekwalifikowanym.

#### S10 · Informacyjna — nazwa gałęzi wstawiana do skryptu PowerShell w CI
Wymaga prawa pushu (które i tak pozwala zmienić workflow). Poprawka 5 min (`env:`).

### 2. Błędy logiki podpisu (`PodpiszPdf.Core`)

#### C1 · Wysoka — PDF/A z logo PNG/JPG nie do podpisania (**potwierdzone**)
`Logo.cs:62` ustawia `/Interpolate true`, którego PDF/A zabrania → iText rzuca wyjątek, użytkownik widzi
angielski komunikat „The value of interpolate key shall not be true”. Dokumenty z EZD często są w PDF/A.
**Propozycja:** usunąć `/Interpolate` (sprawdzone: PDF/A-2b z logo PNG podpisuje się), dodać test i polski
komunikat dla błędów zgodności PDF/A.

#### C2 · Średnia — PDF/A-1: przezroczystość logo (**częściowo potwierdzone**)
Po C1 PDF/A-1b z PNG z kanałem alfa nadal daje błąd (SMask zabroniony); logo wektorowe z półprzezroczystością
przechodzi, ale narusza normę. **Propozycja:** dla PDF/A-1 nakładać logo rastrowe na białe tło, a przy
wektorowym z przezroczystością pokazać czytelny komunikat.

#### C3 · Średnia — jeden certyfikat blokuje całą listę (**potwierdzone**)
`CertyfikatInfo.cs:79–80, 98–99`: `GetSingleElementType()` rzuca wyjątek dla wielowartościowego RDN
(np. `SERIALNUMBER=… + CN=…`). Lista certyfikatów jest wtedy pusta z „Nieoczekiwanym błędem”.
**Propozycja:** obsłużyć RDN wielowartościowe i łapać błąd per certyfikat (pominąć tylko wadliwy).

#### C4 · Średnia — dokument certyfikowany „bez zmian” (**potwierdzone**)
PDF z certyfikacją DocMDP P=1 jest podpisywany bez ostrzeżenia — Adobe pokaże potem naruszenie certyfikacji.
**Propozycja:** wykryć i odmówić z polskim komunikatem.

#### C5 · Średnia — PDF z uszkodzoną tabelą xref (**potwierdzone**)
Podgląd działa, podpis kończy się „Append mode requires a document without errors”. Częste przy skanerach.
**Propozycja:** gdy dokument nie ma jeszcze podpisów — najpierw zapisać naprawioną kopię i ją podpisać;
gdy ma — czytelny komunikat.

#### C6 · Średnia — logo PDF znika (**potwierdzone**)
`Logo.cs:94` czyta zasoby tylko ze słownika strony; przy zasobach dziedziczonych z `/Pages` logo jest puste.
Poprawka jednej linii (`strona.GetResources()`).

#### C7 · Niska — logo PDF z obróconą stroną przycinane do paska (**potwierdzone**)
#### C8 · Niska — CropBox większy niż MediaBox: rozbieżność iText/PDFium (rozbieżność potwierdzona, skutek prawdopodobny: kliknięcie trafia obok)
#### C9 · Niska — znaki spoza Ariala (np. chińskie) znikają z nazwiska bez ostrzeżenia (**potwierdzone**)
#### C10 · Niska — PDF z samym hasłem właściciela: mylący komunikat „zabezpieczony hasłem” (**potwierdzone**)

Sprawdzone bez zastrzeżeń: tryb dopisywania (wcześniejsze podpisy ważne), czas z TSA i strefy czasowe,
polskie znaki w ścieżkach, zwalnianie zasobów PDFium, szerokość daty (podgląd = podpis), zawijanie stanowiska.

### 3. Błędy aplikacji, instalatora i CI

#### A1 · Średnia — 3.0.x się nie zaktualizuje (**potwierdzone w kodzie**)
3.0.x szuka w wydaniu `PodpiszPdf.exe` + `.exe.sha256`; od 3.1 publikowany jest tylko MSI → 3.0.x uznaje
wydanie za niekompletne i milczy. U Ciebie 3.0.x się nie uruchamiała, więc problem dotyczy tylko komputerów,
na których 3.0.x działa. **Propozycja:** jeśli takie są — dołączać do wydań mały „pomostowy” `PodpiszPdf.exe`
uruchamiający instalację MSI; jeśli nie — pominąć.

#### A2 · Średnia — nadpisywanie nowszych ustawień starszymi
(a, **pewne**) „Zapamiętaj mój wybór” w oknie Podpisz/Przeglądaj ginie, gdy program działa w zasobniku —
działająca kopia po podpisie zapisuje swoją starą kopię ustawień. (b, prawdopodobne) plik przyjęty z menu
w chwili zapisu ustawień jest podpisany ze starymi ustawieniami i przywraca je w pliku.
**Propozycja:** zapisywać zawsze bieżący obiekt ustawień; kolejność „zapisz, potem wróć”.

#### A3 · Średnia — kilka plików otwartych naraz (prawdopodobne)
Każdy plik uruchamia proces; pierwszy nasłuchuje dopiero po zbudowaniu okna, pozostałe czekają tylko 3 s,
potem pokazują „starsza wersja jest uruchomiona — zamknąć?” i plik przepada.
**Propozycja:** ponawiać próbę połączenia do ok. 20 s.

#### A4 · Średnia — dwa przebiegi podpisu naraz (prawdopodobne)
Flaga „trwa podpisywanie” jest ustawiana dopiero po wyborze pliku i pytaniach; plik z menu albo z zasobnika
może w tym czasie uruchomić drugi przebieg (dwa podglądy, „martwy” podgląd, zamknięcie przez aktualizację).
**Propozycja:** blokada na początku metody.

#### A5 · Średnia — nieudana aktualizacja zostawia bez programu (**pewne**)
Program kończy się od razu; ponowne uruchomienie tylko przy kodzie 0 `msiexec`. Odmowa w UAC, brak praw
administratora albo „wymagany restart” = program nie wraca, bez komunikatu; przy następnym starcie pasek
aktualizacji wraca (pętla dla zwykłego użytkownika). **Propozycja:** uruchamiać `msiexec` z UAC jeszcze
z działającego programu (okno na wierzchu), zamykać się dopiero po zgodzie; zawsze wracać, przy błędzie
pokazać komunikat; dla użytkownika bez praw administratora — ukryć przycisk aktualizacji.

#### A6 · Średnia — odinstalowanie zostawia ślady (**pewne**)
Zostaje pakiet menu Windows 11 (wskazuje na usunięty program), klasyczne menu, skojarzenie PDF (jeśli
PodpiszPdf był domyślny — dwuklik na PDF kończy się błędem), autostart, `%APPDATA%\PodpiszPdf`.
**Propozycja:** tryb `--odinstaluj` uruchamiany przez MSI przy odinstalowaniu.

#### A7 · Średnia — CI może wydać tę samą wersję dwa razy (prawdopodobne)
Brak `concurrency`; „czy wersja nowa” liczone na początku 20-minutowego przebiegu. Dwa pushe z tą samą
wersją → drugi nadpisuje MSI w istniejącym wydaniu (użytkownicy pierwszego go nie dostaną). Błąd sieci przy
sprawdzaniu znacznika też daje „nowa”. **Propozycja:** `concurrency` + ponowne sprawdzenie znacznika tuż
przed publikacją.

#### A8–A13 · Niskie
- **A8** (pewne) Skrót z menu Start nie pokazuje okna z zasobnika, gdy otwarte są ustawienia/podgląd lub
  trwa wczytywanie certyfikatów po autostarcie.
- **A9** (pewne) „Minimalizuj po podpisaniu” przy wyłączonym zasobniku: brak jakiegokolwiek potwierdzenia;
  ginie też ostrzeżenie „czas z zegara komputera — serwer nie odpowiedział”. Propozycja: bez zasobnika lub
  przy czasie z zegara pokazać okno podsumowania.
- **A10** (pewne) Pobrany MSI aktualizacji zostaje w `%TEMP%` (kilkadziesiąt MB na wersję).
- **A11** (prawdopodobne) Podgląd przy 300% może zająć 0,6–1 GB RAM (limit 8 stron zamiast limitu pamięci).
- **A12** (pewne) „Zakończ” w zasobniku i X zamykają program w trakcie podpisu — zostaje widoczny plik `.tmp`.
- **A13** (prawdopodobne) Kopia uruchomiona jako administrator blokuje zwykłe uruchomienie (cichy błąd).

Ograniczenie (nie błąd): strony z obrotem `/Rotate` są w podglądzie odrzucane — dokumentu z samymi
obróconymi stronami (np. skany poziome) nie da się podpisać z wizualizacją.

### 4. Proponowane pakiety zmian

| Pakiet | Zawartość | Nakład | Wydanie |
|---|---|---|---|
| **A. Pilne poprawki podpisu** | C1, C3, C4, C5, C6, C10 + testy | ok. 1 dzień | 3.1.0.4 |
| **B. Stabilność aplikacji** | A2, A3, A4, A5, A8, A9, A10, A12, A13 | ok. 1–1,5 dnia | 3.1.0.5 |
| **C. Utwardzenie CI** | S2 (zatwierdzanie wydań), S3, A7, S10 | ok. 0,5 dnia | bez wydania |
| **D. Drobne bezpieczeństwo** | S5, S6, S7, S9 | ok. 0,5 dnia | razem z A lub B |
| **E. Aktualny PDFium** | S4 | ok. 0,5 dnia + test | osobne wydanie |
| **F. Podpisywanie kodu** | S1 (+ S8) | 1–2 dni + zakup certyfikatu | 3.2 |
| **G. Czyste odinstalowanie** | A6 | ok. 1 dzień | razem z B lub osobno |
| **H. Rzadkie przypadki** | C2, C7, C8, C9, A1, A11, obrócone strony | wg potrzeb | — |

Rekomendacja kolejności: **A → C → B+D → E → F**, pozostałe wg potrzeb. Pakiet C (zatwierdzanie wydań)
zmienia procedurę — wydanie będzie czekać na jedno kliknięcie zatwierdzenia w GitHub.

Decyzje potrzebne od Ciebie:
1. Które pakiety realizować (i czy w proponowanej kolejności)?
2. S2: zatwierdzanie każdego wydania kliknięciem w GitHub — tak/nie?
3. S1: czy jest budżet na certyfikat podpisu kodu (Azure Trusted Signing / OV)?
4. A1: czy są komputery z działającą wersją 3.0.x?

---

## 8. Test z prawdziwą kartą kwalifikowaną

Przeniesione z `docs/TESTY.md` (29.12.2026), treść bez zmian.

Przed testem:

- [ ] Sterownik producenta karty jest zainstalowany (np. proCertum CardManager, SimplySign Desktop, Szafir), a certyfikat jest widoczny w Windows:
      `Win+R` → `certmgr.msc` → *Osobisty* → *Certyfikaty*.
- [ ] W *Ustawieniach* programu jest adres serwera znacznika czasu (domyślnie `http://time.certum.pl`); przycisk **Sprawdź połączenie** pokazuje „Połączenie … działa”.
- [ ] Przygotuj testowy plik PDF, np. wniosek z SZUP.

### 1. Lista certyfikatów

- [ ] Po uruchomieniu `PodpiszPdf.exe` na liście jest certyfikat z karty: imię i nazwisko, wystawca, data ważności.
- [ ] Certyfikat kwalifikowany ma gwiazdkę ★ i pogrubienie.
- [ ] Na liście **nie ma** certyfikatów bez klucza prywatnego, przeterminowanych ani służących tylko do logowania/szyfrowania.
- [ ] Wyjmij kartę, kliknij **Odśwież listę**: certyfikat znika albo podpis zakończy się komunikatem o braku karty (niektóre sterowniki zostawiają certyfikat w magazynie).

### 2. Podpis

- [ ] Przeciągnij plik PDF do okna. Wybierz certyfikat, kliknij **Podpisz**.
- [ ] Otwiera się podgląd wszystkich stron; podpis jest wstępnie w położeniu z ustawień. Przewiń, kliknij inne
      miejsce (także na innej stronie) — prostokąt podpisu przenosi się tam. Kliknij **Podpisz**.
- [ ] Podgląd bez zakładek trybu: kliknięcie umieszcza podpis (na start imię i nazwisko 11 pt), przeciągnięcie po stronie rysuje nowy rozmiar; podpis da się przesunąć, a każdy z 8 uchwytów (narożniki i środki boków) zmienia rozmiar z zachowaniem proporcji.
- [ ] Przeciągnij myszą na stronie — rysuje się prostokąt o stałych proporcjach z rozmiarem w mm; po puszczeniu
      przycisku podpis ma ten rozmiar. Kolejne kliknięcie (i następny dokument) używa ostatniego rozmiaru.
- [ ] W pliku wynikowym podpis jest dokładnie w wskazanym miejscu, bez ramki; logo jest ostre przy dużym powiększeniu.
- [ ] Pojawia się okno PIN-u **sterownika karty** (nie programu PodpiszPdf), na wierzchu.
- [ ] Po wpisaniu PIN-u: komunikat o powodzeniu, podpisany dokument zastępuje oryginał (bez dodatkowych plików).
- [ ] Ustawienia → *Zapisuj jako nowy plik z przyrostkiem* włączone: obok oryginału powstaje `…_podpisany.pdf`, oryginał bez zmian.
- [ ] Plik otwarty w Acrobacie podczas podpisu (zastępowanie oryginału) → zrozumiały komunikat, oryginał nienaruszony.
- [ ] Wizualizacja na stronie: imię i nazwisko, stanowisko (jeśli ustawione), logo (jeśli ustawione), data i godzina.
- [ ] Przy kolejnym uruchomieniu zaznaczony jest ostatnio użyty certyfikat.

### 3. Menu kontekstowe i zasobnik

- [ ] Prawy przycisk na pliku PDF w Eksploratorze → **Podpisz w PodpiszPdf** (Windows 11: *Pokaż więcej opcji*) —
      program otwiera podgląd tego pliku.
- [ ] Zminimalizuj program — znika z paska zadań, ikona jest obok zegara. Podpisz plik z menu kontekstowego —
      otwiera się działające okno (nie druga kopia programu).
- [ ] Prawy przycisk na ikonie w zasobniku → *Ustawienia…* otwiera okno na stronie ustawień.
- [ ] Prawy przycisk na ikonie w zasobniku → *Ustaw jako domyślną aplikację do PDF…*: okienko z instrukcją, potem
      Ustawienia Windows → Aplikacje domyślne na PodpiszPdf; gdy PodpiszPdf już jest domyślny — informacja o tym.
- [ ] Ustawienia → *Wygląd podpisu*: każdy z 6 motywów zmienia podgląd w ustawieniach; podpis w wybranym motywie wygląda jak podgląd.
- [ ] Dwuklik na ikonie w zasobniku przywraca okno; *Zakończ* w menu ikony zamyka program.
- [ ] *Zakończ* (albo X) w trakcie podpisu — komunikat „Trwa praca programu”, program się nie zamyka; przy otwartym
      podglądzie — pytanie, czy zamknąć.
- [ ] Okno schowane w zasobniku przy otwartych ustawieniach: skrót z menu Start pokazuje okno.
- [ ] Zaznacz kilka plików PDF i otwórz je naraz (Enter), gdy program nie działa — jedno okno, pliki podpisują się
      po kolei, bez ostrzeżenia o „starszej wersji”.
- [ ] Ustawienia → *Minimalizuj po podpisaniu* włączone: po podpisie nie ma okienka z podsumowaniem, okno chowa się do zasobnika, a dymek pokazuje nazwę podpisanego pliku.
      Przy wyłączonym *Minimalizuj do zasobnika* opcja jest wyszarzona; gdy serwer znacznika czasu nie odpowiedział,
      okienko z podsumowaniem (czas z zegara komputera) pojawia się zawsze.
- [ ] Certyfikat niekwalifikowany → przed podglądem pytanie „Ten certyfikat nie jest kwalifikowany…”.
- [ ] Wyłączenie opcji menu kontekstowego w ustawieniach usuwa pozycję z menu.

### 4. Autostart i aktualizacja

- [ ] W *Ustawieniach* zaznacz „Uruchamiaj przy logowaniu do Windows” → OK. W `%APPDATA%\PodpiszPdf` jest
      `PodpiszPdf.exe`; w *Menedżerze zadań → Autostart* jest PodpiszPdf.
- [ ] Wyloguj się i zaloguj — program działa w zasobniku (bez okna). Menu kontekstowe pliku PDF otwiera go.
- [ ] Gdy program działa w zasobniku, uruchom pobrany plik **nowszej** wersji — pojawia się ostrzeżenie
      z pytaniem o zamknięcie działającego programu. *Tak* → otwiera się nowa wersja (numer w tytule okna),
      a plik w `%APPDATA%\PodpiszPdf` ma nową wersję (*Właściwości → Szczegóły*).
- [ ] Uruchom **starszą** wersję, gdy działa nowsza — ostrzeżenie, że działa nowsza wersja; plik w AppData się nie zmienia.
- [ ] Odznacz autostart → wpis znika z *Menedżera zadań → Autostart*.

### 4a. Wersja 3.0: aplikacja domyślna, menu Windows 11, aktualizacje

- [ ] *Ustawienia → Program → Ustaw jako domyślną…* → w Ustawieniach Windows wybierz PodpiszPdf dla `.pdf`.
      Pliki PDF zachowują ikonę Acrobata.
- [ ] Dwuklik pliku PDF → okno **Podpisz / Przeglądaj**. *Przeglądaj* otwiera Acrobat Reader; *Podpisz* otwiera podgląd
      do wskazania miejsca podpisu (także gdy program działa w zasobniku).
- [ ] Zaznacz „Zapamiętaj mój wybór” → kolejne otwarcie PDF działa bez pytania; zmiana w *Ustawienia → Program → Po otwarciu pliku PDF*.
- [ ] Zaznacz „Zapamiętaj mój wybór”, gdy program działa w zasobniku, i podpisz plik — wybór nadal jest zapamiętany
      (Ustawienia → Program → Po otwarciu pliku PDF).
- [ ] (Windows 11) *Ustawienia → Program → Nowe menu kontekstowe Windows 11*: *Dodaj do menu* (certyfikat dodaje
      instalator MSI; bez niego opis każe zainstalować program ponownie). Prawy przycisk na PDF → **Podpisz w PodpiszPdf** od razu w menu, bez *Pokaż więcej opcji*;
      działa także, gdy program nie jest uruchomiony i gdy jest w zasobniku. *Usuń z menu* usuwa pozycję.
- [ ] *Ustawienia → Informacje → Sprawdź teraz*: przy najnowszej wersji — „Masz najnowszą wersję”.
- [ ] Ze starszą wersją 3.x w `%APPDATA%\PodpiszPdf`: pasek „Dostępna nowa wersja” → *Zaktualizuj teraz* → program
      uruchamia się ponownie w nowej wersji (numer w tytule), na pasku stanu „Zaktualizowano PodpiszPdf…”.
- [ ] *Zaktualizuj teraz* → *Nie* w oknie UAC: program wraca w dotychczasowej wersji z komunikatem „Aktualizacja
      anulowana”; inny błąd instalatora — „Aktualizacja nie powiodła się (kod …)”. Folder
      `%TEMP%\PodpiszPdf-aktualizacja` znika przy następnym starcie.
- [ ] *Ustawienia → Znacznik czasu*: podany login przy adresie `http://` — zapis odmawia („adres musi zaczynać się od https://”).
- [ ] Odinstaluj PodpiszPdf (*Ustawienia Windows → Aplikacje*): znika „Podpisz w PodpiszPdf” z obu menu kontekstowych,
      PodpiszPdf z listy aplikacji do PDF i autostart; dwuklik na PDF (jeśli PodpiszPdf był domyślny) pyta o aplikację.
      `%APPDATA%\PodpiszPdf` (ustawienia, logo) zostaje — usuń ręcznie, jeśli niepotrzebny. Sprzątanie dotyczy
      użytkownika, który odinstalowuje.

### 5. Błędy

- [ ] Zły PIN → komunikat „Nieprawidłowy PIN…” (nie wpisuj złego PIN-u więcej niż raz — grozi blokadą karty).
- [ ] *Anuluj* w oknie PIN-u → „Podpisywanie zostało anulowane”.
- [ ] Brak karty w czytniku → komunikat o braku karty.
- [ ] Wyłączona sieć (lub zły adres TSA) → komunikat o niedostępnym serwerze znacznika czasu; oryginał się nie zmienia.
- [ ] Plik wynikowy otwarty w Adobe Reader podczas ponownego podpisu → komunikat, że plik jest otwarty w innym programie.

### 6. Weryfikacja podpisanego pliku

- [ ] **Adobe Acrobat Reader**: panel *Podpisy* — „Podpis jest ważny”, „Podpis zawiera osadzony znacznik czasu”.
      (Jeśli Reader pisze, że tożsamość jest nieznana: *Edycja → Preferencje → Podpisy → Weryfikacja → Więcej…* →
      zaznacz *Sprawdzanie poprawności przy użyciu certyfikatów Windows* oraz zaufane listy EUTL.)
- [ ] **Weryfikator gov.pl** (https://www.gov.pl/web/gov/zweryfikuj-podpisany-dokument) lub **EU DSS**
      (https://ec.europa.eu/digital-building-blocks/DSS/webapp-demo/validation): format **PAdES-BASELINE-T**
      (lub **PAdES-BASELINE-LT**, gdy włączono tę opcję), podpis kwalifikowany (QES), wynik *TOTAL_PASSED*.
- [ ] Podpisz już podpisany plik drugi raz (np. drugą osobą): oba podpisy są ważne.

Wyniki (zrzuty ekranu z Adobe i z raportu weryfikatora) prosimy odesłać wraz z nazwą karty/usługi i wersją sterownika.

### 7. macOS (karta i czytnik na Macu)

- [ ] Zainstaluj oprogramowanie karty dla macOS (np. proCertum CardManager), włóż kartę. Otwórz
      `PodpiszPdf-macOS-AppleSilicon.dmg` (albo `-Intel`), przeciągnij PodpiszPdf do Aplikacji, uruchom
      (prawy przycisk → „Otwórz” przy pierwszym razie).
- [ ] Lista certyfikatów: certyfikat kwalifikowany z karty z dopiskiem „karta …”. Gdy pusta — *Ustawienia → Karta*:
      „Znalezione biblioteki” i ewentualnie *Wskaż bibliotekę…* (zanotuj ścieżkę biblioteki — dopiszemy ją do
      wyszukiwania automatycznego).
- [ ] Podpis: podgląd, wskazanie miejsca (kliknięcie, rysowanie, przesuwanie, 8 uchwytów), okno PIN-u, wynik
      „Dokument został podpisany” → *Pokaż w Finderze*.
- [ ] Zły PIN (raz!) → „Błędny PIN.” i ponowne okno PIN-u; *Anuluj* → „Podpisywanie anulowane.”
- [ ] Finder: plik PDF → *Otwórz za pomocą → PodpiszPdf* → od razu podgląd do podpisu.
- [ ] Podpisany plik w weryfikatorze (punkt 6) — PAdES-BASELINE-T, QES.
