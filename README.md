# agent-fs-layouts

Zero-dependency reference layouts and OS-level process sandboxes for single- and multi-agent LLM workflows.

## Two Core Ideas

1. **Filesystem structure as zero-cost metadata and progressive disclosure.**
   Instead of stuffing giant rulebooks into a single prompt, encode lifecycle and ownership in directories (`drafts/ -> ready/ -> done/`, `specs/` vs. `scratch/` vs. `archive/`, `goals/` vs. `runs/` vs. `handoff/`) and place a short, uniform `man`-page style [`INDEX.md`](docs/MAN-PAGE-SPEC.md) (<40 lines) in every major folder. Agents read the root index first and descend only into directories relevant to their task.
2. **Kernel-enforced read/write boundaries replacing probabilistic prompt guardrails.**
   Telling an LLM *"please do not edit `src/`"* fails under context drift and prompt injection. Running the agent process inside `bubblewrap`, macOS `sandbox-exec`, or Docker bind mounts turns lane violations into deterministic OS errors (`Read-only file system` / `Operation not permitted`).

---

## Quickstart: Watch It Fail in < 30 Seconds

No LLM, no API keys, and no third-party packages required:

```bash
./demo/watch-it-fail.sh
```

The script copies `templates/01-architect-worker/` to a temporary directory, initializes a local git repo, auto-detects an available sandbox backend (`bwrap`, `sandbox-exec`, or `docker`), and proves four boundaries live:

1. `architect` **can** write to `plan/drafts/` and atomically `mv` to `plan/ready/`.
2. `architect` **fails** with a kernel read-only/permission error when writing to `src/`.
3. `worker` **can** write to `src/` and `tests/`.
4. `worker` **fails** when writing to `plan/` or `.git/hooks/`.

Need to inspect commands without a sandbox installed? Run:

```bash
./demo/watch-it-fail.sh --dry-run
```

See [`demo/SAMPLE-OUTPUT.txt`](demo/SAMPLE-OUTPUT.txt) for a real verified transcript.

---

## Workflow Templates (`templates/`)

Every template contains a working zero-dependency Python 3 stdlib CLI (`notefmt`) with real documents, specs, logs, or unit tests—no empty stubs.

| Template | Workflow Archetype | Writable Lanes (by Role) | Key Convention |
| :--- | :--- | :--- | :--- |
| [`01-architect-worker`](templates/01-architect-worker/) | Two-agent spec/code split | `architect`: `plan/`, `docs/`<br>`worker`: `src/`, `tests/` | `maildir`-style atomic `mv` queue (`drafts/` → `ready/` → `done/`) |
| [`02-single-agent-hygiene`](templates/02-single-agent-hygiene/) | Long-lived single-agent repo | `worker`: `src/`, `tests/`, `scratch/`<br>`architect`: `specs/` | Immutable `specs/`, TTL-enforced `scratch/`, mechanical [`audit-hygiene.sh`](templates/02-single-agent-hygiene/scripts/audit-hygiene.sh) |
| [`03-overnight-runner`](templates/03-overnight-runner/) | Unattended batch/nightly runs | `runner`: `runs/`, `handoff/` | Read-only `goals/`, append-only `runs/YYYY-MM-DD-HHMM/`, single morning brief `handoff/LATEST.md` |
| [`04-readonly-reviewer`](templates/04-readonly-reviewer/) | Isolated code/security audit | `reviewer`: `reviews/` only | Repo code & tests mounted read-only; structured findings written only under `reviews/` |

---

## Enforcement Backends (`wrappers/`)

All three launchers share the same CLI interface (`--role`, `--workspace`, optional `--rw`, `--no-net`, `--dry-run`) and keep `.git` read-only by default.

| Backend | Script | Platform | Isolation Mechanism | Requirements |
| :--- | :--- | :--- | :--- | :--- |
| **bubblewrap** | [`wrappers/linux/run-bwrap.sh`](wrappers/linux/run-bwrap.sh) | Linux | Mount/PID/IPC/UTS namespaces (`--ro-bind / /` + selective `--bind`) | `bwrap` + unprivileged userns |
| **Seatbelt** | [`wrappers/macos/run-seatbelt.sh`](wrappers/macos/run-seatbelt.sh) + [`profiles/`](wrappers/macos/profiles/) | macOS | `sandbox-exec` SBPL profiles (workspace deny-write + subpath allow) | Built-in `sandbox-exec` |
| **Docker** | [`wrappers/docker/run-docker.sh`](wrappers/docker/run-docker.sh) + [`docker-compose.yml`](wrappers/docker/docker-compose.yml) | Linux / macOS / WSL2 | Read-only rootfs + `:ro` workspace + selective `:rw` bind mounts | Running Docker daemon |

For multi-branch worker isolation, [`wrappers/git/setup-worker-worktree.sh`](wrappers/git/setup-worker-worktree.sh) provisions an isolated `git worktree` on a dedicated non-main branch outside the primary repository directory.

### Role Permission Matrix

| Role | Writable Directories (if present) | Always Read-Only |
| :--- | :--- | :--- |
| `architect` | `plan/`, `docs/`, `specs/` | `src/`, `tests/`, `.git`, `reviews/`, `goals/`, `runs/`, `handoff/` |
| `worker` | `src/`, `tests/`, `scratch/` | `plan/`, `specs/`, `docs/`, `.git`, `reviews/`, `goals/`, `runs/`, `handoff/` |
| `reviewer` | `reviews/` | Everything else, including `src/`, `tests/`, `.git` |
| `runner` | `runs/`, `handoff/`, `scratch/` | `goals/`, `src/`, `tests/`, `.git` (opt in via `--rw src` in a worktree) |

---

## Threat Model Summary

Filesystem sandboxes deterministically block out-of-lane writes, **not** every threat in an agent loop. Key sharp edges:

- **`.git/` privilege escalation:** Writable `.git/hooks/` or `.git/config` yields host code execution on the next human `git` command. All wrappers lock `.git` read-only by default.
- **Indirect code execution:** Code written inside a worker's allowed `src/` or `tests/` still runs if you execute tests or linters unsandboxed. Review diffs first or run tests with `--no-net` inside the sandbox.
- **Tool-boundary bypass:** Sandboxing only a bash tool is ineffective if native `edit_file` tools or MCP servers run outside the sandbox. Wrap the entire agent process.
- **Network egress:** Read-only code can still be exfiltrated unless network access is dropped (`--no-net`).

Read the full analysis in [`docs/THREAT-MODEL.md`](docs/THREAT-MODEL.md) and the directory contract specification in [`docs/MAN-PAGE-SPEC.md`](docs/MAN-PAGE-SPEC.md).

---

## Repository Layout

```text
.
├── INDEX.md
├── README.md
├── docs/
│   ├── INDEX.md
│   ├── MAN-PAGE-SPEC.md
│   └── THREAT-MODEL.md
├── templates/
│   ├── 01-architect-worker/
│   ├── 02-single-agent-hygiene/
│   ├── 03-overnight-runner/
│   └── 04-readonly-reviewer/
├── wrappers/
│   ├── INDEX.md
│   ├── linux/run-bwrap.sh
│   ├── macos/{run-seatbelt.sh,profiles/*.sb}
│   ├── docker/{run-docker.sh,docker-compose.yml}
│   └── git/setup-worker-worktree.sh
└── demo/
    ├── INDEX.md
    ├── watch-it-fail.sh
    └── SAMPLE-OUTPUT.txt
```
