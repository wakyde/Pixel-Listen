# 启动 Windows 客户端
$ErrorActionPreference = 'Stop'
$shellDir = Join-Path $PSScriptRoot '..\platform\shell'
Set-Location $shellDir

flutter run -d windows