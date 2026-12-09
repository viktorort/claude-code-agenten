---
name: zugang
description: Verwaltet Logins und Zugänge über die Dienst-Agenten (All-Inkl, n8n, WordPress, GitHub, Google Cloud, AWS) und hält die Zugänge-Übersicht aktuell. Nutzen bei /zugang "...", wenn ein Login, Zugang, API-Schlüssel, Token, Credential, OAuth-Client, Anwendungspasswort oder Service-Account eingerichtet, geprüft, erneuert oder entfernt werden soll, oder bei „welche Zugänge gibt es“.
---

# /zugang: Logins verwalten

Das Agententeam ist nur noch für Zugänge zuständig. Alles andere (Code, Workflows, Seiten, DNS, Deploy) erledigt die normale Session selbst.

Zentrale Dateien, egal aus welchem Projekt der Aufruf kommt:

- `~/.config/claude-agenten/FREIGABEN.md`: was erlaubt ist (`## Dienste`) und die Übersicht aller Zugänge (`## Zugänge`).
- `~/.config/claude-agenten/.auftrag/protokoll.md`: jede Änderung mit Rückweg.
- `~/.config/claude-agenten/.auftrag/zugaenge-inventur.md`: Details je Zugang.

## Ablauf

1. Lies `FREIGABEN.md`. Bei „welche Zugänge gibt es“ antworte nur mit der Tabelle aus `## Zugänge`, fertig.
2. Ordne den Wunsch einem Dienst zu: `dienst-allinkl`, `dienst-n8n`, `dienst-wordpress`, `dienst-github`, `dienst-google`, `dienst-aws`.
3. Deckt die Zeile des Dienstes in `## Dienste` den Wunsch nicht ab: **eine** `AskUserQuestion` mit einem konkreten Vorschlag für die Zeile, den sinnvollsten zuerst mit „(Empfohlen)“. Trag die Antwort sofort ein. Löschen, Kosten und Veröffentlichen immer vorher freigeben lassen.
4. Rufe den Dienst-Agenten im Vordergrund auf mit der Aufgabe und dem absoluten Projektpfad (`~/.config/claude-agenten`, ausgeschrieben).
5. Nach `DIENST: ERLEDIGT`: Zeile in `## Zugänge` ergänzen oder ändern (Dienst, Konto, Ort der Datei, Status) und `zugaenge-inventur.md` nachziehen. Schlüssel, Tokens und Inhalte von Zugangsdateien kommen nie hinein.
6. Bei `NICHT_EINGERICHTET` oder `HANDARBEIT`: nenne dem Nutzer den Befehl oder die Anleitung (`.auftrag/handarbeit-*.md`).

Antwort an den Nutzer in höchstens 3 Zeilen: was erledigt ist, wo der Zugang liegt, was er als Nächstes tun muss.

Schreib auf Deutsch mit echten Umlauten, ohne lange Gedankenstriche, ohne Gendern.
