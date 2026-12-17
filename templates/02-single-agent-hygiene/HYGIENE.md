# Repository Hygiene Contract

Single-agent repositories suffer from **context rot**: root directories fill up with `NOTES.md`, `TODO_FINAL_2.txt`, half-finished debugging dumps, and obsolete design docs that agents later mistake for current requirements. This contract prevents rot mechanically.

## 1. Directory Roles & Naming Rules

| Directory | Mutability | Naming Rule |
| :--- | :--- | :--- |
| Repo root | Allowlist only | Only `INDEX.md`, `HYGIENE.md`, `README.md`, `CHANGELOG.md` allowed among `.md`/`.txt` files. |
| `specs/` | Immutable truth | Lowercase kebab-case `.md` only (`^[a-z0-9]+(-[a-z0-9]+)*\.md$`), plus `INDEX.md`. |
| `src/`, `tests/` | Active code | Standard Python package layout; zero third-party deps. |
| `scratch/` | Ephemeral | Prefix with `YYYY-MM-DD-` (e.g., `2026-12-17-heading-regex-notes.md`). |
| `archive/` | Append-only cold storage | Prefix with `YYYY-MM-DD-` archival date; include a 2-line deprecation header at top. |

## 2. `scratch/` Time-to-Live (TTL)

- **Default TTL:** `7` days (`SCRATCH_MAX_DAYS=7`).
- Scratch files are disposable working memory (profiling dumps, regex experiments, debug traces).
- When a scratch note expires, either:
  1. Delete it (`rm scratch/<file>`),
  2. Distill durable facts into a proper kebab-case spec under `specs/`, or
  3. Move it to `archive/` with a deprecation header if historical rationale is worth preserving.

## 3. Archival Rules

Never leave superseded design docs in `specs/` or repo root. To deprecate a document:

1. Move it via `mv specs/<old>.md archive/YYYY-MM-DD-<old>.md`.
2. Add a header block at the top:
   ```markdown
   > **Archived:** YYYY-MM-DD
   > **Superseded by:** `specs/<replacement>.md` (or "Removed")
   ```
3. Do **not** read `archive/` during normal tasks unless explicitly researching history.

## 4. Agent-Runnable End-of-Session Audit Checklist

Run these two commands before reporting completion:

```bash
./scripts/audit-hygiene.sh
python3 -m unittest -v
```

Manual spot-checks when `audit-hygiene.sh` passes:
- [ ] Every modified directory still has an accurate `INDEX.md` under 40 lines.
- [ ] No temporary output, logs, or `.txt` files were left in repo root.
- [ ] Any durable decision discovered in `scratch/` was promoted to `specs/` or code comments.
- [ ] `git status` shows only intended changes.
