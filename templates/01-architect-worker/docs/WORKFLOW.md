# Architect-Worker Handoff Workflow

This template borrows the POSIX `maildir` queue pattern (`tmp/ -> new/ -> cur/`) and adapts it for LLM specification handoff:

```text
plan/drafts/  --(atomic mv by architect)-->  plan/ready/  --(mv after verify)-->  plan/done/
```

## Why `mv` Works as a Lock-Free Queue

On POSIX filesystems, moving a file within the same mounted directory tree executes `rename(2)`, which is atomic. Because `architect` mounts `plan/` as a single read-write bind mount:

1. `architect` drafts and edits `plan/drafts/001-add-slug-flag.md` freely.
2. Only when Acceptance Criteria and Verification Commands are complete does `architect` run:
   ```bash
   mv plan/drafts/001-add-slug-flag.md plan/ready/001-add-slug-flag.md
   ```
3. A `worker` polling `plan/ready/` never observes a partially written spec.

## OS-Enforced Role Split

| Role | Writable Mounts | Read-Only |
| :--- | :--- | :--- |
| `architect` | `plan/`, `docs/` | `src/`, `tests/`, `.git/` |
| `worker` | `src/`, `tests/` | `plan/`, `docs/`, `.git/` |

- The `architect` cannot drift into editing production code.
- The `worker` cannot weaken acceptance criteria in `plan/ready/` or plant hooks in `.git/hooks/`.
- Once `worker` completes a spec and `python3 -m unittest` passes, a human (or orchestrator outside the worker sandbox) reviews `git diff` and moves the spec from `plan/ready/` to `plan/done/`.
