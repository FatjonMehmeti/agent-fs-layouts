# INDEX

## NAME
docs — workflow documentation for the architect-worker archetype

## SYNOPSIS
```text
WORKFLOW.md   Maildir-style queue lifecycle and OS sandbox role mapping
```

## CONTRACT
- Owned by the `architect` role; read-only for `worker` and `reviewer`.
- Documents human- and agent-visible handoff steps without duplicating `INDEX.md`.

## INVARIANTS
- Role paths documented here match `wrappers/linux/run-bwrap.sh` and sibling wrappers.
- Keep docs concise and tied to concrete files in this template.

## SEE ALSO
- `../INDEX.md`
- `../plan/INDEX.md`
- `WORKFLOW.md`
