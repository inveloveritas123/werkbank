#!/usr/bin/env bash
# SessionStart-Hook: Gibt in Projekten mit FEHLERREGISTER.md dessen Regeln als Kontext aus (stdout, Exit 0 = Kontext).
# Liest das Hook-JSON von stdin (Feld cwd). Sucht cwd, qm/, _orchestrierung/ und dieselben Orte an der Git-Wurzel.
# Ohne Register: still, Exit 0. Fehler dürfen die Sitzung nie blockieren.
set +e
IN="$(cat 2>/dev/null)"
CWD="$(printf '%s' "$IN" | python3 -c 'import sys,json
try: print(json.load(sys.stdin).get("cwd",""))
except Exception: print("")' 2>/dev/null)"
[ -n "$CWD" ] || CWD="$PWD"
ROOT="$(git -C "$CWD" rev-parse --show-toplevel 2>/dev/null)"
F=""
for d in "$CWD" "$CWD/qm" "$CWD/_orchestrierung" ${ROOT:+"$ROOT" "$ROOT/qm" "$ROOT/_orchestrierung"}; do
  [ -f "$d/FEHLERREGISTER.md" ] && { F="$d/FEHLERREGISTER.md"; break; }
done
[ -n "$F" ] || exit 0
echo "# Fehlerregister dieses Projekts (Pflichtlektüre, Quelle: $F)"
echo "Jede Zeile ist eine feste Regel. Vor jedem Issue beachten und in der Freigabe quittieren (Fehlerregister geprüft: R-001..R-nnn)."
echo "Berührt ein Diff auth/oauth/middleware/webhook/session/einladung/upload/billing/migration: Freigabe braucht SICHERHEIT-OK <hash>. Kein Push auf main/master."
echo
head -n 150 "$F"
[ "$(wc -l < "$F")" -gt 150 ] && echo "... (gekürzt, vollständig in $F)"
exit 0
