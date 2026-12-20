# Fehlerregister (Pflichtlektüre vor jedem Bau)

Jeder Fehler wird nur einmal gemacht. Jede Zeile ist eine **feste Regel**. Bauer lesen diese Datei vor jedem Issue und
quittieren in der Freigabe (`qm/freigaben/<branch>.md`): `Fehlerregister geprüft: R-001..R-nnn`.
Wird eine Regel automatisierbar, kommt sie als Semgrep-Regel (`qm/semgrep/`) oder Pflichttest ins Gate (Spalte „Gate“).
Dann prüft die Maschine, nicht der Mensch. Wiederholt sich ein Fehler trotz Regel: Regel verschärfen.

| ID | Datum | Fehler (Ursache) | Feste Regel | Gate | Quelle |
|---|---|---|---|---|---|
| R-001 | 2026-12-20 | Sitzungsprüfung über einen einzelnen Cookie-Namen, live wirkungslos (Beispiel aus Dokuflink) | Sitzung nur über die zentrale Prüffunktion/Backend prüfen, nie über einen einzelnen Cookie-Namen. | Semgrep: `qm-r001-kein-direkter-session-cookie` | Vorlage, Dokuflink R-003 |
| R-002 | 2026-12-20 | Actions und Images im Gate nur per Tag, Lieferkette angreifbar | Actions immer per 40-stelligem Commit-Hash pinnen (Tag als Kommentar). | Semgrep: `qm-r002-action-nicht-per-hash` | Vorlage, Dokuflink R-006 |
