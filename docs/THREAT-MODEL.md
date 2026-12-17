# Threat Model & Security Boundaries

OS-level filesystem sandboxes solve a specific, high-value class of agent failures: **accidental lane-drift and prompt-induced writes outside an agent's designated directories**. They are **not** a complete containment boundary against a hostile agent or malicious code execution on your host.

This document maps what the wrappers in `wrappers/` enforce, where the sharp edges are, and what additional controls are required.

---

## 1. What OS Read/Write Boundaries Actually Guarantee

When an agent process runs inside `wrappers/linux/run-bwrap.sh`, `wrappers/macos/run-seatbelt.sh`, or `wrappers/docker/run-docker.sh`:

- **Mandatory write containment inside the workspace:** Writes to read-only directories fail in the kernel (`EROFS` or `EPERM`), regardless of what the LLM prompt says or whether prompt injection overrides system instructions.
- **Role isolation:** An `architect` cannot edit `src/`, a `worker` cannot rewrite `plan/` or `.git/`, and a `reviewer` can only write inside `reviews/`.
- **Blast-radius reduction:** A runaway shell command (`rm -rf`, bad `sed -i`, misdirected redirect) cannot corrupt read-only lanes or repository metadata.

What they do **not** guarantee by themselves:
- Confidentiality of files the agent is allowed to read (any readable file can be leaked if network egress is permitted).
- Safety of executing agent-written code later outside the sandbox.
- Protection if the agent runtime invokes file-editing tools outside the sandbox wrapper.

---

## 2. `.git/` as a Privilege Escalation Surface

Giving an agent write access to `.git/` is equivalent to giving it arbitrary code execution on the host the next time a human or CI job runs `git`.

Concrete abuse paths inside `.git/`:
- **Git hooks (`.git/hooks/pre-commit`, `post-checkout`, `post-merge`):** Writing an executable hook triggers arbitrary shell execution during the human's next `git commit` or `git checkout`.
- **Repository config (`.git/config`):** Setting `core.fsmonitor`, `core.sshCommand`, `core.pager`, `diff.external`, or `credential.helper` executes arbitrary commands even on read-only commands like `git status` or `git diff`.
- **Ref tampering (`.git/HEAD`, `.git/refs/`, `.git/packed-refs`):** Silently rewriting history, detaching `HEAD`, or repointing protected branches.

### Mitigations in this repo
1. All three wrappers bind the workspace root read-only and explicitly re-enforce read-only access on `.git` (whether `.git` is a directory or a worktree pointer file).
2. `wrappers/git/setup-worker-worktree.sh` checks out a dedicated worker branch in a separate directory outside the primary repo tree so the worker never even operates in the main working copy.
3. **Important nuance on worktrees:** In a `git worktree`, `<worktree>/.git` is a plain text file containing `gitdir: /path/to/main/.git/worktrees/<name>`. Because `run-bwrap.sh` mounts `/` read-only and `run-docker.sh` only bind-mounts `<worktree>` into `/workspace`, the target `gitdir` in the main repository is unreachable or read-only from inside the sandbox. On macOS `sandbox-exec`, the primary repository is outside `(allow file-write* ...)` unless you explicitly allow writes there—never point a Seatbelt writable path at a parent directory containing the main repository.

---

## 3. Indirect Code Execution via Build, Lint, and Test Configs

A `worker` role needs write access to `src/` and `tests/`. That is enough to achieve host code execution **later**, when an unsandboxed human, editor, or CI job evaluates those files:

- **Test runners:** Writing code in `tests/test_*.py`, `conftest.py`, or `src/__init__.py` executes when you run `python3 -m unittest` or `pytest`.
- **Build & task configs:** If you grant write access to `Makefile`, `pyproject.toml`, `setup.py`, `package.json`, `.vscode/settings.json`, or linter configs (`.ruff.toml`, `eslint.config.js`), an agent can plant build hooks or plugin paths that run on editor open or `make test`.
- **Takeaway:** Never put `Makefile`, CI workflows (`.github/workflows/`), or editor config in a worker's writable lane. Review diffs before running tests outside a sandbox, or run verification commands inside the sandbox wrapper itself (with `--no-net`).

