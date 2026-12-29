#!/usr/bin/env bash
# Próba skryptu sprawdz-wydanie.sh na sztucznym repozytorium i sztucznej liście
# wydań w katalogu tymczasowym (adresy file://, klucze podpisu tylko do testu,
# atrapa curl dla adresów api.github.com). Bez sieci; niczego nie zmienia poza
# katalogiem tymczasowym. Uruchomienie: bash skrypty/testy/test-sprawdz-wydanie.sh

# Warunki testów są w apostrofach, bo ok() wylicza je dopiero przez eval (SC2016);
# zmienne K i PRZED są czytane wewnątrz tych warunków (SC2034).
# shellcheck disable=SC2016,SC2034

set -euo pipefail
GLOWNY=$(cd "$(dirname "$0")/../.." && pwd)
T=$(mktemp -d)
# ZACHOWAJ=1 zostawia katalog tymczasowy do obejrzenia.
if [ -n "${ZACHOWAJ:-}" ]; then echo "katalog: $T"; else trap 'rm -rf "$T"' EXIT; fi
unset GH_TOKEN

ZALICZONE=0
BLEDY=0
ok() { if eval "$2"; then ZALICZONE=$((ZALICZONE + 1)); else BLEDY=$((BLEDY + 1)); echo "BŁĄD: $1" >&2; fi; }
git_() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@"; }

# Klucze testowe: 1 (w programie jako główny), 2 (zapasowy), 3 (obcy).
for k in 1 2 3; do
    openssl ecparam -name prime256v1 -genkey -noout -out "$T/k$k.pem" 2> /dev/null
    openssl pkey -in "$T/k$k.pem" -pubout -outform DER 2> /dev/null | openssl base64 -A > "$T/k$k.pub"
done

# Repozytorium źródłowe z csproj, plikiem kluczy i skryptem; klon opiekuna.
git init -q --bare "$T/zdalne.git"
git_ init -q "$T/praca"
mkdir -p "$T/praca/src/PodpiszPdf" "$T/praca/src/PodpiszPdf.Core" "$T/praca/skrypty"
ustaw_wersje() { printf '<Project>\n  <PropertyGroup>\n    <Version>%s</Version>\n  </PropertyGroup>\n</Project>\n' "$1" > "$T/praca/src/PodpiszPdf/PodpiszPdf.csproj"; }
ustaw_wersje 4.3.0.3
# Kopia prawdziwego pliku kluczy z kluczami testowymi zamiast wbudowanych (po kolei: główny, zapasowy).
python3 -I -c 'import re, sys
k = iter(open(p).read().strip() for p in sys.argv[2:4])
sys.stdout.write(re.sub(r"\"MFkw[^\"]*\"", lambda m: "\"" + next(k) + "\"", open(sys.argv[1]).read()))' \
    "$GLOWNY/src/PodpiszPdf.Core/PodpisAktualizacji.cs" "$T/k1.pub" "$T/k2.pub" > "$T/praca/src/PodpiszPdf.Core/PodpisAktualizacji.cs"
cp "$GLOWNY/skrypty/sprawdz-wydanie.sh" "$T/praca/skrypty/"
git_ -C "$T/praca" add -A
git_ -C "$T/praca" commit -qm start
git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
git -C "$T/zdalne.git" tag v4.3.0.2 main
git clone -q -b main "$T/zdalne.git" "$T/repo"
S=$T/repo/skrypty/sprawdz-wydanie.sh
ok "plik kluczy ma oba klucze testowe" \
    'grep -qF "$(cat "$T/k1.pub")" "$T/repo/src/PodpiszPdf.Core/PodpisAktualizacji.cs" && grep -qF "$(cat "$T/k2.pub")" "$T/repo/src/PodpiszPdf.Core/PodpisAktualizacji.cs"'

