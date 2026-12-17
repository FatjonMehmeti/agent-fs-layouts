# INDEX

## NAME
demo — zero-LLM verification harness proving OS sandbox boundaries hold

## SYNOPSIS
```text
watch-it-fail.sh    Copies 01-architect-worker to /tmp and runs 4 isolation assertions
SAMPLE-OUTPUT.txt   Sanitized terminal transcript captured from a real verification run
```

## CONTRACT
- Runs end-to-end with no API keys, no LLM calls, and no modifications to the source repo.
- Auto-detects an available host backend (`bwrap`, `sandbox-exec`, or `docker`) or previews via `--dry-run`.

## INVARIANTS
- Always cleans up its temporary workspace on exit unless `--keep-tmp` is explicitly passed.
- Exits `0` only if all 4 read/write boundary assertions pass; exits non-zero on any leak.

## SEE ALSO
- `../INDEX.md`
- `../wrappers/INDEX.md`
- `../templates/01-architect-worker/INDEX.md`
