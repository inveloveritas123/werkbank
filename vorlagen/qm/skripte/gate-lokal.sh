#!/usr/bin/env bash
# Lokale Gate-Prüfung (Teilmenge von CI): Semgrep-Regeln + Sicherheitspfad/Freigabe. Rot bei Verstoß.
# Aufruf: bash qm/skripte/gate-lokal.sh [--base REF]   (aus der Projektwurzel)
set -uo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HIER/../.." && pwd)"; cd "$ROOT" || exit 2
rc=0
echo "▶ Semgrep-Regeln (qm/semgrep/regeln.yml)"
bash "$HIER/regeln-pruefen.sh" "$ROOT" || rc=1
echo "▶ Sicherheitspfad-Check"
bash "$HIER/sicherheitspfad-check.sh" "$@"; s=$?
[ $s -eq 0 ] || rc=$s
[ $rc -eq 0 ] && echo "GATE LOKAL GRÜN" || echo "GATE LOKAL ROT (rc=$rc)"
exit $rc