# Pliki wydania i lista wydań (jak API GitHub): w4.3.0.2, nowe 4.3.0.3, weryfikator, robocze i przedpremierowe.
wydanie() { # $1 wersja, $2 klucz podpisu
    local d=$T/wydania/v$1 p
    rm -rf "$d"; mkdir -p "$d"
    for p in PodpiszPdf.msi PodpiszPdf-macOS-AppleSilicon.dmg PodpiszPdf-macOS-Intel.dmg; do
        head -c 300000 /dev/urandom > "$d/$p"
        printf '%s  %s' "$(sha256sum < "$d/$p" | cut -d' ' -f1)" "$p" > "$d/$p.sha256"
    done
    echo cer > "$d/PodpiszPdf.cer"
    printf 'PodpiszPdf-aktualizacja\nwersja=%s\nplik=PodpiszPdf.msi\nsha256=%s\n' "$1" \
        "$(cut -d' ' -f1 "$d/PodpiszPdf.msi.sha256" | tr 'a-f' 'A-F')" > "$T/wiadomosc.txt"
    openssl dgst -sha256 -sign "$T/k$2.pem" "$T/wiadomosc.txt" | openssl base64 -A > "$d/PodpiszPdf.msi.sig"
}
lista() { # wersje wydań PodpiszPdf (z plikami) jako argumenty
    python3 -I - "$T" "$@" > "$T/api/releases" <<'PY'
import json, os, sys
t, wersje = sys.argv[1], sys.argv[2:]
def zal(z):
    d = os.path.join(t, "wydania", z)
    return [{"name": n, "size": os.path.getsize(os.path.join(d, n)),
             "browser_download_url": "file://" + os.path.join(d, n)} for n in sorted(os.listdir(d))]
w = [{"tag_name": "weryfikator-v9.0.0.0", "draft": False, "prerelease": False, "assets": []},
     {"tag_name": "v9.9.9.9", "draft": True, "prerelease": False, "assets": []},
     {"tag_name": "v9.9.9.8", "draft": False, "prerelease": True, "assets": []}]
w += [{"tag_name": "v" + x, "draft": False, "prerelease": False, "assets": zal("v" + x)} for x in wersje]
json.dump(w, sys.stdout)
PY
}
mkdir -p "$T/api"
wydanie 4.3.0.2 1
lista 4.3.0.2
export PODPISZPDF_API=file://$T/api PODPISZPDF_KOPIE=$T/kopie

uruchom() { # zapisuje wyjście do $T/wy i kod do K
    set +e; (cd "$T" && bash "$S" "$@") > "$T/wy" 2>&1; K=$?; set -e
}

# --- przed
uruchom przed
ok "przed: nowa wersja wyżej niż wydana → kod 0" '[ "$K" -eq 0 ] && grep -q "Gotowe do wydania 4.3.0.3" "$T/wy"'
ok "przed: wydana to 4.3.0.2 (weryfikator, robocze i przedpremierowe pominięte)" 'grep -q "wydana: 4.3.0.2" "$T/wy"'
ok "przed: dwa klucze" 'grep -q "kluczy publicznych: 2" "$T/wy"'
ok "przed: znacznik sprawdzony (ls-remote kod 2)" 'grep -q "znacznik v4.3.0.3: jeszcze nie istnieje" "$T/wy"'

