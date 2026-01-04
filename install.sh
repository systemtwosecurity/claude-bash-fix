#!/bin/bash
# Install claude-bash-fix wrapper

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
INSTALL_DIR="${1:-$HOME/bin}"
WRAPPER="claude-bash-fix"

mkdir -p "$INSTALL_DIR"
cp "$SCRIPT_DIR/$WRAPPER" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/$WRAPPER"

echo "Installed to: $INSTALL_DIR/$WRAPPER"
echo ""
echo "Add to your shell profile (~/.zshrc or ~/.bashrc):"
echo "  export CLAUDE_CODE_SHELL=\"$INSTALL_DIR/$WRAPPER\""
echo ""
echo "Then restart Claude Code for changes to take effect."
