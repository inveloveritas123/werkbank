#!/usr/bin/env bash
# Akzeptanz: bootstrap.sh erzeugt in einem Temp-Verzeichnis ein Projekt mit Bau-QM-Kreislauf, dessen lokale
# Gate-Prüfung bei Verstoß rot und sonst grün wird. Nichts außerhalb des Temp-Verzeichnisses wird verändert.
set -uo pipefail
WB="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
P="$T/neues-projekt"; fail=0
ok()  { echo "  ok   $1"; }
rot() { echo "  ROT  $1"; fail=1; }
g()   { ( cd "$P" && bash qm/skripte/gate-lokal.sh "$@" ) >"$T/out.txt" 2>&1; echo $?; }
git_() { git -C "$P" -c user.name=qm -c user.email=qm@example.invalid "$@"; }

echo "▶ 1. bootstrap.sh in Temp-Projekt"
WERKBANK_SRC="$WB" HOME="$T/home" bash "$WB/bootstrap.sh" "$P" --no-bmad >"$T/bootstrap.log" 2>&1; rc=$?
# Exit 3 = Notbremse (Vorlage nicht abgenommen); 0 oder ein anderer Fehler ist rot.
[ "$rc" = 3 ] && ok "bootstrap.sh endet mit der Notbremse (rc=3)" || { tail -20 "$T/bootstrap.log"; rot "bootstrap.sh: erwartet rc=3, war $rc"; exit 1; }
for f in qm/FEHLERREGISTER.md qm/freigaben/FREIGABE-VORLAGE.md qm/semgrep/regeln.yml qm/nachpruefung-log.md qm/skripte/gate-lokal.sh \
         qm/BRANCH-SCHUTZ.md .github/workflows/gate.yml renovate.json; do
  [ -f "$P/$f" ] && ok "$f vorhanden" || rot "$f fehlt"; done
grep -q "Bau-QM-Kreislauf" "$P/CLAUDE.md" && grep -q "qm/FEHLERREGISTER.md" "$P/CLAUDE.md" && ok "CLAUDE.md verweist auf den Kreislauf" || rot "CLAUDE.md ohne Verweis"
bash "$WB/qm-init.sh" "$P" >/dev/null 2>&1; [ "$(grep -c 'QM-KREISLAUF:BEGIN' "$P/CLAUDE.md")" = 1 ] && ok "qm-init idempotent (ein Block)" || rot "Block doppelt"
bash "$P/qm/skripte/regeln-test.sh" >/dev/null && ok "Regeltest im Projekt grün" || rot "Regeltest rot"

echo "▶ 2. Basis anlegen (main) und sauberer Stand"
git_ checkout -q -B main && git_ add -A && git_ commit -q -m "basis" && ok "main committet"
git_ checkout -q -b feat/sauber
mkdir -p "$P/src"; echo 'export const a = 1;' > "$P/src/index.ts"; git_ add -A; git_ commit -q -m "sauber"
rc=$(g --base main); [ "$rc" = 0 ] && ok "sauberer Branch: GRÜN (rc=0)" || { rot "sauberer Branch rc=$rc"; cat "$T/out.txt"; }

echo "▶ 3. Verstoß gegen Semgrep-Regel R-001"
git_ checkout -q -b feat/verstoss
echo 'const w = store.get(SESSION_COOKIE);' > "$P/src/guard.ts"; git_ add -A; git_ commit -q -m "verstoss"
rc=$(g --base main); { [ "$rc" != 0 ] && grep -q qm-r001 "$T/out.txt"; } && ok "Regelverstoß: ROT (rc=$rc, qm-r001)" || { rot "Regelverstoß nicht erkannt rc=$rc"; cat "$T/out.txt"; }

echo "▶ 4. Verstoß gegen R-002 (Action ohne Hash)"
git_ checkout -q feat/sauber; git_ checkout -q -b feat/tag
mkdir -p "$P/.github/workflows"; printf 'jobs:\n  a:\n    steps:\n      - uses: actions/checkout@v4\n' > "$P/.github/workflows/extra.yml"; git_ add -A; git_ commit -q -m tag
rc=$(g --base main); { [ "$rc" != 0 ] && grep -q qm-r002 "$T/out.txt"; } && ok "Action per Tag: ROT (rc=$rc)" || { rot "R-002 nicht erkannt rc=$rc"; cat "$T/out.txt"; }

echo "▶ 5. Sicherheitspfad ohne / mit SICHERHEIT-OK"
git_ checkout -q feat/sauber; git_ checkout -q -b feat/auth
mkdir -p "$P/src/auth"; echo 'export const login = () => true;' > "$P/src/auth/login.ts"; git_ add -A; git_ commit -q -m "auth"
rc=$(g --base main); [ "$rc" = 3 ] && ok "Sicherheitspfad ohne Freigabe: ROT (rc=3)" || { rot "erwartet rc=3, war $rc"; cat "$T/out.txt"; }
H="$(git -C "$P" rev-parse --short=7 HEAD)"
printf 'FREIGEGEBEN\n%s\nFehlerregister geprüft: R-001..R-002\n' "$H" > "$P/qm/freigaben/feat-auth.md"; git_ add -A; git_ commit -q -m "freigabe ohne sicherheit"
rc=$(g --base main); [ "$rc" = 3 ] && ok "Freigabe ohne SICHERHEIT-OK: ROT (rc=3)" || { rot "erwartet rc=3, war $rc"; cat "$T/out.txt"; }
printf 'SICHERHEIT-OK %s opus-pruefung-beispiel\n' "$H" >> "$P/qm/freigaben/feat-auth.md"; git_ add -A; git_ commit -q -m "sicherheit ok"
rc=$(g --base main); [ "$rc" = 0 ] && ok "mit SICHERHEIT-OK: GRÜN (rc=0)" || { rot "erwartet rc=0, war $rc"; cat "$T/out.txt"; }
sed -i.bak "s/^SICHERHEIT-OK .*/SICHERHEIT-OK 0000000 falsch/" "$P/qm/freigaben/feat-auth.md"; git_ add -A; git_ commit -q -m "falscher hash"
rc=$(g --base main); [ "$rc" = 3 ] && ok "SICHERHEIT-OK mit falschem Hash: ROT (rc=3)" || rot "falscher Hash akzeptiert rc=$rc"

echo "▶ 6. Hooks-Test"
bash "$WB/vorlagen/hooks/test.sh" | tail -1 | grep -q GRÜN && ok "Hook-Test grün" || rot "Hook-Test rot"

[ $fail -eq 0 ] && echo "AKZEPTANZ GRÜN" || echo "AKZEPTANZ ROT"
exit $fail
