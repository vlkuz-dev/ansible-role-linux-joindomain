#!/bin/bash
# Install git hooks for ansible-role-linux-joindomain
# Run this script after cloning the repository

set -e

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOKS_DIR="$REPO_ROOT/.git/hooks"

echo "Installing git hooks for ansible-role-linux-joindomain..."

# Check if .git directory exists
if [ ! -d "$REPO_ROOT/.git" ]; then
    echo "ERROR: Not a git repository"
    exit 1
fi

# Create hooks directory if it doesn't exist
mkdir -p "$HOOKS_DIR"

# Install pre-commit hook
echo "Installing pre-commit hook..."
cat > "$HOOKS_DIR/pre-commit" << 'EOF'
#!/bin/bash
# Pre-commit hook for ansible-lint validation
# This hook runs ansible-lint on staged files before commit

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Running ansible-lint pre-commit hook...${NC}"

# Check if ansible-lint is installed
if ! command -v ansible-lint &> /dev/null; then
    echo -e "${RED}ERROR: ansible-lint is not installed${NC}"
    echo "Install it with: pip install ansible-lint"
    exit 1
fi

# Get list of staged YAML files (excluding molecule directory)
STAGED_FILES=$(git diff --cached --name-only --diff-filter=ACM | grep -E '\.(yml|yaml)$' | grep -v '^molecule/' | grep -v '.github/')

if [ -z "$STAGED_FILES" ]; then
    echo -e "${GREEN}No YAML files to lint${NC}"
    exit 0
fi

echo "Linting files:"
echo "$STAGED_FILES" | sed 's/^/  - /'

# Run ansible-lint on staged files
ansible-lint $STAGED_FILES

LINT_EXIT_CODE=$?

if [ $LINT_EXIT_CODE -ne 0 ]; then
    echo -e "${RED}❌ ansible-lint failed${NC}"
    echo ""
    echo "Fix the issues above or skip this hook with:"
    echo "  git commit --no-verify"
    exit 1
fi

echo -e "${GREEN}✅ ansible-lint passed${NC}"
exit 0
EOF

chmod +x "$HOOKS_DIR/pre-commit"

echo "✅ Git hooks installed successfully"
echo ""
echo "The pre-commit hook will run ansible-lint on staged YAML files before each commit."
echo "To skip the hook, use: git commit --no-verify"
