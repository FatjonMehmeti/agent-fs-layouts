"""Unit tests for notefmt core logic and CLI."""

from __future__ import annotations

import io
import sys
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

SRC_DIR = Path(__file__).resolve().parents[1] / "src"
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from notefmt.cli import main  # noqa: E402
from notefmt.core import extract_headings, normalize_note, note_stats  # noqa: E402


class TestCore(unittest.TestCase):
    def test_normalize_collapses_blank_runs_and_crlf(self) -> None:
        raw = "# Title   \r\n\r\n\r\nFirst line.\t\r\n\r\n\r\nSecond line.\r\n\r\n"
        expected = "# Title\n\nFirst line.\n\nSecond line.\n"
        self.assertEqual(normalize_note(raw), expected)

    def test_normalize_empty_or_whitespace_only(self) -> None:
        self.assertEqual(normalize_note(""), "")
        self.assertEqual(normalize_note("   \n\t\n"), "")

    def test_extract_headings_ignores_fenced_code(self) -> None:
        doc = "# Real Title\n\n```bash\n# not a heading\n```\n\n## Section 2\n"
        self.assertEqual(extract_headings(doc), [(1, "Real Title"), (2, "Section 2")])

    def test_note_stats(self) -> None:
        doc = "# Hello\n\nOne two three.\n"
        self.assertEqual(note_stats(doc), {"lines": 3, "words": 5, "headings": 1})


class TestCli(unittest.TestCase):
    def test_cli_stats_stdin(self) -> None:
        buf = io.StringIO()
        with patch.object(sys, "stdin", io.StringIO("# Note\n\nAlpha beta.\n")):
            with redirect_stdout(buf):
                rc = main(["stats"])
        self.assertEqual(rc, 0)
        self.assertEqual(buf.getvalue().strip(), "lines=3 words=4 headings=1")

    def test_cli_normalize_stdin(self) -> None:
        buf = io.StringIO()
        with patch.object(sys, "stdin", io.StringIO("Hi  \r\n\r\n\r\nBye\r\n")):
            with redirect_stdout(buf):
                rc = main(["normalize"])
        self.assertEqual(rc, 0)
        self.assertEqual(buf.getvalue(), "Hi\n\nBye\n")


if __name__ == "__main__":
    unittest.main()
