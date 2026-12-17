# INDEX

## NAME
plan — maildir-style atomic spec queue between architect and worker

## SYNOPSIS
```text
drafts/   Unfinished specs being authored by architect
ready/    Frozen specs approved for worker implementation
done/     Completed specs with recorded verification notes
```

## CONTRACT
- `architect` creates new specs in `drafts/`, then promotes via `mv drafts/<f> ready/<f>`.
- `worker` reads `ready/` as read-only input and never modifies files in `plan/`.
- After tests pass and review completes, a human or orchestrator moves `ready/<f>` to `done/<f>`.

## INVARIANTS
- Filenames match `NNN-kebab-case.md` (zero-padded 3-digit prefix).
- `plan/` is bound as a single mount for `architect` so `mv` executes an atomic `rename(2)`.
- Every file in `ready/` contains Acceptance Criteria, Files in Scope, and Verification commands.

## SEE ALSO
- `../INDEX.md`
- `../docs/WORKFLOW.md`
- `../src/INDEX.md`
