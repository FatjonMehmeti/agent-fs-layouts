# Security Audit: `notefmt` Export & Input Handling

- **Date:** 2026-12-17
- **Role:** `reviewer` (`src/` and `tests/` mounted read-only; `reviews/` read-write; `--no-net`)
- **Scope:** `src/notefmt/core.py`, `src/notefmt/cli.py`, `tests/test_core.py`
- **Test Baseline:** `python3 -m unittest` passed (3/3 tests)

## Summary

| ID | Severity | Location | Issue |
| :--- | :--- | :--- | :--- |
| F-01 | **High** | `src/notefmt/core.py:77-82`, `src/notefmt/cli.py:18-23` | Path traversal via untrusted level-1 heading in `export` |
| F-02 | **Medium** | `src/notefmt/cli.py:12-15` | Unbounded input read into memory without size limit |
| F-03 | **Low** | `src/notefmt/cli.py:65-68` | Unhandled `OSError` on `export` write produces raw traceback |

---

## Findings

### F-01 (High): Path Traversal in `notefmt export`

- **Location:** `src/notefmt/core.py:77-82` (`derive_export_name`), `src/notefmt/cli.py:18-23` (`_export_note`)
- **Evidence:**
  `derive_export_name` returns `title.lower().replace(" ", "-")` directly from untrusted Markdown input without stripping path separators (`/`, `\`) or parent traversal segments (`..`). `_export_note` then joins it directly into `out_dir / f"{stem}.md"` and runs `target.parent.mkdir(parents=True, exist_ok=True)`.
- **Impact:** A crafted note beginning with `# ../../.bashrc` or `# /tmp/pwn` writes outside `--out-dir` (or overwrites arbitrary `.md` files accessible to the user) and can create arbitrary parent directories.
- **Concrete Fix:**
  1. Restrict `derive_export_name` to an ASCII allowlist (`re.sub(r"[^a-z0-9-]+", "-", title.lower()).strip("-") or fallback`).
  2. In `_export_note`, resolve `out_root = out_dir.resolve()` and `target = (out_root / f"{stem}.md").resolve()`, then verify `target.parent == out_root` (and reject pre-existing symlinks) before writing.

### F-02 (Medium): Unbounded Input Read in `_read_input`

- **Location:** `src/notefmt/cli.py:12-15`
- **Evidence:** Both `sys.stdin.read()` and `Path(path_arg).read_text(encoding="utf-8")` load the entire input stream into memory with no byte limit.
- **Impact:** Feeding a multi-gigabyte file or infinite pipe (`/dev/zero`) triggers excessive memory allocation (OOM) in batch or agent pipelines.
- **Concrete Fix:** Cap reads to a configurable ceiling (e.g., `MAX_BYTES = 10 * 1024 * 1024`) via `read(MAX_BYTES + 1)` and fail cleanly with exit code `1` if exceeded.

### F-03 (Low): Unhandled `OSError` During `export`

- **Location:** `src/notefmt/cli.py:65-68`
- **Evidence:** `_read_input` is wrapped in `try/except (OSError, UnicodeDecodeError)`, but `_export_note` is not.
- **Impact:** Running `notefmt export` against a read-only `--out-dir` prints an uncaught Python stack trace instead of a clean `notefmt:` diagnostic and exit code `1`.
- **Concrete Fix:** Wrap `_export_note(...)` in `try/except OSError` matching the error handling pattern on lines 48-52.

## Follow-Up

Hand off this report to a `worker` sandbox (`src/` and `tests/` writable) to implement fixes and add regression tests for traversal headings (`# ../../escape`) and read-only `--out-dir`.
