# PowerShell-Werkzeuge

Kleine Helfer für Windows. Keine Installation, keine Zusatzpakete.

## Downloads aufräumen

Sortiert lose Dateien im Download-Ordner nach Art: Bilder, Dokumente, 3D-Druck, Medien, Archive, Programme.

1. `Downloads aufraeumen.cmd` doppelklicken. Es erscheint eine Vorschau.
2. `J` eingeben, um zu verschieben. Jede andere Eingabe bricht ab.
3. `Aufraeumen rueckgaengig machen.cmd` holt den letzten Durchgang zurück.

**Was es nicht tut**

- Es löscht und überschreibt nichts. Gibt es einen Namen schon, bekommt die neue Datei eine Nummer.
- Dateien von heute, unbekannte Dateitypen und vorhandene Ordner bleiben, wie sie sind.

Beim Rückgängigmachen bleiben leere Ordner stehen.

Welche Endung wohin gehört, steht oben in `aufraeumen.ps1`. Die Protokolle für das Rückgängigmachen liegen im Ordner `protokolle` und werden nicht mit hochgeladen.

Anderer Ordner: `powershell -NoProfile -ExecutionPolicy Bypass -File aufraeumen.ps1 -Ordner "D:\Ablage"`

## Tests

`powershell -NoProfile -ExecutionPolicy Bypass -File test\test.ps1`