# Odpowiedź API: zły JSON i obiekt błędu nie są „brakiem wydań”; pusta lista jest.
cp "$T/api/releases" "$T/releases.dobre"
printf '[{"tag_name": "v4.3' > "$T/api/releases"
uruchom przed
ok "przed: zły JSON z API → błąd, nie gotowe" '[ "$K" -ne 0 ] && grep -q "nie jest poprawnym JSON" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'
uruchom po
ok "po: zły JSON z API → błąd" '[ "$K" -ne 0 ] && grep -q "nie jest poprawnym JSON" "$T/wy"'
printf '{"message": "API rate limit exceeded"}' > "$T/api/releases"
uruchom przed
ok "przed: obiekt zamiast listy → błąd z treścią" '[ "$K" -ne 0 ] && grep -q "nie jest listą wydań: API rate limit" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'
printf '[1, 2]' > "$T/api/releases"
uruchom przed
ok "przed: lista nie-obiektów → błąd" '[ "$K" -ne 0 ] && grep -q "nie jest listą wydań" "$T/wy"'
printf '[]' > "$T/api/releases"
uruchom przed
ok "przed: pusta lista → brak wydań, gotowe" '[ "$K" -eq 0 ] && grep -q "wydana: brak wydań" "$T/wy"'
uruchom po
ok "po: pusta lista → błąd brak wydań" '[ "$K" -ne 0 ] && grep -q "brak wydań PodpiszPdf" "$T/wy"'
printf '[{}]' > "$T/api/releases"
uruchom przed
ok "przed: wpis bez tag_name ([{}]) → błąd, nie gotowe" '[ "$K" -ne 0 ] && grep -q "niepełna: wydanie bez tag_name" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'
printf '[{"tag_name": ""}]' > "$T/api/releases"
uruchom po
ok "po: pusty tag_name → błąd" '[ "$K" -ne 0 ] && grep -q "bez tag_name" "$T/wy"'
printf '[{"tag_name": 4}]' > "$T/api/releases"
uruchom przed
ok "przed: tag_name nie jest tekstem → błąd" '[ "$K" -ne 0 ] && grep -q "bez tag_name" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'
cp "$T/releases.dobre" "$T/api/releases"

# git ls-remote kończy się błędem połączenia (128): to nie jest „brak znacznika”.
mkdir -p "$T/atrapy-git"
PRAWDZIWY_GIT=$(command -v git)
cat > "$T/atrapy-git/git" <<SH
#!/usr/bin/env bash
[ "\$3" = ls-remote ] && { echo "fatal: unable to access origin" >&2; exit 128; }
exec "$PRAWDZIWY_GIT" "\$@"
SH
chmod +x "$T/atrapy-git/git"
PATH=$T/atrapy-git:$PATH uruchom przed
ok "przed: ls-remote kod 128 → błąd, nie gotowe" '[ "$K" -ne 0 ] && grep -q "nie udało się sprawdzić znaczników.*kod 128" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'

# Wersja w csproj: Build bierze ją dosłownie, więc tylko cztery liczby bez zer wiodących.
for zla in 4.3.1 4.3.0.03 4.3.0.3-beta; do
    ustaw_wersje "$zla"; git_ -C "$T/praca" commit -qam "wersja $zla"; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
    uruchom przed --proba
    ok "przed: <Version> $zla → błąd" '[ "$K" -ne 0 ] && grep -q "wymagane cztery liczby" "$T/wy"'
done
ustaw_wersje 4.3.0.3; git_ -C "$T/praca" commit -qam "wersja 4.3.0.3"; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main

# Plik kluczy z jednym kluczem (zapasowy usunięty) → błąd.
cp "$T/praca/src/PodpiszPdf.Core/PodpisAktualizacji.cs" "$T/klucze.dobre"
python3 -I -c 'import sys; p=sys.argv[1]; k=open(sys.argv[2]).read().strip(); s=open(p).read(); open(p,"w").write(s.replace("\"" + k + "\"", "\"\""))' \
    "$T/praca/src/PodpiszPdf.Core/PodpisAktualizacji.cs" "$T/k2.pub"
git_ -C "$T/praca" commit -qam "jeden klucz"; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
uruchom przed --proba
ok "przed: jeden klucz zamiast dwóch → błąd" '[ "$K" -ne 0 ] && grep -q "jest 1 różnych kluczy publicznych, oczekiwane 2" "$T/wy"'
cp "$T/klucze.dobre" "$T/praca/src/PodpiszPdf.Core/PodpisAktualizacji.cs"
git_ -C "$T/praca" commit -qam "dwa klucze"; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
git -C "$T/repo" pull -q --ff-only origin main

