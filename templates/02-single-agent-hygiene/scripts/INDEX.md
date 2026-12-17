# INDEX

## NAME
scripts — mechanical hygiene enforcement scripts for this repository

## SYNOPSIS
```text
audit-hygiene.sh   Checks INDEX.md contracts, kebab-case specs, root clutter, scratch TTL
```

## CONTRACT
- Run `./scripts/audit-hygiene.sh` before finishing any coding session or in CI.
- Exits `0` when all hygiene invariants pass and non-zero with exact paths on any failure.

## INVARIANTS
- Scripts use `#!/usr/bin/env bash`, `set -euo pipefail`, and POSIX utilities only.
- Scripts support `--help` and pass `bash -n` and `shellcheck`.

## SEE ALSO
- `../INDEX.md`
- `../HYGIENE.md`
- `audit-hygiene.sh`
