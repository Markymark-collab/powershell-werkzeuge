# Sortiert lose Dateien im Download-Ordner nach Art in Unterordner.
# Zeigt erst eine Vorschau und verschiebt nur nach Eingabe von J.
param(
    [string]$Ordner,
    [string]$Protokolle = (Join-Path $PSScriptRoot 'protokolle')
)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'

$Arten = [ordered]@{
    'Bilder'    = '.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp', '.svg', '.heic'
    'Dokumente' = '.pdf', '.txt', '.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.odt', '.ods', '.csv', '.md'
    '3D-Druck'  = '.stl', '.3mf', '.gcode', '.step', '.stp', '.obj', '.fcstd'
    'Medien'    = '.mp4', '.mkv', '.mov', '.avi', '.webm', '.mp3', '.wav', '.ogg', '.flac', '.m4a'
    'Archive'   = '.zip', '.7z', '.rar', '.tar', '.gz'
    'Programme' = '.exe', '.msi', '.msix'
}

function Get-FreierPfad([string]$Pfad) {
    $ordnerTeil = [IO.Path]::GetDirectoryName($Pfad)
    $name = [IO.Path]::GetFileNameWithoutExtension($Pfad)
    $endung = [IO.Path]::GetExtension($Pfad)
    $nummer = 2
    while (Test-Path -LiteralPath $Pfad) {
        $Pfad = Join-Path $ordnerTeil "$name ($nummer)$endung"
        $nummer++
    }
    return $Pfad
}

if (-not $Ordner) {
    $Ordner = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path
}
if (-not (Test-Path -LiteralPath $Ordner -PathType Container)) {
    Write-Host "Ordner nicht gefunden: $Ordner"
    exit 1
}
$Ordner = (Get-Item -LiteralPath $Ordner).FullName

$heute = (Get-Date).Date
$plan = @()
$neu = 0
$unbekannt = 0
# Versteckte Dateien wie desktop.ini liefert Get-ChildItem hier nicht mit.
foreach ($datei in @(Get-ChildItem -LiteralPath $Ordner -File | Sort-Object Name)) {
    if ($datei.CreationTime -ge $heute -or $datei.LastWriteTime -ge $heute) { $neu++; continue }
    $art = $Arten.Keys | Where-Object { $Arten[$_] -contains $datei.Extension } | Select-Object -First 1
    if (-not $art) { $unbekannt++; continue }
    $plan += [pscustomobject]@{ Art = $art; Name = $datei.Name; Von = $datei.FullName }
}

Write-Host "Ordner: $Ordner"
foreach ($art in $Arten.Keys) {
    $gruppe = @($plan | Where-Object { $_.Art -eq $art })
    if (-not $gruppe.Count) { continue }
    Write-Host ''
    Write-Host "$art ($($gruppe.Count))"
    $gruppe | ForEach-Object { Write-Host "  $($_.Name)" }
}
Write-Host ''
Write-Host "Bleiben liegen: $neu von heute, $unbekannt mit anderem Dateityp"
if (-not $plan.Count) {
    Write-Host 'Nichts zu tun.'
    exit 0
}

if ((Read-Host "$($plan.Count) Dateien verschieben? J fuer Ja") -ne 'J') {
    Write-Host 'Abgebrochen. Es wurde nichts verschoben.'
    exit 0
}

New-Item -ItemType Directory -Path $Protokolle -Force | Out-Null
$protokoll = Join-Path $Protokolle ("lauf_{0:yyyyMMdd_HHmmss_fff}.csv" -f (Get-Date))
$verschoben = 0
$fehler = 0
foreach ($eintrag in $plan) {
    try {
        $zielOrdner = Join-Path $Ordner $eintrag.Art
        [IO.Directory]::CreateDirectory($zielOrdner) | Out-Null
        $nach = Get-FreierPfad (Join-Path $zielOrdner $eintrag.Name)
        # Erst notieren, dann verschieben: So laesst sich auch ein abgebrochener Lauf zurueckholen.
        [pscustomobject]@{ Von = $eintrag.Von; Nach = $nach } |
            Export-Csv -LiteralPath $protokoll -Append -NoTypeInformation -Encoding UTF8
        [IO.File]::Move($eintrag.Von, $nach)
        $verschoben++
    } catch {
        $fehler++
        Write-Host "Nicht verschoben: $($eintrag.Name) - $($_.Exception.Message)"
    }
}
Write-Host "$verschoben Dateien verschoben, $fehler Fehler."
if ($fehler) { exit 1 }
