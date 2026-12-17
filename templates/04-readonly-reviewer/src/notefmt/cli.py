"""Standard-library CLI entrypoint for notefmt."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from .core import derive_export_name, normalize_note, note_stats


def _read_input(path_arg: str | None) -> str:
    if path_arg is None or path_arg == "-":
        return sys.stdin.read()
    return Path(path_arg).read_text(encoding="utf-8")


def _export_note(content: str, out_dir: Path) -> Path:
    stem = derive_export_name(content)
    target = out_dir / f"{stem}.md"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(normalize_note(content), encoding="utf-8")
    return target


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="notefmt",
        description="Normalize Markdown notes, report stats, or export normalized copies.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    p_norm = sub.add_parser("normalize", help="Normalize whitespace and line endings.")
    p_norm.add_argument("file", nargs="?", default="-", help="Input file or '-' for stdin.")

    p_stats = sub.add_parser("stats", help="Print line, word, and heading counts.")
    p_stats.add_argument("file", nargs="?", default="-", help="Input file or '-' for stdin.")

    p_export = sub.add_parser("export", help="Write normalized note to an output directory.")
    p_export.add_argument("--out-dir", required=True, help="Destination directory.")
    p_export.add_argument("file", nargs="?", default="-", help="Input file or '-' for stdin.")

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

    if args.command == "export":
        written = _export_note(content, Path(args.out_dir))
        print(written)
        return 0

    return 2


if __name__ == "__main__":
    raise SystemExit(main())