echo zmiana > "$T/praca/zmiana.txt"; git_ -C "$T/praca" add -A; git_ -C "$T/praca" commit -qm zmiana
git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
PRZED=$(git -C "$T/repo" rev-parse HEAD)
uruchom przed --proba
ok "przed --proba: bez git pull" '[ "$K" -eq 0 ] && grep -q "bez git pull" "$T/wy" && [ "$(git -C "$T/repo" rev-parse HEAD)" = "$PRZED" ]'
uruchom przed
ok "przed: git pull --ff-only" '[ "$K" -eq 0 ] && [ "$(git -C "$T/repo" rev-parse HEAD)" = "$(git -C "$T/zdalne.git" rev-parse main)" ]'

# git status kończy się błędem bez wyjścia: to nie jest czysta kopia robocza.
cat > "$T/atrapy-git/git" <<SH
#!/usr/bin/env bash
[ "\$3" = status ] && exit 128
exec "$PRAWDZIWY_GIT" "\$@"
SH
PATH=$T/atrapy-git:$PATH uruchom przed
ok "przed: błąd git status → przerwanie, nie gotowe" '[ "$K" -ne 0 ] && grep -q "git status zakończył się błędem" "$T/wy" && ! grep -q "Gotowe" "$T/wy"'

echo brud > "$T/repo/brud.txt"
uruchom przed
ok "przed: niezatwierdzone zmiany → błąd" '[ "$K" -ne 0 ] && grep -q "niezatwierdzone" "$T/wy"'
rm "$T/repo/brud.txt"

git -C "$T/repo" checkout -q -b inna
uruchom przed
ok "przed: inna gałąź niż main → błąd" '[ "$K" -ne 0 ] && grep -q "bieżąca gałąź to inna" "$T/wy"'
git -C "$T/repo" checkout -q main

git_ -C "$T/repo" commit -q --allow-empty -m lokalny
uruchom przed
ok "przed: lokalny commit spoza origin → błąd" '[ "$K" -ne 0 ] && grep -q "commity spoza origin/main" "$T/wy"'
git -C "$T/repo" reset -q --hard origin/main

git -C "$T/zdalne.git" tag v4.3.0.3 main
uruchom przed
ok "przed: znacznik wersji istnieje → błąd" '[ "$K" -ne 0 ] && grep -q "znacznik v4.3.0.3 już istnieje" "$T/wy"'
git -C "$T/zdalne.git" tag -d v4.3.0.3 > /dev/null

ustaw_wersje 4.3.0.1; git_ -C "$T/praca" commit -qam starsza; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
uruchom przed
ok "przed: wersja niższa niż wydana → błąd" '[ "$K" -ne 0 ] && grep -q "nie jest wyższa niż wydana 4.3.0.2" "$T/wy"'
ustaw_wersje 4.3.0.3; git_ -C "$T/praca" commit -qam nowa; git_ -C "$T/praca" push -q "$T/zdalne.git" HEAD:main
git -C "$T/repo" pull -q --ff-only origin main

# --- po
# git pull wyżej pobrał do klonu znacznik v4.3.0.3 (potem usunięty w origin); zaczynamy bez niego.
git -C "$T/repo" tag -d v4.3.0.3 > /dev/null 2>&1 || true
wydanie 4.3.0.3 1
lista 4.3.0.2 4.3.0.3
uruchom po 4.3.0.3
ok "po: brak znacznika wydania w origin → błąd" '[ "$K" -ne 0 ] && grep -q "nie udało się pobrać znacznika v4.3.0.3" "$T/wy"'
git -C "$T/zdalne.git" tag v4.3.0.3 main
uruchom po 4.3.0.3
ok "po: poprawne wydanie → kod 0, klucz główny" '[ "$K" -eq 0 ] && grep -q "ważny (klucz 1: główny)" "$T/wy" && grep -q "Wydanie 4.3.0.3 sprawdzone" "$T/wy"'
ok "po: podaje źródło kluczy (znacznik i commit)" 'grep -qF "w v4.3.0.3 z origin ($(git -C "$T/zdalne.git" rev-parse v4.3.0.3 | cut -c1-7))" "$T/wy"'
ok "po: znacznik nie trafił do lokalnych znaczników" '! git -C "$T/repo" rev-parse -q --verify refs/tags/v4.3.0.3 > /dev/null'
ok "po: czysta kopia bez ostrzeżeń" '! grep -q "uwaga:" "$T/wy"'

