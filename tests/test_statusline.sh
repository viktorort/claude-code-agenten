#!/bin/bash
# Prüft die Statuszeile mit Beispieldaten. Braucht jq.
# Aufruf: bash tests/test_statusline.sh

WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
SL="$WURZEL/statusline/statusline.sh"
FEHLER=0
pruefe() {
  if [ "$2" = "ok" ]; then echo "OK $1"; else echo "FEHLER $1"; FEHLER=1; fi
}
ohne_farbe() { sed -E $'s/\x1b\\[[0-9;]*m//g'; }

eingabe='{"model":{"display_name":"Testmodell"},"context_window":{"used_percentage":42,"total_input_tokens":84000,"context_window_size":200000},"cost":{"total_cost_usd":1.5,"total_lines_added":10,"total_lines_removed":3},"rate_limits":{"five_hour":{"used_percentage":30,"resets_at":4102444800},"seven_day":{"used_percentage":80,"resets_at":4102444800}},"workspace":{"current_dir":"/tmp"}}'
aus=$(echo "$eingabe" | bash "$SL" | ohne_farbe)

echo "$aus" | head -1 | grep -qF "Testmodell" && echo "$aus" | head -1 | grep -qF "42%" && r=ok || r=nein
pruefe zeile1_modell_und_kontext "$r"

echo "$aus" | sed -n 2p | grep -qF "5h" && echo "$aus" | sed -n 2p | grep -qF "30%" && echo "$aus" | sed -n 2p | grep -qF "7d" && echo "$aus" | sed -n 2p | grep -qF "80%" && r=ok || r=nein
pruefe zeile2_limits "$r"

echo "$aus" | sed -n 2p | grep -qF "1,50" && r=ok || r=nein
pruefe zeile2_kosten "$r"

[ "$(echo "$aus" | wc -l | tr -d ' ')" = "3" ] && r=ok || r=nein
pruefe drei_zeilen "$r"

aus=$(echo '{}' | bash "$SL" | ohne_farbe)
[ -n "$aus" ] && r=ok || r=nein
pruefe leere_eingabe_stuerzt_nicht_ab "$r"

exit $FEHLER
