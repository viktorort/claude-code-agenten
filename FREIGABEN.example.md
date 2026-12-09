# Freigaben (Beispiel)

Kopie nach `~/.config/claude-agenten/FREIGABEN.md`, das erledigt `installieren.sh`. Was hier nicht steht, gilt als nicht freigegeben. Jede Zeile nennt Konto, Umfang und Grenzen. Du änderst die Datei jederzeit selbst, der Skill `/zugang` ergänzt sie nach Rückfrage.

## Dienste
- allinkl: nein
- n8n: Zugänge (Credentials) anlegen; in inaktiven Workflows nur den Verweis auf einen Zugang umstellen; nichts löschen
- wordpress: Seite https://example.com: Anwendungspasswort für Claude anlegen; keine Rollenänderung, nichts veröffentlichen, nichts löschen
- github: nein
- google: Profil arbeit, Projekt mein-projekt; APIs aktivieren, OAuth-Client anlegen; nichts löschen, keine Kosten
- aws: nein

## Zugänge
Nur Dienst, Konto, Ort und Status, nie Schlüssel oder Inhalte. `/zugang` trägt neue Zugänge hier ein.

| Dienst | Konto | Ort | Status |
|---|---|---|---|
| n8n | n8n.example.com | `~/.config/claude-agenten/n8n.env` | getestet, ok |
