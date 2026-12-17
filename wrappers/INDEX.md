# INDEX

## NAME
wrappers — OS-level role sandboxes and git worktree isolation scripts

## SYNOPSIS
```text
linux/run-bwrap.sh             Linux namespace sandbox using bubblewrap (bwrap)
macos/run-seatbelt.sh          macOS sandbox-exec launcher + profiles/*.sb
docker/run-docker.sh           Cross-platform Docker bind-mount launcher + compose file
git/setup-worker-worktree.sh   Isolated git worktree provisioner on a worker branch
```

## CONTRACT
- Every launcher accepts `--role <architect|worker|reviewer|runner> --workspace <dir> -- <cmd>`.
- Workspace root and `.git` are mounted read-only; only the role's lanes are mounted read-write.
- All launchers support `--no-net`, `--rw <relpath>`, `--dry-run`, and `--help`.

## INVARIANTS
- Every `.sh` script uses `set -euo pipefail`, supports `--help`, and passes `shellcheck`.
- `--rw` rejects `..`, absolute paths, symlink escapes, and any `.git` path.
- `.git` is explicitly locked read-only after role mounts on every backend.

## SEE ALSO
- `../INDEX.md`
- `../docs/THREAT-MODEL.md`
- `../demo/watch-it-fail.sh`
