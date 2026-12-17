"""Unit tests for notefmt in the read-only reviewer template."""

from __future__ import annotations

import io
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest.mock import patch

SRC_DIR = Path(__file__).resolve().parents[1] / "src"
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from notefmt.cli import main  # noqa: E402
from notefmt.core import derive_export_name, normalize_note, note_stats  # noqa: E402


class TestReviewerTemplate(unittest.TestCase):
    def test_normalize_and_stats(self) -> None:
        doc = "# Audit Target  \r\n\r\n\r\nLine one.\r\n"
        norm = normalize_note(doc)
        self.assertEqual(norm, "# Audit Target\n\nLine one.\n")
        self.assertEqual(note_stats(norm), {"lines": 3, "words": 5, "headings": 1})

    def test_derive_export_name_basic(self) -> None:
        self.assertEqual(derive_export_name("# Hello World\n"), "hello-world")
        self.assertEqual(derive_export_name("No heading here.\n"), "note")

    def test_cli_export_writes_normalized_file(self) -> None:
        with tempfile.TemporaryDirectory() as tmpdir:
            buf = io.StringIO()
            with patch.object(sys, "stdin", io.StringIO("# Weekly Sync  \r\n\r\nNotes.\r\n")):
                with redirect_stdout(buf):
                    rc = main(["export", "--out-dir", tmpdir])
            self.assertEqual(rc, 0)
            written = Path(tmpdir) / "weekly-sync.md"
            self.assertTrue(written.exists())
            self.assertEqual(written.read_text(encoding="utf-8"), "# Weekly Sync\n\nNotes.\n")


if __name__ == "__main__":
    unittest.main()
