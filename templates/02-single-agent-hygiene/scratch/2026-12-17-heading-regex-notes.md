# Scratch: Heading Regex Edge Cases (2026-12-17)

Quick notes while verifying tilde fences (`~~~`) vs backtick fences (` ``` `) in `extract_headings`:

- Indented fence up to 3 spaces is valid CommonMark (`^[ \t]{0,3}(\`{3,}|~{3,})`).
- Closing fence must match opening character and be at least as long as the opening fence.
- Closing hashes on ATX headings (`## Title ##`) should be stripped cleanly.

Action before TTL expires: already covered in `tests/test_core.py`; safe to delete once reviewed.
