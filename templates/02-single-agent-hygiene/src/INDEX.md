# INDEX

## NAME
src — zero-dependency Python 3 implementation of `notefmt`

## SYNOPSIS
```text
notefmt/__init__.py   Public exports
notefmt/core.py       Pure note normalization and heading extraction
notefmt/cli.py        CLI entrypoint adhering to specs/cli-exit-codes.md
```

## CONTRACT
- Implementation must conform to every rule in `../specs/`.
- Pure logic belongs in `core.py`; I/O and exit codes belong in `cli.py`.

## INVARIANTS
- Zero third-party imports (Python 3 stdlib only).
- `python3 -m unittest` passes from the template root.

## SEE ALSO
- `../INDEX.md`
- `../specs/note-normalization.md`
- `../specs/cli-exit-codes.md`
