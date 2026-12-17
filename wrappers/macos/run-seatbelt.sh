#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROFILE_DIR="$SCRIPT_DIR/profiles"

usage() {
  cat <<'EOF'
Usage: run-seatbelt.sh --role <role> --workspace <dir> [options] -- <command> [args...]

Launch an arbitrary command inside macOS sandbox-exec (Seatbelt) using the
parameterized profiles in wrappers/macos/profiles/. Writes inside the workspace
are denied by default, explicitly allowed only for the role's lanes, and always
denied for .git.

Roles and default writable directories:
  architect   plan, docs, specs
  worker      src, tests, scratch
  reviewer    reviews
  runner      runs, handoff, scratch

Options:
  -r, --role <role>        Agent role (architect|worker|reviewer|runner). Required.
  -w, --workspace <dir>    Target workspace directory. Required.
      --rw <relpath>       Add an extra writable subdirectory inside workspace (repeatable;
                           rejects absolute paths, '..', symlink escapes, and '.git').
      --no-net             Deny outbound/inbound network access inside the profile.
      --dry-run            Print the resolved sandbox-exec command (and generated overlay
                           if any) and exit without executing.
  -h, --help               Show this help message and exit.

Example:
  ./wrappers/macos/run-seatbelt.sh --role reviewer --workspace ./my-repo --no-net -- ls -la
EOF
}

ROLE=""
WORKSPACE=""
NO_NET=0
DRY_RUN=0
EXTRA_RW=()
TMP_PROFILE=""

cleanup() {
  if [[ -n "$TMP_PROFILE" && -f "$TMP_PROFILE" ]]; then
    rm -f "$TMP_PROFILE"
  fi
}
trap cleanup EXIT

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

# Resolve symlinks (critical on macOS where /tmp -> /private/tmp and /var -> /private/var).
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

PROFILE_FILE="$PROFILE_DIR/${ROLE}.sb"
if [[ ! -f "$PROFILE_FILE" ]]; then
  echo "error: missing Seatbelt profile: $PROFILE_FILE" >&2
  exit 2
fi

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

sbpl_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '%s' "$s"
}

HAS_LANE=0
for rel in "${DEFAULT_RW[@]}"; do
  if resolve_safe_subdir "$rel" >/dev/null; then
    HAS_LANE=1
  fi
done

RESOLVED_EXTRA=()
if [[ ${#EXTRA_RW[@]} -gt 0 ]]; then
  for raw in "${EXTRA_RW[@]}"; do
    rel="$(validate_relpath "$raw")"
    if resolved="$(resolve_safe_subdir "$rel")"; then
      RESOLVED_EXTRA+=("$resolved")
      HAS_LANE=1
    else
      echo "error: requested --rw directory does not exist inside workspace: $rel" >&2
      exit 2
    fi
  done
fi

if (( HAS_LANE == 0 )); then
  echo "error: none of the writable directories for role '$ROLE' (${DEFAULT_RW[*]}) exist in $WORKSPACE" >&2
  exit 2
fi

ACTIVE_PROFILE="$PROFILE_FILE"
if (( NO_NET == 1 || ${#RESOLVED_EXTRA[@]} > 0 )); then
  TMP_PROFILE="$(mktemp "${TMPDIR:-/tmp}/agent-seatbelt.XXXXXX")"
  cat "$PROFILE_FILE" > "$TMP_PROFILE"
  if [[ ${#RESOLVED_EXTRA[@]} -gt 0 ]]; then
    printf '\n;; Extra validated --rw paths\n(allow file-write*\n' >> "$TMP_PROFILE"
    for p in "${RESOLVED_EXTRA[@]}"; do
      printf '  (subpath "%s")\n' "$(sbpl_escape "$p")" >> "$TMP_PROFILE"
    done
    printf ')\n' >> "$TMP_PROFILE"
  fi
  if (( NO_NET == 1 )); then
    printf '\n;; Network isolation (--no-net)\n(deny network*)\n' >> "$TMP_PROFILE"
  fi
  # Re-assert .git deny last so it always takes precedence.
  cat >> "$TMP_PROFILE" <<'EOF'

;; Final defense-in-depth .git write deny
(deny file-write*
  (subpath (string-append (param "WORKSPACE") "/.git"))
  (literal (string-append (param "WORKSPACE") "/.git")))
EOF
  ACTIVE_PROFILE="$TMP_PROFILE"
fi

SANDBOX_CMD=(
  sandbox-exec
  -f "$ACTIVE_PROFILE"
  -D "WORKSPACE=$WORKSPACE"
  --
  "$@"
)

if (( DRY_RUN == 1 )); then
  printf '(cd %q && PYTHONDONTWRITEBYTECODE=1 ' "$WORKSPACE"
  printf '%q ' "${SANDBOX_CMD[@]}"
  printf ')\n'
  exit 0
fi

if ! command -v sandbox-exec >/dev/null 2>&1; then
  echo "error: 'sandbox-exec' is not available on this host (macOS only)" >&2
  exit 127
fi

cd "$WORKSPACE"
export PYTHONDONTWRITEBYTECODE=1
"${SANDBOX_CMD[@]}"
