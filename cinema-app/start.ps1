# Cinema Ticket System - start the web interface and open the browser.
# Run it with start.bat (double-click). Close this window to stop the app.
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $app

if (-not (Test-Path "$app\.venv\Scripts\python.exe") -or -not (Test-Path "$app\.env")) {
    Write-Host "Not set up yet. Double-click setup.bat first." -ForegroundColor Red
    exit 1
}

$port = if ($env:PORT) { $env:PORT } else { '5000' }
$url = "http://127.0.0.1:$port/"

# open the browser as soon as the server answers
Start-Job -ArgumentList $url -ScriptBlock {
    param($url)
    for ($i = 0; $i -lt 60; $i++) {
        try { Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 2 | Out-Null; Start-Process $url; return } catch { Start-Sleep -Milliseconds 500 }
    }
} | Out-Null

Write-Host "Cinema Ticket System is running at $url" -ForegroundColor Green
Write-Host "Keep this window open during the presentation. Close it (or press Ctrl+C) to stop."
& "$app\.venv\Scripts\python.exe" -m app.web
