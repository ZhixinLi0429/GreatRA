#!/usr/bin/env bash
# GreatRA install script — Mac / Linux

set -e

SKILL_DIR="$HOME/.claude/plugins/skills/greatra"
SKILL_FILE="greatra.md"

if [ ! -f "$SKILL_FILE" ]; then
  echo "Error: $SKILL_FILE not found. Run this script from the GreatRA repo directory."
  exit 1
fi

mkdir -p "$SKILL_DIR"
cp "$SKILL_FILE" "$SKILL_DIR/greatra.md"

echo ""
echo "✓ GreatRA installed to $SKILL_DIR"
echo ""
echo "Next steps:"
echo "  1. Start Claude Code in any project directory"
echo "  2. Type: /greatra"
echo "  3. Complete the one-time onboarding (takes ~1 minute)"
echo ""
echo "See README.md for prerequisites and usage details."
