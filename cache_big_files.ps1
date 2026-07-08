# ============================================================
# cache_big_files.ps1
# 将当前工程中 >100MB 的被忽略文件缓存到同级目录
# 用法: 在工程根目录下运行此脚本
# ============================================================

$ErrorActionPreference = "Stop"
$base = $PSScriptRoot
$bigDir = Join-Path (Split-Path $base -Parent) 'custom-office-client-win-big'

Write-Output "================================================================"
Write-Output "  缓存大文件脚本"
Write-Output "================================================================"
Write-Output "工程目录: $base"
Write-Output "缓存目录: $bigDir"
Write-Output ""

if (!(Test-Path $bigDir)) {
    New-Item -ItemType Directory -Path $bigDir -Force | Out-Null
    Write-Output "[创建] $bigDir"
}

Write-Output "正在扫描 >100MB 的文件..."
$files = Get-ChildItem -Path $base -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 100MB }
Write-Output "找到 $($files.Count) 个文件"
Write-Output ""

$i = 0
foreach ($f in $files) {
    $i++
    $relPath = $f.FullName.Replace($base, '').TrimStart('\')
    $dest = Join-Path $bigDir $relPath
    $destDir = Split-Path $dest -Parent
    if (!(Test-Path $destDir)) {
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    }
    $sizeMB = [math]::Round($f.Length / 1MB, 1)
    Write-Output "[$i/$($files.Count)] $sizeMB MB  $relPath"
    Copy-Item $f.FullName $dest -Force
}

Write-Output ""
Write-Output "================================================================"
Write-Output "  缓存完成! $($files.Count) 个文件已复制到:"
Write-Output "  $bigDir"
Write-Output ""
Write-Output "  将此目录复制给同事, 他们运行 install.bat 即可跳过编译."
Write-Output "================================================================"
