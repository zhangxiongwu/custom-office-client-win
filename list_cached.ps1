# ============================================================
# list_cached.ps1
# 列出同级缓存目录中 >100MB 的文件
# 用法: 在工程根目录下运行此脚本
# ============================================================

$base = $PSScriptRoot
$bigDir = Join-Path (Split-Path $base -Parent) 'custom-office-client-win-big'

Write-Output "缓存目录: $bigDir"
Write-Output ""

if (!(Test-Path $bigDir)) {
    Write-Output "[错误] 缓存目录不存在: $bigDir"
    Write-Output "请先运行 cache_big_files.ps1 生成缓存."
    exit 1
}

$files = Get-ChildItem -Path $bigDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 100MB }
foreach ($f in $files) {
    $sizeMB = [math]::Round($f.Length / 1MB, 1)
    $rel = $f.FullName.Replace($bigDir, '')
    Write-Output "$sizeMB MB  $rel"
}
Write-Output ""
Write-Output "Total: $($files.Count) cached files >100MB"
