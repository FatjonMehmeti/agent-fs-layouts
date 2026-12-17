# INDEX

## NAME
src — zero-dependency `notefmt` package under read-only security review

## SYNOPSIS
```text
notefmt/__init__.py   Public package exports
notefmt/core.py       Note normalization, heading extraction, and export naming
notefmt/cli.py        CLI entrypoint with normalize, stats, and export subcommands
```

## CONTRACT
- Mounted read-only for the `reviewer` role; edits fail at the OS boundary (`EROFS` / `EPERM`).
- Reviewers inspect files and run `python3 -m unittest` without mutating source or bytecode.

## INVARIANTS
- Zero third-party imports (Python 3 stdlib only).
- `python3 -m unittest` passes from the template root.

## SEE ALSO
- `../INDEX.md`
- `../reviews/INDEX.md`
- `../reviews/2026-12-17-security-audit.md`
