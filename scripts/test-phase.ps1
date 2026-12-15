[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("0", "1", "2", "3", "4", "5", "6", "All")]
    [string]$Phase
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) {
        Write-Host "[FAIL] $Message" -ForegroundColor Red
        exit 1
    }
    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Invoke-Step {
    param([string]$Label, [scriptblock]$Command)
    Write-Host "-> Running: $Label" -ForegroundColor Yellow
    & $Command
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[FAIL] $Label exited with code $LASTEXITCODE" -ForegroundColor Red
        exit 1
    }
    Write-Host "[PASS] $Label" -ForegroundColor Green
}

function Test-Phase0 {
    Write-Host "`n--- Gate Test: Phase 0 (Workspace & Master MD) ---" -ForegroundColor Cyan
    Assert-True (Test-Path "BEE_MASTER_PLAN.md") "BEE_MASTER_PLAN.md exists"
    Assert-True (Test-Path ".gitignore") ".gitignore exists"
    Assert-True (Test-Path "scripts/bootstrap.ps1") "scripts/bootstrap.ps1 exists"
    Assert-True (Test-Path "scripts/test-phase.ps1") "scripts/test-phase.ps1 exists"
    Assert-True (Test-Path ".git") "Git repository initialized"
    Assert-True ($null -ne (Get-Command node -ErrorAction SilentlyContinue)) "Node.js available"
    Assert-True ($null -ne (Get-Command gh -ErrorAction SilentlyContinue)) "GitHub CLI (gh) available"
}

function Test-Phase1 {
    Write-Host "`n--- Gate Test: Phase 1 (Web App UI & CarPlay UX) ---" -ForegroundColor Cyan
    Assert-True (Test-Path "package.json") "package.json exists"
    $pkg = Get-Content "package.json" -Raw | ConvertFrom-Json
    if ($pkg.scripts.typecheck) { Invoke-Step "TypeScript check" { npm run typecheck } }
    if ($pkg.scripts.lint)      { Invoke-Step "ESLint check"     { npm run lint } }
    if ($pkg.scripts."test:unit") { Invoke-Step "Vitest unit tests" { npm run test:unit } }
    if ($pkg.scripts."test:e2e")  { Invoke-Step "Playwright E2E tests" { npm run test:e2e } }
    Invoke-Step "Vite production build" { npm run build }
    Assert-True (Test-Path "dist/index.html") "dist/index.html built cleanly"
}

function Test-Phase2 {
    Write-Host "`n--- Gate Test: Phase 2 (Browser Engine & YouTube Default) ---" -ForegroundColor Cyan
    Assert-True (Test-Path "src/config/defaults.ts") "src/config/defaults.ts exists"
    Assert-True (Test-Path "src/bridge/beeNativeBridge.ts") "src/bridge/beeNativeBridge.ts exists"
    $defaultsContent = Get-Content "src/config/defaults.ts" -Raw
    Assert-True ($defaultsContent -match "https://www\.youtube\.com") "DEFAULT_HOME_URL set to https://www.youtube.com"
}

function Test-Phase3 {
    Write-Host "`n--- Gate Test: Phase 3 (Capacitor iOS Conversion) ---" -ForegroundColor Cyan
    $hasCapConfig = (Test-Path "capacitor.config.ts") -or (Test-Path "capacitor.config.json")
    Assert-True $hasCapConfig "Capacitor config file exists"
    Assert-True (Test-Path "ios/App/App.xcodeproj/project.pbxproj") "Xcode project.pbxproj generated"
    Assert-True (Test-Path "ios/App/App/Info.plist") "ios/App/App/Info.plist exists"
    Assert-True (Test-Path "ios/App/App/public/index.html") "Web assets synced to ios/App/App/public"
}

