# sailor-backend @ 8000
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot -Parent
Set-Location (Join-Path $root "sailor-backend")

$venv = ".\.venv\Scripts\Activate.ps1"
if (-not (Test-Path $venv)) {
    Write-Host "Creating venv and installing deps..." -ForegroundColor Yellow
    python -m venv .venv
    . $venv
    pip install -r requirements.txt
} else {
    . $venv
}

if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "Created .env from .env.example" -ForegroundColor Yellow
}

Write-Host "sailor-backend -> http://127.0.0.1:8000" -ForegroundColor Cyan
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
