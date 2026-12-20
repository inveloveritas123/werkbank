# Nachprüfung-Log

Nach jedem Merge prüft der QMler in einer eigenen Session (frischer Kontext, 5 Zeilen Rückmeldung) jeden Commit gegen sein Issue.
Befunde nur mit Beleg (Datei:Zeile, Fehlerfall). Stufen: kritisch, hoch, mittel, niedrig.
Je bestätigtem Befund: Ursache in 1 bis 3 Warum-Schritten, daraus eine Regel R-nnn in `FEHLERREGISTER.md`; automatisierbar heißt Semgrep-Regel.

| Datum | Merge/Commits | Issue | Befunde (kritisch/hoch/mittel/niedrig) | Wiederholung bekannter Regel (R-nnn) | Neue Regel | Nacharbeit nötig (ja/nein) | Zeit Issue bis Merge |
|---|---|---|---|---|---|---|---|
