# INDEX

## NAME
scratch — ephemeral working notes and experiments with strict TTL

## SYNOPSIS
```text
YYYY-MM-DD-<topic>.md   Short-lived debugging logs, sketches, or profiling notes
```

## CONTRACT
- Writable by active coding agents during investigation.
- Never treated as authoritative documentation by future sessions.

## INVARIANTS
- Every regular file (other than `INDEX.md`) must be newer than `SCRATCH_MAX_DAYS` (default 7).
- Expired files must be deleted, promoted to `../specs/`, or moved to `../archive/`.

## SEE ALSO
- `../HYGIENE.md`
- `../scripts/audit-hygiene.sh`
- `../archive/INDEX.md`
