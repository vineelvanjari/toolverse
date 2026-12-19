param(
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$SitesDir = Join-Path $RepoRoot "sites"

if (-not (Test-Path $SitesDir)) {
    Write-Error "Sites directory not found at $SitesDir"
    exit 1
}

$Sites = Get-ChildItem -Path $SitesDir -Directory | Where-Object {
    Test-Path (Join-Path $_.FullName "pubspec.yaml")
} | Sort-Object Name

if ($Sites.Count -eq 0) {
    Write-Host "No Flutter site projects found under sites/." -ForegroundColor Yellow
    exit 0
}

$Results = @()
$HasFailure = $false

foreach ($Site in $Sites) {
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Checking: $($Site.Name)" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan

    $Status = [ordered]@{
        Site    = $Site.Name
        Format  = "SKIP"
        Analyze = "SKIP"
        Test    = "SKIP"
        Build   = "SKIP"
    }

    Push-Location $Site.FullName
    try {
        dart format --output=none --set-exit-if-changed lib test
        if ($LASTEXITCODE -ne 0) { $Status.Format = "FAIL"; $HasFailure = $true } else { $Status.Format = "PASS" }

        flutter pub get
        if ($LASTEXITCODE -ne 0) { throw "flutter pub get failed" }

        flutter analyze
        if ($LASTEXITCODE -ne 0) { $Status.Analyze = "FAIL"; $HasFailure = $true } else { $Status.Analyze = "PASS" }

        flutter test
        if ($LASTEXITCODE -ne 0) { $Status.Test = "FAIL"; $HasFailure = $true } else { $Status.Test = "PASS" }

        if (-not $SkipBuild) {
            $BuildScript = Join-Path $Site.FullName "scripts\build_web.ps1"
            if (Test-Path $BuildScript) {
                & $BuildScript
                if ($LASTEXITCODE -ne 0) { $Status.Build = "FAIL"; $HasFailure = $true } else { $Status.Build = "PASS" }
            } else {
                flutter build web --release
                if ($LASTEXITCODE -ne 0) { $Status.Build = "FAIL"; $HasFailure = $true } else { $Status.Build = "PASS" }
            }
        }
    } catch {
        Write-Host "ERROR in $($Site.Name): $_" -ForegroundColor Red
        $HasFailure = $true
        if ($Status.Build -eq "SKIP" -and -not $SkipBuild) { $Status.Build = "FAIL" }
    } finally {
        Pop-Location
    }

    $Results += [PSCustomObject]$Status
}

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "TOOLVERSE Validation Summary" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
$Results | Format-Table -AutoSize

if ($HasFailure) {
    Write-Host "One or more projects failed validation." -ForegroundColor Red
    exit 1
}

Write-Host "All projects passed validation." -ForegroundColor Green
