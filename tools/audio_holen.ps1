# Lädt Sprecher, Musik, Effekte und Story-Bilder (idea.ai) ins Projekt.
# Start: Rechtsklick > "Mit PowerShell ausführen" oder tools\audio_holen.bat doppelklicken.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$list = Join-Path $PSScriptRoot "audio_links.tsv"
$ok = 0; $fail = 0
foreach ($line in Get-Content $list -Encoding UTF8) {
    if ($line.Trim() -eq "") { continue }
    $key, $url = $line -split "`t"
    $ext = [System.IO.Path]::GetExtension(($url -split "\?")[0]).ToLower()
    if ($ext -eq ".jpeg") { $ext = ".jpg" }
    if ($ext -eq "") { $ext = ".mp3" }
    if ($key -like "*/*") { $rel = "assets\" + ($key -replace "/", "\") + $ext }
    else { $rel = "assets\voice\$key$ext" }
    $dest = Join-Path $root $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $dest) | Out-Null
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        Write-Host "ok   $rel"; $ok++
    } catch {
        Write-Host "FEHLER $rel : $($_.Exception.Message)" -ForegroundColor Red; $fail++
    }
}
Write-Host ""
Write-Host "$ok Dateien geladen, $fail Fehler."
Write-Host "Jetzt Godot einmal öffnen (importiert die Dateien) und in GitHub Desktop committen + pushen."
Read-Host "Enter zum Schließen"
