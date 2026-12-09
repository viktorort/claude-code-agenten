# claude-code-agenten

Claude-Code-Subagenten je Dienst, die Zugänge nur im freigegebenen Rahmen verwalten, dazu eine Statuszeile für Claude Code.

## Was es macht

Ein Befehl für alle Projekte: `/zugang "Prüfe alle Logins"` oder `/zugang "Neues Anwendungspasswort für WordPress"`. Der Skill ordnet den Wunsch einem Dienst zu und ruft den passenden Agenten auf. Es gibt sechs Dienst-Agenten:

| Agent | Dienst | Zugang |
|---|---|---|
| `dienst-n8n` | n8n | MCP-Werkzeuge, Credentials |
| `dienst-wordpress` | WordPress | REST-API, Anwendungspasswörter |
| `dienst-github` | GitHub | `gh`, Repo-Secrets, Deploy-Schlüssel |
| `dienst-google` | Google Cloud | `gcloud`, OAuth-Clients, Service-Accounts, Browser für reine Konsolen-Schritte |
| `dienst-aws` | AWS | `aws`, IAM-Benutzer, Rollen mit knappen Rechten |
| `dienst-allinkl` | All-Inkl | KAS-API, FTP-, Postfach- und Datenbank-Zugänge |

Dazu liegt unter `statusline/` eine Statuszeile für Claude Code (Kontext, 5-Stunden- und 7-Tage-Limit, Kosten, Git-Zweig).

## Wie es funktioniert

```mermaid
flowchart LR
    U[Nutzer] -->|/zugang| H[Haupt-Agent mit Skill]
    H -->|liest| F[FREIGABEN.md]
    H -->|Aufgabe| D[Dienst-Agent]
    D -->|prüft Zeile| F
    D -->|nur erlaubte Aktion| S[(Dienst)]
    D -->|Eintrag mit Rückweg| P[protokoll.md]
    D -->|Status, nie Geheimnisse| H
```

Das Prinzip in drei Sätzen:

1. **Der Haupt-Agent delegiert.** Er führt keine Dienstaufrufe selbst aus, sondern gibt die Aufgabe an den Agenten des Dienstes.
2. **Dienst-Agenten dürfen nur, was freigegeben ist.** Jeder Agent liest zuerst die Datei `FREIGABEN.md`. Fehlt eine Zeile für die Aufgabe, ändert er nichts und meldet `DIENST: NICHT_FREIGEGEBEN` samt der Zeile, die fehlen würde. Der Skill fragt dann einmal nach und trägt die Antwort ein. Löschen, Kosten und Veröffentlichen sind immer vorab freizugeben.
3. **Geheimnisse werden nie ausgegeben.** Schlüssel liegen nur unter `~/.config/claude-agenten/` mit `chmod 600`. Agenten laden sie in derselben Shell-Zeile, in der sie gebraucht werden, ohne `echo`, `env` oder `set -x`. Neue Schlüssel gehen direkt in eine Datei, nie auf den Bildschirm. Protokoll und Antworten enthalten nur Pfade, Namen und Status.

Jede Antwort beginnt mit genau einem Status: `DIENST: ERLEDIGT`, `NICHT_FREIGEGEBEN`, `NICHT_EINGERICHTET` oder `HANDARBEIT` (ein Schritt geht nur von Hand, die Klickanleitung steht dann in `.auftrag/handarbeit-*.md`). Jede Änderung landet mit Rückweg in `.auftrag/protokoll.md`.

### Least Privilege

- Agenten ohne Sonderwerkzeuge haben nur `Read, Grep, Glob, Bash, Write`. Es gibt kein `Edit`, keinen Web-Zugriff und keine Unteragenten.
- `dienst-n8n` bekommt zusätzlich sechs n8n-Werkzeuge, `dienst-google` acht Browser-Werkzeuge.
- Sie schreiben nur nach `.auftrag/` und in den Schlüsselordner, nie in Projektdateien.
- Google-Aufrufe tragen immer `--configuration=<profil>`, AWS-Aufrufe `--profile <profil>`. Das aktive Profil wird nie umgestellt.
- Rechte werden knapp vergeben: API-Schlüssel nur auf eine API beschränkt, keine `*:*`-Richtlinien, keine Root-Schlüssel, alte Schlüssel erst deaktivieren statt löschen.

## Technik

- Claude-Code-Subagenten (`agents/*.md`) und ein Skill (`skills/zugang/SKILL.md`)
- Bash für Installation, Google-Einrichtung (`einrichten-google.sh`) und Statuszeile
- `FREIGABEN.example.md` zeigt das Format der Freigaben. Die echte Datei liegt unter `~/.config/claude-agenten/FREIGABEN.md` und gehört nicht ins Repo.

## Tests

Fünf Shell-Testdateien mit 48 Prüfungen, dazu `shellcheck` in der CI.

```bash
bash tests/test_installieren.sh && bash tests/test_agenten.sh && bash tests/test_rechte.sh \
  && bash tests/test_einrichten_google.sh && bash tests/test_statusline.sh
shellcheck installieren.sh einrichten-google.sh statusline/statusline.sh tests/*.sh
```

Die Tests prüfen Frontmatter und Pflichtregeln jedes Agenten, die Werkzeug-Positivliste, die Installation (auch mit Leerzeichen im Pfad, ohne echte Dateien zu überschreiben), die Google-Einrichtung mit gefälschtem `gcloud` und die Statuszeile mit Beispieldaten.

## Starten

```bash
bash installieren.sh          # verlinkt Skill und Agenten nach ~/.claude, legt ~/.config/claude-agenten an
```

Danach Claude Code neu starten und in `~/.config/claude-agenten/FREIGABEN.md` die gewünschten Dienste freigeben. Der Rest ist `/zugang "..."`. Google Cloud richtet `bash einrichten-google.sh` einmalig ein (`gcloud` und Profile).

Statuszeile: siehe `statusline/README.md`.

## Status

Persönliches Werkzeug. Die Freigaben und Zugangsdaten bleiben bewusst außerhalb des Repos.
