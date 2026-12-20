#!/usr/bin/env bash
# Sicherheitssperre (Vorbild kette2.sh): Berührt der Diff Sicherheitspfade, braucht die Freigabedatei
# eine Zeile "SICHERHEIT-OK <hash> <bericht>". Sonst Exit 3 (rot).
#
# Aufruf: sicherheitspfad-check.sh [--base REF] [--freigabe DATEI] [--branch NAME]
# Exit: 0 ok | 2 Freigabe fehlt/ungültig (wenn Pflicht oder vorhanden) | 3 SICHERHEIT-OK fehlt
# Umgebung: QM_FREIGABE_PFLICHT=1 verlangt immer eine gültige Freigabe, auch ohne Sicherheitspfade.
set -uo pipefail
BASE=""; FREI=""; BRANCH=""
while [ $# -gt 0 ]; do
  case "$1" in
    --base) BASE="$2"; shift 2 ;;
    --freigabe) FREI="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    *) echo "Unbekannte Option $1" >&2; exit 2 ;;
  esac
done
git rev-parse --git-dir >/dev/null 2>&1 || { echo "kein Git-Repo" >&2; exit 2; }

if [ -z "$BASE" ]; then
  for c in origin/main origin/master main master; do
    git rev-parse --verify -q "$c" >/dev/null && [ "$(git rev-parse "$c")" != "$(git rev-parse HEAD)" ] && { BASE="$c"; break; }
  done
fi
if [ -n "$BASE" ]; then
  FILES="$(git diff --name-only "$BASE"...HEAD 2>/dev/null || git diff --name-only "$BASE" HEAD)"
else
  echo "  ! keine Basis gefunden: prüfe konservativ alle Dateien im Stand HEAD" >&2
  FILES="$(git ls-tree -r --name-only HEAD)"
fi

MUSTER='(^|/)(auth|oauth|middleware|webhook|kanal|session|einladung|anmeld|login|rls|mandant|upload|secret|crypto|billing)|migration|\.sql$'
SICH="$(printf '%s\n' "$FILES" | grep -E -i "$MUSTER" | grep -v '^qm/' | head -5 || true)"

# Hash = letzter Code-Commit, Commits die nur qm/freigaben ändern zählen nicht (sonst wäre die Freigabe zirkulär)
HASH="$(git log -1 --format=%H -- . ':(exclude)qm/freigaben' 2>/dev/null | cut -c1-7)"
[ -n "$HASH" ] || HASH="$(git rev-parse --short=7 HEAD 2>/dev/null)"

if [ -z "$BRANCH" ]; then BRANCH="${GITHUB_HEAD_REF:-$(git branch --show-current 2>/dev/null)}"; fi
[ -n "$FREI" ] || FREI="qm/freigaben/$(printf '%s' "$BRANCH" | tr '/' '-').md"

if [ ! -f "$FREI" ]; then
  if [ -n "$SICH" ]; then
    echo "SICHERHEITSPRUEFUNG FEHLT: keine Freigabe $FREI, Diff berührt: $(echo $SICH | tr '\n' ' ')"; exit 3
  fi
  if [ "${QM_FREIGABE_PFLICHT:-0}" = 1 ]; then echo "KEINE FREIGABE: $FREI"; exit 2; fi
  echo "  ok   keine Sicherheitspfade im Diff, keine Freigabe nötig"; exit 0
fi

[ "$(sed -n 1p "$FREI" | tr -d '[:space:]')" = "FREIGEGEBEN" ] || { echo "FREIGABE: Zeile 1 ist nicht FREIGEGEBEN ($FREI)"; exit 2; }
FH="$(sed -n 2p "$FREI" | tr -d '[:space:]' | cut -c1-7)"
[ "${#FH}" = 7 ] && [ "$FH" = "$HASH" ] || { echo "FREIGABE-HASH '$(sed -n 2p "$FREI")' != $HASH ($FREI)"; exit 2; }
grep -qE '^Fehlerregister geprüft: R-[0-9]+' "$FREI" || { echo "FREIGABE: Zeile 'Fehlerregister geprüft: R-001..R-nnn' fehlt ($FREI)"; exit 2; }
echo "  ok   Freigabe gültig ($HASH)"

if [ -n "$SICH" ]; then
  grep -qE "^SICHERHEIT-OK $HASH" "$FREI" || { echo "SICHERHEITSPRUEFUNG FEHLT (Zeile 'SICHERHEIT-OK $HASH <bericht>'): $(echo $SICH | tr '\n' ' ')"; exit 3; }
  echo "  ok   SICHERHEIT-OK für $HASH, Sicherheitspfade: $(echo $SICH | tr '\n' ' ')"
fi
exit 0
