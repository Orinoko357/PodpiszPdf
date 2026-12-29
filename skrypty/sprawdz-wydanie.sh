#!/usr/bin/env bash
# Kontrola wydania PodpiszPdf dla opiekuna programu: przed wydaniem (stan main,
# numer wersji) i po wydaniu (komplet plików, sumy SHA-256, podpis aktualizacji
# tak, jak sprawdza go program). Skrypt niczego nie wydaje i nie zmienia na
# GitHubie; wydanie tworzy przebieg Build (zadanie „wydanie”). Opis: plik
# docs/podpiszpdf-informacje-i-historia.md, sekcja 2, „Procedura wydania
# i aktualizacji”.
#
# Użycie:
#   sprawdz-wydanie.sh przed [--proba]
#   sprawdz-wydanie.sh po [--zachowaj] [WERSJA]
#
# Opcje:
#   --proba      (przed) bez git pull: tylko git fetch i porównanie z origin/main
#   --zachowaj   (po) zostawia pobrane pliki wydania w ~/kopie/podpiszpdf-v<WERSJA>
#                (instalator do ręcznej instalacji lub powrotu do tej wersji)
#   -h, --pomoc  ta pomoc
#
# Wymaga: bash, git, curl, openssl, python3 (Linux, macOS, WSL).
# Repozytorium: katalog nad skryptem. Tryb po bierze klucze publiczne z kodu
# wydanej wersji (znacznik v<WERSJA> z origin, lokalne znaczniki bez zmian). Token GitHub (opcjonalny, przy limicie
# zapytań API) czytany ze zmiennej GH_TOKEN i podawany curl przez stdin, nigdy
# w poleceniu ani na ekranie.
#
# Zmienne środowiska (do prób; zwykle nie trzeba ich ustawiać):
#   PODPISZPDF_API (https://api.github.com/repos/Orinoko357/PodpiszPdf),
#   PODPISZPDF_KOPIE (~/kopie), PODPISZPDF_ZAPAS_MB (zapas miejsca, 200).

# Polskie cudzysłowy „…” w komunikatach są zamierzone (SC1111).
# shellcheck disable=SC1111

set -euo pipefail
umask 077

