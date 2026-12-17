# INDEX

## NAME
04-readonly-reviewer — read-only code audit workspace with isolated `reviews/` lane

## SYNOPSIS
```text
src/       Target Python package (strictly read-only for reviewer)
tests/     Standard-library unittest suite (strictly read-only for reviewer)
reviews/   Only writable directory for the reviewer agent
```

## CONTRACT
- `reviewer` runs with the entire repository mounted read-only except `reviews/`.
- Findings are written as dated Markdown reports (`reviews/YYYY-MM-DD-<topic>.md`) with exact file/line evidence.
- Reviewer never edits `src/` or `tests/` directly; fixes belong to a separate `worker` pass.

## INVARIANTS
- `reviews/` is the sole writable mount for the `reviewer` role across all sandbox wrappers.
- `python3 -m unittest` passes from this directory using Python 3 stdlib only.
- Every finding in `reviews/` cites exact paths, line numbers, severity, and a concrete fix.

## SEE ALSO
- `src/INDEX.md`
- `reviews/INDEX.md`
- `reviews/2026-12-17-security-audit.md`
