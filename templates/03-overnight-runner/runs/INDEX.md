# INDEX

## NAME
runs — append-only per-execution logs, metrics, and proposed patches

## SYNOPSIS
```text
YYYY-MM-DD-HHMM/   Immutable directory created per overnight execution
```

## CONTRACT
- Each run allocates a fresh UTC timestamp folder (`YYYY-MM-DD-HHMM`) and writes all raw artifacts inside it.
- Previous run directories are treated as append-only historical evidence and never overwritten.

## INVARIANTS
- Every run folder contains at least `run.log` and `metrics.json`.
- Patch artifacts (`proposed.patch`) are unified diffs relative to the template root.

## SEE ALSO
- `../INDEX.md`
- `../goals/INDEX.md`
- `../handoff/LATEST.md`
