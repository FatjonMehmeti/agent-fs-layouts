#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: run-bwrap.sh --role <role> --workspace <dir> [options] -- <command> [args...]

Launch an arbitrary command inside a Linux bubblewrap (bwrap) sandbox where the
host filesystem and workspace root are read-only, only the role's designated
subdirectories are writable, and .git is always locked read-only.

Roles and default writable directories (bound if present in workspace):
  architect   plan, docs, specs
  worker      src, tests, scratch
  reviewer    reviews
  runner      runs, handoff, scratch

Options:
  -r, --role <role>        Agent role (architect|worker|reviewer|runner). Required.
  -w, --workspace <dir>    Target workspace directory. Required.
      --rw <relpath>       Add an extra writable subdirectory inside workspace (repeatable;
                           rejects absolute paths, '..', symlink escapes, and '.git').
      --no-net             Unshare network namespace (--unshare-net).
      --dry-run            Print the resolved bwrap command and exit without running.
  -h, --help               Show this help message and exit.

Example:
  ./wrappers/linux/run-bwrap.sh --role worker --workspace ./my-repo --no-net -- python3 -m unittest
EOF
}

ROLE=""
WORKSPACE=""
NO_NET=0
DRY_RUN=0
EXTRA_RW=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--role)
      [[ $# -ge 2 ]] || { echo "error: $1 requires an argument" >&2; exit 2; }
      ROLE="$2"
      shift 2
      ;;
    -w|--workspace)
      [[ $# -ge 2 ]] || { echo "error: $1 requires an argument" >&2; exit 2; }
      WORKSPACE="$2"
      shift 2
      ;;
    --rw)
      [[ $# -ge 2 ]] || { echo "error: --rw requires a relative directory path" >&2; exit 2; }
      EXTRA_RW+=("$2")
      shift 2
      ;;
    --no-net)
      NO_NET=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    *)
      echo "error: unknown option before '--': $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$ROLE" || -z "$WORKSPACE" ]]; then
  echo "error: --role and --workspace are required" >&2
  usage >&2
  exit 2
fi

if [[ $# -eq 0 ]]; then
  echo "error: missing command after '--'" >&2
  usage >&2
  exit 2
fi

if [[ ! -d "$WORKSPACE" ]]; then
  echo "error: workspace directory does not exist: $WORKSPACE" >&2
  exit 2
fi

WORKSPACE="$(cd "$WORKSPACE" && pwd -P)"

case "$ROLE" in
  architect) DEFAULT_RW=("plan" "docs" "specs") ;;
  worker)    DEFAULT_RW=("src" "tests" "scratch") ;;
  reviewer)  DEFAULT_RW=("reviews") ;;
  runner)    DEFAULT_RW=("runs" "handoff" "scratch") ;;
  *)
    echo "error: invalid role '$ROLE' (expected architect|worker|reviewer|runner)" >&2
    exit 2
    ;;
esac

validate_relpath() {
  local raw="$1"
  local rel="${raw%/}"
  if [[ -z "$rel" || "$rel" == /* || "$rel" == "." ]]; then
    echo "error: --rw path must be a non-empty relative subdirectory: '$raw'" >&2
    exit 2
  fi
  if [[ "$rel" == ".." || "$rel" == ../* || "$rel" == */.. || "$rel" == */../* ]]; then
    echo "error: --rw path must not contain '..': '$raw'" >&2
    exit 2
  fi
  if [[ "$rel" == ".git" || "$rel" == .git/* || "$rel" == */.git || "$rel" == */.git/* ]]; then
    echo "error: refusing to grant write access to .git: '$raw'" >&2
    exit 2
  fi
  printf '%s' "$rel"
}

resolve_safe_subdir() {
  local rel="$1"
  local candidate="$WORKSPACE/$rel"
  if [[ ! -d "$candidate" ]]; then
    return 1
  fi
  local resolved
  resolved="$(cd "$candidate" && pwd -P)"
  if [[ "$resolved" != "$WORKSPACE/"* ]]; then
    echo "error: refusing symlink escape outside workspace for '$rel' -> '$resolved'" >&2
    exit 2
  fi
  printf '%s' "$resolved"
}

WRITABLE_PATHS=()

for rel in "${DEFAULT_RW[@]}"; do
  if resolved="$(resolve_safe_subdir "$rel")"; then
    WRITABLE_PATHS+=("$resolved")
  fi
done

if [[ ${#EXTRA_RW[@]} -gt 0 ]]; then
  for raw in "${EXTRA_RW[@]}"; do
    rel="$(validate_relpath "$raw")"
    if resolved="$(resolve_safe_subdir "$rel")"; then
      WRITABLE_PATHS+=("$resolved")
    else
      echo "error: requested --rw directory does not exist inside workspace: $rel" >&2
      exit 2
    fi
  done
fi

if [[ ${#WRITABLE_PATHS[@]} -eq 0 ]]; then
  echo "error: none of the writable directories for role '$ROLE' (${DEFAULT_RW[*]}) exist in $WORKSPACE" >&2
  exit 2
fi

if (( DRY_RUN == 0 )) && ! command -v bwrap >/dev/null 2>&1; then
  echo "error: 'bwrap' (bubblewrap) is not installed on PATH" >&2
  exit 127
fi

BWRAP_CMD=(
  bwrap
  --die-with-parent
  --new-session
  --unshare-pid
  --unshare-ipc
  --unshare-uts
)

if (( NO_NET == 1 )); then
  BWRAP_CMD+=(--unshare-net)
fi

BWRAP_CMD+=(
  --ro-bind / /
  --dev /dev
  --proc /proc
  --tmpfs /tmp
  --ro-bind "$WORKSPACE" "$WORKSPACE"
)

for rw_path in "${WRITABLE_PATHS[@]}"; do
  BWRAP_CMD+=(--bind "$rw_path" "$rw_path")
done

# Explicitly lock .git read-only (works for both directories and worktree pointer files).
if [[ -e "$WORKSPACE/.git" ]]; then
  BWRAP_CMD+=(--ro-bind "$WORKSPACE/.git" "$WORKSPACE/.git")
fi

BWRAP_CMD+=(
  --chdir "$WORKSPACE"
  --setenv TMPDIR /tmp
  --setenv PYTHONDONTWRITEBYTECODE 1
  --
  "$@"
)

if (( DRY_RUN == 1 )); then
  printf '%q ' "${BWRAP_CMD[@]}"
  printf '\n'
  exit 0
fi

exec "${BWRAP_CMD[@]}"