GLOWNY=$(cd "$(dirname "$0")/.." && pwd)
API=${PODPISZPDF_API:-https://api.github.com/repos/Orinoko357/PodpiszPdf}
KOPIE=${PODPISZPDF_KOPIE:-$HOME/kopie}
ZAPAS_MB=${PODPISZPDF_ZAPAS_MB:-200}
CSPROJ=src/PodpiszPdf/PodpiszPdf.csproj
KLUCZE=src/PodpiszPdf.Core/PodpisAktualizacji.cs
PLIKI=(PodpiszPdf.msi PodpiszPdf.msi.sha256 PodpiszPdf.msi.sig PodpiszPdf.cer
       PodpiszPdf-macOS-AppleSilicon.dmg PodpiszPdf-macOS-AppleSilicon.dmg.sha256
       PodpiszPdf-macOS-Intel.dmg PodpiszPdf-macOS-Intel.dmg.sha256)

blad() { echo "BŁĄD: $*" >&2; exit 1; }
krok() { printf '\n== %s\n' "$*"; }
info() { printf '   %s\n' "$*"; }
pomoc() { sed -n '2,/^$/{s/^# \{0,1\}//;p}' "$0"; }

TRYB=""
PROBA=0
ZACHOWAJ=0
WERSJA=""
while [ $# -gt 0 ]; do
    case "$1" in
        przed|po) [ -z "$TRYB" ] || blad "podano dwa tryby"; TRYB=$1 ;;
        --proba) PROBA=1 ;;
        --zachowaj) ZACHOWAJ=1 ;;
        -h|--pomoc) pomoc; exit 0 ;;
        -*) blad "nieznana opcja: $1 (pomoc: $0 --pomoc)" ;;
        *) [[ "$1" =~ ^v?[0-9]+(\.[0-9]+){1,3}$ ]] || blad "nieprawidłowa wersja: $1"
           WERSJA=${1#v} ;;
    esac
    shift
done
[ -n "$TRYB" ] || blad "podaj tryb: przed albo po (pomoc: $0 --pomoc)"
[ "$TRYB" = przed ] || [ "$PROBA" -eq 0 ] || blad "--proba dotyczy trybu przed"
[ "$TRYB" = po ] || [ "$ZACHOWAJ" -eq 0 ] || blad "--zachowaj dotyczy trybu po"
[ "$TRYB" = po ] || [ -z "$WERSJA" ] || blad "wersję podaje się tylko w trybie po"
for p in git curl openssl python3; do command -v "$p" > /dev/null || blad "brak programu: $p"; done

# Pobranie adresu; token (jeśli jest) idzie do curl przez stdin (-K -).
# Opcjonalny $3: plik na nagłówki odpowiedzi (stronicowanie API).
pobierz() {
    local adres=$1 cel=$2 naglowki=${3:-/dev/null}
    if [ -n "${GH_TOKEN:-}" ] && [[ "$adres" == https://api.github.com/* ]]; then
        printf 'header = "Authorization: Bearer %s"\n' "$GH_TOKEN" |
            curl -fsSL -K - -H 'Accept: application/vnd.github+json' -D "$naglowki" -o "$cel" "$adres"
    else
        curl -fsSL -H 'Accept: application/vnd.github+json' -D "$naglowki" -o "$cel" "$adres"
    fi
}

# Cała lista wydań: API GitHub dzieli ją na strony (nagłówek Link, rel="next").
# Pobiera kolejne strony do ostatniej; nazwy plików stron trafiają do $T/strony.txt.
# Następna strona tylko z api.github.com; więcej niż MAKS_STRON stron to błąd (lista niepełna).
MAKS_STRON=20
pobierz_wydania() {
    local adres="$API/releases?per_page=100" n=0
    : > "$T/strony.txt"
    while [ -n "$adres" ]; do
        n=$((n + 1))
        [ "$n" -le "$MAKS_STRON" ] || blad "lista wydań ma więcej niż $MAKS_STRON stron; przerwano, lista byłaby niepełna"
        pobierz "$adres" "$T/wydania-$n.json" "$T/naglowki-$n.txt" ||
            blad "nie udało się pobrać listy wydań (strona $n)"
        echo "$T/wydania-$n.json" >> "$T/strony.txt"
        adres=$(tr -d '\r' < "$T/naglowki-$n.txt" | grep -i '^link:' |
            sed -n 's/.*<\([^>]*\)>; *rel="next".*/\1/p' | head -n 1 || true)
        [ -z "$adres" ] || [[ "$adres" == https://api.github.com/* ]] ||
            blad "nieoczekiwany adres następnej strony listy wydań: $adres"
    done
}

# Wersja do czterech liczb, jak w programie (4.3 → 4.3.0.0).
normalizuj() { python3 -I -c 'import sys; c=(sys.argv[1].split(".")+["0"]*4)[:4]; print(".".join(str(int(x)) for x in c))' "$1"; }
# Czy $1 > $2 (wersje znormalizowane).
nowsza() { python3 -I -c 'import sys; a,b=[tuple(map(int,x.split("."))) for x in sys.argv[1:3]]; sys.exit(0 if a>b else 1)' "$1" "$2"; }

# Najnowsze wydanie PodpiszPdf ze stron listy (pliki wymienione w $1) (jak Aktualizacje.NajnowszeWydanie): znacznik
# v<numer>, bez roboczych i przedpremierowych; wydania weryfikator-v… pomijane. Wypisuje:
# wiersz „WERSJA<TAB>ZNACZNIK”, potem „NAZWA<TAB>ROZMIAR<TAB>ADRES” dla każdego pliku.
# Kody: 0 jest wydanie, 3 poprawna lista bez wydań PodpiszPdf, 4 odpowiedź nie jest
# pełną listą wydań (zły JSON, obiekt błędu API, limit zapytań, wpis bez tag_name).
najnowsze() {
    python3 -I - "$1" <<'PY'
import json, re, sys
lista = []
for n, plik in enumerate(open(sys.argv[1], encoding="utf-8").read().split("\n")[:-1], 1):
    try:
        strona = json.load(open(plik, encoding="utf-8"))
    except (ValueError, UnicodeDecodeError) as e:
        print("odpowiedź API (strona %d) nie jest poprawnym JSON: %s" % (n, e), file=sys.stderr)
        sys.exit(4)
    if not isinstance(strona, list) or not all(isinstance(w, dict) for w in strona):
        opis = strona.get("message", "") if isinstance(strona, dict) else type(strona).__name__
        print("odpowiedź API (strona %d) nie jest listą wydań: %s" % (n, str(opis)[:200]), file=sys.stderr)
        sys.exit(4)
    for w in strona:
        z = w.get("tag_name")
        if not isinstance(z, str) or not z.strip():
            print("odpowiedź API (strona %d) jest niepełna: wydanie bez tag_name" % n, file=sys.stderr)
            sys.exit(4)
    lista += strona
naj = None
for w in lista:
    if w.get("draft") or w.get("prerelease"):
        continue
    z = w["tag_name"]
    if not re.fullmatch(r"[vV][0-9]+(\.[0-9]+){1,3}", z):
        continue
    c = (z[1:].split(".") + ["0"] * 4)[:4]
    k = tuple(int(x) for x in c)
    if naj is None or k > naj[0]:
        naj = (k, w)
if naj is None:
    sys.exit(3)
k, w = naj
print(".".join(map(str, k)) + "\t" + w["tag_name"])
for a in w.get("assets") or []:
    print("%s\t%s\t%s" % (a.get("name", ""), a.get("size", 0), a.get("browser_download_url", "")))
PY
}

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

przed() {
    krok "Repozytorium: $GLOWNY"
    git -C "$GLOWNY" rev-parse --git-dir > /dev/null 2>&1 || blad "to nie jest repozytorium git"
    local galaz
    galaz=$(git -C "$GLOWNY" rev-parse --abbrev-ref HEAD)
    [ "$galaz" = main ] || blad "wydanie robi się z main, a bieżąca gałąź to $galaz"
    local stan
    stan=$(git -C "$GLOWNY" status --porcelain) || blad "git status zakończył się błędem; nie da się sprawdzić kopii roboczej"
    [ -z "$stan" ] || blad "są niezatwierdzone zmiany (git status)"
    git -C "$GLOWNY" fetch -q origin main || blad "nie udało się pobrać origin/main (git fetch)"
    local lokalny zdalny
    lokalny=$(git -C "$GLOWNY" rev-parse HEAD)
    zdalny=$(git -C "$GLOWNY" rev-parse origin/main)
    if [ "$lokalny" != "$zdalny" ]; then
        git -C "$GLOWNY" merge-base --is-ancestor HEAD origin/main ||
            blad "lokalne main ma commity spoza origin/main; wyrównaj ręcznie"
        if [ "$PROBA" -eq 1 ]; then
            info "próba: main za origin/main o $(git -C "$GLOWNY" rev-list --count HEAD..origin/main) commit(y); bez git pull"
        else
            info "$ git pull --ff-only origin main"
            git -C "$GLOWNY" pull -q --ff-only origin main
        fi
    fi
    local zrodlo=origin/main
    info "main: $(git -C "$GLOWNY" log -1 --format='%h %s' "$zrodlo")"

    krok "Wersja w $CSPROJ"
    local w
    w=$(git -C "$GLOWNY" show "$zrodlo:$CSPROJ" | sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' | head -n 1)
    [ -n "$w" ] || blad "brak <Version> w $CSPROJ"
    # Build wpisuje <Version> dosłownie do znacznika i do podpisanej wiadomości, a program
    # sprawdza podpis z wersją czteroczęściową; obie postacie muszą być identyczne.
    [[ "$w" =~ ^(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*)){3}$ ]] ||
        blad "<Version> $w: wymagane cztery liczby bez zer wiodących (np. 4.3.0.3), inaczej podpis aktualizacji nie przejdzie w programie"
    info "w repozytorium: $w"

    krok "Ostatnie wydanie (to, które widzi program)"
    pobierz_wydania
    local wydana="" kod=0
    najnowsze "$T/strony.txt" > "$T/najnowsze.txt" || kod=$?
    case $kod in
        0) wydana=$(head -n 1 "$T/najnowsze.txt" | cut -f1) ;;
        3) ;;
        *) blad "nie da się ustalić ostatniego wydania (odpowiedź API wyżej)" ;;
    esac
    info "wydana: ${wydana:-brak wydań}"
    kod=0
    git -C "$GLOWNY" ls-remote --exit-code --tags origin "refs/tags/v$w" > /dev/null 2> "$T/ls-remote.txt" || kod=$?
    case $kod in
        0) blad "znacznik v$w już istnieje; podnieś <Version> (ostatnia liczba +1), jeśli zmiana dotyczy programu" ;;
        2) info "znacznik v$w: jeszcze nie istnieje" ;;
        *) cat "$T/ls-remote.txt" >&2; blad "nie udało się sprawdzić znaczników w origin (git ls-remote, kod $kod)" ;;
    esac
    [ -z "$wydana" ] || nowsza "$w" "$wydana" ||
        blad "wersja $w nie jest wyższa niż wydana $wydana; program by jej nie pobrał"

    krok "Klucze podpisu aktualizacji w $KLUCZE ($zrodlo)"
    local n
    n=$(git -C "$GLOWNY" show "$zrodlo:$KLUCZE" | grep -o '"MFkw[A-Za-z0-9+/=]*"' | sort -u | wc -l)
    [ "$n" -eq 2 ] || blad "w $KLUCZE jest $n różnych kluczy publicznych, oczekiwane 2 (główny i zapasowy)"
    info "kluczy publicznych: 2 (główny i zapasowy)"

    krok "Gotowe do wydania $w"
    info "1. Przebieg Build dla main (Actions) zielony: build i macos."
    info "2. Zadanie „wydanie” czeka na zatwierdzenie: Review deployments → Approve (właściciel)."
    info "3. Po wydaniu: $0 po $w"
}

