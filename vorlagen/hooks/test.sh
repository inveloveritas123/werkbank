#!/usr/bin/env bash
# Test für beide Hooks und das Installationsskript (letzteres nur in einem Temp-Verzeichnis, nie in ~/.claude).
set -uo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
fail=0
ok()  { echo "  ok   $1"; }
rot() { echo "  ROT  $1"; fail=1; }

# Repo auf main und eines auf Feature-Branch
git init -q -b main "$T/aufmain"; git -C "$T/aufmain" -c user.name=t -c user.email=t@t commit -q --allow-empty -m i
git init -q -b feat/x "$T/aufbranch"; git -C "$T/aufbranch" -c user.name=t -c user.email=t@t commit -q --allow-empty -m i
touch "$T/aufmain/FEHLERREGISTER.md" "$T/aufbranch/FEHLERREGISTER.md"
mkdir -p "$T/x" "$T/y"; for r in x y; do git init -q "$T/$r"; touch "$T/$r/FEHLERREGISTER.md"; done
git init -q -b main "$T/wissen"  # ohne FEHLERREGISTER: frei

push() { # cwd kommando -> Exit-Code
  python3 -c 'import json,sys;print(json.dumps({"tool_name":"Bash","cwd":sys.argv[1],"tool_input":{"command":sys.argv[2]}}))' "$1" "$2" \
   | python3 "$HIER/pretooluse-kein-push-main.py" 2>/dev/null; echo $?; }
expect() { # erwartet cwd kommando
  local got; got="$(push "$2" "$3" | tail -1)"
  [ "$got" = "$1" ] && ok "[$1] $3" || rot "erwartet $1, war $got: $3 (cwd $(basename "$2"))"; }

echo "▶ PreToolUse: git push nach main/master"
expect 2 "$T/aufbranch" "git push origin main"
expect 2 "$T/aufbranch" "git push origin master"
expect 2 "$T/aufbranch" "git push -u origin HEAD:main"
expect 2 "$T/aufbranch" "git push --force origin +main"
expect 2 "$T/aufbranch" "git push origin feat/x:refs/heads/main"
expect 2 "$T/aufbranch" "git push --all"
expect 2 "$T/aufbranch" "cd $T/x && git push origin main"
expect 2 "$T/aufbranch" "git status; git -C $T/y push gitea main"
expect 2 "$T/aufmain" "git push"
expect 2 "$T/aufmain" "git push origin HEAD"
echo "▶ PreToolUse: erlaubt"
expect 0 "$T/aufbranch" "git push -u origin feat/x"
expect 0 "$T/aufbranch" "git push"
expect 0 "$T/aufbranch" "git push origin HEAD"
expect 0 "$T/aufbranch" "git push gitea qm-kreislauf"
expect 0 "$T/aufbranch" "git push origin main:feature"
expect 0 "$T/aufbranch" "echo main && ls"
expect 0 "$T/aufbranch" "git commit -m 'push nach main vermeiden'"
expect 0 "$T/aufbranch" "git log --oneline main"
expect 0 "$T/wissen" "git push gitea main"  # Repo ohne QM-Kreislauf (z. B. ~/Wissen) bleibt frei

echo "▶ SessionStart-Hook"
mkdir -p "$T/mit/qm" "$T/ohne"
printf '| ID | Fehler |\n|---|---|\n| R-001 | Beispielregel-XYZ |\n' > "$T/mit/qm/FEHLERREGISTER.md"
out="$(printf '{"cwd":"%s","source":"startup"}' "$T/mit" | bash "$HIER/sessionstart-fehlerregister.sh")"; rc=$?
{ [ $rc -eq 0 ] && grep -q "Beispielregel-XYZ" <<<"$out"; } && ok "Projekt mit Register gibt Regeln aus" || rot "Register nicht ausgegeben"
out="$(printf '{"cwd":"%s"}' "$T/ohne" | bash "$HIER/sessionstart-fehlerregister.sh")"; rc=$?
{ [ $rc -eq 0 ] && [ -z "$out" ]; } && ok "Projekt ohne Register bleibt still" || rot "Ausgabe ohne Register"
out="$(echo 'kaputt' | bash "$HIER/sessionstart-fehlerregister.sh")"; [ $? -eq 0 ] && ok "kaputtes JSON blockiert nicht" || rot "Exit != 0 bei kaputtem JSON"

echo "▶ Installationsskript (Temp-Verzeichnis)"
mkdir -p "$T/cfg"; echo '{"model":"x","hooks":{"Stop":[{"hooks":[{"type":"command","command":"echo hi"}]}]}}' > "$T/cfg/settings.json"
bash "$HIER/install-hooks.sh" "$T/cfg" >/dev/null && bash "$HIER/install-hooks.sh" "$T/cfg" >/dev/null
python3 - "$T/cfg/settings.json" <<'PY' && ok "settings.json gemerged, idempotent, Stop-Hook erhalten" || rot "settings.json falsch"
import json,sys
h=json.load(open(sys.argv[1]))
assert h["model"]=="x" and len(h["hooks"]["Stop"])==1
assert len(h["hooks"]["SessionStart"])==1 and len(h["hooks"]["PreToolUse"])==1
assert h["hooks"]["PreToolUse"][0]["matcher"]=="Bash"
PY
[ -x "$T/cfg/hooks/qm/pretooluse-kein-push-main.py" ] && ok "Skripte kopiert" || rot "Skripte fehlen"
[ $fail -eq 0 ] && echo "HOOK-TEST GRÜN" || echo "HOOK-TEST ROT"
exit $fail
