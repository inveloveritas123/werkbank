# Semgrep-Regeln

`regeln.yml` enthält die Regeln, `test/bad/` Dateien die anschlagen müssen, `test/good/` Dateien die still bleiben müssen.
Die Dateiendung im Test entspricht dem `paths.include` der Regel. Neue Regel: Eintrag in `regeln.yml`, Beispiele in beide Ordner,
`bash qm/skripte/regeln-test.sh`. Regel-ID beginnt mit `qm-rNNN-` passend zur Zeile im Fehlerregister.
