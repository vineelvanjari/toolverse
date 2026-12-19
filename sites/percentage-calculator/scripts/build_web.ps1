$ErrorActionPreference = "Stop"

$SiteRoot = Split-Path -Parent $PSScriptRoot
$SeoDir = Join-Path $SiteRoot "seo\site"
$FlutterWebOut = Join-Path $SiteRoot "build\web"
$FinalOut = Join-Path $SiteRoot "build\site"

Push-Location $SiteRoot
try {
    Write-Host "Resolving Flutter dependencies..." -ForegroundColor Cyan
    flutter pub get
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "Building Flutter Web release bundle (/app/)..." -ForegroundColor Cyan
    flutter build web --release --base-href /app/
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "Assembling hybrid SEO + Flutter output at build/site/..." -ForegroundColor Cyan
    if (Test-Path $FinalOut) { Remove-Item -Recurse -Force $FinalOut }
    New-Item -ItemType Directory -Force -Path $FinalOut | Out-Null
    Copy-Item -Recurse -Force (Join-Path $SeoDir "*") $FinalOut

    $AppDest = Join-Path $FinalOut "app"
    New-Item -ItemType Directory -Force -Path $AppDest | Out-Null
    Copy-Item -Recurse -Force (Join-Path $FlutterWebOut "*") $AppDest

    Write-Host "Hybrid build complete: $FinalOut" -ForegroundColor Green
} finally {
    Pop-Location
}
