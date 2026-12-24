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

## Doppelte finden

Sucht in einem Ordner samt Unterordnern nach Dateien mit genau gleichem Inhalt, auch bei verschiedenen Namen.

1. `Doppelte finden.cmd` doppelklicken und den Ordner wählen.
2. Das Ergebnis lesen. Die größte Ersparnis steht oben, die ganze Liste liegt im Ordner `berichte`.

Es liest nur und löscht nichts. Leere Dateien, Ordnerverweise und Dateien, die nur in der Cloud liegen, werden übersprungen.

Vor dem Löschen von Hand: Kopien in Programm- oder Projektordnern werden dort oft gebraucht.

## Tests

`powershell -NoProfile -ExecutionPolicy Bypass -File test\aufraeumen.test.ps1`

`powershell -NoProfile -ExecutionPolicy Bypass -File test\doppelte.test.ps1`
