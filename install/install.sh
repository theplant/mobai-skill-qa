#!/usr/bin/env bash
# mobai-skill-qa installer (QA team distribution).
# Usage: bash install.sh
# Idempotent: rerunning is safe. Does NOT modify ~/.claude/CLAUDE.md.

set -e

SKILL_NAME="mobai-skill-qa"
SKILL_DIR="$HOME/.claude/skills/$SKILL_NAME"

echo "🚀 Installing $SKILL_NAME..."

# 1. Dependency check
echo "[1/5] Checking prerequisites..."
MISSING=()
command -v claude >/dev/null 2>&1 || MISSING+=("claude (Claude Code CLI)")
command -v node >/dev/null 2>&1 || MISSING+=("node (Node.js 18+)")
command -v npx >/dev/null 2>&1 || MISSING+=("npx")
if [[ "$(uname -s)" == "Darwin" ]]; then
  command -v xcrun >/dev/null 2>&1 || MISSING+=("xcrun (Xcode Command Line Tools)")
  if ! xcrun simctl list runtimes 2>/dev/null | grep -q iOS; then
    MISSING+=("iOS Simulator runtime")
  fi
fi
if [ ${#MISSING[@]} -gt 0 ]; then
  echo "❌ Missing dependencies:"
  for m in "${MISSING[@]}"; do echo "   - $m"; done
  exit 1
fi
echo "   ✅ All dependencies present"

# 2. MobAI desktop check
echo "[2/5] Checking MobAI desktop..."
if pgrep -i "MobAI" >/dev/null 2>&1; then
  echo "   ✅ MobAI desktop is running"
else
  echo "   ⚠️  MobAI desktop not running."
  echo "   Download: https://mobai.run/download"
  read -p "   Press Enter after starting MobAI..."
fi

# 3. Register mobai-mcp
echo "[3/5] Registering mobai-mcp to claude-code..."
if claude mcp list 2>/dev/null | grep -q mobai; then
  echo "   ✅ mobai-mcp already registered"
else
  claude mcp add mobai -- npx -y mobai-mcp
  echo "   ✅ mobai-mcp registered"
fi

# 4. Copy skill files
echo "[4/5] Installing skill files to $SKILL_DIR..."
HERE="$(cd "$(dirname "$0")"/.. && pwd)"
mkdir -p "$SKILL_DIR/references" "$SKILL_DIR/install" "$SKILL_DIR/scripts"
if [[ "$HERE" == "$SKILL_DIR" ]]; then
  echo "   ℹ️  Already installed at target location, skipping copy"
else
  cp "$HERE/SKILL.md" "$SKILL_DIR/"
  cp "$HERE/README.md" "$SKILL_DIR/"
  cp "$HERE/install/install.sh" "$SKILL_DIR/install/"
  cp "$HERE/scripts/verify.sh" "$SKILL_DIR/scripts/"
  cp "$HERE/references/"*.md "$SKILL_DIR/references/"
  echo "   ✅ Skill files copied"
fi
chmod +x "$SKILL_DIR/scripts/verify.sh" "$SKILL_DIR/install/install.sh"

# 5. Self-verify
echo "[5/5] Running self-check..."
if "$SKILL_DIR/scripts/verify.sh"; then
  echo ""
  echo "══════════════════════════════════════════════════════════"
  echo "✅ $SKILL_NAME installed successfully"
  echo "══════════════════════════════════════════════════════════"
  echo ""
  echo "Try it: in claude-code, type:"
  echo "  用 mobai 看一下我的设备"
  echo ""
else
  echo "❌ Self-check failed. See errors above."
  exit 1
fi
