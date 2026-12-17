# INDEX

## NAME
03-overnight-runner — unattended run layout with read-only goals and morning brief

## SYNOPSIS
```text
goals/     Read-only input directives authored by humans before the run
runs/      Append-only timestamped run logs and artifacts (YYYY-MM-DD-HHMM/)
handoff/   Single morning-brief summary overwritten on completion (LATEST.md)
src/       Target Python package inspected by the overnight runner
```

## CONTRACT
- `runner` reads `goals/` and `src/` as read-only inputs and writes only to `runs/` and `handoff/`.
- Each run creates a new immutable directory `runs/YYYY-MM-DD-HHMM/` and updates `handoff/LATEST.md`.
- Proposed code changes are emitted as `proposed.patch` inside the run directory for morning review.

## INVARIANTS
- `goals/` is strictly read-only during execution; runner never edits its own instructions.
- Historical directories under `runs/` are never modified or deleted by later runs.
- `handoff/LATEST.md` links to the exact `runs/YYYY-MM-DD-HHMM/` directory that produced it.

## SEE ALSO
- `goals/INDEX.md`
- `runs/INDEX.md`
- `handoff/LATEST.md`
