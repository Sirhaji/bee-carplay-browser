[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

Write-Host "=== Project Bee: Environment Bootstrap Check ===" -ForegroundColor Cyan

$requiredDirs = @(
    "src",
    "src/config",
    "src/bridge",
    "ios-native-templates",
    "scripts",
    "tests",
    ".github/workflows",
    "docs"
)

foreach ($dir in $requiredDirs) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Write-Host "[CREATED] Directory: $dir" -ForegroundColor Yellow
    }
}

function Assert-Command {
    param(
        [string]$Name,
        [string]$InstallHint
    )
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host "[FAIL] Missing required tool: $Name" -ForegroundColor Red
        Write-Host "       Install via: $InstallHint" -ForegroundColor Gray
        exit 1
    }
    return $cmd
}

Assert-Command -Name "node" -InstallHint "winget install OpenJS.NodeJS.LTS" | Out-Null
Assert-Command -Name "npm"  -InstallHint "Installed with Node.js" | Out-Null
Assert-Command -Name "git"  -InstallHint "winget install Git.Git" | Out-Null
Assert-Command -Name "gh"   -InstallHint "winget install GitHub.cli" | Out-Null

$nodeVerRaw = (node -v).TrimStart("v")
$nodeMajor = [int]($nodeVerRaw.Split(".")[0])
if ($nodeMajor -lt 20) {
    Write-Host "[FAIL] Node.js $nodeVerRaw detected. Node.js 22+ LTS is required." -ForegroundColor Red
    exit 1
}

Write-Host "[PASS] PowerShell : $($PSVersionTable.PSVersion)" -ForegroundColor Green
Write-Host "[PASS] Node.js    : v$nodeVerRaw" -ForegroundColor Green
Write-Host "[PASS] npm        : v$(npm -v)" -ForegroundColor Green
Write-Host "[PASS] Git        : $(git --version)" -ForegroundColor Green
Write-Host "[PASS] GitHub CLI : $((gh --version | Select-Object -First 1))" -ForegroundColor Green
Write-Host "=== Bootstrap Ready ===" -ForegroundColor Cyan
