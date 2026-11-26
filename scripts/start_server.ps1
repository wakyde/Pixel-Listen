# 启动后端服务（自动激活虚拟环境）
$ErrorActionPreference = 'Stop'
$serverDir = Join-Path $PSScriptRoot '..\platform\server'
Set-Location $serverDir

$venvPython = Join-Path $serverDir '.venv\Scripts\python.exe'
if (-not (Test-Path $venvPython)) {
    Write-Host '未找到虚拟环境，请先执行: python -m venv .venv; .\.venv\Scripts\pip install -r requirements.txt' -ForegroundColor Red
    exit 1
}

& $venvPython -m uvicorn main:app --host 0.0.0.0 --port 8000