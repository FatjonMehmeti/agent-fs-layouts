# INDEX

## NAME
src — zero-dependency Python 3 implementation of `notefmt` under overnight audit

## SYNOPSIS
```text
notefmt/__init__.py   Public package exports
notefmt/core.py       Note normalization and heading extraction helpers
notefmt/cli.py        Standard-library CLI entrypoint
```

## CONTRACT
- Mounted read-only for `runner` by default so unattended runs cannot corrupt source files.
- Changes proposed by `runner` land as patches in `../runs/YYYY-MM-DD-HHMM/proposed.patch`.

## INVARIANTS
- Zero third-party imports (Python 3 stdlib only).
- Human review precedes applying any generated patch to `src/`.

## SEE ALSO
- `../INDEX.md`
- `../goals/001-audit-edge-cases.md`
- `../handoff/LATEST.md`
