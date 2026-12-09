#!/bin/bash
# Verlinkt Skill und Dienst-Agenten nach ~/.claude und legt die Arbeitsordner an.
# Mehrfach ausführbar. CLAUDE_HOME und AGENTEN_HOME überschreiben die Ziele (für Tests).

set -e
PROJ="$(cd "$(dirname "$0")" && pwd)"
CH="${CLAUDE_HOME:-$HOME/.claude}"
AH="${AGENTEN_HOME:-$HOME/.config/claude-agenten}"
mkdir -p "$CH/skills" "$CH/agents" "$AH/.auftrag"
chmod 700 "$AH"

verlinkt=0
verlinke() {
  quelle="$1"; ziel="$2"
  if [ -e "$ziel" ] && [ ! -L "$ziel" ]; then
    echo "übersprungen: $ziel ist eine echte Datei"
    return
  fi
  ln -sfn "$quelle" "$ziel"
  verlinkt=$((verlinkt + 1))
}

for skill in "$PROJ"/skills/*/; do
  [ -d "$skill" ] || continue
  name=$(basename "$skill")
  verlinke "$PROJ/skills/$name" "$CH/skills/$name"
done
for agent in "$PROJ"/agents/*.md; do
  [ -f "$agent" ] || continue
  verlinke "$agent" "$CH/agents/$(basename "$agent")"
done

# Freigaben-Datei nur anlegen, nie überschreiben
if [ ! -e "$AH/FREIGABEN.md" ] && [ -f "$PROJ/FREIGABEN.example.md" ]; then
  cp "$PROJ/FREIGABEN.example.md" "$AH/FREIGABEN.md"
  echo "Freigaben-Vorlage angelegt: $AH/FREIGABEN.md (alles auf nein)"
fi

echo "Verlinkt: $verlinkt Einträge nach $CH"
echo "Fertig. Claude Code neu starten, damit Skill und Agenten geladen werden."
