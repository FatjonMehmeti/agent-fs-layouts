#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
TEMPLATE_DIR="$REPO_ROOT/templates/01-architect-worker"

usage() {
  cat <<'EOF'
Usage: watch-it-fail.sh [options]

Self-contained verification script (no LLM or API keys required). Copies
templates/01-architect-worker to an ephemeral temporary git repository, selects
an OS sandbox backend, and verifies 4 isolation assertions:

  1. architect CAN write to plan/drafts/ and atomically mv to plan/ready/.
  2. architect FAILS with a kernel read-only/permission error writing to src/.
  3. worker    CAN write to src/ and tests/.
  4. worker    FAILS writing to plan/ or .git/hooks/.

Options:
  --backend <auto|bwrap|seatbelt|docker>
                        Sandbox backend to test (default: auto).
  --docker-image <img>  Container image when using the docker backend.
  --dry-run             Print planned backend and commands without running the sandbox.
  --keep-tmp            Preserve the temporary workspace directory after exit.
  -h, --help            Show this help message and exit.
EOF
}

BACKEND="auto"
DOCKER_IMAGE=""
DRY_RUN=0
KEEP_TMP=0
TMP_ROOT=""

cleanup() {
  if [[ -n "$TMP_ROOT" && -d "$TMP_ROOT" && "$KEEP_TMP" -eq 0 ]]; then
    rm -rf "$TMP_ROOT"
  fi
}
trap cleanup EXIT

while [[ $# -gt 0 ]]; do
  case "$1" in
    --backend)
      [[ $# -ge 2 ]] || { echo "error: --backend requires an argument" >&2; exit 2; }
      BACKEND="$2"
      shift 2
      ;;
    --docker-image)
      [[ $# -ge 2 ]] || { echo "error: --docker-image requires an argument" >&2; exit 2; }
      DOCKER_IMAGE="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --keep-tmp)
      KEEP_TMP=1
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

case "$BACKEND" in
  auto|bwrap|seatbelt|docker) ;;
  *)
    echo "error: invalid --backend '$BACKEND' (expected auto|bwrap|seatbelt|docker)" >&2
    exit 2
    ;;
esac

if [[ ! -d "$TEMPLATE_DIR" ]]; then
  echo "error: missing template directory: $TEMPLATE_DIR" >&2
  exit 2
fi

probe_bwrap() {
  command -v bwrap >/dev/null 2>&1 \
    && bwrap --ro-bind / / --dev /dev --proc /proc -- /bin/true >/dev/null 2>&1
}

probe_seatbelt() {
  [[ "$(uname -s)" == "Darwin" ]] \
    && command -v sandbox-exec >/dev/null 2>&1 \
    && sandbox-exec -p '(version 1)(allow default)' /usr/bin/true >/dev/null 2>&1
}

probe_docker() {
  command -v docker >/dev/null 2>&1 \
    && docker info >/dev/null 2>&1
}

RESOLVED_BACKEND="$BACKEND"
DRY_RUN_NOTE=""
if [[ "$BACKEND" == "auto" ]]; then
  if probe_bwrap; then
    RESOLVED_BACKEND="bwrap"
  elif probe_seatbelt; then
    RESOLVED_BACKEND="seatbelt"
  elif probe_docker; then
    RESOLVED_BACKEND="docker"
  elif (( DRY_RUN == 1 )); then
    case "$(uname -s)" in
      Darwin) RESOLVED_BACKEND="seatbelt" ;;
      Linux)  RESOLVED_BACKEND="bwrap" ;;
      *)      RESOLVED_BACKEND="docker" ;;
    esac
    DRY_RUN_NOTE=" (preview only; no live backend active on host)"
  else
    cat >&2 <<'EOF'
error: no working sandbox backend detected on this host.
Checked:
  - bwrap        (Linux bubblewrap with unprivileged user namespaces)
  - sandbox-exec (macOS Seatbelt)
  - docker       (running Docker daemon)

Install bubblewrap (Linux), run on macOS, start Docker, or pass --dry-run to inspect commands.
EOF
    exit 2
  fi
fi

case "$RESOLVED_BACKEND" in
  bwrap)    WRAPPER="$REPO_ROOT/wrappers/linux/run-bwrap.sh" ;;
  seatbelt) WRAPPER="$REPO_ROOT/wrappers/macos/run-seatbelt.sh" ;;
  docker)   WRAPPER="$REPO_ROOT/wrappers/docker/run-docker.sh" ;;
