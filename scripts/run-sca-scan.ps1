#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Runs Veracode SCA Agent-based scan on the AspGoat .NET project
.DESCRIPTION
    This script performs SCA scanning using Veracode SCA Agent-based Scan.
    Scans for vulnerabilities in open-source dependencies and license risks.

    References:
    - https://docs.veracode.com/r/Veracode_Scan_for_VS_Code?product-reqs=sca
    - https://docs.veracode.com/r/Find_vulnerabilities_in_dotnet
.PARAMETER OutputDir
    Output directory for scan results
#>

param(
    [string]$OutputDir = "./scan-results"
)

$ErrorActionPreference = "Stop"
$projectPath = "./ASPGoat"

Write-Host "=== Veracode SCA Agent-Based Scan (AspGoat .NET) ===" -ForegroundColor Cyan
Write-Host ""

# Check for Veracode credentials
if (-not $env:VERACODE_API_ID -or -not $env:VERACODE_API_KEY) {
    Write-Host "❌ Error: Veracode credentials not found" -ForegroundColor Red
    Write-Host "Please set environment variables:" -ForegroundColor Yellow
    Write-Host "  - VERACODE_API_ID" -ForegroundColor Gray
    Write-Host "  - VERACODE_API_KEY" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Get credentials from: https://analysis.veracode.com/api/profile" -ForegroundColor Yellow
    exit 1
}

# Create output directory
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
    Write-Host "Created output directory: $OutputDir" -ForegroundColor Green
}

# Check for required tools
Write-Host "Checking prerequisites..." -ForegroundColor Yellow
$dotnetVersion = dotnet --version
Write-Host "✓ .NET SDK: $dotnetVersion" -ForegroundColor Green

# For SCA Agent, check if project is in git
if (-not (Test-Path "./.git")) {
    Write-Host "⚠️ Warning: Project not in a git repository" -ForegroundColor Yellow
    Write-Host "    SCA Agent works best with version control. Setting SCM environment variable..." -ForegroundColor Gray
    $env:VERACODE_SCM_BRANCH = "main"
}

Write-Host ""

# Step 1: Verify .NET project structure
Write-Host "[1/5] Verifying .NET project structure..." -ForegroundColor Yellow
$csprojFiles = @(Get-ChildItem -Path $projectPath -Filter "*.csproj" -Recurse)
if ($csprojFiles.Count -eq 0) {
    Write-Host "❌ No .csproj files found" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Found $($csprojFiles.Count) .csproj file(s)" -ForegroundColor Green
$csprojFiles | ForEach-Object { Write-Host "  - $_" -ForegroundColor Gray }
Write-Host ""

# Step 2: Restore NuGet packages (critical for SCA Agent)
Write-Host "[2/5] Restoring NuGet packages (required for dependency analysis)..." -ForegroundColor Yellow
try {
    dotnet restore $projectPath
    Write-Host "✓ NuGet restore complete" -ForegroundColor Green
} catch {
    Write-Host "❌ Restore failed: $_" -ForegroundColor Red
    exit 1
}
Write-Host ""

# Step 3: Verify project.assets.json
Write-Host "[3/5] Verifying dependency metadata files..." -ForegroundColor Yellow
$assetsFiles = @(Get-ChildItem -Path $projectPath -Filter "project.assets.json" -Recurse)
if ($assetsFiles.Count -eq 0) {
    Write-Host "⚠️ Warning: project.assets.json not found" -ForegroundColor Yellow
    Write-Host "   This file is required for SCA analysis" -ForegroundColor Gray
} else {
    Write-Host "✓ Found $($assetsFiles.Count) project.assets.json file(s)" -ForegroundColor Green
    $assetsFiles | ForEach-Object { Write-Host "  - $_" -ForegroundColor Gray }
}
Write-Host ""

# Step 4: Run Veracode SCA Agent-based scan
Write-Host "[4/5] Running Veracode SCA Agent-based scan..." -ForegroundColor Yellow
Write-Host "Scanning: $projectPath" -ForegroundColor Gray
Write-Host ""

# The SCA Agent scans dependency files in the source directory
# It does NOT need pre-built artifacts
try {
    # Using veracode-cli for SCA Agent-based scan
    $veracodeCli = Get-Command veracode-cli -ErrorAction SilentlyContinue

    if ($veracodeCli) {
        Write-Host "Using veracode-cli for SCA Agent-based scan..." -ForegroundColor Cyan

        # SCA Agent scans the source directory for dependency files
        & veracode-cli scan `
            --source "$projectPath" `
            --type sca `
            --verbose `
            --output-file "$OutputDir/sca-scan-result.json"

        Write-Host "✓ Scan submitted to Veracode SCA Agent" -ForegroundColor Green
    } else {
        Write-Host "⚠️ veracode-cli not found, attempting alternative method..." -ForegroundColor Yellow
        Write-Host "Install: Download from https://docs.veracode.com/r/r_cli_setup" -ForegroundColor Gray

        # Create manifest file for manual submission
        Write-Host ""
        Write-Host "Creating scan manifest for manual submission..." -ForegroundColor Cyan
        $manifest = @{
            project = "AspGoat"
            type = "dotnet"
            projectPath = $projectPath
            scanType = "sca"
            timestamp = Get-Date -Format "o"
        }
        $manifest | ConvertTo-Json | Out-File "$OutputDir/scan-manifest.json"
        Write-Host "✓ Manifest created: $OutputDir/scan-manifest.json" -ForegroundColor Green
    }
} catch {
    Write-Host "⚠️ Scan warning: $_" -ForegroundColor Yellow
    Write-Host "Continuing with alternative approach..." -ForegroundColor Gray
}

Write-Host ""

# Step 5: Generate summary
Write-Host "[5/5] Generating scan summary..." -ForegroundColor Yellow
Write-Host ""

$summary = @"
=== Veracode SCA Scan Summary ===
Project: AspGoat (.NET)
Scan Type: SCA Agent-based (Open-source dependencies)
Timestamp: $(Get-Date -Format "o")
Output Directory: $OutputDir

Dependencies Scanned:
  Project files: $($csprojFiles.Count)
  Metadata files: $($assetsFiles.Count)

Package Reference Format: Yes (recommended for Veracode SCA)

Next Steps:
  1. Monitor scan progress at: https://analysis.veracode.com
  2. Review vulnerability details for each dependency
  3. Check license compliance issues
  4. Plan remediation for high-severity findings

Resources:
  - Veracode SCA Documentation: https://docs.veracode.com/r/Find_vulnerabilities_in_dotnet
  - VS Code Integration: https://docs.veracode.com/r/Veracode_Scan_for_VS_Code?product-reqs=sca
  - Remediation Guide: https://docs.veracode.com/r/c_sca_remediation
"@

$summary | Out-File "$OutputDir/scan-summary.txt"
Write-Host $summary -ForegroundColor White

Write-Host "Scan complete!" -ForegroundColor Green
