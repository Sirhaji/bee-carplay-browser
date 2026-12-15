[CmdletBinding()]
param(
    [ValidateSet("none", "carplay-canvas", "carplay-video")]
    [string]$EntitlementMode = "none"
)

$ErrorActionPreference = "Stop"
$pbxPath = "ios/App/App.xcodeproj/project.pbxproj"

if (-not (Test-Path $pbxPath)) {
    throw "Missing $pbxPath. Run 'npx cap add ios' in Phase 3 first."
}

$pbx = Get-Content $pbxPath -Raw

# 1. Force minimum deployment target to iOS 15.0 (covers iOS 15.0 -> 27+, including 17.0.1)
$pbx = [regex]::Replace($pbx, 'IPHONEOS_DEPLOYMENT_TARGET = [0-9]+\.[0-9]+;', 'IPHONEOS_DEPLOYMENT_TARGET = 15.0;')

# 2. Deterministic 24-char Xcode IDs for Bee Swift files
$filesToRegister = @(
    @{ Name = "BeeWebViewController.swift"; FileRef = "BEE000010000000000000001"; BuildFile = "BEE000020000000000000001" },
    @{ Name = "CarPlaySceneDelegate.swift"; FileRef = "BEE000010000000000000002"; BuildFile = "BEE000020000000000000002" }
)

foreach ($f in $filesToRegister) {
    if ($pbx -notmatch [regex]::Escape($f.Name)) {
        $buildEntry = "`t`t$($f.BuildFile) /* $($f.Name) in Sources */ = {isa = PBXBuildFile; fileRef = $($f.FileRef) /* $($f.Name) */; };`n"
        $pbx = $pbx -replace '(/\* Begin PBXBuildFile section \*/\r?\n)', "`$1$buildEntry"

        $refEntry = "`t`t$($f.FileRef) /* $($f.Name) */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = $($f.Name); sourceTree = `"<group>`"; };`n"
        $pbx = $pbx -replace '(/\* Begin PBXFileReference section \*/\r?\n)', "`$1$refEntry"

        # Add to App PBXGroup (beside AppDelegate.swift)
        $pbx = $pbx -replace '(AppDelegate\.swift \*/,)', "`$1`n`t`t`t`t$($f.FileRef) /* $($f.Name) */,"

        # Add to PBXSourcesBuildPhase (beside AppDelegate.swift in Sources)
        $pbx = $pbx -replace '(AppDelegate\.swift in Sources \*/,)', "`$1`n`t`t`t`t$($f.BuildFile) /* $($f.Name) in Sources */,"

        Write-Host "[PATCHED] Registered $($f.Name) in project.pbxproj" -ForegroundColor Green
    }
}

# 3. Copy selected entitlements template if requested
if ($EntitlementMode -eq "carplay-canvas") {
    Copy-Item "ios-native-templates/Entitlements-CarPlay-Canvas.plist" "ios/App/App/App.entitlements" -Force
} elseif ($EntitlementMode -eq "carplay-video") {
    Copy-Item "ios-native-templates/Entitlements-iOS26-Video.plist" "ios/App/App/App.entitlements" -Force
}

Set-Content -Path $pbxPath -Value $pbx -NoNewline
Write-Host "[PASS] project.pbxproj updated (IPHONEOS_DEPLOYMENT_TARGET = 15.0)." -ForegroundColor Green
