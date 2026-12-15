[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
Set-Location (Resolve-Path (Join-Path $PSScriptRoot '..'))
Write-Host '=== Project Bee Phase 0 ===' -ForegroundColor Cyan
if (-not (Test-Path '.git')) { git init -b main; if ($LASTEXITCODE -ne 0) { throw 'Git init failed' } }
& (Join-Path $PSScriptRoot 'bootstrap.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Bootstrap failed. Install the missing prerequisites and retry.' }
& (Join-Path $PSScriptRoot 'test-phase.ps1') -Phase 0
if ($LASTEXITCODE -ne 0) { throw 'Phase 0 test gate failed.' }
Write-Host 'PHASE 0 CHECKS PASSED. Record the successful run in BEE_MASTER_PLAN.md before marking PASSED.' -ForegroundColor Green
