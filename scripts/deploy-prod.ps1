#Requires -Version 5.1
<#
.SYNOPSIS
  生产部署：Docker（推荐）或本机 preview + uvicorn

.EXAMPLE
  # 本机模拟生产（无 Docker）
  .\scripts\deploy-prod.ps1 -Mode local

.EXAMPLE
  # 服务器 Docker（先编辑 sailor-backend\.env 为生产配置）
  .\scripts\deploy-prod.ps1 -Mode docker -WebDomain www.example.com -ApiDomain api.example.com
#>
param(
    [ValidateSet("local", "docker")]
    [string]$Mode = "local",
    [string]$WebDomain = "",
    [string]$ApiDomain = "",
    [int]$WebPort = 8080,
    [int]$ApiPort = 8000
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Frontend = Join-Path $Root "sailor-frontend"
$Backend = Join-Path $Root "sailor-backend"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

function Test-Command($name) {
    return [bool](Get-Command $name -ErrorAction SilentlyContinue)
}

function New-ProductionBackendEnv {
    param(
        [string]$WebOrigin,
        [string]$ApiPublicUrl,
        [string]$AllowedHost
    )
    $jwt = python -c "import secrets; print(secrets.token_urlsafe(48))"
    $memberInvite = python -c "import secrets; print(secrets.token_urlsafe(12))"
    $adminInvite = python -c "import secrets; print(secrets.token_urlsafe(12))"
    if (-not $jwt) { throw "需要 Python 生成 JWT_SECRET" }

    $envPath = Join-Path $Backend ".env"
    @"
APP_ENV=production
SERVER_HOST=0.0.0.0
SERVER_PORT=8000
DATABASE_URL=sqlite:////data/sailor.db
JWT_SECRET=$jwt
JWT_EXPIRE_MINUTES=480
UPLOAD_DIR=/data/uploads
UPLOAD_MAX_BYTES=15728640
PUBLIC_BASE_URL=$ApiPublicUrl
CORS_ORIGINS=$WebOrigin
ALLOWED_HOSTS=$AllowedHost
ENABLE_DOCS=false
AUTH_RATE_LIMIT_PER_MINUTE=20
INVITE_CODE=$memberInvite
ADMIN_INVITE_CODE=$adminInvite
SEED_ADMIN_NAME=管理员
"@ | Set-Content -Path $envPath -Encoding UTF8
    Write-Host "已写入 $envPath（邀请码已随机生成，请自行保存）"
}

Write-Step "检查目录"
if (-not (Test-Path $Frontend) -or -not (Test-Path $Backend)) {
    throw "请在 projects 根目录运行，需存在 sailor-frontend 与 sailor-backend"
}

if ($Mode -eq "docker") {
    if (-not (Test-Command "docker")) {
        throw "未检测到 Docker。请安装 Docker Desktop，或使用: .\scripts\deploy-prod.ps1 -Mode local"
    }
    if (-not $WebDomain -or -not $ApiDomain) {
        throw "Docker 生产模式需 -WebDomain 与 -ApiDomain（如 www.example.com / api.example.com）"
    }
    Write-Step "生成后端生产 .env"
    New-ProductionBackendEnv `
        -WebOrigin "https://$WebDomain" `
        -ApiPublicUrl "https://$ApiDomain" `
        -AllowedHost $ApiDomain

    Write-Step "Docker 构建并启动"
    Push-Location $Root
    try {
        docker compose -f docker-compose.prod.yml up -d --build
        Write-Host "`n部署完成：" -ForegroundColor Green
        Write-Host "  网站: https://$WebDomain （需反代到本机 ${WebPort}）"
        Write-Host "  API:  https://$ApiDomain/health"
    } finally {
        Pop-Location
    }
    exit 0
}

# --- local mode ---
Write-Step "构建前端 (production)"
Push-Location $Frontend
try {
    if (-not (Test-Path "node_modules")) { pnpm install }
    pnpm build
} finally {
    Pop-Location
}

Write-Step "启动后端 (development CORS，端口 $ApiPort)"
$backendEnv = Join-Path $Backend ".env"
if (-not (Test-Path $backendEnv)) {
    Copy-Item (Join-Path $Backend ".env.example") $backendEnv
}
# 确保本机 preview 端口在 CORS 里
(Get-Content $backendEnv) `
    -replace '^APP_ENV=.*', 'APP_ENV=development' `
    | Set-Content $backendEnv -Encoding UTF8

$venvPython = Join-Path $Backend ".venv\Scripts\python.exe"
if (-not (Test-Path $venvPython)) {
    throw "后端虚拟环境不存在，请先: cd sailor-backend; python -m venv .venv; .\.venv\Scripts\pip install -r requirements.txt"
}

Write-Step "启动服务（新窗口后端 + 本窗口前端 preview）"
Start-Process powershell -ArgumentList @(
    "-NoExit", "-Command",
    "cd '$Backend'; .\.venv\Scripts\Activate.ps1; uvicorn app.main:app --host 0.0.0.0 --port $ApiPort"
) -WindowStyle Normal

Push-Location $Frontend
try {
    Write-Host "`n前端 preview → http://localhost:$WebPort" -ForegroundColor Green
    Write-Host "后端 API    → http://localhost:$ApiPort/health" -ForegroundColor Green
    Write-Host "校园漫游    → http://localhost:${WebPort}/ （进入工作室后打开校园）`n" -ForegroundColor Green
    pnpm exec vite preview --host 0.0.0.0 --port $WebPort
} finally {
    Pop-Location
}