---

## 4. Tool-Boundary Bypass: Shell Sandbox vs. Native File Tools & MCP

A very common deployment mistake is wrapping **only** the agent's bash/shell tool inside `bwrap` or Docker while leaving the agent harness's native tools outside it:

```text
UNSAFE:
  Agent Harness (unsandboxed)
   ├── bash tool  ──▶ run-bwrap.sh (sandboxed)
   ├── edit_file  ──▶ writes directly to host filesystem!   <-- BYPASS
   └── MCP server ──▶ runs outside sandbox with host creds! <-- BYPASS

SAFE:
  run-bwrap.sh / run-docker.sh / run-seatbelt.sh
   └── Agent Harness + all file tools + local MCP servers
```

If an agent can call a native `write_file` tool or a filesystem MCP server running in the unsandboxed parent process, sandboxing its shell provides zero write containment. **Wrap the entire agent process** (or ensure every single mutating tool executor runs inside the same role sandbox).

---

## 5. Network Egress & Data Exfiltration

Read-only filesystem access is **not** read denial. An agent that can read your source tree, `.env` files, or `$HOME/.ssh` (on hosts where `/` is mounted read-only) can exfiltrate anything it can read over HTTP, HTTPS, or DNS if outbound networking is enabled.

### Mitigations
- Pass `--no-net` to `run-bwrap.sh`, `run-seatbelt.sh`, or `run-docker.sh` whenever the wrapped command does not need network access (tests, linters, local models, verification scripts).
- When wrapping a cloud-API LLM CLI that requires outbound HTTPS, prefer a container or proxy-restricted egress environment that only permits the model API endpoint, and avoid mounting `$HOME` credentials (`~/.ssh`, `~/.aws`, `~/.config`) into the sandbox.
- Note that `run-bwrap.sh` mounts `/` read-only for zero-dependency portability across Linux distros, which means host-readable files under `$HOME` remain readable unless hidden with `--tmpfs "$HOME"`. If handling sensitive host credentials, use `run-docker.sh` (which exposes **only** the workspace directory, never `$HOME`) or add `--tmpfs "$HOME"` to your `bwrap` invocation.

---

## 6. Backend-Specific Caveats

| Backend | Known Sharp Edges |
| :--- | :--- |
| **`bubblewrap` (`bwrap`)** | Requires unprivileged user namespaces (blocked on some hardened kernels or Ubuntu AppArmor profiles without a `bwrap` profile). Mounting `--ro-bind / /` leaves world-/user-readable host files readable unless `$HOME` is masked. |
| **macOS `sandbox-exec`** | Marked deprecated by Apple (though still present and functional on modern macOS). Uses `(allow default)` with workspace write-deny, so paths *outside* the workspace (like `/tmp` or `$HOME`) remain writable unless explicitly denied. Always resolve symlinks (`pwd -P`) because Seatbelt matches canonical `/private/...` kernel paths. |
| **Docker bind mounts** | Requires a running Docker daemon. Bind-mounted files follow UID/GID mapping; root inside a container can still cause ownership headaches if `--user` is omitted. On rootless or VM-backed Docker (Docker Desktop / Colima), bind mount performance and symlink resolution differ slightly from native Linux mounts. |

---

## 7. Defense-in-Depth Checklist

1. **Wrap the entire agent runtime**, not just its shell tool.
2. **Keep `.git` read-only** and run workers in isolated worktrees (`wrappers/git/setup-worker-worktree.sh`).
3. **Disable network egress (`--no-net`)** for all test/build/audit commands and local-model runs.
4. **Never add CI configs, `Makefile`, or `.git` via `--rw`.**
5. **Diff before executing:** Inspect `git diff` (or `runs/<ts>/proposed.patch`) before running agent-authored code or tests outside a sandbox.
6. **Pair OS boundaries with mechanical hygiene audits** (`audit-hygiene.sh`) so context rot and directory drift fail fast in CI.
