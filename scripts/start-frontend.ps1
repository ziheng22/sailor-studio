# sailor-frontend @ 8001
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$frontendDir = Join-Path $root "sailor-frontend"
Set-Location $frontendDir

if (-not (Test-Path "package.json")) {
    Write-Host "Missing package.json in $frontendDir" -ForegroundColor Red
    exit 1
}

$pkgRaw = Get-Content "package.json" -Raw -Encoding UTF8
if ($pkgRaw -notmatch '"name"\s*:\s*"sailor-frontend"') {
    Write-Host "Wrong directory: package.json name is not sailor-frontend" -ForegroundColor Red
    Write-Host "Run: cd $frontendDir; pnpm start" -ForegroundColor Yellow
    exit 1
}

if (-not (Test-Path "node_modules\vite")) {
    Write-Host "First run: pnpm install ..." -ForegroundColor Yellow
    $env:CI = "true"
    pnpm install
}

Write-Host "sailor-frontend -> http://localhost:8001" -ForegroundColor Green
Write-Host "(backend should run on 8000 via start-backend.ps1 or start-dev.ps1)" -ForegroundColor Gray
pnpm start
