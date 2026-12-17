# Goal 001: Audit Edge Cases in `src/notefmt`

- **Owner:** human
- **Role:** `runner` (read-only `goals/`, `src/`, `.git/`; writable `runs/`, `handoff/`)
- **Budget:** Max 10 minutes wall clock, `--no-net` enabled

## Objective
Stress-test `src/notefmt/core.py` against malformed Markdown inputs (leading blank lines, mixed `\r\n`/`\r`, unclosed fenced code blocks, empty documents, non-ASCII headings) without mutating `src/`.

## Required Artifacts (in `runs/YYYY-MM-DD-HHMM/`)
1. `run.log` — Timestamped command and test case transcript.
2. `metrics.json` — Machine-readable summary of cases checked, failures found, and duration.
3. `proposed.patch` — Minimal unified diff against `src/` if a concrete bug is found (omit if clean).

## Handoff Requirement
Update `handoff/LATEST.md` with a concise (<60 lines) morning brief containing:
- Run status (`PASS` / `ISSUES_FOUND` / `ERROR`)
- Link to the run directory
- Concrete decision needed from the human and exact command to inspect/apply any patch