# Lokalny znacznik o tej samej nazwie wskazuje inny commit: zostaje bez zmian, klucze z origin.
git_ -C "$T/repo" commit -q --allow-empty -m "lokalny pod znacznik"
git -C "$T/repo" tag v4.3.0.3 HEAD
LOKALNY_ZN=$(git -C "$T/repo" rev-parse v4.3.0.3)
git -C "$T/repo" reset -q --hard origin/main
uruchom po
ok "po: rozbieżny lokalny znacznik → ostrzeżenie, podpis z origin" '[ "$K" -eq 0 ] && grep -q "uwaga: lokalny znacznik v4.3.0.3 wskazuje .*lokalnego nie zmieniono" "$T/wy" && grep -q "ważny (klucz 1: główny)" "$T/wy"'
ok "po: lokalny znacznik zachował swój SHA" '[ "$(git -C "$T/repo" rev-parse v4.3.0.3)" = "$LOKALNY_ZN" ]'
git -C "$T/repo" tag -d v4.3.0.3 > /dev/null

# Lokalny plik kluczy podmieniony (klucz obcy): sprawdzenie i tak bierze klucze ze znacznika.
cp "$T/repo/src/PodpiszPdf.Core/PodpisAktualizacji.cs" "$T/klucze.repo"
sed -i "s#$(cat "$T/k1.pub")#$(cat "$T/k3.pub")#" "$T/repo/src/PodpiszPdf.Core/PodpisAktualizacji.cs"
uruchom po
ok "po: zmieniony lokalny plik kluczy → ostrzeżenie, klucze ze znacznika" '[ "$K" -eq 0 ] && grep -q "ważny (klucz 1: główny)" "$T/wy" && grep -q "uwaga: lokalny .* różni się od v4.3.0.3" "$T/wy" && grep -q "niezatwierdzone zmiany" "$T/wy"'
cp "$T/klucze.repo" "$T/repo/src/PodpiszPdf.Core/PodpisAktualizacji.cs"
ok "po: bez --zachowaj nic nie zostaje w kopiach" '[ ! -e "$T/kopie" ]'
uruchom po v4.3.0.2
ok "po: podana wersja nie jest najnowsza → błąd" '[ "$K" -ne 0 ] && grep -q "najnowsze wydanie to 4.3.0.3" "$T/wy"'
uruchom po --zachowaj
ok "po --zachowaj: pliki w kopiach" '[ "$K" -eq 0 ] && [ "$(ls "$T/kopie/podpiszpdf-v4.3.0.3" | wc -l)" -eq 8 ]'
uruchom po --zachowaj
ok "po --zachowaj: istniejąca kopia nie jest nadpisana" '[ "$K" -ne 0 ] && grep -q "już istnieje" "$T/wy"'

wydanie 4.3.0.3 2; lista 4.3.0.2 4.3.0.3
uruchom po
ok "po: podpis kluczem zapasowym → ważny" '[ "$K" -eq 0 ] && grep -q "klucz 2: zapasowy" "$T/wy"'

wydanie 4.3.0.3 3; lista 4.3.0.2 4.3.0.3
uruchom po
ok "po: podpis obcym kluczem → błąd" '[ "$K" -ne 0 ] && grep -q "podpis nieważny" "$T/wy"'

