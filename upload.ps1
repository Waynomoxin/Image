# Drag-drop image uploader -> GitHub public raw URL
# Called by upload.bat with one or more file paths as args.

$ErrorActionPreference = 'Stop'
$repo   = 'Waynomoxin/Image'
$branch = 'main'
$root   = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$okExt = '.png','.jpg','.jpeg','.gif','.webp','.svg','.bmp','.ico','.avif'

Add-Type -AssemblyName System.Web  # for URL encoding

function Fail($msg){ Write-Host "`n$msg" -ForegroundColor Red; Read-Host "`nPress Enter to close"; exit 1 }

if ($args.Count -eq 0) {
    Fail "No file given. Drag an image onto upload.bat."
}

$added = @()
$urls  = @()

foreach ($src in $args) {
    if (-not (Test-Path -LiteralPath $src)) { Write-Host "Skip (not found): $src" -ForegroundColor Yellow; continue }
    $ext = [System.IO.Path]::GetExtension($src).ToLower()
    if ($okExt -notcontains $ext) { Write-Host "Skip (not an image): $src" -ForegroundColor Yellow; continue }

    # sanitize the name: spaces/odd chars -> underscore
    $name = [System.IO.Path]::GetFileName($src)
    $safe = ($name -replace '[^A-Za-z0-9._-]', '_')

    $dest = Join-Path $root $safe
    if (Test-Path -LiteralPath $dest) { Write-Host "Overwriting existing: $safe" -ForegroundColor Yellow }
    Copy-Item -LiteralPath $src -Destination $dest -Force

    git add -- $safe | Out-Null
    $added += $safe

    $enc = [System.Web.HttpUtility]::UrlPathEncode($safe)
    $urls += "https://raw.githubusercontent.com/$repo/$branch/$enc"
}

if ($added.Count -eq 0) { Fail "Nothing to upload." }

# commit only if there are staged changes
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    $msg = "add " + ($added -join ', ')
    git commit -m $msg | Out-Null
}

Write-Host "`nPushing to GitHub..." -ForegroundColor Cyan
git push origin $branch
if ($LASTEXITCODE -ne 0) { Fail "Push failed. If this is the first push, a browser login may be needed. See upload.bat notes." }

Set-Clipboard -Value ($urls -join "`r`n")

Write-Host "`nDone. Link(s) copied to clipboard:`n" -ForegroundColor Green
foreach ($u in $urls) { Write-Host "  $u" }
Write-Host ""
Read-Host "Press Enter to close"
