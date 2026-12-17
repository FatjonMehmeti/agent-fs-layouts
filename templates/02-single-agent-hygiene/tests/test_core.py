"""Unit tests verifying specs/note-normalization.md and specs/cli-exit-codes.md."""

from __future__ import annotations

import io
import sys
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import patch

SRC_DIR = Path(__file__).resolve().parents[1] / "src"
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from notefmt.cli import main  # noqa: E402
from notefmt.core import extract_headings, normalize_note, note_stats  # noqa: E402


class TestHygieneTemplate(unittest.TestCase):
    def test_normalize_handles_crlf_and_trailing_spaces(self) -> None:
        raw = "# Header  \r\n\r\n\r\nBody\t\r\n\r\n"
        self.assertEqual(normalize_note(raw), "# Header\n\nBody\n")

    def test_extract_headings_handles_tilde_fences_and_closing_hashes(self) -> None:
        doc = "# Main ##\n\n~~~\n# inside tilde fence\n~~~\n\n## Sub\n"
        self.assertEqual(extract_headings(doc), [(1, "Main"), (2, "Sub")])

    def test_cli_missing_file_returns_exit_code_1(self) -> None:
        err = io.StringIO()
        with redirect_stderr(err):
            rc = main(["stats", "/nonexistent/notefmt-missing-file.md"])
        self.assertEqual(rc, 1)
        self.assertIn("notefmt:", err.getvalue())

    def test_cli_stats_stdout_only(self) -> None:
        out = io.StringIO()
        err = io.StringIO()
        with patch.object(sys, "stdin", io.StringIO("# One\n\nTwo words.\n")):
            with redirect_stdout(out), redirect_stderr(err):
                rc = main(["stats"])
        self.assertEqual(rc, 0)
        self.assertEqual(err.getvalue(), "")
        self.assertEqual(out.getvalue().strip(), "lines=3 words=4 headings=1")
        self.assertEqual(note_stats("# One\n\nTwo words.\n")["headings"], 1)


if __name__ == "__main__":
    unittest.main()
