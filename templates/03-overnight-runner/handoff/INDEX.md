# INDEX

## NAME
handoff — single morning-brief entry point summarizing the latest run

## SYNOPSIS
```text
LATEST.md   Concise human-readable status, findings, and next command
```

## CONTRACT
- Overwritten atomically at the end of each overnight run (`mv LATEST.md.tmp LATEST.md`).
- Humans read `LATEST.md` first each morning instead of digging through raw logs.

## INVARIANTS
- Only `INDEX.md` and `LATEST.md` live in `handoff/` (no historical copies; history lives in `../runs/`).
- `LATEST.md` stays concise (<60 lines) and always cites its source `runs/YYYY-MM-DD-HHMM/` directory.

## SEE ALSO
- `../INDEX.md`
- `../runs/INDEX.md`
- `LATEST.md`
