# Lädt Sprecher, Musik und Effekte (idea.ai) ins Projekt.
# Start: Rechtsklick > "Mit PowerShell ausführen" oder tools\audio_holen.bat doppelklicken.
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$list = Join-Path $PSScriptRoot "audio_links.tsv"
$ok = 0; $fail = 0
foreach ($line in Get-Content $list -Encoding UTF8) {
    if ($line.Trim() -eq "") { continue }
    $key, $url = $line -split "`t"
    if ($key -like "*/*") { $rel = "assets\" + ($key -replace "/", "\") + ".mp3" }
    else { $rel = "assets\voice\$key.mp3" }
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
