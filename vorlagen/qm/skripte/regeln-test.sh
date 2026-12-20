#!/usr/bin/env bash
# Testet die Regeln selbst: test/bad muss JEDE Regel auslösen, test/good darf nichts auslösen.
set -uo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
R="$HIER/../semgrep/regeln.yml"; T="$HIER/../semgrep/test"
rc=0
bad="$(python3 "$HIER/qm_semgrep.py" "$R" "$T/bad" 2>/dev/null)"
for id in $(grep -E '^\s*- id:' "$R" | sed 's/.*id:[[:space:]]*//'); do
  if grep -q ": $id:" <<<"$bad"; then echo "  ok   $id schlägt in test/bad an"; else echo "  ROT  $id schlägt in test/bad NICHT an"; rc=1; fi
done
good="$(python3 "$HIER/qm_semgrep.py" "$R" "$T/good" 2>/dev/null)"
if [ -n "$good" ]; then echo "  ROT  Fehlalarm in test/good:"; echo "$good" | sed 's/^/       /'; rc=1; else echo "  ok   test/good bleibt still"; fi
[ $rc -eq 0 ] && echo "REGELTEST GRÜN" || echo "REGELTEST ROT"
exit $rc
