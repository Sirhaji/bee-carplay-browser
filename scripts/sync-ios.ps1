[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

Write-Host "=== Project Bee: Building Web App & Syncing to iOS ===" -ForegroundColor Cyan

npm run build
if ($LASTEXITCODE -ne 0) { throw "Web build failed." }

npx cap copy ios
if ($LASTEXITCODE -ne 0) { throw "Capacitor copy ios failed." }

if (Test-Path "ios-native-templates/BeeWebViewController.swift") {
    Copy-Item "ios-native-templates/BeeWebViewController.swift" "ios/App/App/BeeWebViewController.swift" -Force
}
if (Test-Path "ios-native-templates/CarPlaySceneDelegate.swift") {
    Copy-Item "ios-native-templates/CarPlaySceneDelegate.swift" "ios/App/App/CarPlaySceneDelegate.swift" -Force
}

if (Test-Path "scripts/patch-ios-project.ps1") {
    & ".\scripts\patch-ios-project.ps1"
}

Write-Host "[PASS] iOS project synced and patched." -ForegroundColor Green
