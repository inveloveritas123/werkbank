#!/usr/bin/env bash
# qm-init.sh — Bau-QM-Kreislauf in ein Projekt einrichten (idempotent, überschreibt nichts ohne --force).
# Legt an: qm/ (Fehlerregister, Freigaben, Semgrep-Regeln, Skripte, Nachprüfung-Log), .github/workflows/gate.yml,
# renovate.json, qm/BRANCH-SCHUTZ.md und einen verwalteten Kreislauf-Block in CLAUDE.md.
# Aufruf: qm-init.sh <zielverzeichnis> [--force]
# NOTBREMSE: Die Vorlage ist nicht abgenommen. Die Dateien werden angelegt, das Skript endet aber immer mit Exit 3.
# Andere Exit-Codes sind echte Fehler. Test: tests/qm/notbremse.sh
set -euo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${1:-.}"; FORCE=0; [ "${2:-}" = "--force" ] && FORCE=1
mkdir -p "$TARGET"; TARGET="$(cd "$TARGET" && pwd)"
echo "▶ QM-Kreislauf einrichten in: $TARGET"

put() { # quelle(rel. zu SRC) ziel(rel. zu TARGET)
  if [ -e "$TARGET/$2" ] && [ "$FORCE" -eq 0 ]; then echo "  · $2 existiert (übersprungen)"; return; fi
  mkdir -p "$TARGET/$(dirname "$2")"; cp -R "$SRC/$1" "$TARGET/$2"; echo "  ✓ $2"
}
put vorlagen/qm qm
chmod +x "$TARGET"/qm/skripte/*.sh "$TARGET"/qm/skripte/*.py 2>/dev/null || true
put vorlagen/ci/gate.yml .github/workflows/gate.yml
put vorlagen/ci/renovate.json renovate.json
put docs/branch-schutz.md qm/BRANCH-SCHUTZ.md

BEGIN="<!-- QM-KREISLAUF:BEGIN (managed; nicht von Hand editieren) -->"
END="<!-- QM-KREISLAUF:END -->"
BLOCK="$(cat <<'MD'
## Bau-QM-Kreislauf (verbindlich in diesem Projekt)
Jeder Fehler wird nur einmal gemacht. Vor jedem Issue **`qm/FEHLERREGISTER.md` lesen** und in der Freigabe
`qm/freigaben/<branch>.md` quittieren (Vorlage: `qm/freigaben/FREIGABE-VORLAGE.md`: `FREIGEGEBEN`, Hash, `Fehlerregister geprüft: R-001..R-nnn`).
- **Do:** roter Test zuerst, nur betroffene Pakete testen. **Check:** `bash qm/skripte/gate-lokal.sh` vor dem Push, volles Gate (`.github/workflows/gate.yml`) auf CI.
- **Sicherheit vor dem Merge:** Berührt der Diff auth, oauth, middleware, webhook, session, einladung, upload, billing, migration, braucht die Freigabe `SICHERHEIT-OK <hash> <bericht>` nach Prüfung des Deltas durch ein starkes Modell (Opus) mit Umgehungsversuch. Ohne die Zeile kein Merge.
- **Act:** Jeder bestätigte Befund wird zu einer festen Regel R-nnn im Register; Automatisierbares wird Semgrep-Regel (`qm/semgrep/`) oder Pflichttest. Nachprüfungen nach dem Merge in `qm/nachpruefung-log.md`.
- Kein Push auf `main`/`master`: Branch, PR, Gate grün (Branch-Schutz: `qm/BRANCH-SCHUTZ.md`). Details im Werkbank-Repo: `docs/qm-kreislauf.md`.
MD
)"
CM="$TARGET/CLAUDE.md"
if [ -f "$CM" ] && grep -qF "$BEGIN" "$CM"; then
  echo "  = CLAUDE.md: Kreislauf-Block schon vorhanden"
else
  { [ -f "$CM" ] && printf '\n'; printf '%s\n%s\n%s\n' "$BEGIN" "$BLOCK" "$END"; } >> "$CM"
  echo "  ✓ CLAUDE.md: Kreislauf-Block ergänzt"
fi
[ -f "$TARGET/qm/freigaben/.gitkeep" ] || : > "$TARGET/qm/freigaben/.gitkeep"
echo "QM-Dateien liegen in $TARGET. Es fehlen Branch-Schutz, Freigabepflicht und der Nachweis, dass das Gate sperrt."
echo "✗ Vorlage nicht abgenommen, Projekt ist NICHT verdrahtet" >&2
exit 3
