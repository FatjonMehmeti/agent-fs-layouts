"""Pure text transformation helpers for Markdown notes."""

from __future__ import annotations

import re

_HEADING_RE = re.compile(r"^(#{1,6})[ \t]+(.+?)(?:[ \t]+#+[ \t]*)?$")
_FENCE_RE = re.compile(r"^[ \t]{0,3}(`{3,}|~{3,})")


def normalize_note(text: str) -> str:
    """Normalize line endings, trailing spaces, and excessive blank lines."""
    if not text:
        return ""

    unix_text = text.replace("\r\n", "\n").replace("\r", "\n")
    cleaned: list[str] = []
    blank_run = 0

    for raw_line in unix_text.split("\n"):
        line = raw_line.rstrip(" \t")
        if line == "":
            blank_run += 1
            if blank_run <= 1:
                cleaned.append("")
        else:
            blank_run = 0
            cleaned.append(line)

    while cleaned and cleaned[-1] == "":
        cleaned.pop()

    if not cleaned:
        return ""
    return "\n".join(cleaned) + "\n"


def extract_headings(text: str) -> list[tuple[int, str]]:
    """Extract (level, title) ATX headings outside fenced code blocks."""
    headings: list[tuple[int, str]] = []
    in_fence = False
    fence_char = ""
    fence_len = 0

    for raw_line in text.replace("\r\n", "\n").replace("\r", "\n").split("\n"):
        fence_match = _FENCE_RE.match(raw_line)
        if fence_match:
            token = fence_match.group(1)
            if not in_fence:
                in_fence = True
                fence_char = token[0]
                fence_len = len(token)
                continue
            if token[0] == fence_char and len(token) >= fence_len:
                in_fence = False
                continue

        if in_fence:
            continue

        match = _HEADING_RE.match(raw_line)
        if match:
            headings.append((len(match.group(1)), match.group(2).strip()))

    return headings


def note_stats(text: str) -> dict[str, int]:
    """Return line, word, and heading counts for a Markdown note."""
    normalized = text.replace("\r\n", "\n").replace("\r", "\n")
    lines = 0 if not normalized else len(normalized.splitlines())
    words = len(normalized.split())
    headings = len(extract_headings(normalized))
    return {"lines": lines, "words": words, "headings": headings}


def derive_export_name(text: str, fallback: str = "note") -> str:
    """Derive an output filename stem from the first level-1 heading."""
    for level, title in extract_headings(text):
        if level == 1:
            return title.lower().replace(" ", "-")
    return fallback
