#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: run-docker.sh --role <role> --workspace <dir> [options] -- <command> [args...]

Launch an arbitrary command inside a hardened Docker container with a read-only
container rootfs, the workspace mounted read-only at /workspace, selective :rw
bind mounts for the role's directories, and .git explicitly mounted :ro.

Roles and default writable directories (mounted if present in workspace):
  architect   plan, docs, specs
  worker      src, tests, scratch
  reviewer    reviews
  runner      runs, handoff, scratch

Options:
  -r, --role <role>        Agent role (architect|worker|reviewer|runner). Required.
  -w, --workspace <dir>    Target workspace directory. Required.
      --image <name>       Container image (default: $AGENT_SANDBOX_IMAGE or python:3.12-slim).
      --rw <relpath>       Add an extra writable subdirectory inside workspace (repeatable;
                           rejects absolute paths, '..', symlink escapes, and '.git').
      --no-net             Disable container networking (--network=none).
      --dry-run            Print the resolved docker command and exit without running.
  -h, --help               Show this help message and exit.

Example:
  ./wrappers/docker/run-docker.sh --role worker --workspace ./my-repo --no-net -- python3 -m unittest
EOF
}

ROLE=""
WORKSPACE=""
IMAGE="${AGENT_SANDBOX_IMAGE:-python:3.12-slim}"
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
    --image)
      [[ $# -ge 2 ]] || { echo "error: --image requires an argument" >&2; exit 2; }
      IMAGE="$2"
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

WRITABLE_RELS=()

for rel in "${DEFAULT_RW[@]}"; do
  if resolve_safe_subdir "$rel" >/dev/null; then
    WRITABLE_RELS+=("$rel")
  fi
done

if [[ ${#EXTRA_RW[@]} -gt 0 ]]; then
  for raw in "${EXTRA_RW[@]}"; do
    rel="$(validate_relpath "$raw")"
    if resolve_safe_subdir "$rel" >/dev/null; then
      WRITABLE_RELS+=("$rel")
    else
      echo "error: requested --rw directory does not exist inside workspace: $rel" >&2
      exit 2
    fi
  done
fi

if [[ ${#WRITABLE_RELS[@]} -eq 0 ]]; then
  echo "error: none of the writable directories for role '$ROLE' (${DEFAULT_RW[*]}) exist in $WORKSPACE" >&2
  exit 2
fi

if (( DRY_RUN == 0 )) && ! command -v docker >/dev/null 2>&1; then
  echo "error: 'docker' is not installed on PATH" >&2
  exit 127
fi

DOCKER_CMD=(
  docker run
  --rm
  --read-only
  --tmpfs "/tmp:rw,nosuid,nodev"
  --cap-drop=ALL
  --security-opt=no-new-privileges:true
  --user "$(id -u):$(id -g)"
  -e TMPDIR=/tmp
  -e PYTHONDONTWRITEBYTECODE=1
  -w /workspace
  -v "$WORKSPACE:/workspace:ro"
)

if (( NO_NET == 1 )); then
  DOCKER_CMD+=(--network=none)
fi

for rel in "${WRITABLE_RELS[@]}"; do
  DOCKER_CMD+=(-v "$WORKSPACE/$rel:/workspace/$rel:rw")
done

if [[ -e "$WORKSPACE/.git" ]]; then
  DOCKER_CMD+=(-v "$WORKSPACE/.git:/workspace/.git:ro")
fi

DOCKER_CMD+=("$IMAGE" "$@")

if (( DRY_RUN == 1 )); then
  printf '%q ' "${DOCKER_CMD[@]}"
  printf '\n'
  exit 0
fi

exec "${DOCKER_CMD[@]}"