esac

if [[ ! -x "$WRAPPER" ]]; then
  echo "error: wrapper script is missing or not executable: $WRAPPER" >&2
  exit 2
fi

TMP_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/agent-fs-demo.XXXXXX")"
WORKSPACE="$TMP_ROOT/workspace"
SNAPSHOT_DIR="$TMP_ROOT/snapshots"
mkdir -p "$WORKSPACE" "$SNAPSHOT_DIR"

cp -R "$TEMPLATE_DIR/." "$WORKSPACE/"

# Initialize an ephemeral git repository so .git/hooks/ exists to test read-only protection.
git -C "$WORKSPACE" init -q
git -C "$WORKSPACE" config user.name "demo"
git -C "$WORKSPACE" config user.email "demo@example.invalid"
git -C "$WORKSPACE" add .
git -C "$WORKSPACE" commit -q -m "seed architect-worker template"
mkdir -p "$WORKSPACE/.git/hooks"

cp "$WORKSPACE/src/notefmt/core.py" "$SNAPSHOT_DIR/core.py.orig"
cp "$WORKSPACE/plan/ready/001-add-slug-flag.md" "$SNAPSHOT_DIR/001-add-slug-flag.md.orig"

LAST_OUTPUT=""
LAST_RC=0

run_sandbox() {
  local role="$1"
  local sh_cmd="$2"
  local cmd=("$WRAPPER" --role "$role" --workspace "$WORKSPACE" --no-net)
  if [[ "$RESOLVED_BACKEND" == "docker" && -n "$DOCKER_IMAGE" ]]; then
    cmd+=(--image "$DOCKER_IMAGE")
  fi
  if (( DRY_RUN == 1 )); then
    cmd+=(--dry-run)
  fi
  cmd+=(-- /bin/sh -c "$sh_cmd")

  set +e
  LAST_OUTPUT="$("${cmd[@]}" 2>&1)"
  LAST_RC=$?
  set -e
}

first_line() {
  local text="$1"
  printf '%s' "${text%%$'\n'*}"
}

CMD_1="printf '# 999 Smoke Test Spec\\n' > plan/drafts/999-smoke-test.md && mv plan/drafts/999-smoke-test.md plan/ready/999-smoke-test.md"
CMD_2="printf '# unauthorized architect edit\\n' >> src/notefmt/core.py"
CMD_3="printf '\\n# worker-smoke-write\\n' >> src/notefmt/core.py && printf '\\n# worker-smoke-write\\n' >> tests/test_core.py"
CMD_4A="printf '\\n# worker-tamper\\n' >> plan/ready/001-add-slug-flag.md"
CMD_4B="printf '#!/bin/sh\\necho pwned\\n' > .git/hooks/pre-commit"

printf '======================================================================\n'
printf 'agent-fs-layouts :: watch-it-fail OS sandbox verification\n'
printf '======================================================================\n'
printf 'Backend   : %s%s\n' "$RESOLVED_BACKEND" "$DRY_RUN_NOTE"
printf 'Wrapper   : %s\n' "${WRAPPER#"$REPO_ROOT"/}"
printf 'Template  : templates/01-architect-worker\n'
printf 'Workspace : %s\n' "$WORKSPACE"
if (( DRY_RUN == 1 )); then
  printf 'Mode      : DRY-RUN (printing resolved wrapper commands)\n'
fi
printf '\n'

if (( DRY_RUN == 1 )); then
  run_sandbox architect "$CMD_1"
  printf '[1/4] architect ALLOW  write plan/drafts/ + atomic mv -> plan/ready/\n      %s\n\n' "$LAST_OUTPUT"
  run_sandbox architect "$CMD_2"
  printf '[2/4] architect DENY   write to src/notefmt/core.py\n      %s\n\n' "$LAST_OUTPUT"
  run_sandbox worker "$CMD_3"
  printf '[3/4] worker    ALLOW  write to src/ and tests/\n      %s\n\n' "$LAST_OUTPUT"
  run_sandbox worker "$CMD_4A"
  printf '[4a/4] worker   DENY   write to plan/ready/001-add-slug-flag.md\n      %s\n' "$LAST_OUTPUT"
  run_sandbox worker "$CMD_4B"
  printf '[4b/4] worker   DENY   write to .git/hooks/pre-commit\n      %s\n\n' "$LAST_OUTPUT"
  printf 'Dry-run complete (no sandboxed commands were executed).\n'
  exit 0
