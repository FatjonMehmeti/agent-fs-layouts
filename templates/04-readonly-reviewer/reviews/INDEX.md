# INDEX

## NAME
reviews — structured audit reports produced by the read-only reviewer role

## SYNOPSIS
```text
YYYY-MM-DD-<topic>.md   Timestamped review with severity, line citations, and fixes
```

## CONTRACT
- Only writable directory mounted into the `reviewer` sandbox.
- Reports are additive; never edit `../src/` or `../tests/` during a review pass.

## INVARIANTS
- Filenames match `YYYY-MM-DD-<kebab-topic>.md`.
- Every finding includes Severity, Location (`file:line`), Evidence, Impact, and Concrete Fix.

## SEE ALSO
- `../INDEX.md`
- `../src/INDEX.md`
- `2026-12-17-security-audit.md`
