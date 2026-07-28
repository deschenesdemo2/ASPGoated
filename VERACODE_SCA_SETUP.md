# Veracode SCA Setup Guide for AspGoat

## Overview

This project is configured for **Veracode SCA Agent-based scanning** to detect vulnerabilities in open-source dependencies and assess license risk.

## Prerequisites

1. **Git Repository** ✓ (Already configured)
   - Veracode SCA requires a git repository
   - Repository is initialized at the project root

2. **Veracode Credentials**
   - `VERACODE_API_ID` - Your Veracode API ID
   - `VERACODE_API_KEY` - Your Veracode API key
   - Get credentials from: https://analysis.veracode.com/api/profile

3. **Required Tools**
   - .NET SDK 8.0+ (for `dotnet restore`)
   - Git (for repository metadata)
   - `veracode-cli` (for scanning)

## Installation

### Install veracode-cli

**macOS:**
```bash
brew tap veracode/tools
brew install veracode-cli
```

**npm (All platforms):**
```bash
npm install -g @veracode/veracode-cli
```

**Windows:**
Download from https://docs.veracode.com/r/r_cli_setup

### Verify Installation

```bash
veracode-cli --version
git --version
dotnet --version
```

## Running SCA Scans

### Local Scan (Bash/macOS/Linux)

```bash
# Set credentials
export VERACODE_API_ID=your_id
export VERACODE_API_KEY=your_key

# Run scan
./scripts/run-sca-scan.sh
```

### Local Scan (PowerShell/Windows)

```powershell
# Set environment variables
$env:VERACODE_API_ID = "your_id"
$env:VERACODE_API_KEY = "your_key"

# Run scan
./scripts/run-sca-scan.ps1
```

### Automated Scan (GitHub Actions)

1. Add secrets to GitHub repository:
   - `VERACODE_API_ID`
   - `VERACODE_API_KEY`

2. Scan automatically triggers on:
   - Push to `main` or `develop` branches
   - Pull requests to `main` or `develop`
   - Weekly schedule (Sundays at 2 AM UTC)

3. View results:
   - Veracode SCA Portal: https://analysis.veracode.com
   - PR comments with results link
   - Workflow artifacts

## What Gets Scanned

### Supported File Types
- `.csproj` - C# project files
- `.fsproj` - F# project files
- `.vbproj` - VB.NET project files
- `project.assets.json` - NuGet dependency metadata

### Scanning Analysis

The SCA Agent-based scan analyzes:

✓ **Open-source Library Vulnerabilities**
- Known CVEs in dependencies
- Severity ratings (Critical, High, Medium, Low)
- Remediation guidance

✓ **License Compliance**
- License types used by dependencies
- Restricted/copyleft license detection
- Usage restrictions

✓ **Dependency Health**
- Component age and activity
- Deprecated packages
- Security advisories

## Test Dependencies

The project includes vulnerable versions for testing:

```xml
<PackageReference Include="log4net" Version="2.0.8" />      <!-- Has known vulnerabilities -->
<PackageReference Include="YamlDotNet" Version="5.0.0" />   <!-- Has known vulnerabilities -->
<PackageReference Include="NUnit" Version="3.11.0" />       <!-- Has known vulnerabilities -->
```

These are intentionally old versions to verify the SCA scan detects vulnerabilities.

## Example Scan Output

### NuGet Restore Warning
```
warning NU1904: Package 'log4net' 2.0.8 has a known critical severity vulnerability
warning NU1902: Package 'log4net' 2.0.8 has a known moderate severity vulnerability
```

### Veracode SCA Portal
See detailed vulnerability information:
- Affected library versions
- Known exploits
- Remediation steps
- License information

## Scan Results Location

After scanning, results are available at:

- **Veracode SCA Portal**: https://analysis.veracode.com
- **Local Output**: `./scan-results/`
- **GitHub**: Artifacts uploaded to workflow runs

## Key Files

- `AspGoat.csproj` - Project file with package references
- `scripts/run-sca-scan.sh` - Bash scan script
- `scripts/run-sca-scan.ps1` - PowerShell scan script
- `.github/workflows/sca-scan.yml` - GitHub Actions workflow
- `.scannerrc.json` - SCA configuration

## Documentation

- [Veracode SCA for .NET](https://docs.veracode.com/r/Find_vulnerabilities_in_dotnet)
- [Veracode Scan for VS Code](https://docs.veracode.com/r/Veracode_Scan_for_VS_Code?product-reqs=sca)
- [SCA Remediation Guide](https://docs.veracode.com/r/c_sca_remediation)
- [Veracode CLI Setup](https://docs.veracode.com/r/r_cli_setup)

## Troubleshooting

### "Unable to collect Git metadata"
**Solution:** Repository must be a git repo with git executable in PATH
```bash
# Verify git is installed and in PATH
git --version

# Verify repository is initialized
git status

# Set branch (if needed)
export VERACODE_SCM_BRANCH="main"
```

### "Veracode credentials not configured"
**Solution:** Set environment variables
```bash
export VERACODE_API_ID=your_id
export VERACODE_API_KEY=your_key

# Verify they're set
echo $VERACODE_API_ID
echo $VERACODE_API_KEY
```

### "veracode-cli not found"
**Solution:** Install Veracode CLI
```bash
# Using npm
npm install -g @veracode/veracode-cli

# Verify installation
veracode-cli --version
```

### Scan shows no vulnerabilities
**Reason:** Vulnerable test dependencies may need to be re-added or updated
```bash
# Check current dependencies
dotnet list ASPGoat/AspGoat.csproj package

# Run restore with warnings
dotnet restore ASPGoat/AspGoat.csproj --verbosity normal
```

## Next Steps

1. **Get Veracode Credentials**: https://analysis.veracode.com/api/profile
2. **Install veracode-cli**: See Installation section above
3. **Set Environment Variables**: Export `VERACODE_API_ID` and `VERACODE_API_KEY`
4. **Run Scan**: Execute `./scripts/run-sca-scan.sh` or `./scripts/run-sca-scan.ps1`
5. **Review Results**: Visit https://analysis.veracode.com
6. **Plan Remediation**: Address high-severity vulnerabilities first

## Support

For issues or questions:
- Veracode Documentation: https://docs.veracode.com
- Veracode Support: support@veracode.com
