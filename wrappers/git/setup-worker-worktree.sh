#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: setup-worker-worktree.sh --repo <path> --branch <name> [options]

Provision (or remove) an isolated git worktree on a dedicated worker branch so
a worker agent operates in its own working directory outside the primary repo
and cannot tamper with primary .git/hooks, .git/config, or protected branches.

Options:
  --repo <path>       Path to the primary git repository. Default: current directory.
  --branch <name>     Dedicated branch name for the worker (refuses 'main'/'master'). Required.
  --worktree <path>   Destination path for the worktree.
                      Default: <parent-of-repo>/<repo-name>-worktrees/<sanitized-branch>
  --base <ref>        Base commit or branch when creating a new branch. Default: HEAD.
  --remove            Remove an existing worker worktree instead of creating one.
  -h, --help          Show this help message and exit.

Example:
  ./wrappers/git/setup-worker-worktree.sh --repo . --branch worker/001-add-slug-flag
EOF
}

REPO="."
BRANCH=""
WORKTREE=""
BASE_REF="HEAD"
REMOVE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      [[ $# -ge 2 ]] || { echo "error: --repo requires a path" >&2; exit 2; }
      REPO="$2"
      shift 2
      ;;
    --branch)
      [[ $# -ge 2 ]] || { echo "error: --branch requires a branch name" >&2; exit 2; }
      BRANCH="$2"
      shift 2
      ;;
    --worktree)
      [[ $# -ge 2 ]] || { echo "error: --worktree requires a path" >&2; exit 2; }
      WORKTREE="$2"
      shift 2
      ;;
    --base)
      [[ $# -ge 2 ]] || { echo "error: --base requires a git ref" >&2; exit 2; }
      BASE_REF="$2"
      shift 2
      ;;
    --remove)
      REMOVE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$BRANCH" ]]; then
  echo "error: --branch is required" >&2
  usage >&2
  exit 2
fi

if [[ ! -d "$REPO" ]]; then
  echo "error: repository directory does not exist: $REPO" >&2
  exit 2
fi

if ! command -v git >/dev/null 2>&1; then
  echo "error: 'git' is not installed on PATH" >&2
  exit 127
fi

REPO_ROOT="$(git -C "$REPO" rev-parse --show-toplevel 2>/dev/null || true)"
if [[ -z "$REPO_ROOT" ]]; then
  echo "error: not a git repository: $REPO" >&2
  exit 2
fi

if [[ "$BRANCH" == "main" || "$BRANCH" == "master" ]]; then
  echo "error: refusing to attach a worker directly to protected branch '$BRANCH'; use a dedicated worker branch" >&2
  exit 2
fi

if ! git check-ref-format --branch "$BRANCH" >/dev/null 2>&1; then
  echo "error: invalid git branch name: '$BRANCH'" >&2
  exit 2
fi

SAFE_BRANCH="${BRANCH//\//__}"
REPO_PARENT="$(dirname "$REPO_ROOT")"
REPO_NAME="$(basename "$REPO_ROOT")"

if [[ -z "$WORKTREE" ]]; then
  WORKTREE="$REPO_PARENT/${REPO_NAME}-worktrees/$SAFE_BRANCH"
fi

if (( REMOVE == 1 )); then
  if [[ ! -e "$WORKTREE" ]]; then
    echo "error: worktree path does not exist: $WORKTREE" >&2
    exit 2
  fi
  git -C "$REPO_ROOT" worktree remove "$WORKTREE"
  git -C "$REPO_ROOT" worktree prune
  printf 'Removed worker worktree: %s\n' "$WORKTREE"
  printf 'Note: branch %s was preserved; delete with: git -C %q branch -d %q\n' "$BRANCH" "$REPO_ROOT" "$BRANCH"
  exit 0
fi

# Ensure worktree does not sit inside the primary repository tree.
WORKTREE_PARENT="$(dirname "$WORKTREE")"
mkdir -p "$WORKTREE_PARENT"
RESOLVED_PARENT="$(cd "$WORKTREE_PARENT" && pwd -P)"
WORKTREE="$RESOLVED_PARENT/$(basename "$WORKTREE")"

if [[ "$WORKTREE" == "$REPO_ROOT" || "$WORKTREE" == "$REPO_ROOT/"* ]]; then
  echo "error: refusing to create worker worktree inside primary repository ($REPO_ROOT)" >&2
  exit 2
fi

if [[ -e "$WORKTREE" ]]; then
  echo "error: destination worktree path already exists: $WORKTREE" >&2
  exit 2
fi

if git -C "$REPO_ROOT" show-ref --verify --quiet "refs/heads/$BRANCH"; then
  git -C "$REPO_ROOT" worktree add "$WORKTREE" "$BRANCH"
else
  git -C "$REPO_ROOT" worktree add -b "$BRANCH" "$WORKTREE" "$BASE_REF"
fi

if [[ ! -f "$WORKTREE/.git" ]]; then
  echo "warning: expected $WORKTREE/.git to be a worktree pointer file" >&2
fi

cat <<EOF
Worker worktree ready:
  Worktree : $WORKTREE
  Branch   : $BRANCH
  Primary  : $REPO_ROOT (untouched)

Next step — run your worker inside an OS sandbox with .git locked read-only:
  ./wrappers/linux/run-bwrap.sh --role worker --workspace "$WORKTREE" --no-net -- python3 -m unittest

When finished, inspect changes from the primary repo and clean up:
  git -C "$WORKTREE" status
  ./wrappers/git/setup-worker-worktree.sh --repo "$REPO_ROOT" --branch "$BRANCH" --worktree "$WORKTREE" --remove
EOF
