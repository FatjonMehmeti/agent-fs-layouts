# Folder-Level `INDEX.md` Specification (`MAN-PAGE-SPEC`)

An `INDEX.md` is a directory's UNIX `man` page. It gives an LLM agent (or a human) everything needed to decide whether to enter a directory, what it may touch inside it, and which invariants must remain true—without reading every file in the tree.

## Why `INDEX.md` Exists

Context windows degrade when agents scan large directories or ingest bloated root `AGENTS.md` files containing rules for parts of the repository they are not touching. Putting a tiny, uniform contract in each directory enables **progressive disclosure**:

1. Read the repository root `INDEX.md` first.
2. Descend only into directories whose `CONTRACT` matches the current task.
3. Read that directory's `INDEX.md` before opening or editing files inside it.

## Required Format

Every `INDEX.md` MUST contain these five `##` headings in exact order and MUST stay **strictly under 40 lines** (`wc -l < INDEX.md` < 40).

```markdown
# INDEX

## NAME
<directory-name> — <one-line purpose>

## SYNOPSIS
```text
<subdir-or-file>   <role or lifecycle>
```

## CONTRACT
- <who reads/writes this directory and how it is used>
- <lifecycle or handoff rule, if applicable>

## INVARIANTS
- <mechanically checkable constraint 1>
- <mechanically checkable constraint 2>

## SEE ALSO
- `<relative/path/to/related/doc>`
```

### Section Rules

| Section | Purpose | Guideline |
| :--- | :--- | :--- |
| `NAME` | One-line identification | `<dir> — <crisp summary>`; fits on one line. |
| `SYNOPSIS` | Structural map | List immediate subdirectories or stable entry points, **not** every ephemeral file. |
| `CONTRACT` | Operational boundaries | State which agent role owns writes, which roles read, and how state transitions happen. |
| `INVARIANTS` | Hard rules | Only list rules that can be checked by a script, linter, or OS sandbox. |
| `SEE ALSO` | Pointers | 2–5 relative paths to sibling contracts, specs, or verification scripts. |

## Length Budget

- **Hard limit:** `< 40` lines (roughly one terminal screen / 150–250 tokens).
- If an `INDEX.md` exceeds 39 lines, it is doing too much: either move detailed prose into a dedicated document under `docs/` or split the directory into clearer sub-domains.

## Placement Rules

Place an `INDEX.md` in:
- The repository root.
- Every top-level domain directory (`plan/`, `specs/`, `src/`, `scratch/`, `archive/`, `runs/`, `handoff/`, `reviews/`, `docs/`).
- Any deeper directory with distinct ownership, lifecycle, or naming invariants.

Do **not** place `INDEX.md` inside generated build artifacts, cache directories, or trivial leaf packages that inherit their parent's contract unchanged.

## Good vs. Bad Examples

### Good (`plan/INDEX.md` — 25 lines)

```markdown
# INDEX

## NAME
plan — maildir-style atomic work queue between architect and worker

## SYNOPSIS
```text
drafts/   Work-in-progress specs owned by architect
ready/    Immutable queued specs ready for worker pickup
done/     Completed specs with verification notes
```

## CONTRACT
- `architect` authors specs in `drafts/` and promotes via atomic `mv drafts/<id>.md ready/<id>.md`.
- `worker` treats `plan/` as read-only; completion moves happen outside the worker sandbox.

## INVARIANTS
- Files use zero-padded sequence prefixes: `NNN-kebab-title.md`.
- No spec enters `ready/` without explicit acceptance criteria and verification commands.

## SEE ALSO
- `../INDEX.md`
- `../docs/WORKFLOW.md`
```

Why it works:
- Lists directory roles rather than volatile filenames, so it stays accurate as specs come and go.
- States exact role ownership and state transitions.
- Every invariant can be checked mechanically.

### Bad (`plan/INDEX.md` — vague, brittle, bloated)

```markdown
# Planning Folder

Welcome to the planning folder! This folder is where our team collaborates
on exciting new features and architectural enhancements for the CLI tool.

## Files
- `drafts/002-json-output.md` - John started this on Tuesday, still thinking about it
- `ready/001-add-slug-flag.md` - Please implement this carefully and write clean code!
- `done/000-init-cli.md` - Already shipped in sprint 1

## Guidelines
Please try to keep specs clear and make sure workers do not accidentally
modify specs while implementing features. Always follow best practices and
maintain high quality standards across the codebase.
```

Why it fails:
- Missing standardized sections, so agents cannot parse structure predictably.
- Hardcodes individual filenames that rot on the next commit.
- Relies on polite prose ("try to keep specs clear", "please do not modify") instead of concrete contracts and verifiable invariants.

## Mechanical Verification

You can verify compliance across any tree with POSIX tools:

```bash
find . -name INDEX.md -print0 | while IFS= read -r -d '' f; do
  lines=$(wc -l < "$f")
  if (( lines >= 40 )); then
    echo "FAIL: $f has $lines lines (must be < 40)"
    exit 1
  fi
  for sec in "## NAME" "## SYNOPSIS" "## CONTRACT" "## INVARIANTS" "## SEE ALSO"; do
    grep -Fxq "$sec" "$f" || { echo "FAIL: $f missing '$sec'"; exit 1; }
  done
done
```

See also `templates/02-single-agent-hygiene/scripts/audit-hygiene.sh` for a full repository hygiene audit script.
