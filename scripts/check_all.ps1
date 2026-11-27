# 一键校验：对 shell + 3 个插件依次执行 dart analyze + flutter test
# 任一失败即退出非零
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '..\platform'

$packages = @(
    'shell',
    'plugins\english_listening',
    'plugins\english_songs',
    'plugins\flashcards'
)

$failed = @()
foreach ($pkg in $packages) {
    $dir = Join-Path $root $pkg
    Write-Host "`n=== $pkg ===" -ForegroundColor Cyan
    Push-Location $dir
    try {
        flutter pub get
        if ($LASTEXITCODE -ne 0) { $failed += "$pkg (pub get)"; continue }
        dart analyze
        if ($LASTEXITCODE -ne 0) { $failed += "$pkg (analyze)" }
        flutter test
        if ($LASTEXITCODE -ne 0) { $failed += "$pkg (test)" }
    } finally {
        Pop-Location
    }
}

if ($failed.Count -gt 0) {
    Write-Host "`n校验失败: $($failed -join ', ')" -ForegroundColor Red
    exit 1
}
Write-Host "`n全部通过 ✓" -ForegroundColor Green