wydanie 4.3.0.3 1; echo x >> "$T/wydania/v4.3.0.3/PodpiszPdf.msi"; lista 4.3.0.2 4.3.0.3
uruchom po
ok "po: podmieniony instalator → błąd sumy" '[ "$K" -ne 0 ] && grep -q "suma PodpiszPdf.msi się nie zgadza" "$T/wy"'

wydanie 4.3.0.3 1; echo x >> "$T/wydania/v4.3.0.3/PodpiszPdf-macOS-Intel.dmg"; lista 4.3.0.2 4.3.0.3
uruchom po
ok "po: podmieniony obraz DMG → błąd sumy" '[ "$K" -ne 0 ] && grep -q "suma PodpiszPdf-macOS-Intel.dmg" "$T/wy"'

wydanie 4.3.0.3 1; rm "$T/wydania/v4.3.0.3/PodpiszPdf-macOS-Intel.dmg.sha256"; lista 4.3.0.2 4.3.0.3
uruchom po
ok "po: brak pliku w wydaniu → błąd" '[ "$K" -ne 0 ] && grep -q "brak pliku PodpiszPdf-macOS-Intel.dmg.sha256" "$T/wy"'

wydanie 4.3.0.3 1; lista 4.3.0.2 4.3.0.3
PODPISZPDF_ZAPAS_MB=999999999 uruchom po
ok "po: za mało miejsca → błąd przed pobraniem" '[ "$K" -ne 0 ] && grep -q "za mało miejsca" "$T/wy" && ! grep -q "== Pobranie" "$T/wy"'

PATH=$T/atrapy-git:$PATH uruchom po
ok "po: błąd git status → przerwanie" '[ "$K" -ne 0 ] && grep -q "git status zakończył się błędem" "$T/wy" && ! grep -q "sprawdzone" "$T/wy"'

# Stronicowanie API (nagłówek Link): atrapa curl podaje strony releases-<n> z $T/strony-api,
# a nagłówek Link z następną stroną, dopóki n < liczba w pliku $T/strony-api/ile.
# Najnowsze wydanie jest dopiero na stronie 2; bez niej skrypt wziąłby starsze.
mkdir -p "$T/atrapy-str" "$T/strony-api"
PRAWDZIWY_CURL=$(command -v curl)
cat > "$T/atrapy-str/curl" <<SH
#!/usr/bin/env bash
a=() d=/dev/null
while [ \$# -gt 0 ]; do
    case "\$1" in
        -D) d=\$2; shift 2; continue ;;
        https://api.github.com/*)
            n=\$(sed -n 's/.*[?&]page=\([0-9]*\).*/\1/p' <<< "\$1"); n=\${n:-1}
            [ -f "$T/strony-api/releases-\$n" ] || exit 22
            : > "\$d"
            if [ "\$n" -lt "\$(cat "$T/strony-api/ile")" ]; then
                printf 'link: <https://api.github.com/repositories/1/releases?per_page=100&page=%s>; rel="next", <https://api.github.com/repositories/1/releases?per_page=100&page=99>; rel="last"\r\n' \$((n + 1)) > "\$d"
            fi
            a+=("file://$T/strony-api/releases-\$n"); shift; continue ;;
    esac
    a+=("\$1"); shift
