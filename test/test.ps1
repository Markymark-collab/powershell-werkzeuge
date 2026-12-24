# Prueft beide Skripte in einem temporaeren Ordner mit erfundenen Dateien.
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$wurzel = Split-Path $PSScriptRoot
$basis = Join-Path ([IO.Path]::GetTempPath()) ("aufraeumen_test_" + [guid]::NewGuid().ToString('N'))
$d = Join-Path $basis 'Down loads'
$p = Join-Path $basis 'protokolle'
New-Item -ItemType Directory -Path $d | Out-Null
$script:fehlschlaege = 0

function Assert-Wahr($Bedingung, [string]$Text) {
    if ($Bedingung) { Write-Host "ok      $Text" } else { Write-Host "FEHLER  $Text"; $script:fehlschlaege++ }
}
function New-Testdatei([string]$Name, [string]$Inhalt, [int]$TageAlt = 5) {
    $pfad = Join-Path $d $Name
    [IO.File]::WriteAllText($pfad, $Inhalt)
    [IO.File]::SetCreationTime($pfad, (Get-Date).AddDays(-$TageAlt))
    [IO.File]::SetLastWriteTime($pfad, (Get-Date).AddDays(-$TageAlt))
}
function Invoke-Skript([string]$Name, [string]$Antwort, [string[]]$Parameter) {
    $Antwort | powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $wurzel $Name) @Parameter | Out-String
}
function Get-Stand { @(Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object { $_.FullName + '|' + [IO.File]::ReadAllText($_.FullName) } | Sort-Object) -join "`n" }
function Test-Datei([string]$Name) { Test-Path -LiteralPath (Join-Path $d $Name) }

$umlaut = "Gr$([char]0xFC)n [1] $([char]0x20AC).PDF"
New-Testdatei 'foto.jpg' 'neu'
New-Testdatei $umlaut 'pdf'
New-Testdatei 'teil.3mf' '3d'
New-Testdatei 'schluessel.pem' 'x'
New-Testdatei 'ohneendung' 'x'
New-Testdatei 'heute.jpg' 'x' 0
New-Item -ItemType Directory -Path (Join-Path $d 'Bilder'), (Join-Path $d 'Eigener Ordner') | Out-Null
New-Testdatei 'Bilder\foto.jpg' 'alt'
New-Testdatei 'Eigener Ordner\bild.png' 'x'
$vorher = Get-Stand

try {
    $auf = @('-Ordner', $d, '-Protokolle', $p)
    $ab = @('-Protokolle', $p)

    $aus = Invoke-Skript 'aufraeumen.ps1' 'N' $auf
    Assert-Wahr ($aus -match 'Abgebrochen' -and $aus -match 'teil\.3mf') 'Vorschau zeigt die Dateien'
    Assert-Wahr ((Get-Stand) -ceq $vorher -and -not (Test-Path $p)) 'Ohne J aendert sich nichts'

    $aus = Invoke-Skript 'aufraeumen.ps1' 'J' $auf
    Assert-Wahr ($aus -match '3 Dateien verschoben, 0 Fehler') 'Mit J werden drei Dateien verschoben'
    Assert-Wahr (Test-Datei "Dokumente\$umlaut") 'Umlaute, Klammern und grosse Endung klappen'
    Assert-Wahr ([IO.File]::ReadAllText((Join-Path $d 'Bilder\foto.jpg')) -eq 'alt') 'Vorhandene Datei wird nicht ueberschrieben'
    Assert-Wahr (Test-Datei 'Bilder\foto (2).jpg') 'Doppelter Name bekommt eine Nummer'
    Assert-Wahr ((Test-Datei 'schluessel.pem') -and (Test-Datei 'ohneendung') -and (Test-Datei 'heute.jpg')) 'Unbekanntes und Heutiges bleibt liegen'
    Assert-Wahr (Test-Datei 'Eigener Ordner\bild.png') 'Eigene Ordner bleiben unberuehrt'

    $aus = Invoke-Skript 'zurueck.ps1' 'N' $ab
    Assert-Wahr (Test-Datei 'Bilder\foto (2).jpg') 'Rueckgaengig fragt ebenfalls nach'
    $aus = Invoke-Skript 'zurueck.ps1' 'J' $ab
    Assert-Wahr ((Get-Stand) -ceq $vorher) 'Rueckgaengig stellt den alten Stand her'
    $aus = Invoke-Skript 'zurueck.ps1' 'J' $ab
    Assert-Wahr ($aus -match 'nichts zurueckzuholen') 'Ein Lauf wird nur einmal zurueckgeholt'

    $sperre = [IO.File]::Open((Join-Path $d 'foto.jpg'), 'Open', 'Read', 'None')
    try { $aus = Invoke-Skript 'aufraeumen.ps1' 'J' $auf } finally { $sperre.Close() }
    Assert-Wahr ($aus -match '2 Dateien verschoben, 1 Fehler' -and (Test-Datei 'foto.jpg')) 'Geoeffnete Datei stoppt die anderen nicht'
    New-Testdatei 'teil.3mf' 'inzwischen neu'
    $aus = Invoke-Skript 'zurueck.ps1' 'J' $ab
    Assert-Wahr ($aus -match '1 Fehler' -and [IO.File]::ReadAllText((Join-Path $d 'teil.3mf')) -eq 'inzwischen neu') 'Rueckgaengig ueberschreibt nichts'
    Assert-Wahr (@(Get-ChildItem $p -Filter 'lauf_*.csv').Count -eq 1) 'Nach Fehlern ist ein zweiter Versuch moeglich'
} finally {
    Remove-Item -LiteralPath $basis -Recurse -Force
}
Write-Host "$script:fehlschlaege Fehlschlaege"
exit $script:fehlschlaege