po() {
    krok "Ostatnie wydanie (to, które widzi program)"
    pobierz_wydania
    local kod=0
    najnowsze "$T/strony.txt" > "$T/najnowsze.txt" || kod=$?
    case $kod in
        0) ;;
        3) blad "brak wydań PodpiszPdf (znacznik v<numer>)" ;;
        *) blad "nie da się ustalić ostatniego wydania (odpowiedź API wyżej)" ;;
    esac
    local naglowek w znacznik
    naglowek=$(head -n 1 "$T/najnowsze.txt")
    w=${naglowek%%$'\t'*}
    znacznik=${naglowek#*$'\t'}
    info "najnowsze: $znacznik"
    [ "$znacznik" = "v$w" ] ||
        info "uwaga: znacznik $znacznik nie ma postaci v$w (cztery liczby); program sprawdza podpis dla $w"
    if [ -n "$WERSJA" ] && [ "$(normalizuj "$WERSJA")" != "$w" ]; then
        blad "najnowsze wydanie to $w, a nie $(normalizuj "$WERSJA"); program pobrałby $w"
    fi

    krok "Komplet plików"
    local p rozmiar=0 linia
    for p in "${PLIKI[@]}"; do
        linia=$(awk -F'\t' -v n="$p" 'NR > 1 && $1 == n' "$T/najnowsze.txt")
        [ -n "$linia" ] || blad "w wydaniu brak pliku $p"
        rozmiar=$((rozmiar + $(cut -f2 <<< "$linia")))
    done
    info "komplet: ${#PLIKI[@]} plików, $((rozmiar / 1048576)) MB"

    krok "Miejsce na dysku ($T)"
    local wolne
    wolne=$(df -Pk "$T" | awk 'NR == 2 {print int($4 / 1024)}')
    [ "$wolne" -ge $((rozmiar / 1048576 + ZAPAS_MB)) ] ||
        blad "za mało miejsca: wolne $wolne MB, potrzeba $((rozmiar / 1048576 + ZAPAS_MB)) MB"
    info "wolne $wolne MB"

    krok "Pobranie"
    mkdir "$T/pliki"
    for p in "${PLIKI[@]}"; do
        pobierz "$(awk -F'\t' -v n="$p" 'NR > 1 && $1 == n {print $3}' "$T/najnowsze.txt")" "$T/pliki/$p" ||
            blad "nie udało się pobrać $p"
    done
    info "pobrano"

    krok "Sumy SHA-256"
    local oczekiwana faktyczna
    for p in PodpiszPdf.msi PodpiszPdf-macOS-AppleSilicon.dmg PodpiszPdf-macOS-Intel.dmg; do
        oczekiwana=$(cut -d' ' -f1 "$T/pliki/$p.sha256" | tr 'A-F' 'a-f')
        faktyczna=$(openssl dgst -sha256 -r "$T/pliki/$p" | cut -d' ' -f1)
        [ "$oczekiwana" = "$faktyczna" ] || blad "suma $p się nie zgadza"
        info "$p: zgodna"
    done

    krok "Podpis aktualizacji (jak PodpisAktualizacji.cs)"
    # Klucze z kodu wydanej wersji (znacznik w origin), nie z bieżącej kopii roboczej.
    git -C "$GLOWNY" rev-parse --git-dir > /dev/null 2>&1 || blad "to nie jest repozytorium git: $GLOWNY"
    # Pobranie bez celu: tylko do FETCH_HEAD, lokalne znaczniki zostają nietknięte.
    git -C "$GLOWNY" fetch -q --no-tags origin "refs/tags/$znacznik" ||
        blad "nie udało się pobrać znacznika $znacznik z origin"
    local zrodlo lokalny_zn
    zrodlo=$(git -C "$GLOWNY" rev-parse --verify -q "FETCH_HEAD^{commit}") ||
        blad "znacznik $znacznik w origin nie wskazuje commita"
    info "klucze z: $KLUCZE w $znacznik z origin (${zrodlo:0:7})"
    if lokalny_zn=$(git -C "$GLOWNY" rev-parse --verify -q "refs/tags/$znacznik^{commit}"); then
        [ "$lokalny_zn" = "$zrodlo" ] ||
            info "uwaga: lokalny znacznik $znacznik wskazuje ${lokalny_zn:0:7}, a w origin ${zrodlo:0:7}; lokalnego nie zmieniono, użyto origin"
    fi
    git -C "$GLOWNY" show "$zrodlo:$KLUCZE" > "$T/klucze.cs" 2> /dev/null || blad "brak $KLUCZE w $znacznik"
    kod=0
    git -C "$GLOWNY" diff --quiet "$zrodlo" -- "$KLUCZE" 2> /dev/null || kod=$?
    case $kod in
        0) ;;
        1) info "uwaga: lokalny $KLUCZE różni się od $znacznik (zmiany w gałęzi lub niezatwierdzone); użyto $znacznik" ;;
        *) blad "git diff zakończył się błędem (kod $kod)" ;;
    esac
    local stan
    stan=$(git -C "$GLOWNY" status --porcelain) || blad "git status zakończył się błędem; nie da się sprawdzić kopii roboczej"
    [ -z "$stan" ] || info "uwaga: w kopii roboczej są niezatwierdzone zmiany (git status)"
    local n
    n=$(grep -o '"MFkw[A-Za-z0-9+/=]*"' "$T/klucze.cs" | sort -u | wc -l)
    [ "$n" -eq 2 ] || blad "w $KLUCZE ($znacznik) jest $n różnych kluczy publicznych, oczekiwane 2"
    local sha klucz i=0 ktory=""
    sha=$(cut -d' ' -f1 "$T/pliki/PodpiszPdf.msi.sha256" | tr 'a-f' 'A-F')
    printf 'PodpiszPdf-aktualizacja\nwersja=%s\nplik=PodpiszPdf.msi\nsha256=%s\n' "$w" "$sha" > "$T/wiadomosc.txt"
    openssl base64 -d -A -in "$T/pliki/PodpiszPdf.msi.sig" -out "$T/podpis.der" 2> /dev/null ||
        blad "podpis nie jest w formacie base64"
    while read -r klucz; do
        i=$((i + 1))
        printf '%s' "$klucz" | openssl base64 -d -A -out "$T/klucz.der"
        if openssl dgst -sha256 -verify "$T/klucz.der" -keyform DER -signature "$T/podpis.der" "$T/wiadomosc.txt" > /dev/null 2>&1; then
            ktory=$i; break
        fi
    done < <(grep -o '"MFkw[A-Za-z0-9+/=]*"' "$T/klucze.cs" | tr -d '"')
    [ -n "$ktory" ] || blad "podpis nieważny dla wszystkich kluczy; program zablokuje tę aktualizację"
    info "ważny (klucz $ktory: $([ "$ktory" = 1 ] && echo główny || echo zapasowy))"

    if [ "$ZACHOWAJ" -eq 1 ]; then
        krok "Kopia plików wydania"
        local cel=$KOPIE/podpiszpdf-v$w
        [ ! -e "$cel" ] || blad "$cel już istnieje; usuń go albo pomiń --zachowaj"
        mkdir -p "$KOPIE"
        mv "$T/pliki" "$cel"
        info "$cel"
    fi

    krok "Wydanie $w sprawdzone. Oględziny na komputerze użytkownika:"
    info "1. Windows: pasek „Dostępna nowa wersja” → Zaktualizuj teraz (albo Ustawienia → Informacje → Sprawdź teraz);"
    info "   po restarcie Ustawienia → Informacje pokazują $w."
    info "2. Podpis próbny dokumentu kartą; podgląd i wizualizacja podpisu jak przed aktualizacją."
    info "3. Ustawienia (logo, miejsce podpisu, znacznik czasu) zachowane; menu kontekstowe „Podpisz” działa."
    info "4. macOS: program pokazuje odnośnik do nowego obrazu DMG; po instalacji uruchamia się i podpisuje."
}

"$TRYB"
