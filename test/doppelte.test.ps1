# Prueft die Suche nach Doppelten in einem temporaeren Ordner mit erfundenen Dateien.
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$skript = Join-Path (Split-Path $PSScriptRoot) 'doppelte.ps1'
$basis = Join-Path ([IO.Path]::GetTempPath()) ("doppelte_test_" + [guid]::NewGuid().ToString('N'))
$d = Join-Path $basis 'Meine Dateien'
$b = Join-Path $basis 'berichte'
New-Item -ItemType Directory -Path "$d\Unter [1]", "$basis\leer" | Out-Null
$script:fehlschlaege = 0

function Assert-Wahr($Bedingung, [string]$Text) {
    if ($Bedingung) { Write-Host "ok      $Text" } else { Write-Host "FEHLER  $Text"; $script:fehlschlaege++ }
}
function Invoke-Suche([string]$Ordner) {
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File $skript -Ordner $Ordner -Berichte $b | Out-String -Width 500
}
function Get-Stand { @(Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object { "$($_.FullName)|$($_.Length)|$($_.LastWriteTime.Ticks)" } | Sort-Object) -join "`n" }

$umlaut = "Gr$([char]0xFC)n.txt"
[IO.File]::WriteAllText("$d\original.txt", 'gleicher Inhalt')
[IO.File]::WriteAllText("$d\Unter [1]\$umlaut", 'gleicher Inhalt')
[IO.File]::WriteAllText("$d\andere.txt", 'gleiche Laenge!')
[IO.File]::WriteAllText("$d\leer1.txt", '')
[IO.File]::WriteAllText("$d\leer2.txt", '')
[IO.File]::WriteAllBytes("$d\gross1.bin", (New-Object byte[] 3MB))
[IO.File]::WriteAllBytes("$d\gross2.bin", (New-Object byte[] 3MB))
[IO.File]::WriteAllBytes("$d\gross3.bin", (New-Object byte[] 3MB))
cmd /c mklink /J "$d\Verweis" "$d\Unter [1]" | Out-Null

try {
    $vorher = Get-Stand
    $aus = Invoke-Suche $d
    $bericht = @(Get-ChildItem -LiteralPath $b -Filter 'doppelte_*.txt')
    $text = [IO.File]::ReadAllText($bericht[0].FullName)
    Assert-Wahr (Test-Path -LiteralPath "$d\Verweis\$umlaut") 'Testaufbau: Ordnerverweis funktioniert'
    Assert-Wahr ($aus -match '2 Gruppen gleicher Dateien, 6[.,]0 MB') 'Findet beide Gruppen und rechnet den Platz aus'
    Assert-Wahr ($text.Contains('original.txt') -and $text.Contains("Unter [1]\$umlaut")) 'Findet Kopien mit anderem Namen im Unterordner'
    Assert-Wahr ($text.IndexOf('gross1.bin') -lt $text.IndexOf('original.txt')) 'Groesste Einsparung steht oben'
    Assert-Wahr (-not $text.Contains('andere.txt')) 'Gleiche Groesse allein zaehlt nicht'
    Assert-Wahr (-not $text.Contains('leer1.txt')) 'Leere Dateien zaehlen nicht'
    Assert-Wahr (-not $text.Contains('Verweis')) 'Ordnerverweise zaehlen nicht als Kopie'
    Assert-Wahr ((Get-Stand) -ceq $vorher) 'Es wird nichts veraendert'

    $sperre = [IO.File]::Open("$d\gross1.bin", 'Open', 'Read', 'None')
    try { $aus = Invoke-Suche $d } finally { $sperre.Close() }
    Assert-Wahr ($aus -match '1 Dateien oder Ordner waren nicht lesbar' -and $aus -match '2 Gruppen') 'Gesperrte Datei stoppt die Suche nicht'

    $aus = Invoke-Suche "$basis\leer"
    Assert-Wahr ($aus -match 'Keine doppelten Dateien') 'Leerer Ordner klappt'
    $aus = Invoke-Suche "$basis\gibtsnicht"
    Assert-Wahr ($aus -match 'Ordner nicht gefunden') 'Fehlender Ordner wird gemeldet'
} finally {
    # Zuerst nur den Verweis entfernen, damit sein Ziel nicht mitgeloescht wird.
    if (Test-Path -LiteralPath "$d\Verweis") { [IO.Directory]::Delete("$d\Verweis") }
    Remove-Item -LiteralPath $basis -Recurse -Force
}
Write-Host "$script:fehlschlaege Fehlschlaege"
exit $script:fehlschlaege
