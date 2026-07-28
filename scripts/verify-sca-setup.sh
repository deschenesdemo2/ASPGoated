#!/bin/bash

# Veracode SCA Setup Verification Script
# Checks all prerequisites for running SCA scans

echo "=== Veracode SCA Setup Verification ==="
echo ""

ERRORS=0
WARNINGS=0

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check 1: Git
echo "[1/6] Checking git..."
if command -v git &> /dev/null; then
    GIT_VERSION=$(git --version)
    echo -e "${GREEN}✓${NC} Git found: $GIT_VERSION"
else
    echo -e "${RED}✗${NC} Git not found in PATH"
    echo "    Install: https://git-scm.com/downloads"
    ((ERRORS++))
fi

# Check 2: .NET SDK
echo "[2/6] Checking .NET SDK..."
if command -v dotnet &> /dev/null; then
    DOTNET_VERSION=$(dotnet --version)
    echo -e "${GREEN}✓${NC} .NET SDK found: version $DOTNET_VERSION"
else
    echo -e "${RED}✗${NC} .NET SDK not found in PATH"
    echo "    Install: https://dotnet.microsoft.com/download"
    ((ERRORS++))
fi

# Check 3: Git Repository
echo "[3/6] Checking git repository..."
if [ -d "./.git" ]; then
    BRANCH=$(git branch --show-current)
    COMMITS=$(git rev-list --count HEAD)
    echo -e "${GREEN}✓${NC} Git repository found"
    echo "    Branch: $BRANCH"
    echo "    Commits: $COMMITS"
else
    echo -e "${RED}✗${NC} Not a git repository"
    echo "    Run: git init && git add -A && git commit -m 'Initial commit'"
    ((ERRORS++))
fi

# Check 4: Veracode CLI
echo "[4/6] Checking veracode-cli..."
if command -v veracode-cli &> /dev/null; then
    VERACODE_VERSION=$(veracode-cli --version)
    echo -e "${GREEN}✓${NC} veracode-cli found: $VERACODE_VERSION"
else
    echo -e "${YELLOW}⚠${NC} veracode-cli not found in PATH"
    echo "    Install via npm: npm install -g @veracode/veracode-cli"
    echo "    Or brew: brew tap veracode/tools && brew install veracode-cli"
    ((WARNINGS++))
fi

# Check 5: Veracode Credentials
echo "[5/6] Checking Veracode credentials..."
if [ -z "$VERACODE_API_ID" ] || [ -z "$VERACODE_API_KEY" ]; then
    echo -e "${YELLOW}⚠${NC} Veracode credentials not set"
    echo "    Set environment variables:"
    echo "      export VERACODE_API_ID=your_id"
    echo "      export VERACODE_API_KEY=your_key"
    echo "    Get credentials from: https://analysis.veracode.com/api/profile"
    ((WARNINGS++))
else
    echo -e "${GREEN}✓${NC} Veracode credentials configured"
    echo "    API_ID: ${VERACODE_API_ID:0:8}..."
fi

# Check 6: Project Files
echo "[6/6] Checking .NET project files..."
CSPROJ_COUNT=$(find ASPGoat -name "*.csproj" 2>/dev/null | wc -l)
if [ "$CSPROJ_COUNT" -gt 0 ]; then
    echo -e "${GREEN}✓${NC} Found $CSPROJ_COUNT .csproj file(s)"
    find ASPGoat -name "*.csproj" -exec echo "    {}" \;
else
    echo -e "${RED}✗${NC} No .csproj files found"
    ((ERRORS++))
fi

echo ""
echo "=== Verification Summary ==="
echo -e "Errors: ${RED}$ERRORS${NC}"
echo -e "Warnings: ${YELLOW}$WARNINGS${NC}"
echo ""

if [ $ERRORS -gt 0 ]; then
    echo -e "${RED}❌ Setup verification failed - fix errors above${NC}"
    exit 1
elif [ $WARNINGS -gt 0 ]; then
    echo -e "${YELLOW}⚠️  Verification passed with warnings - some features may not work${NC}"
    exit 0
else
    echo -e "${GREEN}✅ All prerequisites met - ready to scan!${NC}"
    exit 0
fi
