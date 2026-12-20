# Branch-Schutz für den Bau-QM-Kreislauf

Ziel: Nichts landet auf `main`, ohne dass der Check `gate` (aus `.github/workflows/gate.yml`) grün ist.
Das ist die technische Sperre; die Prüfung der Sicherheitspfade (`SICHERHEIT-OK`) hängt daran.

## GitHub (Repo → Settings → Branches → Add branch ruleset / protection rule für `main`)
1. **Require a pull request before merging** an, mindestens 0 Freigaben bei Einzelprojekten (die Freigabe-Datei ersetzt das Review), 1 bei Teams.
2. **Require status checks to pass before merging** an, **Require branches to be up to date** an, Pflicht-Check: `gate` (einziger nötiger, er bündelt alle Jobs; erscheint erst nach dem ersten Lauf).
3. **Block force pushes** und **Restrict deletions** an.
4. **Do not allow bypassing the above settings** an (gilt dann auch für Admins).
5. Optional: **Require signed commits**, **Require linear history**.

Per CLI (Repo-Admin, ersetze `OWNER/REPO`):
```bash
gh api -X PUT repos/OWNER/REPO/branches/main/protection --input - <<'JSON'
{
  "required_status_checks": { "strict": true, "contexts": ["gate"] },
  "enforce_admins": true,
  "required_pull_request_reviews": { "required_approving_review_count": 0 },
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
```

## Gitea (Repo → Einstellungen → Branches → Branch-Schutz hinzufügen)
Branch `main`: Push deaktivieren (nur über Pull-Request), Statusprüfung aktivieren mit Muster `gate` (bei Gitea Actions der Jobname), Force-Push aus, Admins nicht ausnehmen.

## Zusätzlich
- **Renovate** (`renovate.json` im Projekt): GitHub-App „Renovate“ für das Repo aktivieren oder selbst gehostet laufen lassen; Updates kommen als PR und müssen durch `gate`.
- **Sicherheitspfade**: Pflichtzeile `SICHERHEIT-OK <hash>` in `qm/freigaben/<branch>.md`. Immer eine Freigabe verlangen: im Schritt `sicherheitspfad` von `gate.yml` `QM_FREIGABE_PFLICHT` auf `"1"` setzen.
- **CODEOWNERS** (optional): `qm/` und `.github/` dem QMler zuweisen, damit niemand Regeln und Gate still schwächt.
- Lokale Hooks (`vorlagen/hooks`) sind nur ein zweiter Gürtel. Der Branch-Schutz auf dem Server ist die verbindliche Sperre.
