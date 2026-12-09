#!/bin/bash
# Least Privilege: Jeder Dienst-Agent darf nur die Werkzeuge der Positivliste und
# lädt Zugangsdaten nur aus ~/.config/claude-agenten. Keine Schlüssel im Repo.
# Aufruf: bash tests/test_rechte.sh

WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
FEHLER=0
pruefe() {
  if [ "$2" = "ok" ]; then echo "OK $1"; else echo "FEHLER $1"; FEHLER=1; fi
}

erlaubt() {
  case "$1" in
    Read|Grep|Glob|Bash|Write) return 0 ;;
    mcp__n8n__n8n_list_workflows|mcp__n8n__n8n_get_workflow|mcp__n8n__n8n_update_partial_workflow) return 0 ;;
    mcp__n8n__n8n_validate_workflow|mcp__n8n__n8n_manage_credentials|mcp__n8n__n8n_workflow_versions) return 0 ;;
    mcp__plugin_playwright_playwright__browser_*) return 0 ;;
  esac
  return 1
}

for f in "$WURZEL"/agents/*.md; do
  n=$(basename "$f" .md)
  tools=$(awk -F': ' '$1=="tools"{print $2; exit}' "$f")
  r=ok
  for t in $(echo "$tools" | tr ',' ' '); do
    erlaubt "$t" || r=nein
  done
  case "$tools" in *Edit*|*Agent*|*WebFetch*) r=nein ;; esac
  pruefe "werkzeuge_$n" "$r"
done

# Nur n8n und Google dürfen Zusatzwerkzeuge haben
r=ok
for n in allinkl aws github wordpress; do
  grep -q '^tools: Read, Grep, Glob, Bash, Write$' "$WURZEL/agents/dienst-$n.md" || r=nein
done
pruefe nur_basiswerkzeuge_wo_moeglich "$r"

# Jeder Agent: keine Löschung ohne Zeile, keine Ausgabe von Geheimnissen
r=ok
for f in "$WURZEL"/agents/*.md; do
  grep -qE 'nur, wenn die Zeile es nennt|nur im Rahmen von FREIGABEN.md|Tu nur, was dort ausdrücklich freigegeben ist' "$f" || r=nein
done
pruefe freigabe_pflicht "$r"

# Zugangsdateien nur aus dem Konfigurationsordner
r=ok
if grep -rnE '\. *~/\.config/' "$WURZEL/agents" | grep -v 'claude-agenten/' > /dev/null; then r=nein; fi
pruefe nur_eigener_konfigordner "$r"

# Keine Schlüssel im Repo
r=ok
if grep -rInE --exclude-dir=.git -- 'AK[I]A[0-9A-Z]{16}|---[-]-BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{30,}|s[k]-[A-Za-z0-9]{20,}' "$WURZEL" > /dev/null; then r=nein; fi
pruefe keine_schluessel "$r"

exit $FEHLER
