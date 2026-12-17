# Spec: CLI Exit Codes

## Scope
Defines exit status codes and stream usage for `src/notefmt/cli.py`.

## Contract
- `0`: Command succeeded; primary output written to `stdout` only.
- `1`: Runtime I/O error (missing file, unreadable path, invalid UTF-8); diagnostic prefixed with `notefmt:` written to `stderr`.
- `2`: Invalid CLI arguments or unknown subcommand (standard `argparse` behavior).

## Invariants
- Normal output never mixes diagnostics into `stdout`.
- Passing `-` or omitting the file argument reads from `stdin`.
