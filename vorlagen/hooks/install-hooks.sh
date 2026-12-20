#!/usr/bin/env bash
# Installiert die QM-Hooks in EIN Claude-Config-Verzeichnis. Robert führt das selbst aus:
#   bash install-hooks.sh ~/.claude
#   bash install-hooks.sh ~/.claude-zweit
#   bash install-hooks.sh ~/.claude-drei
# Kopiert die Skripte nach <dir>/hooks/qm/ und ergänzt <dir>/settings.json (Backup settings.json.bak-<zeit>, idempotent).
# Entfernen: Einträge mit "hooks/qm/" aus settings.json löschen und <dir>/hooks/qm/ entfernen.
set -euo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
D="${1:?Aufruf: install-hooks.sh <claude-config-verzeichnis>}"
[ -d "$D" ] || { echo "Verzeichnis $D fehlt"; exit 1; }
D="$(cd "$D" && pwd)"
mkdir -p "$D/hooks/qm"
cp "$HIER/sessionstart-fehlerregister.sh" "$HIER/pretooluse-kein-push-main.py" "$D/hooks/qm/"
chmod +x "$D/hooks/qm/"*
S="$D/settings.json"
[ -f "$S" ] && cp "$S" "$S.bak-$(date +%Y%m%d-%H%M%S)"
python3 - "$S" "$D" <<'PY'
import json, os, sys
s, d = sys.argv[1], sys.argv[2]
cfg = json.load(open(s, encoding="utf-8")) if os.path.exists(s) else {}
hooks = cfg.setdefault("hooks", {})
def add(event, matcher, command):
    groups = hooks.setdefault(event, [])
    if any(h.get("command") == command for g in groups for h in g.get("hooks", [])):
        return False
    g = {"hooks": [{"type": "command", "command": command}]}
    if matcher: g["matcher"] = matcher
    groups.append(g); return True
a = add("SessionStart", None, 'bash "%s/hooks/qm/sessionstart-fehlerregister.sh"' % d)
b = add("PreToolUse", "Bash", 'python3 "%s/hooks/qm/pretooluse-kein-push-main.py"' % d)
json.dump(cfg, open(s, "w", encoding="utf-8"), indent=2, ensure_ascii=False); open(s, "a").write("\n")
print("settings.json: SessionStart %s, PreToolUse %s" % ("ergänzt" if a else "schon vorhanden", "ergänzt" if b else "schon vorhanden"))
PY
echo "✅ Hooks in $D installiert. Neue Claude-Sitzung starten; Prüfen mit /hooks."
