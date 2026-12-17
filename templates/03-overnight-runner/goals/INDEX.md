# INDEX

## NAME
goals — read-only input directives for unattended overnight runs

## SYNOPSIS
```text
001-audit-edge-cases.md   Active overnight verification and patch-proposal goal
```

## CONTRACT
- Authored by humans before launching the `runner` sandbox; mounted strictly read-only at runtime.
- Each goal specifies explicit inputs, time/step budget, and required run artifacts.

## INVARIANTS
- `runner` has no write permission in `goals/`.
- Goals never instruct the runner to push to git remotes or mutate `src/` outside a worktree.

## SEE ALSO
- `../INDEX.md`
- `../runs/INDEX.md`
- `../handoff/LATEST.md`