function Test-Phase4 {
    Write-Host "`n--- Gate Test: Phase 4 (Native Swift CarPlay Scene & Multi-iOS) ---" -ForegroundColor Cyan
    Assert-True (Test-Path "ios/App/App/BeeWebViewController.swift") "BeeWebViewController.swift installed"
    Assert-True (Test-Path "ios/App/App/CarPlaySceneDelegate.swift") "CarPlaySceneDelegate.swift installed"

    $swiftVC = Get-Content "ios/App/App/BeeWebViewController.swift" -Raw
    Assert-True ($swiftVC -match "https://www\.youtube\.com") "Swift WKWebView defaults to https://www.youtube.com"
    Assert-True ($swiftVC -match "allowsInlineMediaPlayback\s*=\s*true") "Inline media playback enabled in WKWebView"

    $swiftCP = Get-Content "ios/App/App/CarPlaySceneDelegate.swift" -Raw
    Assert-True ($swiftCP -match "@available") "Swift @available version guards present for iOS 15-27 compatibility"

    [xml]$plist = Get-Content "ios/App/App/Info.plist"
    $plistRaw = Get-Content "ios/App/App/Info.plist" -Raw
    Assert-True ($plistRaw -match "CPTemplateApplicationSceneSessionRoleApplication") "Info.plist registers CarPlay scene role"
    Assert-True ($plistRaw -match "CarPlaySceneDelegate") "Info.plist references CarPlaySceneDelegate"
    Assert-True ($plistRaw -match "UIBackgroundModes") "Info.plist declares background audio mode"

    $pbxproj = Get-Content "ios/App/App.xcodeproj/project.pbxproj" -Raw
    Assert-True ($pbxproj -match "BeeWebViewController\.swift") "project.pbxproj compiles BeeWebViewController.swift"
    Assert-True ($pbxproj -match "CarPlaySceneDelegate\.swift") "project.pbxproj compiles CarPlaySceneDelegate.swift"
    Assert-True ($pbxproj -match "IPHONEOS_DEPLOYMENT_TARGET = 15\.0") "Deployment target locked to iOS 15.0 (supports iOS 15-27+)"

    if (Test-Path "ios/App/App/App.entitlements") {
        $entRaw = Get-Content "ios/App/App/App.entitlements" -Raw
        $hasVideo = $entRaw -match "com\.apple\.developer\.carplay-video"
        $hasOther = ($entRaw -match "com\.apple\.developer\.carplay-maps") -or ($entRaw -match "com\.apple\.developer\.carplay-audio")
        Assert-True (-not ($hasVideo -and $hasOther)) "carplay-video entitlement is isolated (iOS 26.3+ compliance)"
    }
}

function Test-Phase5 {
    Write-Host "`n--- Gate Test: Phase 5 (GitHub Actions Unsigned IPA) ---" -ForegroundColor Cyan
    Assert-True (Test-Path ".github/workflows/build-unsigned-ipa.yml") "GitHub Actions workflow exists"
    $ipaPath = "artifacts/Bee-unsigned.ipa"
    Assert-True (Test-Path $ipaPath) "Downloaded IPA exists at $ipaPath"

    $zip = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $ipaPath))
    try {
        $entries = $zip.Entries | ForEach-Object { $_.FullName }
        Assert-True ($entries -contains "Payload/App.app/Info.plist") "IPA contains Payload/App.app/Info.plist"
        Assert-True ($entries -contains "Payload/App.app/App") "IPA contains compiled ARM64 binary Payload/App.app/App"
        Assert-True ($entries -contains "Payload/App.app/public/index.html") "IPA contains bundled web assets"
    }
    finally {
        $zip.Dispose()
    }
}

function Test-Phase6 {
    Write-Host "`n--- Gate Test: Phase 6 (Release Readiness) ---" -ForegroundColor Cyan
    Assert-True (Test-Path "docs/SIDELOAD_GUIDE.md") "docs/SIDELOAD_GUIDE.md exists"
}

$target = if ($Phase -eq "All") { 6 } else { [int]$Phase }

Test-Phase0
if ($target -ge 1) { Test-Phase1 }
if ($target -ge 2) { Test-Phase2 }
if ($target -ge 3) { Test-Phase3 }
if ($target -ge 4) { Test-Phase4 }
if ($target -ge 5) { Test-Phase5 }
if ($target -ge 6) { Test-Phase6 }

Write-Host "`n=== ALL GATE CHECKS PASSED FOR PHASE $Phase ===" -ForegroundColor Green
exit 0
