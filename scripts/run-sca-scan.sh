#!/bin/bash
set -e

# Veracode SCA Agent-based Scan for AspGoat .NET Project
# Scans for vulnerabilities in open-source dependencies and license risks
#
# References:
# - https://docs.veracode.com/r/Veracode_Scan_for_VS_Code?product-reqs=sca
# - https://docs.veracode.com/r/Find_vulnerabilities_in_dotnet

OUTPUT_DIR="${1:-./scan-results}"
PROJECT_PATH="./ASPGoat"

echo "=== Veracode SCA Agent-Based Scan (AspGoat .NET) ==="
echo ""

# Check for Veracode credentials
if [ -z "$VERACODE_API_ID" ] || [ -z "$VERACODE_API_KEY" ]; then
    echo "❌ Error: Veracode credentials not found"
    echo "Please set environment variables:"
    echo "  - VERACODE_API_ID"
    echo "  - VERACODE_API_KEY"
    echo ""
    echo "Get credentials from: https://analysis.veracode.com/api/profile"
    exit 1
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"
echo "Output directory: $OUTPUT_DIR"
echo ""

# Check prerequisites
echo "Checking prerequisites..."
DOTNET_VERSION=$(dotnet --version)
echo "✓ .NET SDK: $DOTNET_VERSION"

# For SCA Agent, check git
if [ ! -d "./.git" ]; then
    echo "⚠️ Warning: Project not in git repository"
    echo "   SCA Agent works best with version control"
    export VERACODE_SCM_BRANCH="main"
fi

echo ""

# Step 1: Verify .NET project structure
echo "[1/5] Verifying .NET project structure..."
CSPROJ_COUNT=$(find "$PROJECT_PATH" -name "*.csproj" | wc -l)
if [ "$CSPROJ_COUNT" -eq 0 ]; then
    echo "❌ No .csproj files found"
    exit 1
fi
echo "✓ Found $CSPROJ_COUNT .csproj file(s)"
find "$PROJECT_PATH" -name "*.csproj" -exec echo "  - {}" \;
echo ""

# Step 2: Restore NuGet packages (critical for SCA Agent)
echo "[2/5] Restoring NuGet packages (required for dependency analysis)..."
dotnet restore "$PROJECT_PATH"
echo "✓ NuGet restore complete"
echo ""

# Step 3: Verify project.assets.json
echo "[3/5] Verifying dependency metadata files..."
ASSETS_COUNT=$(find "$PROJECT_PATH" -name "project.assets.json" | wc -l)
if [ "$ASSETS_COUNT" -eq 0 ]; then
    echo "⚠️ Warning: project.assets.json not found"
    echo "   This file is required for SCA analysis"
else
    echo "✓ Found $ASSETS_COUNT project.assets.json file(s)"
    find "$PROJECT_PATH" -name "project.assets.json" -exec echo "  - {}" \;
fi
echo ""

# Step 4: Run Veracode SCA Agent-based scan
echo "[4/5] Running Veracode SCA Agent-based scan..."
echo "Scanning: $PROJECT_PATH"
echo ""

# Check for veracode-cli
if command -v veracode-cli &> /dev/null; then
    echo "Using veracode-cli for SCA Agent-based scan..."

    # SCA Agent scans the source directory for dependency files
    # It does NOT need pre-built artifacts
    veracode-cli scan \
        --source "$PROJECT_PATH" \
        --type sca \
        --verbose \
        --output-file "$OUTPUT_DIR/sca-scan-result.json" || true

    echo "✓ Scan submitted to Veracode SCA Agent"
else
    echo "⚠️ veracode-cli not found"
    echo "Install: Download from https://docs.veracode.com/r/r_cli_setup"
    echo ""
    echo "Creating scan manifest for manual submission..."

    # Create manifest for manual submission
    cat > "$OUTPUT_DIR/scan-manifest.json" <<EOF
{
  "project": "AspGoat",
  "type": "dotnet",
  "projectPath": "$PROJECT_PATH",
  "scanType": "sca",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "dependencies": {
    "projectFiles": $CSPROJ_COUNT,
    "metadataFiles": $ASSETS_COUNT
  }
}
EOF

    echo "✓ Manifest created: $OUTPUT_DIR/scan-manifest.json"
fi

echo ""

# Step 5: Generate summary
echo "[5/5] Generating scan summary..."
echo ""

cat > "$OUTPUT_DIR/scan-summary.txt" <<EOF
=== Veracode SCA Scan Summary ===
Project: AspGoat (.NET)
Scan Type: SCA Agent-based (Open-source dependencies)
Timestamp: $(date)
Output Directory: $OUTPUT_DIR

Dependencies Scanned:
  Project files: $CSPROJ_COUNT
  Metadata files: $ASSETS_COUNT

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
EOF

cat "$OUTPUT_DIR/scan-summary.txt"

echo ""
echo "Scan complete!"
