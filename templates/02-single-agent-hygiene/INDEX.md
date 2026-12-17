# INDEX

## NAME
02-single-agent-hygiene — single-agent workspace separating truth, code, scratch, and archive

## SYNOPSIS
```text
specs/     Immutable source-of-truth specifications (kebab-case .md)
src/       Zero-dependency notefmt Python package
tests/     Standard-library unittest suite
scratch/   Ephemeral working notes (TTL <= 7 days)
archive/   Deprecated notes/specs moved out of active context
scripts/   Mechanical hygiene audit script (audit-hygiene.sh)
```

## CONTRACT
- Read `specs/` before changing `src/`; never edit `specs/` to match buggy code.
- Put temporary experiments, dumps, and debugging notes in `scratch/` only, never repo root.
- Run `./scripts/audit-hygiene.sh` before ending any session or opening a PR.

## INVARIANTS
- No stray `.md` or `.txt` files in repo root outside `INDEX.md`, `HYGIENE.md`, `README.md`.
- Every file in `specs/` (except `INDEX.md`) uses lowercase kebab-case `.md`.
- No file in `scratch/` (except `INDEX.md`) is older than `SCRATCH_MAX_DAYS` (default 7).

## SEE ALSO
- `HYGIENE.md`
- `specs/INDEX.md`
- `scripts/audit-hygiene.sh`
