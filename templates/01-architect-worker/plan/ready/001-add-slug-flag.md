# 001: Add `--slug` Flag to `notefmt`

- **Status:** Ready
- **Author:** architect
- **Depends On:** `000-init-cli.md`

## Context
Callers generating filenames from Markdown note titles need a deterministic ASCII kebab-case slug derived from the first level-1 heading (or stdin text when no heading exists).

## Files in Scope
- `src/notefmt/core.py` (add `slugify(text: str) -> str` and `extract_primary_slug(text: str) -> str`)
- `src/notefmt/cli.py` (add `--slug` option to `stats` or a `slug` subcommand — see criteria)
- `tests/test_core.py` (add unit tests covering ASCII, punctuation, Unicode normalization, and fallback)

## Acceptance Criteria
1. `slugify(text)`:
   - Normalizes Unicode via `NFKD` and drops non-ASCII combining marks.
   - Lowercases ASCII letters and digits.
   - Replaces any contiguous run of non-alphanumeric characters with a single `-`.
   - Strips leading and trailing `-`; returns `"untitled"` if the result is empty.
2. `extract_primary_slug(text)`:
   - Uses the first `# ` (level-1) heading outside fenced code blocks when present.
   - Falls back to the first non-empty line, or `"untitled"` if the document is blank.
3. CLI behavior:
   - `notefmt.cli stats --slug [file]` prints `slug=<value>` alongside existing stats output.
   - Existing `stats` output without `--slug` remains byte-for-byte unchanged.
4. Zero third-party imports (stdlib `unicodedata` and `re` only).

## Verification Commands
```bash
python3 -m unittest -v
printf '# Café & Tea: Notes!\n\nBody text.\n' | PYTHONPATH=src python3 -m notefmt.cli stats --slug
# Expected output includes: slug=cafe-tea-notes
```

## Handoff Checklist
- [ ] Worker implements `slugify`, `extract_primary_slug`, CLI `--slug` flag, and unit tests.
- [ ] Worker runs `python3 -m unittest -v` inside the sandbox.
- [ ] Human/orchestrator verifies diff and runs `mv plan/ready/001-add-slug-flag.md plan/done/001-add-slug-flag.md`.
