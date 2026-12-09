#!/bin/bash
# Prüft Agenten- und Skill-Dateien auf Frontmatter, Werkzeuge und Sprache.
# Aufruf: bash tests/test_agenten.sh

WURZEL="$(cd "$(dirname "$0")/.." && pwd)"
FEHLER=0
pruefe() {
  if [ "$2" = "ok" ]; then echo "OK $1"; else echo "FEHLER $1"; FEHLER=1; fi
}

feld() {
  awk -v f="$2" 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit} NR>1 && index($0, f": ")==1 {print substr($0, length(f)+3)}' "$1"
}

sprache_ok() {
  grep -qE '—|–' "$1" && return 1
  grep -qE '(^|[^_a-zA-Z])(fuer|Fuer|koennen|muessen|pruefen|Pruefung|ueber|Ueber|waehrend|loeschen)([^_a-zA-Z]|$)' "$1" && return 1
  return 0
}

pruefe_agent() {
  f="$WURZEL/agents/$1.md"
  r=ok
  [ -f "$f" ] || r=nein
  [ "$r" = ok ] && [ "$(head -1 "$f")" = "---" ] || r=nein
  [ "$r" = ok ] && [ "$(feld "$f" name)" = "$1" ] || r=nein
  [ "$r" = ok ] && [ -n "$(feld "$f" description)" ] || r=nein
  [ "$r" = ok ] && [ -n "$(feld "$f" tools)" ] || r=nein
  [ "$r" = ok ] && sprache_ok "$f" || r=nein
  pruefe "agent_$1" "$r"
}

for a in dienst-allinkl dienst-n8n dienst-wordpress dienst-github dienst-google dienst-aws; do
  pruefe_agent "$a"
  f="$WURZEL/agents/$a.md"
  r=ok
  for muss in "FREIGABEN.md" "protokoll.md" "Niemals Zugangsdaten ausgeben" "DIENST: ERLEDIGT" "DIENST: NICHT_FREIGEGEBEN" "DIENST: NICHT_EINGERICHTET" "Du verwaltest nur Zugänge" "/zugang"; do
    grep -qF "$muss" "$f" 2>/dev/null || r=nein
  done
  grep -qF "Dirigent" "$f" && r=nein
  pruefe "regeln_$a" "$r"
done

r=ok
for f in "$WURZEL"/agents/*; do
  case "$(basename "$f")" in dienst-*) ;; *) r=nein ;; esac
done
[ -e "$WURZEL/skills/auftrag" ] && r=nein
pruefe nur_zugangs_team "$r"

g="$WURZEL/agents/dienst-google.md"
r=ok
# shellcheck disable=SC2088
for muss in "DIENST: HANDARBEIT" "--configuration=" "handarbeit-google.md" "~/.config/claude-agenten/google/" "600" "Kein Löschen" "rest/oauth2-credential/callback" "In Produktion" "iam.disableServiceAccountKeyCreation" "config get account" "value(response.uid)" "--display-name" "JSON herunterladen"; do
  grep -qF -- "$muss" "$g" 2>/dev/null || r=nein
done
pruefe regeln_google "$r"

f="$WURZEL/FREIGABEN.example.md"
r=ok
for muss in "## Dienste" "## Zugänge" "- aws: nein"; do
  grep -qxF -- "$muss" "$f" 2>/dev/null || r=nein
done
[ -f "$f" ] && sprache_ok "$f" || r=nein
pruefe freigaben "$r"

s="$WURZEL/skills/zugang/SKILL.md"
r=ok
[ -f "$s" ] && [ "$(head -1 "$s")" = "---" ] || r=nein
[ "$r" = ok ] && [ "$(feld "$s" name)" = "zugang" ] || r=nein
[ "$r" = ok ] && [ -n "$(feld "$s" description)" ] || r=nein
for muss in "FREIGABEN.md" "## Zugänge" "protokoll.md" "zugaenge-inventur.md" "AskUserQuestion" "dienst-allinkl" "dienst-n8n" "dienst-wordpress" "dienst-github" "dienst-google" "dienst-aws" "nie hinein"; do
  grep -qF "$muss" "$s" 2>/dev/null || r=nein
done
feld "$s" description | grep -qE "eigenständig|komplett fertig|Zwischenfragen" && r=nein
[ -f "$s" ] && sprache_ok "$s" || r=nein
pruefe skill_zugang "$r"

[ -f "$WURZEL/README.md" ] && sprache_ok "$WURZEL/README.md" && r=ok || r=nein
pruefe readme "$r"

grep -qF "einrichten-google.sh" "$WURZEL/README.md" && grep -qF "test_einrichten_google.sh" "$WURZEL/README.md" && r=ok || r=nein
pruefe readme_google "$r"

exit $FEHLER
