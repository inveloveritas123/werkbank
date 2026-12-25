# Bau-QM-Kreislauf (Vorlage für jedes Software-Projekt)

Ziel: **Jeder Fehler wird nur einmal gemacht.** Vorbild: Dokuflink (`FEHLERREGISTER.md`, `kette2.sh`), Skill `werkmeister`, Abschnitt „Bau-QM-Kreislauf“.
Neue Projekte bekommen alles automatisch über `bootstrap.sh` (ruft `qm-init.sh`); in bestehende Projekte: `bash qm-init.sh /pfad/zum/projekt`.

> **Notbremse:** Die Vorlage ist nicht abgenommen. `qm-init.sh` und `bootstrap.sh` legen die Dateien an und enden immer mit Exit 3 und
> „Vorlage nicht abgenommen, Projekt ist NICHT verdrahtet“. Prüfen: `bash tests/qm/notbremse.sh`.

## Was ein Projekt bekommt
| Datei | Zweck |
|---|---|
| `qm/FEHLERREGISTER.md` | Feste Regeln R-nnn (ID, Datum, Fehler, Feste Regel, Gate, Quelle). Pflichtlektüre vor jedem Issue. |
| `qm/freigaben/<branch>.md` | Freigabe: `FREIGEGEBEN`, Hash, `Fehlerregister geprüft: R-001..R-nnn`, bei Sicherheitspfaden `SICHERHEIT-OK <hash> <bericht>`. Vorlage dort. |
| `qm/semgrep/` | Regeln aus dem Register (`regeln.yml`) plus Test (`test/bad`, `test/good`). |
| `qm/skripte/` | `gate-lokal.sh` (Regeln + Sicherheitspfad), `regeln-test.sh`, `sicherheitspfad-check.sh`, `qm_semgrep.py` (nutzt semgrep, sonst Ersatzläufer). |
| `qm/nachpruefung-log.md` | Kennzahlen und Befunde der Nachprüfungen nach dem Merge. |
| `.github/workflows/gate.yml` | CI: Tests je Sprache (Go, Node/pnpm, Python), govulncheck/gosec bzw. bandit, Paket-Audit, gitleaks, Semgrep, Sicherheitspfad. Pflicht-Check `gate`. Actions per Commit-Hash gepinnt. |
| `renovate.json` | Hält Abhängigkeiten und Action-Hashes aktuell. |
| `qm/BRANCH-SCHUTZ.md` | Anleitung zum Server-Branch-Schutz (GitHub/Gitea). |
| `CLAUDE.md`-Block | Verweis auf den Kreislauf, damit jede Claude-Sitzung ihn kennt. |

## PDCA
- **Plan:** Issues mit Akzeptanz. Vor dem Bau `qm/FEHLERREGISTER.md` lesen.
- **Do:** Roter Test zuerst, nur betroffene Pakete testen. Freigabe selbst ausstellen.
- **Check:** (1) `bash qm/skripte/gate-lokal.sh`, dann volles Gate auf CI. (2) Sicherheit vor dem Merge: Diff berührt auth/oauth/middleware/webhook/session/einladung/upload/billing/migration → Opus prüft das Delta mit Umgehungsversuch, Freigabe braucht `SICHERHEIT-OK <hash>`, sonst rot (Exit 3). (3) Nachprüfung nach dem Merge in eigener Sitzung (Sonnet, frischer Kontext, 5 Zeilen), Befunde mit Beleg Datei:Zeile. (4) Smoke/Playwright nach Deploy.
- **Act:** Je Befund Ursache in 1 bis 3 Warum-Schritten, neue Regel R-nnn; automatisierbar heißt Semgrep-Regel oder Pflichttest. Wiederholung trotz Regel: Regel verschärfen. Erkenntnisse projektübergreifend nach `~/Wissen/technik/fehlerregister-<projekt>.md`.

## Hash der Freigabe
Der Hash ist der letzte Commit, der **nicht nur** `qm/freigaben/` ändert. So kann die Freigabe im selben Branch committet werden, ohne dass sie sich selbst ungültig macht. Neuer Code-Commit heißt neue Freigabe.

## Hooks und Branch-Schutz
- `vorlagen/hooks/` (SessionStart-Register, Push-Sperre main): Vorschlag, Installation durch Robert, siehe `vorlagen/hooks/INSTALLATION.md`.
- Verbindlich ist der Branch-Schutz auf dem Server: `docs/branch-schutz.md`.

## Prüfen, dass es wirkt
`bash tests/qm/akzeptanz.sh` erzeugt per `bootstrap.sh` ein Temp-Projekt und zeigt: sauber → grün; Regelverstoß → rot; Sicherheitspfad ohne `SICHERHEIT-OK` → rot, mit → grün. Dazu `bash vorlagen/hooks/test.sh`.

## Grenzen
Semgrep läuft lokal nur, wenn installiert; sonst prüft der Ersatzläufer die Regeln dieser Vorlage (nur `pattern-regex`). CI nutzt immer echtes Semgrep. Die Gate-Versionen (govulncheck, gosec, gitleaks, semgrep) und die Hashes pflegt Renovate bzw. von Hand nach.
