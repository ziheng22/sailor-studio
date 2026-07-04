# 在 projects 根目录或任意位置运行均可
$ErrorActionPreference = "Stop"
$backend = Join-Path (Split-Path $PSScriptRoot -Parent) "sailor-backend"
Set-Location $backend

$venv = ".\.venv\Scripts\python.exe"
if (Test-Path $venv) {
    & $venv sync_slugs.py
} else {
    python sync_slugs.py
}
