# Statuszeile für Claude Code

Dreizeilige Statuszeile mit Kontext, Limits, Kosten und Projekt. Braucht `jq`.

```
Modell · ████░░░░░░░░░░░░ 42% · 84k/200k Tokens · Aufwand high
5h ███░░░░░░░ 30% ↻ in 2 Std 10 Min   7d ████████░░ 80% ↻ in 3 T 4 Std · 1,50 $ · +10 −3
📁 projekt · ⎇ main (2 geändert) · Sitzungsname
```

Die Balken wechseln ab 50, 75 und 90 Prozent die Farbe. Die Zeitangaben bis zum Reset zeigen, wann das Limit wieder frei ist.

## Einrichten

In `~/.claude/settings.json`:

```json
{
  "statusLine": {
    "type": "command",
    "command": "bash /Pfad/zu/statusline/statusline.sh"
  }
}
```

Claude Code übergibt die Daten als JSON auf stdin. Fehlt `jq`, zeigt das Skript nur „Claude Code“.