done
exec "$PRAWDZIWY_CURL" "\${a[@]}"
SH
chmod +x "$T/atrapy-str/curl"
python3 -I -c 'import json, sys
l = json.load(open(sys.argv[1]))
nowe = [w for w in l if w["tag_name"] == "v4.3.0.3"]
json.dump([w for w in l if w not in nowe], open(sys.argv[2] + "/releases-1", "w"))
json.dump(nowe, open(sys.argv[2] + "/releases-2", "w"))' "$T/api/releases" "$T/strony-api"
echo 2 > "$T/strony-api/ile"
PATH=$T/atrapy-str:$PATH PODPISZPDF_API=https://api.github.com/repos/test/test uruchom po
ok "stronicowanie: po czyta stronę 2 (najnowsze 4.3.0.3)" '[ "$K" -eq 0 ] && grep -q "najnowsze: v4.3.0.3" "$T/wy"'
printf '{"message": "Server Error"}' > "$T/strony-api/releases-2"
PATH=$T/atrapy-str:$PATH PODPISZPDF_API=https://api.github.com/repos/test/test uruchom po
ok "stronicowanie: zła strona 2 → błąd" '[ "$K" -ne 0 ] && grep -q "strona 2) nie jest listą wydań" "$T/wy"'
rm "$T/strony-api/releases-2"
PATH=$T/atrapy-str:$PATH PODPISZPDF_API=https://api.github.com/repos/test/test uruchom po
ok "stronicowanie: brak strony 2 → błąd pobrania" '[ "$K" -ne 0 ] && grep -q "nie udało się pobrać listy wydań (strona 2)" "$T/wy"'
for n in $(seq 2 21); do printf '[]' > "$T/strony-api/releases-$n"; done
echo 21 > "$T/strony-api/ile"
PATH=$T/atrapy-str:$PATH PODPISZPDF_API=https://api.github.com/repos/test/test uruchom po
ok "stronicowanie: za dużo stron → błąd (lista niepełna)" '[ "$K" -ne 0 ] && grep -q "więcej niż 20 stron" "$T/wy"'

# Token tylko przez stdin curl: atrapa curl dla api.github.com zapisuje argumenty i stdin.
mkdir -p "$T/atrapy"
PRAWDZIWY_CURL=$(command -v curl)
cat > "$T/atrapy/curl" <<SH
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$T/curl-argumenty"
a=()
for x in "\$@"; do
    case "\$x" in
        -K) a+=("\$x"); cat > "$T/curl-stdin"; continue ;;
        -) [ "\${a[-1]:-}" = -K ] && { a+=(/dev/null); continue; } ;;
        https://api.github.com/repos/test/test/*) x="file://$T/api/\${x#https://api.github.com/repos/test/test/}" ;;
    esac
    a+=("\$x")
done
exec "$PRAWDZIWY_CURL" "\${a[@]}"
SH
chmod +x "$T/atrapy/curl"
TAJNE=tajny-token-$RANDOM
PATH=$T/atrapy:$PATH GH_TOKEN=$TAJNE PODPISZPDF_API=https://api.github.com/repos/test/test uruchom po
ok "token: działa przez atrapę API" '[ "$K" -eq 0 ]'
ok "token: przekazany curl przez stdin" 'grep -qF "$TAJNE" "$T/curl-stdin"'
ok "token: nie ma go w argumentach curl" '! grep -qF "$TAJNE" "$T/curl-argumenty"'
ok "token: nie ma go na ekranie" '! grep -qF "$TAJNE" "$T/wy"'

# --- opcje
uruchom
ok "bez trybu → błąd" '[ "$K" -ne 0 ] && grep -q "podaj tryb" "$T/wy"'
uruchom po --proba
ok "--proba w trybie po → błąd" '[ "$K" -ne 0 ]'
uruchom przed 4.3.0.3
ok "wersja w trybie przed → błąd" '[ "$K" -ne 0 ]'
uruchom po --cos
ok "nieznana opcja → błąd" '[ "$K" -ne 0 ] && grep -q "nieznana opcja" "$T/wy"'
uruchom --pomoc
ok "--pomoc wypisuje użycie" '[ "$K" -eq 0 ] && grep -q "sprawdz-wydanie.sh po" "$T/wy"'

echo
echo "Zaliczone: $ZALICZONE, błędy: $BLEDY"
[ "$BLEDY" -eq 0 ]
