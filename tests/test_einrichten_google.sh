#!/bin/bash
# Tests für einrichten-google.sh mit gefälschtem gcloud und Temp-HOME. Kein echter Download, kein echter Login.
# Aufruf: bash tests/test_einrichten_google.sh

WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
SKRIPT="$WURZEL/einrichten-google.sh"
FEHLER=0
pruefe() {
  if [ "$2" = "ok" ]; then echo "OK $1"; else echo "FEHLER $1"; FEHLER=1; fi
}

basis=$(mktemp -d "/tmp/ag google.XXXX")
# Eigener PATH nur mit den nötigen Werkzeugen, damit ein auf dem Rechner (z. B. Linux-Runner)
# vorhandenes echtes gcloud die Tests nicht verfälscht.
SYS_PATH="$basis/sysbin"
mkdir -p "$SYS_PATH"
for w in bash sh uname mktemp curl tar mv rm mkdir chmod grep cat touch ls dirname basename sed awk head tr stat id; do
  pfad=$(command -v "$w" 2>/dev/null)
  [ -n "$pfad" ] && [ -x "$pfad" ] && ln -sf "$pfad" "$SYS_PATH/$w"
done

schreibe_fake() {
  mkdir -p "$1"
  cat > "$1/gcloud" <<'EOF'
#!/bin/bash
echo "$*" >> "$HOME/aufrufe.log"
p=""
for a in "$@"; do case "$a" in --configuration=*) p="${a#*=}";; esac; done
case "$1 $2 $3" in
  "config configurations list") cat "$HOME/profile" 2>/dev/null ;;
  "config configurations create") echo "$4" >> "$HOME/profile" ;;
esac
case "$1 $2 $3" in
  "config get account") [ -f "$HOME/login-$p" ] && echo "konto-$p@test" ;;
esac
case "$1 $2" in
  "auth list") ls "$HOME" | grep -q '^login-' && echo "konto@test" ;;
  "auth login") touch "$HOME/login-$p" ;;
esac
exit 0
EOF
  chmod +x "$1/gcloud"
}

# Neues Temp-HOME mit Fake im PATH, gibt den Pfad aus
neues_home() {
  h="$basis/home $1"
  mkdir -p "$h"
  : > "$h/profile"
  echo "$h"
}

laufe() { # $1 HOME, $2 PATH
  HOME="$1" PATH="$2" GOOGLE_SDK_URL="file:///nicht/da" bash "$SKRIPT" < /dev/null
}

# test_kein_download
h=$(neues_home kein_download); schreibe_fake "$h/fakebin"
laufe "$h" "$h/fakebin:$SYS_PATH" > "$h/aus.txt" 2>&1; ec=$?
[ $ec -eq 0 ] && [ ! -e "$h/google-cloud-sdk" ] && r=ok || r=nein
pruefe test_kein_download "$r"

# test_profile_angelegt (gleicher Lauf)
grep -qx "config configurations create privat --no-activate" "$h/aufrufe.log" 2>/dev/null \
  && grep -qx "config configurations create arbeit --no-activate" "$h/aufrufe.log" && r=ok || r=nein
pruefe test_profile_angelegt "$r"

# test_schluesselordner (gleicher Lauf)
modus=$(stat -c %a "$h/.config/claude-agenten/google" 2>/dev/null || stat -f %Lp "$h/.config/claude-agenten/google" 2>/dev/null)
[ "$modus" = "700" ] && r=ok || r=nein
pruefe test_schluesselordner "$r"

# test_zweiter_lauf
: > "$h/aufrufe.log"
laufe "$h" "$h/fakebin:$SYS_PATH" > /dev/null 2>&1
grep -qE "configurations create|auth login" "$h/aufrufe.log" && r=nein || r=ok
pruefe test_zweiter_lauf "$r"

# test_sdk_ausserhalb_path
h=$(neues_home ausserhalb); schreibe_fake "$h/google-cloud-sdk/bin"
laufe "$h" "$SYS_PATH" > /dev/null 2>&1; ec=$?
[ $ec -eq 0 ] && [ -s "$h/aufrufe.log" ] && r=ok || r=nein
pruefe test_sdk_ausserhalb_path "$r"

# test_nur_fehlender_login
h=$(neues_home login); schreibe_fake "$h/fakebin"
printf 'privat\narbeit\n' > "$h/profile"; touch "$h/login-privat"
laufe "$h" "$h/fakebin:$SYS_PATH" > /dev/null 2>&1
[ "$(grep -c "^auth login" "$h/aufrufe.log")" = "1" ] && grep -qx "auth login --configuration=arbeit" "$h/aufrufe.log" && r=ok || r=nein
pruefe test_nur_fehlender_login "$r"

# test_download_scheitert
h=$(neues_home download)
laufe "$h" "$SYS_PATH" > "$h/aus.txt" 2>&1; ec=$?
[ $ec -eq 1 ] && grep -qF "Download fehlgeschlagen" "$h/aus.txt" && [ ! -e "$h/google-cloud-sdk" ] && r=ok || r=nein
pruefe test_download_scheitert "$r"

# test_halbes_sdk: vorhandenes ~/google-cloud-sdk ohne gcloud wird nicht überschrieben
h=$(neues_home halb); mkdir -p "$h/google-cloud-sdk/alt"
laufe "$h" "$SYS_PATH" > "$h/aus.txt" 2>&1; ec=$?
[ $ec -eq 1 ] && grep -qF "google-cloud-sdk" "$h/aus.txt" && [ -d "$h/google-cloud-sdk/alt" ] && [ ! -e "$h/google-cloud-sdk/google-cloud-sdk" ] && r=ok || r=nein
pruefe test_halbes_sdk "$r"

# test_sprache
r=ok
[ -f "$SKRIPT" ] || r=nein
grep -qE '—|–' "$SKRIPT" 2>/dev/null && r=nein
grep -qw brew "$SKRIPT" 2>/dev/null && r=nein
pruefe test_sprache "$r"

rm -rf "$basis"
exit $FEHLER
