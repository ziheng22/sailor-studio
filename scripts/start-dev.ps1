# Start backend (8000) + frontend (8001)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
$backend = Join-Path $root "scripts\start-backend.ps1"
$frontend = Join-Path $root "scripts\start-frontend.ps1"

Write-Host ""
Write-Host "sailor dev" -ForegroundColor Cyan
Write-Host "  backend  http://127.0.0.1:8000  (sailor-backend)" -ForegroundColor Gray
Write-Host "  frontend http://localhost:8001 (sailor-frontend)" -ForegroundColor Gray
Write-Host "  do NOT use posthog.com / sailor-studio" -ForegroundColor Yellow
Write-Host ""

& (Join-Path $root "scripts\check-ports.ps1")

Start-Process powershell -ArgumentList @(
    "-NoExit",
    "-ExecutionPolicy", "Bypass",
    "-File", $backend
) -WorkingDirectory $root

Start-Sleep -Seconds 2
& $frontend
