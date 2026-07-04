# Check ports 8000 / 8001
$ports = @(8000, 8001)
foreach ($port in $ports) {
    Write-Host "`n=== port $port ===" -ForegroundColor Cyan
    $lines = netstat -ano | Select-String ":$port\s" | Select-String "LISTENING"
    if (-not $lines) {
        Write-Host "  free" -ForegroundColor Green
        continue
    }
    foreach ($line in $lines) {
        $procId = ($line -split '\s+')[-1]
        $proc = Get-Process -Id $procId -ErrorAction SilentlyContinue
        $name = if ($proc) { $proc.ProcessName } else { "?" }
        Write-Host "  PID $procId ($name)  ->  taskkill /PID $procId /F" -ForegroundColor Yellow
    }
}

Write-Host "`n8000 = sailor-backend, 8001 = sailor-frontend" -ForegroundColor Gray
Write-Host "Do not use posthog.com / sailor-studio`n" -ForegroundColor Gray
