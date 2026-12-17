# INDEX

## NAME
agent-fs-layouts — UNIX folder hygiene and OS-level sandbox layouts for LLM agents

## SYNOPSIS
```text
templates/   Four runnable project archetypes (architect-worker, hygiene, overnight, reviewer)
wrappers/    Kernel-enforced role launchers (bwrap, sandbox-exec, docker, git worktree)
demo/        Zero-LLM verification harness proving read/write boundaries hold
docs/        Directory contract specification and security threat model
```

## CONTRACT
- Every major directory carries an `INDEX.md` under 40 lines describing its local rules.
- Agents start here and descend only into subtrees matching their assigned role.
- Mutating operations rely on OS-level mount or profile enforcement, not prompt instructions.

## INVARIANTS
- Zero third-party dependencies beyond POSIX tools, `git`, `python3` stdlib, and a host sandbox.
- All `.sh` scripts use `set -euo pipefail`, support `--help`, and pass `bash -n` and `shellcheck`.
- Every `INDEX.md` in this repository follows `NAME / SYNOPSIS / CONTRACT / INVARIANTS / SEE ALSO`.
- `.git` is read-only inside every sandbox role wrapper by default.

## SEE ALSO
- `README.md`
- `docs/MAN-PAGE-SPEC.md`
- `docs/THREAT-MODEL.md`
- `demo/watch-it-fail.sh`
