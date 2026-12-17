# INDEX

## NAME
01-architect-worker — two-agent maildir queue separating specs from implementation

## SYNOPSIS
```text
plan/    Spec handoff queue (drafts/ -> ready/ -> done/); owned by architect
src/     Zero-dependency notefmt Python package; owned by worker
tests/   Standard-library unittest suite; owned by worker
docs/    Workflow contract and design notes; owned by architect
```

## CONTRACT
- `architect` writes only inside `plan/` and `docs/`; it never modifies `src/` or `tests/`.
- `worker` reads `plan/ready/` and writes only inside `src/` and `tests/`.
- Spec transitions use atomic `mv` within `plan/` so workers never read half-written specs.

## INVARIANTS
- `python3 -m unittest` passes from this directory using Python 3 stdlib only.
- Specs in `plan/ready/` are immutable once promoted from `plan/drafts/`.
- `.git` remains read-only for both roles.

## SEE ALSO
- `plan/INDEX.md`
- `src/INDEX.md`
- `docs/WORKFLOW.md`
