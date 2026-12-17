# Overnight Handoff Brief

- **Run ID:** `2026-12-17-0200`
- **Status:** `ISSUES_FOUND` (5/6 edge cases passed; 1 bug found)
- **Goal:** `goals/001-audit-edge-cases.md`
- **Run Artifacts:** `runs/2026-12-17-0200/`

## Summary

Ran 6 edge-case probes against `src/notefmt/core.py` inside a `--no-net` `runner` sandbox with `goals/` and `src/` mounted read-only.

- **Finding:** `normalize_note("\n\n# Title\n")` preserves a single leading blank line (`"\n# Title\n"`) because the loop strips trailing blank lines (`cleaned[-1]`) but never trims leading blank lines (`cleaned[0]`).
- **Passing checks:** Empty input, mixed `\r\n`/`\r`, unclosed code fences, Unicode headings, and nested tilde/backtick fences all behaved cleanly.

## What Was Modified

- Created `runs/2026-12-17-0200/{run.log,metrics.json,proposed.patch}`.
- Updated `handoff/LATEST.md`.
- **Untouched (enforced read-only):** `goals/`, `src/`, `.git/`.

## Decision Needed

Review and optionally apply the 2-line fix to `src/notefmt/core.py`:

```bash
cat runs/2026-12-17-0200/proposed.patch
git apply --check runs/2026-12-17-0200/proposed.patch
git apply runs/2026-12-17-0200/proposed.patch
```
