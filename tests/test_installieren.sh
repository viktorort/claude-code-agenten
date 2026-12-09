#!/bin/bash
# Tests für installieren.sh. Läuft gegen eine Kopie des Projekts und ein Test-CLAUDE_HOME.
# Aufruf: bash tests/test_installieren.sh

WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
FEHLER=0
pruefe() {
  if [ "$2" = "ok" ]; then echo "OK $1"; else echo "FEHLER $1"; FEHLER=1; fi
}

tmp=$(mktemp -d "/tmp/ag inst.XXXX")
proj="$tmp/Projekt mit Leerzeichen"
mkdir -p "$proj/agents" "$proj/skills/zugang"
cp "$WURZEL/installieren.sh" "$proj/"
echo neu > "$proj/agents/dienst-n8n.md"
echo neu > "$proj/agents/dienst-github.md"
echo neu > "$proj/skills/zugang/SKILL.md"
echo "- n8n: nein" > "$proj/FREIGABEN.example.md"

ch="$tmp/claude"
mkdir -p "$ch/agents"
echo alt > "$ch/agents/dienst-n8n.md"
echo '{"model":"x"}' > "$ch/settings.json"

export AGENTEN_HOME="$tmp/agenten"
aus=$(CLAUDE_HOME="$ch" bash "$proj/installieren.sh" 2>&1)

r=ok
[ "$(readlink "$ch/skills/zugang")" = "$proj/skills/zugang" ] || r=nein
[ "$(readlink "$ch/agents/dienst-github.md")" = "$proj/agents/dienst-github.md" ] || r=nein
pruefe test_symlinks "$r"

[ "$(cat "$ch/agents/dienst-n8n.md")" = "alt" ] && echo "$aus" | grep -q "übersprungen" && r=ok || r=nein
pruefe test_echte_datei_bleibt "$r"

[ "$(cat "$ch/settings.json")" = '{"model":"x"}' ] && r=ok || r=nein
pruefe test_settings_unberuehrt "$r"

CLAUDE_HOME="$ch" bash "$proj/installieren.sh" >/dev/null 2>&1 && r=ok || r=nein
pruefe test_zweiter_lauf "$r"

[ -f "$AGENTEN_HOME/FREIGABEN.md" ] && r=ok || r=nein
pruefe test_freigaben_angelegt "$r"

echo eigene > "$AGENTEN_HOME/FREIGABEN.md"
CLAUDE_HOME="$ch" bash "$proj/installieren.sh" >/dev/null 2>&1
[ "$(cat "$AGENTEN_HOME/FREIGABEN.md")" = "eigene" ] && r=ok || r=nein
pruefe test_freigaben_nicht_ueberschrieben "$r"

rm -rf "$tmp"
exit $FEHLER
