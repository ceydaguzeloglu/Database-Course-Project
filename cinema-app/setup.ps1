# Cinema Ticket System - one-time setup on a Windows PC.
# Builds the CinemaTicketSystem database from all SQL scripts, creates the
# Python environment and writes .env. Run it with setup.bat (double-click).
param(
    [string]$Password,   # MySQL root password (asked if not given)
    [switch]$Force       # rebuild the database without asking
)
# 'Continue': native tools (mysql, pip) write to stderr; every step checks
# $LASTEXITCODE itself and stops with a clear message.
$ErrorActionPreference = 'Continue'
$app  = Split-Path -Parent $MyInvocation.MyCommand.Path      # ...\cinema-app
$repo = Split-Path -Parent $app                               # repository root

function Step($text) { Write-Host "`n==> $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host "`nERROR: $text" -ForegroundColor Red; exit 1 }

# ------------------------------------------------------------ Python
Step "Checking Python"
$python = $null
foreach ($cand in @('py', 'python')) {
    $cmd = Get-Command $cand -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source -notlike '*WindowsApps*') {
        $ver = & $cand -c "import sys; print('%d.%d' % sys.version_info[:2])" 2>$null
        if ($LASTEXITCODE -eq 0 -and [version]$ver -ge [version]'3.9') { $python = $cand; break }
    }
}
if (-not $python) { Fail "Python 3.9+ not found. Install it with:  winget install Python.Python.3.12   then open a NEW window and run setup again." }
Write-Host "Python $ver ($python)"

# ------------------------------------------------------------ MySQL
Step "Checking MySQL"
$mysql = (Get-Command mysql -ErrorAction SilentlyContinue).Source
if (-not $mysql) {
    $mysql = Get-ChildItem 'C:\Program Files\MySQL', 'C:\Program Files (x86)\MySQL' -Recurse -Filter mysql.exe -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -like '*\bin\mysql.exe' } | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $mysql) { Fail "MySQL not found. Install it with:  winget install Oracle.MySQL   then run 'MySQL Configurator' from the Start menu to set the root password." }
Write-Host "MySQL client: $mysql"

if (-not $Password) {
    $sec = Read-Host "MySQL root password" -AsSecureString
    $Password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
}
$env:MYSQL_PWD = $Password
try {
    & $mysql -u root -N -e "SELECT 1" 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "Could not log in to MySQL. Check that the MySQL service is running and the password is correct." }

    # -------------------------------------------------------- database
    Step "Building the database"
    $exists = & $mysql -u root -N -e "SHOW DATABASES LIKE 'CinemaTicketSystem'" 2>$null
    if ($exists -and -not $Force) {
        $ans = Read-Host "Database CinemaTicketSystem already exists. Delete it and build it again? (y/n)"
        if ($ans -notmatch '^[yYeE]') { Fail "Stopped. Nothing was changed." }
    }
    & $mysql -u root -e "DROP DATABASE IF EXISTS CinemaTicketSystem" 2>$null

    $scripts = @(
        "$repo\database.sql",
        "$app\sql\00_core_sample_data.sql",
        "$repo\cinema-db-backend\01_database_implementation.sql",
        "$repo\cinema-db-backend\02_sample_data.sql",
        "$app\sql\03_extra_showtimes.sql"
    )
    $errFile = Join-Path $env:TEMP 'cinema-setup-mysql.err'
    $outFile = Join-Path $env:TEMP 'cinema-setup-mysql.out'
    foreach ($file in $scripts) {
        if (-not (Test-Path $file)) { Fail "Missing file: $file  (is the repository complete? try: git pull)" }
        Write-Host ("  " + $file.Substring($repo.Length + 1))
        $p = Start-Process -FilePath $mysql -ArgumentList '-u', 'root', '--default-character-set=utf8mb4' `
             -RedirectStandardInput $file -RedirectStandardOutput $outFile -RedirectStandardError $errFile -NoNewWindow -Wait -PassThru
        if ($p.ExitCode -ne 0) { Fail ("MySQL error in $file`n" + (Get-Content $errFile -Raw)) }
    }
    $counts = & $mysql -u root -N -D CinemaTicketSystem -e "SELECT CONCAT((SELECT COUNT(*) FROM Movie),' movies, ',(SELECT COUNT(*) FROM Showtime),' showtimes, ',(SELECT COUNT(*) FROM Ticket),' tickets')" 2>$null
    Write-Host "  OK: $counts" -ForegroundColor Green
}
finally {
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}

# ------------------------------------------------------------ Python env
Step "Preparing the Python environment (first time can take a minute)"
Set-Location $app
if (-not (Test-Path "$app\.venv\Scripts\python.exe")) { & $python -m venv .venv; if ($LASTEXITCODE -ne 0) { Fail "Could not create .venv" } }
& "$app\.venv\Scripts\python.exe" -m pip install --disable-pip-version-check -q -r requirements.txt
if ($LASTEXITCODE -ne 0) { Fail "pip install failed (is the internet connection on?)" }

# ------------------------------------------------------------ .env
@"
DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=$Password
DB_NAME=CinemaTicketSystem
"@ | Set-Content -Path "$app\.env" -Encoding ascii
Write-Host ".env written (stays on this computer, never uploaded)"

Write-Host "`nSetup complete. Double-click start.bat to open the application." -ForegroundColor Green
