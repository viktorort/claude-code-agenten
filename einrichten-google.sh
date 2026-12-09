#!/bin/bash
# Einmalige Einrichtung für den Dienst-Agenten Google Cloud: installiert gcloud ohne Homebrew,
# legt die Profile privat und arbeit an und startet fehlende Logins. Mehrfach ausführbar.
# Aufruf: bash einrichten-google.sh

set -u

SDK_URL="${GOOGLE_SDK_URL:-https://dl.google.com/dl/cloudsdk/channels/rapid/downloads}"
PROFILE="${GOOGLE_PROFILE:-privat arbeit}"
SDK_DIR="$HOME/google-cloud-sdk"
SCHLUESSEL="$HOME/.config/claude-agenten/google"

finde_gcloud() {
  if command -v gcloud > /dev/null 2>&1; then
    command -v gcloud
  elif [ -x "$SDK_DIR/bin/gcloud" ]; then
    echo "$SDK_DIR/bin/gcloud"
  else
    return 1
  fi
}

installiere_gcloud() {
  if [ "$(uname -m)" = "arm64" ]; then
    archiv="google-cloud-cli-darwin-arm.tar.gz"
  else
    archiv="google-cloud-cli-darwin-x86_64.tar.gz"
  fi
  if [ -e "$SDK_DIR" ]; then
    echo "$SDK_DIR existiert, enthält aber kein gcloud. Ordner umbenennen oder entfernen und erneut ausführen."
    return 1
  fi
  tmp=$(mktemp -d)
  echo "Lade $archiv ..."
  if ! curl -fsSL "$SDK_URL/$archiv" -o "$tmp/$archiv"; then
    echo "Download fehlgeschlagen: $SDK_URL/$archiv. Internetverbindung prüfen und erneut ausführen."
    rm -rf "$tmp"
    return 1
  fi
  if ! tar -xzf "$tmp/$archiv" -C "$tmp"; then
    echo "Entpacken fehlgeschlagen."
    rm -rf "$tmp"
    return 1
  fi
  if ! mv "$tmp/google-cloud-sdk" "$SDK_DIR"; then
    echo "Verschieben nach $SDK_DIR fehlgeschlagen."
    rm -rf "$tmp"
    return 1
  fi
  rm -rf "$tmp"
  "$SDK_DIR/install.sh" --quiet --path-update true --usage-reporting false
}

GCLOUD=$(finde_gcloud)
if [ -z "$GCLOUD" ]; then
  installiere_gcloud || exit 1
  GCLOUD=$(finde_gcloud) || { echo "gcloud nach der Installation nicht gefunden."; exit 1; }
else
  echo "gcloud vorhanden: $GCLOUD"
fi

vorhanden=$("$GCLOUD" config configurations list --format="value(name)" 2>/dev/null)
for p in $PROFILE; do
  if ! echo "$vorhanden" | grep -qx "$p"; then
    echo "Lege Profil $p an."
    "$GCLOUD" config configurations create "$p" --no-activate
  fi
done

for p in $PROFILE; do
  konto=$("$GCLOUD" config get account --configuration="$p" 2>/dev/null)
  if [ -z "$konto" ]; then
    echo
    echo "=== Anmeldung für Profil $p ==="
    if [ "$p" = "privat" ]; then echo "Im Browser mit dem PRIVATEN Google-Konto anmelden."; else echo "Im Browser mit dem Google-Konto für $p anmelden."; fi
    echo "Weiter mit Enter."
    read -r _ || true
    "$GCLOUD" auth login --configuration="$p"
  fi
done

mkdir -p "$SCHLUESSEL"
chmod 700 "$SCHLUESSEL"

echo
echo "Profil      Konto                          eingerichtet"
for p in $PROFILE; do
  konto=$("$GCLOUD" config get account --configuration="$p" 2>/dev/null)
  if [ -n "$konto" ]; then status=ja; else status=nein; konto="-"; fi
  printf '%-11s %-30s %s\n' "$p" "$konto" "$status"
done
