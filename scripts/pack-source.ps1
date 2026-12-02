#Requires -Version 5.1
<#
.SYNOPSIS
  只打包源代码（不含 node_modules / .git / dist），用于上传服务器或备份。

.EXAMPLE
  .\scripts\pack-source.ps1
  # → 桌面 sailor-source.zip（约 5–15 MB）

.EXAMPLE
  .\scripts\pack-source.ps1 -IncludeDb
  # 附带 data/sailor.db
#>
param(
    [switch]$IncludeDb,
    [string]$Out = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
if (-not $Out) {
    $Out = Join-Path ([Environment]::GetFolderPath("Desktop")) "sailor-source.zip"
}

$ExcludeDirNames = @(
    "node_modules", ".git", ".venv", "dist", ".vite", "__pycache__",
    "uploads", ".cursor", ".claude", ".pnpm-store"
)

$ExcludeFileNames = @("*.db", "*.db-wal", "*.db-shm", "*.db.backup")

function Copy-ProjectTree {
    param([string]$Source, [string]$Dest)
    if (-not (Test-Path $Source)) { return }
    New-Item -ItemType Directory -Path $Dest -Force | Out-Null
    $xd = ($ExcludeDirNames | ForEach-Object { "/XD"; $_ }) -join " "
    $args = @(
        $Source, $Dest,
        "/E", "/NFL", "/NDL", "/NJH", "/NJS", "/nc", "/ns", "/np"
    ) + ($ExcludeDirNames | ForEach-Object { "/XD"; $_ }) +
        ($ExcludeFileNames | ForEach-Object { "/XF"; $_ })
    & robocopy @args | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "robocopy 失败: $Source" }
}

function Remove-Secrets {
    param([string]$Dir)
    foreach ($name in @(".env", ".env.docker", ".env.local")) {
        Get-ChildItem $Dir -Recurse -Filter $name -File -ErrorAction SilentlyContinue |
            Remove-Item -Force
    }
}

Write-Host "打包源代码 → $Out" -ForegroundColor Cyan

$stage = Join-Path $env:TEMP ("sailor-source-" + [guid]::NewGuid().ToString("n"))
$bundle = Join-Path $stage "sailor"
New-Item -ItemType Directory -Path $bundle -Force | Out-Null

try {
    Copy-ProjectTree (Join-Path $Root "sailor-frontend") (Join-Path $bundle "sailor-frontend")
    Copy-ProjectTree (Join-Path $Root "sailor-backend") (Join-Path $bundle "sailor-backend")

    foreach ($item in @(
        "docker-compose.prod.yml", "REPOS.md", "README.md", "sailor.code-workspace"
    )) {
        $src = Join-Path $Root $item
        if (Test-Path $src) { Copy-Item $src (Join-Path $bundle $item) -Force }
    }

    Copy-ProjectTree (Join-Path $Root "scripts") (Join-Path $bundle "scripts")

    if ($IncludeDb) {
        $dataSrc = Join-Path $Root "data"
        $dataDest = Join-Path $bundle "data"
        New-Item -ItemType Directory -Path $dataDest -Force | Out-Null
        foreach ($name in @("sailor.db", "sailor.db-wal", "sailor.db-shm")) {
            $src = Join-Path $dataSrc $name
            if (Test-Path $src) {
                Copy-Item $src (Join-Path $dataDest $name) -Force
            }
        }
        if (-not (Test-Path (Join-Path $dataDest "sailor.db"))) {
            Write-Warning "未找到 data/sailor.db，请先启动过后端或确认数据库路径"
        }
    }

    # 保留 .env.example，去掉真实 .env
    Remove-Secrets $bundle

    if (Test-Path $Out) { Remove-Item $Out -Force }
    Compress-Archive -Path $bundle -DestinationPath $Out -CompressionLevel Optimal

    $mb = [math]::Round((Get-Item $Out).Length / 1MB, 2)
    Write-Host "完成: $Out ($mb MB)" -ForegroundColor Green
    Write-Host "不含: node_modules, .git, .venv, dist" -ForegroundColor Gray
    Write-Host "服务器上: 解压后 docker compose -f docker-compose.prod.yml up -d --build" -ForegroundColor Gray
} finally {
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}
