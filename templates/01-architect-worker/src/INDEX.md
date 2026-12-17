# INDEX

## NAME
src — zero-dependency Python 3 implementation of `notefmt`

## SYNOPSIS
```text
notefmt/__init__.py   Public package exports
notefmt/core.py       Pure note normalization and heading extraction logic
notefmt/cli.py        Standard-library argparse CLI entrypoint
```

## CONTRACT
- Writable only by the `worker` role; `architect` reads this tree to write accurate specs.
- Pure text transformation logic lives in `core.py`; I/O and argv parsing live in `cli.py`.

## INVARIANTS
- Uses Python 3 standard library imports exclusively (zero third-party packages).
- Every public function in `core.py` has unit test coverage in `../tests/test_core.py`.
- No writes to disk unless explicitly invoked via a documented output flag.

## SEE ALSO
- `../INDEX.md`
- `../plan/INDEX.md`
- `../tests/test_core.py`
