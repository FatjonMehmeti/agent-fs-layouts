> **Archived:** 2026-11-02
> **Superseded by:** `specs/note-normalization.md`

# v0 Single-Pass Regex Parser (Deprecated)

Early prototype attempted to extract Markdown headings using a single multiline regex without tracking fenced code block state. It misclassified shell comments (`# install deps`) inside triple-backtick blocks as level-1 headings.

Replaced by the stateful line scanner in `src/notefmt/core.py`.
