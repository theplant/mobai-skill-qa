#!/usr/bin/env bash
# Invariant checker for mobai-skill-qa.
# Runs at build-time (TDD) and post-install (QA sanity check).
# Exit 0 = all PASS. Exit 1 = at least one FAIL.

set -u
SKILL_DIR="$HOME/.claude/skills/mobai-skill-qa"
FAIL=0
pass() { echo "  ✅ $1"; }
fail() { echo "  ❌ $1"; (( FAIL++ )); }

echo "[1/5] File presence"
for f in SKILL.md README.md install/install.sh scripts/verify.sh \
         references/01-dsl-cheatsheet.md references/02-form-patterns.md \
         references/03-report-template.md; do
  if [[ -f "$SKILL_DIR/$f" ]]; then pass "$f"; else fail "$f missing"; fi
done

echo "[2/5] Line bounds (±20% of design target)"
check_lines() {
  local file="$1" min="$2" max="$3"
  [[ ! -f "$SKILL_DIR/$file" ]] && return
  local n=$(wc -l <"$SKILL_DIR/$file" | tr -d ' ')
  if (( n >= min && n <= max )); then pass "$file: $n lines (target $min-$max)"
  else fail "$file: $n lines (target $min-$max)"; fi
}
check_lines SKILL.md 110 170
check_lines README.md 90 150
check_lines install/install.sh 40 90
check_lines references/01-dsl-cheatsheet.md 320 480
check_lines references/02-form-patterns.md 140 220
check_lines references/03-report-template.md 110 170

echo "[3/5] Project-specific string blacklist (must NOT appear anywhere)"
BLACKLIST='mcd-ios|McDonaldsJapan|MMR-[0-9]|MDX-[0-9]|kakuyasu|theplant\.jp|arkana|Justin'
if [[ -d "$SKILL_DIR" ]] && grep -rE "$BLACKLIST" "$SKILL_DIR" --exclude="verify.sh" >/dev/null 2>&1; then
  fail "blacklisted project strings found:"
  grep -rnE "$BLACKLIST" "$SKILL_DIR" --exclude="verify.sh" | head -10 | sed 's/^/      /'
else
  pass "no project-specific strings"
fi

echo "[4/5] Dated incident strings (Why blocks should be generic)"
DATED='2026-05-(0[7-9]|1[0-9])'
if [[ -d "$SKILL_DIR" ]] && grep -rE "$DATED" "$SKILL_DIR" 2>/dev/null | grep -v 'verified_against_docs' >/dev/null; then
  fail "dated incident strings found (excluding verified_against_docs):"
  grep -rnE "$DATED" "$SKILL_DIR" | grep -v 'verified_against_docs' | head -5 | sed 's/^/      /'
else
  pass "no dated incident references in body"
fi

echo "[5/5] SKILL.md references match files present"
if [[ -f "$SKILL_DIR/SKILL.md" ]]; then
  for ref in $(grep -oE 'references/[0-9]+-[a-z-]+\.md' "$SKILL_DIR/SKILL.md" | sort -u); do
    if [[ -f "$SKILL_DIR/$ref" ]]; then pass "linked: $ref"
    else fail "linked but missing: $ref"; fi
  done
fi

echo ""
if (( FAIL == 0 )); then echo "✅ All checks passed."; exit 0
else echo "❌ $FAIL check(s) failed."; exit 1; fi
