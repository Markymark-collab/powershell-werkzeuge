# Holt die Dateien des letzten Aufraeumens an ihren alten Platz zurueck.
param(
    [string]$Protokolle = (Join-Path $PSScriptRoot 'protokolle')
)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$protokoll = Get-ChildItem -Path (Join-Path $Protokolle 'lauf_*.csv') -ErrorAction SilentlyContinue |
    Sort-Object Name | Select-Object -Last 1
if (-not $protokoll) {
    Write-Host 'Es gibt nichts zurueckzuholen.'
    exit 0
}

# Ist die Datei nicht mehr am Ziel, wurde sie nie verschoben oder inzwischen selbst weggeraeumt.
$alle = @(Import-Csv -LiteralPath $protokoll.FullName -Encoding UTF8)
$plan = @($alle | Where-Object { Test-Path -LiteralPath $_.Nach })
Write-Host "Letztes Aufraeumen: $($protokoll.BaseName)"
$plan | ForEach-Object { Write-Host "  $(Split-Path -Leaf $_.Von)" }
if ($plan.Count -lt $alle.Count) {
    Write-Host "Nicht mehr am Ziel und daher uebersprungen: $($alle.Count - $plan.Count)"
}

if ($plan.Count) {
    if ((Read-Host "$($plan.Count) Dateien zurueckholen? J fuer Ja") -ne 'J') {
        Write-Host 'Abgebrochen. Es wurde nichts zurueckgeholt.'
        exit 0
    }
}

$geholt = 0
$fehler = 0
foreach ($eintrag in $plan) {
    try {
        [IO.File]::Move($eintrag.Nach, $eintrag.Von)
        $geholt++
    } catch {
        $fehler++
        Write-Host "Nicht zurueckgeholt: $($eintrag.Nach) - $($_.Exception.Message)"
    }
}
Write-Host "$geholt Dateien zurueckgeholt, $fehler Fehler."
# Bei Fehlern bleibt das Protokoll offen, damit ein zweiter Versuch moeglich ist.
if ($fehler) { exit 1 }
Rename-Item -LiteralPath $protokoll.FullName -NewName "zurueck_$($protokoll.Name)"
