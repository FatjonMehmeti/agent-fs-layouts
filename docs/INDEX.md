# INDEX

## NAME
docs — normative specifications and security analysis for agent-fs-layouts

## SYNOPSIS
```text
MAN-PAGE-SPEC.md   Format and length contract for folder-level INDEX.md files
THREAT-MODEL.md    Honest boundaries, bypass vectors, and defense-in-depth limits
```

## CONTRACT
- Defines repository-wide conventions referenced by templates, wrappers, and audit scripts.
- Keeps security claims scoped to what OS primitives actually enforce.

## INVARIANTS
- Every rule in `MAN-PAGE-SPEC.md` is verifiable mechanically (line count and required headings).
- `THREAT-MODEL.md` documents known escape paths rather than hiding them.
- No speculative roadmap items or marketing copy.

## SEE ALSO
- `../INDEX.md`
- `../README.md`
- `../templates/02-single-agent-hygiene/scripts/audit-hygiene.sh`
