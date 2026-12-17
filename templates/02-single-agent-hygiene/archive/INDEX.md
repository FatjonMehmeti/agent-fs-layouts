# INDEX

## NAME
archive — cold storage for superseded specs and historical design notes

## SYNOPSIS
```text
YYYY-MM-DD-<name>.md   Deprecated records retained only for historical lookup
```

## CONTRACT
- Agents skip this directory during routine tasks unless explicitly asked for historical context.
- Files move here from `../specs/` or `../scratch/` with a deprecation banner at the top.

## INVARIANTS
- Filenames start with the archival date (`YYYY-MM-DD-`).
- Active code and tests never import or depend on anything under `archive/`.

## SEE ALSO
- `../HYGIENE.md`
- `../specs/INDEX.md`
- `../scratch/INDEX.md`
