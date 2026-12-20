# Hooks für den Bau-QM-Kreislauf (Vorschlag, nicht installiert)

Zwei Claude-Code-Hooks. Sie sind **nicht** in `~/.claude/settings.json` eingetragen; Robert installiert sie selbst.

| Hook | Event / Matcher | Wirkung |
|---|---|---|
| `sessionstart-fehlerregister.sh` | `SessionStart` | In Projekten mit `FEHLERREGISTER.md` (cwd, `qm/`, `_orchestrierung/`, Git-Wurzel) landen dessen Regeln als Kontext in der Sitzung (stdout bei Exit 0 wird Kontext). |
| `pretooluse-kein-push-main.py` | `PreToolUse`, Matcher `Bash` | Blockiert `git push` nach main/master (Exit 2, Begründung geht an Claude). Erkennt `origin main`, `HEAD:main`, `+main`, `refs/heads/main`, `--all`, `--mirror`, ein Push ohne Ziel auf main, auch hinter `&&`/`;`/`git -C`. |

Der Push-Hook ist ein lokaler Gürtel (kein Schutz gegen Pushes aus dem eigenen Terminal). Die verbindliche Sperre ist der Branch-Schutz (`docs/branch-schutz.md`).

## Installation (für jedes Konto einmal, Robert führt aus)
```bash
cd "/Users/roberthargesheimer/Arbeitsordner KI/werkbank/vorlagen/hooks"
bash test.sh
```
```bash
cd "/Users/roberthargesheimer/Arbeitsordner KI/werkbank/vorlagen/hooks"
bash install-hooks.sh ~/.claude
```
```bash
cd "/Users/roberthargesheimer/Arbeitsordner KI/werkbank/vorlagen/hooks"
bash install-hooks.sh ~/.claude-zweit
```
```bash
cd "/Users/roberthargesheimer/Arbeitsordner KI/werkbank/vorlagen/hooks"
bash install-hooks.sh ~/.claude-drei
```
`install-hooks.sh` kopiert die Skripte nach `<konto>/hooks/qm/`, legt `settings.json.bak-<zeit>` an und ergänzt nur die zwei Hook-Einträge (läuft es zweimal, bleibt es bei einem). Danach eine neue Claude-Sitzung starten und mit `/hooks` prüfen.

## Von Hand (gleiches Ergebnis)
In `<konto>/settings.json` unter `hooks` ergänzen (Pfad an das Konto anpassen):
```json
{
  "hooks": {
    "SessionStart": [
      { "hooks": [ { "type": "command", "command": "bash \"/Users/roberthargesheimer/.claude/hooks/qm/sessionstart-fehlerregister.sh\"" } ] }
    ],
    "PreToolUse": [
      { "matcher": "Bash", "hooks": [ { "type": "command", "command": "python3 \"/Users/roberthargesheimer/.claude/hooks/qm/pretooluse-kein-push-main.py\"" } ] }
    ]
  }
}
```
Hook-Format laut Claude-Code-Doku (Stand 2026-12-20): Event → Matcher-Gruppe → `hooks[{type: command}]`; Eingabe als JSON auf stdin (`cwd`, `tool_input.command`); Exit 2 blockiert ein Tool, stderr ist die Begründung; bei SessionStart wird stdout als Kontext übernommen. Absolute Pfade verwenden (nicht von `~` abhängig).

## Entfernen
Die Einträge mit `hooks/qm/` aus `settings.json` löschen (oder Backup zurückkopieren) und `<konto>/hooks/qm/` entfernen.
