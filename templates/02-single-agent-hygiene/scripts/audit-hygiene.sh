#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
DEFAULT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"

usage() {
  cat <<'EOF'
Usage: audit-hygiene.sh [options] [target_dir]

Audit a repository against the single-agent hygiene contract:
  1. Required INDEX.md files exist, stay under 40 lines, and include all 5 man-page sections.
  2. Files in specs/ (other than INDEX.md) use lowercase kebab-case .md names.
  3. No stray .md or .txt files exist in the repository root outside the allowlist.
  4. Files in scratch/ (other than INDEX.md) are not older than SCRATCH_MAX_DAYS.

Options:
  --root <dir>              Target workspace root (default: parent of scripts/).
  --max-scratch-days <int>  Max age in days for scratch/ files (default: $SCRATCH_MAX_DAYS or 7).
  -h, --help                Show this help message and exit.

Environment:
  SCRATCH_MAX_DAYS          Default max age in days for scratch/ files (default: 7).
EOF
}

TARGET_ROOT="$DEFAULT_ROOT"
MAX_DAYS="${SCRATCH_MAX_DAYS:-7}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --root)
      [[ $# -ge 2 ]] || { echo "error: --root requires an argument" >&2; exit 2; }
      TARGET_ROOT="$2"
      shift 2
      ;;
    --max-scratch-days)
      [[ $# -ge 2 ]] || { echo "error: --max-scratch-days requires an argument" >&2; exit 2; }
      MAX_DAYS="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      TARGET_ROOT="$1"
      shift
      ;;
  esac
done

if [[ ! -d "$TARGET_ROOT" ]]; then
  echo "error: target directory does not exist: $TARGET_ROOT" >&2
  exit 2
fi

if [[ ! "$MAX_DAYS" =~ ^[0-9]+$ ]]; then
  echo "error: SCRATCH_MAX_DAYS must be a non-negative integer, got: $MAX_DAYS" >&2
  exit 2
fi

TARGET_ROOT="$(cd "$TARGET_ROOT" && pwd -P)"
FAILURES=0

fail() {
  printf '[FAIL] %s\n' "$1" >&2
  FAILURES=$((FAILURES + 1))
}

pass() {
  printf '[PASS] %s\n' "$1"
}

printf 'Auditing workspace: %s (SCRATCH_MAX_DAYS=%s)\n' "$TARGET_ROOT" "$MAX_DAYS"

# 1. Check required INDEX.md files, line budget (<40), and required sections.
required_indexes=(
  "INDEX.md"
  "specs/INDEX.md"
  "src/INDEX.md"
  "scratch/INDEX.md"
  "archive/INDEX.md"
)
if [[ -d "$TARGET_ROOT/scripts" ]]; then
  required_indexes+=("scripts/INDEX.md")
fi

index_errors=0
required_sections=(
  "## NAME"
  "## SYNOPSIS"
  "## CONTRACT"
  "## INVARIANTS"
  "## SEE ALSO"
)

for rel in "${required_indexes[@]}"; do
  full="$TARGET_ROOT/$rel"
  if [[ ! -f "$full" ]]; then
    fail "Missing required INDEX.md: $rel"
    index_errors=$((index_errors + 1))
    continue
  fi
  line_count="$(wc -l < "$full" | tr -d '[:space:]')"
  if (( line_count >= 40 )); then
    fail "$rel has $line_count lines (must be < 40)"
    index_errors=$((index_errors + 1))
  fi
  for sec in "${required_sections[@]}"; do
    if ! grep -Fxq "$sec" "$full"; then
      fail "$rel missing required section: $sec"
      index_errors=$((index_errors + 1))
    fi
  done
done
if (( index_errors == 0 )); then
  pass "Required INDEX.md files present and compliant (<40 lines, 5 sections)"
fi

# 2. Check kebab-case naming in specs/.
specs_dir="$TARGET_ROOT/specs"
spec_errors=0
if [[ ! -d "$specs_dir" ]]; then
  fail "Missing required directory: specs/"
  spec_errors=$((spec_errors + 1))
else
  while IFS= read -r -d '' file; do
    name="$(basename "$file")"
    if [[ "$name" == "INDEX.md" ]]; then
      continue
    fi
    if [[ ! "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*\.md$ ]]; then
      fail "Non-kebab-case spec filename in specs/: $name (expected ^[a-z0-9]+(-[a-z0-9]+)*\\.md$)"
      spec_errors=$((spec_errors + 1))
    fi
  done < <(find "$specs_dir" -maxdepth 1 -type f -print0)
fi
if (( spec_errors == 0 )); then
  pass "All files in specs/ follow lowercase kebab-case .md naming"
fi

# 3. Check for forbidden stray .md / .txt files in repo root.
root_errors=0
while IFS= read -r -d '' file; do
  name="$(basename "$file")"
  case "$name" in
    INDEX.md|HYGIENE.md|README.md|CHANGELOG.md)
      ;;
    *.md|*.txt)
      fail "Forbidden stray root file: $name (move to specs/, scratch/, or archive/)"
      root_errors=$((root_errors + 1))
      ;;
  esac
done < <(find "$TARGET_ROOT" -maxdepth 1 -type f -print0)
if (( root_errors == 0 )); then
  pass "No stray .md or .txt files in repository root"
fi

# 4. Check scratch/ files for TTL expiration.
scratch_dir="$TARGET_ROOT/scratch"
scratch_errors=0
max_minutes=$((MAX_DAYS * 1440))
if [[ ! -d "$scratch_dir" ]]; then
  fail "Missing required directory: scratch/"
  scratch_errors=$((scratch_errors + 1))
else
  while IFS= read -r -d '' file; do
    rel="${file#"$TARGET_ROOT"/}"
    fail "Stale file in scratch/ older than $MAX_DAYS day(s): $rel"
    scratch_errors=$((scratch_errors + 1))
  done < <(find "$scratch_dir" -type f ! -name 'INDEX.md' ! -name '.gitkeep' -mmin "+$max_minutes" -print0)
fi
if (( scratch_errors == 0 )); then
  pass "No files in scratch/ older than $MAX_DAYS day(s)"
fi

if (( FAILURES > 0 )); then
  printf 'Hygiene audit FAILED with %d violation(s).\n' "$FAILURES" >&2
  exit 1
fi

printf 'Hygiene audit PASSED (0 violations).\n'
