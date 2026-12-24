# Sucht Dateien mit genau gleichem Inhalt in einem Ordner samt Unterordnern.
# Liest nur und schreibt einen Bericht. Loescht und verschiebt nichts.
param(
    [string]$Ordner,
    [string]$Berichte = (Join-Path $PSScriptRoot 'berichte')
)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

function Select-Ordner {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'In welchem Ordner sollen doppelte Dateien gesucht werden?'
    $dialog.ShowNewFolderButton = $false
    # Das unsichtbare Fenster haelt die Auswahl im Vordergrund.
    $vorne = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    try {
        if ($dialog.ShowDialog($vorne) -eq 'OK') { return $dialog.SelectedPath }
    } finally {
        $vorne.Dispose()
        $dialog.Dispose()
    }
}

function Format-Groesse([long]$Bytes) {
    if ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N1} MB' -f ($Bytes / 1MB) }
    return '{0:N0} KB' -f [math]::Ceiling($Bytes / 1KB)
}

if (-not $Ordner) { $Ordner = Select-Ordner }
if (-not $Ordner) {
    Write-Host 'Kein Ordner gewaehlt.'
    exit 0
}
if (-not (Test-Path -LiteralPath $Ordner -PathType Container)) {
    Write-Host "Ordner nicht gefunden: $Ordner"
    exit 1
}
$Ordner = (Get-Item -LiteralPath $Ordner).FullName
Write-Host "Suche in: $Ordner"

$dateien = New-Object System.Collections.Generic.List[object]
$unlesbar = 0
$nurCloud = 0
# Offline oder RecallOnDataAccess: Die Datei liegt nur in der Cloud, Lesen wuerde sie herunterladen.
$cloudMerkmale = 0x1000 -bor 0x400000
$offen = New-Object System.Collections.Generic.Stack[string]
$offen.Push($Ordner)
while ($offen.Count) {
    try {
        $inhalt = @(Get-ChildItem -LiteralPath $offen.Pop())
    } catch {
        $unlesbar++
        continue
    }
    foreach ($eintrag in $inhalt) {
        # Verknuepfte Ordner und Dateien zeigen nur auf andere Orte und sind keine Kopien.
        if ($eintrag.LinkType -in 'Junction', 'SymbolicLink') { continue }
        if ($eintrag.PSIsContainer) { $offen.Push($eintrag.FullName) }
        elseif ([int]$eintrag.Attributes -band $cloudMerkmale) { $nurCloud++ }
        elseif ($eintrag.Length -gt 0) { $dateien.Add($eintrag) }
    }
}

# Nur Dateien gleicher Groesse koennen gleich sein. Das erspart das Lesen aller anderen.
$kandidaten = @($dateien | Group-Object Length | Where-Object { $_.Count -gt 1 } | ForEach-Object { $_.Group })
$nummer = 0
$geprueft = foreach ($datei in $kandidaten) {
    $nummer++
    Write-Progress -Activity 'Vergleiche Inhalte' -Status "$nummer von $($kandidaten.Count)" -PercentComplete (100 * $nummer / $kandidaten.Count)
    try {
        $summe = (Get-FileHash -LiteralPath $datei.FullName -Algorithm SHA256).Hash
        [pscustomobject]@{ Summe = $summe; Groesse = $datei.Length; Pfad = $datei.FullName }
    } catch {
        $unlesbar++
    }
}
Write-Progress -Activity 'Vergleiche Inhalte' -Completed

$gruppen = @($geprueft | Group-Object Summe | Where-Object { $_.Count -gt 1 } | ForEach-Object {
    [pscustomobject]@{
        Anzahl  = $_.Count
        Groesse = $_.Group[0].Groesse
        Zuviel  = $_.Group[0].Groesse * ($_.Count - 1)
        Pfade   = @($_.Group | ForEach-Object { $_.Pfad } | Sort-Object)
    }
} | Sort-Object Zuviel -Descending)

Write-Host "$($dateien.Count) Dateien durchsucht."
if ($nurCloud) { Write-Host "$nurCloud uebersprungen, weil sie nur in der Cloud liegen." }
if ($unlesbar) { Write-Host "$unlesbar Dateien oder Ordner waren nicht lesbar." }
if (-not $gruppen.Count) {
    Write-Host 'Keine doppelten Dateien gefunden.'
    exit 0
}

$summeZuviel = ($gruppen | Measure-Object Zuviel -Sum).Sum
$ergebnis = "$($gruppen.Count) Gruppen gleicher Dateien, $(Format-Groesse $summeZuviel) koennten frei werden."
$zeilen = @($gruppen | ForEach-Object {
    ''
    "$($_.Anzahl) x $(Format-Groesse $_.Groesse)"
    $_.Pfade | ForEach-Object { "  $_" }
})

New-Item -ItemType Directory -Path $Berichte -Force | Out-Null
$bericht = Join-Path $Berichte ("doppelte_{0:yyyyMMdd_HHmmss_fff}.txt" -f (Get-Date))
@("Ordner: $Ordner", $ergebnis) + $zeilen | Out-File -LiteralPath $bericht -Encoding UTF8

$grenze = 40
$zeilen | Select-Object -First $grenze | ForEach-Object { Write-Host $_ }
if ($zeilen.Count -gt $grenze) { Write-Host '  ... alles Weitere steht im Bericht' }
Write-Host ''
Write-Host $ergebnis
Write-Host "Bericht: $bericht"
