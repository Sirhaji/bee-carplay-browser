[CmdletBinding()]
param(
    [ValidateSet("ios15-sideload", "ios15-18-carplay-canvas", "ios26-carplay-video")]
    [string]$Flavor = "ios15-sideload"
)

$ErrorActionPreference = "Stop"

Write-Host "=== Triggering GitHub Actions Unsigned IPA Build ($Flavor) ===" -ForegroundColor Cyan

$dirty = git status --porcelain
if ($dirty) {
    Write-Host "[WARN] Uncommitted changes detected. Commit and push before building so GitHub builds your latest code." -ForegroundColor Yellow
}

gh workflow run build-unsigned-ipa.yml -f build_flavor=$Flavor
if ($LASTEXITCODE -ne 0) { throw "Failed to dispatch workflow." }

Start-Sleep -Seconds 5
$runId = (gh run list --workflow=build-unsigned-ipa.yml --limit 1 --json databaseId | ConvertFrom-Json)[0].databaseId
Write-Host "Watching GitHub Actions Run ID: $runId ..." -ForegroundColor Yellow

gh run watch $runId --exit-status
if ($LASTEXITCODE -ne 0) { throw "GitHub Actions build failed. Check logs with: gh run view $runId --log-failed" }

if (-not (Test-Path "artifacts")) { New-Item -ItemType Directory -Path "artifacts" | Out-Null }
Remove-Item "artifacts/*" -Recurse -Force -ErrorAction SilentlyContinue

gh run download $runId --name "Bee-unsigned-$Flavor" --dir "artifacts"
if ($LASTEXITCODE -ne 0) { throw "Failed to download IPA artifact." }

Write-Host "[PASS] Unsigned IPA downloaded to ./artifacts/Bee-unsigned.ipa" -ForegroundColor Green
