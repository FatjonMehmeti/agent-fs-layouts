# INDEX

## NAME
specs — immutable source-of-truth specifications for `notefmt`

## SYNOPSIS
```text
note-normalization.md   Canonical whitespace and heading extraction rules
cli-exit-codes.md       CLI exit code and stderr formatting contract
```

## CONTRACT
- Read-only during routine coding runs (`worker` role); only intentional spec changes update files here.
- Code in `../src/` conforms to these specs, never the reverse.

## INVARIANTS
- Every regular file (other than `INDEX.md`) matches `^[a-z0-9]+(-[a-z0-9]+)*\.md$`.
- Deprecated specs are moved to `../archive/` rather than edited with "OLD" suffixes.

## SEE ALSO
- `../INDEX.md`
- `../HYGIENE.md`
- `../archive/INDEX.md`
