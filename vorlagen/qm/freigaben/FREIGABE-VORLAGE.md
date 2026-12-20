FREIGEGEBEN
<7-stelliger Hash des letzten Code-Commits dieses Branches, ohne Commits die nur qm/freigaben ändern>
Fehlerregister geprüft: R-001..R-002
SICHERHEIT-OK <gleicher Hash> <Bericht-Link oder Kurzbefund>   (nur Pflicht, wenn der Diff Sicherheitspfade berührt)

# Regeln für diese Datei (Zeilen 1 bis 4 maschinenlesbar, alles danach Freitext)
- Datei heißt `qm/freigaben/<branch>.md`, Schrägstriche im Branchnamen werden zu `-`.
- Zeile 1 exakt `FREIGEGEBEN`, Zeile 2 nur der Hash (7 Zeichen genügen, längere werden gekürzt).
- Zeile 3 nennt den geprüften Bereich des Registers bis zur höchsten R-Nummer.
- Zeile `SICHERHEIT-OK <hash>` darf nur nach einer echten Prüfung des Deltas stehen (Opus, mit Umgehungsversuch).
  Sicherheitspfade: auth, oauth, middleware, webhook, session, einladung, upload, billing, crypto, secret, rls, mandant, migration, *.sql.
- Neuer Commit auf dem Branch ändert den Hash: Freigabe dann neu ausstellen.
