# 002: Add `--json` Output Mode (DRAFT)

- **Status:** Draft (do not implement yet)
- **Author:** architect

## Open Questions
- Should `stats --json` emit compact single-line JSON (friendly for JSONL pipes) or indented JSON?
- Should `headings` in JSON output be a list of `{"level": int, "title": str}` objects or just an integer count?

## Sketch
- Target files: `src/notefmt/cli.py`, `tests/test_core.py`.
- Keep stdlib `json` only; promote to `plan/ready/` once output schema is finalized.
