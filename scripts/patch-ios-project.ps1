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

# 1. Force minimum deployment target to iOS 16.0 (required by Capacitor 9.2.0 APIs)
$pbx = [regex]::Replace($pbx, 'IPHONEOS_DEPLOYMENT_TARGET = [0-9]+\.[0-9]+;', 'IPHONEOS_DEPLOYMENT_TARGET = 16.0;')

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
Write-Host "[PASS] project.pbxproj updated (IPHONEOS_DEPLOYMENT_TARGET = 16.0)." -ForegroundColor Green

# 4. Patch Info.plist: add scene manifest for CarPlay flavors (none = sideload-safe, no CarPlay scene)
$infoPlistPath = "ios/App/App/Info.plist"
if (-not (Test-Path $infoPlistPath)) { throw "Missing $infoPlistPath." }
$plist = Get-Content $infoPlistPath -Raw

if ($EntitlementMode -ne "none") {
    $sceneManifest = @'
	<key>UIApplicationSupportsMultipleScenes</key>
	<true/>
	<key>UIApplicationSceneManifest</key>
	<dict>
		<key>UISceneConfigurations</key>
		<dict>
			<key>UIWindowSceneSessionRoleApplication</key>
			<array>
				<dict>
					<key>UISceneConfigurationName</key>
					<string>Default Configuration</string>
					<key>UISceneDelegateClassName</key>
					<string>$(PRODUCT_MODULE_NAME).SceneDelegate</string>
				</dict>
			</array>
			<key>CPTemplateApplicationSceneSessionRoleApplication</key>
			<array>
				<dict>
					<key>UISceneConfigurationName</key>
					<string>CarPlay Configuration</string>
					<key>UISceneDelegateClassName</key>
					<string>$(PRODUCT_MODULE_NAME).CarPlaySceneDelegate</string>
				</dict>
			</array>
		</dict>
	</dict>
'@
    $anchor = "<key>LSRequiresIPhoneOS</key>"
    if ($plist -notmatch "UIApplicationSupportsMultipleScenes") {
        $plist = $plist.Replace($anchor, $anchor + "`n" + $sceneManifest)
        Set-Content -Path $infoPlistPath -Value $plist -NoNewline
        Write-Host "[PATCHED] Info.plist scene manifest added for $EntitlementMode" -ForegroundColor Green
    }
} else {
    if ($plist -match "UIApplicationSupportsMultipleScenes") {
        Write-Host "[WARN] Info.plist still contains scene manifest in none mode; sideload build may crash on launch." -ForegroundColor Yellow
    }
}
