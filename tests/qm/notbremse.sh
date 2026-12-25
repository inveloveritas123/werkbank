#!/usr/bin/env bash
# Notbremse: Solange die Vorlage nicht abgenommen ist, darf kein Einrichten wie ein Erfolg aussehen.
# Geprüft wird in Temp-Verzeichnissen, ohne Netz. Nichts außerhalb davon wird verändert.
set -uo pipefail
WB="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
SATZ="Vorlage nicht abgenommen, Projekt ist NICHT verdrahtet"; fail=0; n=0
pruef() { n=$((n+1)); if [ "$2" = 0 ]; then echo "  ok   $1"; else echo "  ROT  $1"; fail=1; fi; }

bremse() { # name exitcode ausgabedatei
  test "$2" = 3;                                        pruef "$1: Exit 3 (war $2)" $?
  [ "$(tail -1 "$3")" = "✗ $SATZ" ];                   pruef "$1: letzte Zeile ist der Satz" $?
  ! grep -qiE '(^|[^[:alpha:]])bereit([^[:alpha:]]|$)|✅ (QM|Bootstrap)|ist eingerichtet' "$3"
                                                       pruef "$1: keine Erfolgsmeldung" $?
}

echo "▶ 1. qm-init.sh im leeren Ordner, danach Wiederholung"
mkdir "$T/a"; bash "$WB/qm-init.sh" "$T/a" >"$T/a.txt" 2>&1; bremse "qm-init" $? "$T/a.txt"
bash "$WB/qm-init.sh" "$T/a" >"$T/a2.txt" 2>&1;              bremse "qm-init, zweiter Lauf" $? "$T/a2.txt"

echo "▶ 2. bootstrap.sh im leeren Ordner"
mkdir "$T/b"; WERKBANK_SRC="$WB" HOME="$T/home" bash "$WB/bootstrap.sh" "$T/b" --no-bmad >"$T/b.txt" 2>&1
bremse "bootstrap" $? "$T/b.txt"

echo "▶ 3. echter Fehler bleibt ein eigener Fehler, die Bremse überdeckt ihn nicht"
mkdir "$T/wb"; cp -R "$WB/." "$T/wb/"; rm -rf "$T/wb/vorlagen/qm"; mkdir "$T/c"
WERKBANK_SRC="$T/wb" HOME="$T/home" bash "$T/wb/bootstrap.sh" "$T/c" --no-bmad >"$T/c.txt" 2>&1; rc=$?
{ [ "$rc" != 0 ] && [ "$rc" != 3 ]; };                  pruef "kaputte Vorlage: Exit weder 0 noch 3 (war $rc)" $?

[ "$n" -eq 10 ] || { echo "  ROT  $n statt 10 Prüfungen gelaufen"; fail=1; }
[ $fail -eq 0 ] && echo "NOTBREMSE GRÜN ($n Prüfungen)" || echo "NOTBREMSE ROT ($n Prüfungen)"
exit $fail
