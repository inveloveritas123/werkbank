#!/usr/bin/env bash
# Semgrep-Regeln aus qm/semgrep/regeln.yml auf das Projekt anwenden. Rot (Exit 1) bei Verstoß.
# Aufruf: regeln-pruefen.sh [projektwurzel]   (Default: Wurzel des Repos dieses Skripts)
set -euo pipefail
HIER="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${1:-$(cd "$HIER/../.." && pwd)}"
python3 "$HIER/qm_semgrep.py" "$HIER/../semgrep/regeln.yml" "$ROOT" --exclude "qm/semgrep/test"
