# INDEX

## NAME
templates — four populated reference project layouts for agent workflows

## SYNOPSIS
```text
01-architect-worker/       Two-role spec queue (drafts/ -> ready/ -> done/) + code/tests
02-single-agent-hygiene/   Immutable specs/, ephemeral scratch/, archive/, hygiene audit
03-overnight-runner/       Read-only goals/, append-only runs/, single handoff/LATEST.md
04-readonly-reviewer/      Read-only src/ and tests/, writable reviews/ findings only
```

## CONTRACT
- Each template is a self-contained project using a zero-dependency Python 3 CLI (`notefmt`).
- Copy a template directory into a fresh git repository to adopt its layout and role contract.

## INVARIANTS
- No empty placeholder directories; every folder contains realistic working files.
- Every template with `src/` and `tests/` passes `python3 -m unittest` from the template root.
- Every `INDEX.md` inside `templates/` conforms to `docs/MAN-PAGE-SPEC.md` (<40 lines).

## SEE ALSO
- `../INDEX.md`
- `../docs/MAN-PAGE-SPEC.md`
- `../wrappers/INDEX.md`
