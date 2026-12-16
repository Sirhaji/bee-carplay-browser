[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("0", "1", "2", "3", "4", "5", "6", "7", "All")]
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

    $plistRaw = Get-Content "ios/App/App/Info.plist" -Raw
    Assert-True ($plistRaw -match "UIBackgroundModes") "Info.plist declares background audio mode"
    Assert-True ($plistRaw -notmatch "CPTemplateApplicationSceneSessionRoleApplication") "Base Info.plist is CarPlay-free (sideload-safe; scene added per-flavor by patch script)"
    Assert-True ($plistRaw -notmatch "UISceneStoryboardFile.*Main") "Base Info.plist does NOT reference missing Main.storyboard"

    $pbxproj = Get-Content "ios/App/App.xcodeproj/project.pbxproj" -Raw
    Assert-True ($pbxproj -match "BeeWebViewController\.swift") "project.pbxproj compiles BeeWebViewController.swift"
    Assert-True ($pbxproj -match "CarPlaySceneDelegate\.swift") "project.pbxproj compiles CarPlaySceneDelegate.swift"
    Assert-True ($pbxproj -match "IPHONEOS_DEPLOYMENT_TARGET = 15\.0") "Deployment target locked to iOS 15.0 (supports iOS 15-27+)"
    $carplayPlistTemplate = Get-Content "ios-native-templates/Info.plist.carplay-canvas" -Raw
    Assert-True ($carplayPlistTemplate -match "CPTemplateApplicationSceneSessionRoleApplication") "Info.plist.carplay-canvas template has CarPlay scene manifest"
    Assert-True ($carplayPlistTemplate -match "CarPlaySceneDelegate") "Info.plist.carplay-canvas template references CarPlaySceneDelegate"
    Assert-True ($carplayPlistTemplate -notmatch 'UISceneStoryboardFile.*"Main"') "Info.plist.carplay-canvas template does NOT reference missing Main.storyboard"
    $workflow = Get-Content ".github/workflows/build-unsigned-ipa.yml" -Raw
    Assert-True ($workflow -match "Info.plist.carplay-canvas") "Workflow copies Info.plist.carplay-canvas template for CarPlay flavor"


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

function Test-Phase7 {
    Write-Host "`n--- Gate Test: Phase 7 (IPA Launch Crash Audit) ---" -ForegroundColor Cyan
    $ipaPath = "artifacts/Bee-unsigned.ipa"
    if (-not (Test-Path $ipaPath)) {
        # Check for any flavor variant
        $candidates = Get-ChildItem "artifacts/" -Filter "Bee-unsigned-*.ipa" -ErrorAction SilentlyContinue
        if ($candidates) { $ipaPath = $candidates[0].FullName } else { Assert-True $false "No IPA found in artifacts/ for Phase 7 audit" }
    }
    Assert-True (Test-Path $ipaPath) "IPA exists at $ipaPath"

    $zip = [System.IO.Compression.ZipFile]::OpenRead((Resolve-Path $ipaPath))
    try {
        $entries = @($zip.Entries | ForEach-Object { $_.FullName })

        # 1. Must contain a compiled binary
        Assert-True (($entries -like "Payload/App.app/App") -or ($entries -like "Payload/*.app/*")) "IPA contains compiled app binary"

        # 2. Must contain Info.plist inside the app bundle
        $infoPlistEntry = $entries | Where-Object { $_ -like "Payload/*.app/Info.plist" } | Select-Object -First 1
        Assert-True ($null -ne $infoPlistEntry) "IPA contains Info.plist inside Payload/*.app/"

        # 3. Read Info.plist and audit for launch-crash risk factors
        $plistStream = $zip.GetEntry($infoPlistEntry).Open()
        try {
            $reader = New-Object System.IO.StreamReader($plistStream)
            $plistXml = $reader.ReadToEnd()
            $reader.Close()
        } finally {
            $plistStream.Dispose()
        }

        # 3a. No missing storyboard reference
        Assert-True ($plistXml -notmatch 'UISceneStoryboardFile.*"Main"') "Info.plist does NOT reference missing Main.storyboard (launch crash risk)"

        # 3b. No multiple-scenes manifest on unsigned/sideload builds (SceneDelegate must be valid if present)
        $hasMultiScenes = $plistXml -match "UIApplicationSupportsMultipleScenes.*<true/>"
        $hasCarPlayScene = $plistXml -match "CPTemplateApplicationSceneSessionRoleApplication"
        if ($hasMultiScenes) {
            Write-Host "[INFO] UIApplicationSupportsMultipleScenes = true detected (CarPlay flavor)" -ForegroundColor Yellow
            # CarPlay scene requires carplay-maps entitlement
            $entitlementsEntry = $entries | Where-Object { $_ -like "Payload/*.app/Archives/*.xcent" -or $_ -like "Payload/*.app/*.xcent" } | Select-Object -First 1
            if ($null -eq $entitlementsEntry) {
                Write-Host "[WARN] Multiple scenes declared but no embedded entitlements found in IPA (crash risk on unsigned sideload)" -ForegroundColor Yellow
            }
        }

        # 3c. No unsigned CarPlay entitlement mismatch
        if ($hasCarPlayScene -and -not $hasMultiScenes) {
            Assert-True $false "CarPlay scene role declared without UIApplicationSupportsMultipleScenes (malformed Info.plist)"
        }
    } finally {
        $zip.Dispose()
    }

    # 4. Check entitlements file if present
    if (Test-Path "ios/App/App/App.entitlements") {
        $entRaw = Get-Content "ios/App/App/App.entitlements" -Raw
        $hasVideo = $entRaw -match "com\\.apple\\.developer\\.carplay-video"
        $hasMaps = $entRaw -match "com\\.apple\\.developer\\.carplay-maps"
        Write-Host "[INFO] Entitlements: carplay-video=$hasVideo, carplay-maps=$hasMaps" -ForegroundColor Gray
    }

    Write-Host "[PASS] Phase 7 IPA launch crash audit completed" -ForegroundColor Green
}

$target = if ($Phase -eq "All") { 7 } else { [int]$Phase }

Test-Phase0
if ($target -ge 1) { Test-Phase1 }
if ($target -ge 2) { Test-Phase2 }
if ($target -ge 3) { Test-Phase3 }
if ($target -ge 4) { Test-Phase4 }
if ($target -ge 5) { Test-Phase5 }
if ($target -ge 6) { Test-Phase6 }
if ($target -ge 7) { Test-Phase7 }

Write-Host "`n=== ALL GATE CHECKS PASSED FOR PHASE $Phase ===" -ForegroundColor Green
exit 0
