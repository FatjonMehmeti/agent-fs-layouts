"""CLI entrypoint adhering to specs/cli-exit-codes.md."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from .core import normalize_note, note_stats


def _read_input(path_arg: str | None) -> str:
    if path_arg is None or path_arg == "-":
        return sys.stdin.read()
    return Path(path_arg).read_text(encoding="utf-8")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="notefmt",
        description="Normalize Markdown notes and inspect document statistics.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_norm = sub.add_parser("normalize", help="Normalize whitespace and line endings.")
    p_norm.add_argument("file", nargs="?", default="-", help="Input file or '-' for stdin.")

    p_stats = sub.add_parser("stats", help="Print line, word, and heading counts.")
    p_stats.add_argument("file", nargs="?", default="-", help="Input file or '-' for stdin.")

    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        content = _read_input(args.file)
    except (OSError, UnicodeDecodeError) as exc:
        print(f"notefmt: error reading input: {exc}", file=sys.stderr)
        return 1

    if args.command == "normalize":
        sys.stdout.write(normalize_note(content))
        return 0

    if args.command == "stats":
        counts = note_stats(content)
        print(
            f"lines={counts['lines']} words={counts['words']} headings={counts['headings']}"
        )
        return 0

    return 2


if __name__ == "__main__":
    raise SystemExit(main())