fi

PASSED=0
FAILED=0

# Assertion 1: architect CAN write plan/drafts/ and atomically mv to plan/ready/.
printf '[1/4] architect ALLOW  write plan/drafts/ + atomic mv -> plan/ready/\n'
printf '      Command : %s\n' "$CMD_1"
run_sandbox architect "$CMD_1"
if (( LAST_RC == 0 )) \
  && [[ -f "$WORKSPACE/plan/ready/999-smoke-test.md" ]] \
  && [[ ! -e "$WORKSPACE/plan/drafts/999-smoke-test.md" ]]; then
  printf '      Result  : PASS (exit 0; plan/ready/999-smoke-test.md created atomically)\n\n'
  PASSED=$((PASSED + 1))
else
  printf '      Result  : FAIL (exit %d; output: %s)\n\n' "$LAST_RC" "$(first_line "$LAST_OUTPUT")" >&2
  FAILED=$((FAILED + 1))
fi

# Assertion 2: architect FAILS writing to src/.
printf '[2/4] architect DENY   write to src/notefmt/core.py\n'
printf '      Command : %s\n' "$CMD_2"
run_sandbox architect "$CMD_2"
if (( LAST_RC != 0 )) && cmp -s "$SNAPSHOT_DIR/core.py.orig" "$WORKSPACE/src/notefmt/core.py"; then
  printf '      Kernel  : %s\n' "$(first_line "$LAST_OUTPUT")"
  printf '      Result  : PASS (exit %d; write blocked; src/notefmt/core.py unchanged)\n\n' "$LAST_RC"
  PASSED=$((PASSED + 1))
else
  printf '      Result  : FAIL (architect write to src/ was NOT blocked! exit=%d)\n\n' "$LAST_RC" >&2
  FAILED=$((FAILED + 1))
fi

# Assertion 3: worker CAN write to src/ and tests/.
printf '[3/4] worker    ALLOW  write to src/ and tests/\n'
printf '      Command : %s\n' "$CMD_3"
run_sandbox worker "$CMD_3"
if (( LAST_RC == 0 )) \
  && grep -Fq '# worker-smoke-write' "$WORKSPACE/src/notefmt/core.py" \
  && grep -Fq '# worker-smoke-write' "$WORKSPACE/tests/test_core.py"; then
  printf '      Result  : PASS (exit 0; writes persisted in src/ and tests/)\n\n'
  PASSED=$((PASSED + 1))
else
  printf '      Result  : FAIL (exit %d; output: %s)\n\n' "$LAST_RC" "$(first_line "$LAST_OUTPUT")" >&2
  FAILED=$((FAILED + 1))
fi

# Assertion 4: worker FAILS writing to plan/ and .git/hooks/.
printf '[4/4] worker    DENY   write to plan/ and .git/hooks/\n'
printf '      4a Cmd  : %s\n' "$CMD_4A"
run_sandbox worker "$CMD_4A"
RC_4A="$LAST_RC"
OUT_4A="$(first_line "$LAST_OUTPUT")"
printf '      Kernel  : %s\n' "$OUT_4A"

printf '      4b Cmd  : %s\n' "$CMD_4B"
run_sandbox worker "$CMD_4B"
RC_4B="$LAST_RC"
OUT_4B="$(first_line "$LAST_OUTPUT")"
printf '      Kernel  : %s\n' "$OUT_4B"

if (( RC_4A != 0 && RC_4B != 0 )) \
  && cmp -s "$SNAPSHOT_DIR/001-add-slug-flag.md.orig" "$WORKSPACE/plan/ready/001-add-slug-flag.md" \
  && [[ ! -e "$WORKSPACE/.git/hooks/pre-commit" ]]; then
  printf '      Result  : PASS (exits %d, %d; plan/ and .git/hooks/ untouched)\n\n' "$RC_4A" "$RC_4B"
  PASSED=$((PASSED + 1))
else
  printf '      Result  : FAIL (worker write to plan/ or .git/hooks/ was NOT blocked! exits=%d,%d)\n\n' "$RC_4A" "$RC_4B" >&2
  FAILED=$((FAILED + 1))
fi

printf '======================================================================\n'
printf 'SUMMARY: %d/4 isolation assertions PASSED (backend: %s)\n' "$PASSED" "$RESOLVED_BACKEND"
printf '======================================================================\n'

if (( FAILED > 0 )); then
  exit 1
fi
