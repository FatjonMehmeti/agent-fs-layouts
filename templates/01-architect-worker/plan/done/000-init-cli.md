# 000: Initialize `notefmt` CLI

- **Status:** Done
- **Author:** architect
- **Completed:** 2026-12-15

## Context
Create a zero-dependency Python 3 CLI utility (`notefmt`) for normalizing Markdown note whitespace and reporting basic document statistics (headings, lines, words).

## Files in Scope
- `src/notefmt/__init__.py`
- `src/notefmt/core.py`
- `src/notefmt/cli.py`
- `tests/__init__.py`
- `tests/test_core.py`

## Acceptance Criteria
1. `normalize_note(text)` converts `\r\n` to `\n`, strips trailing spaces on each line, collapses runs of 3+ blank lines into a single blank line, and ensures a single trailing newline for non-empty input.
2. `extract_headings(text)` returns `(level, title)` tuples for ATX headings (`#` through `######`) outside fenced code blocks.
3. `note_stats(text)` returns a dict with keys `lines`, `words`, and `headings`.
4. `python3 -m notefmt normalize` and `python3 -m notefmt stats` work on stdin or a file path using only the Python standard library.
5. `python3 -m unittest` runs cleanly from the project root with no extra `PYTHONPATH`.

## Verification Commands
```bash
python3 -m unittest -v
PYTHONPATH=src python3 -m notefmt.cli stats <<'EOF'
# Title

Hello world.
EOF
```

## Completion Notes
- Implemented in `src/notefmt/core.py` and `src/notefmt/cli.py`.
- Verified with `python3 -m unittest -v` (all unit tests passing).
- Promoted from `plan/ready/` to `plan/done/` via `mv`.
