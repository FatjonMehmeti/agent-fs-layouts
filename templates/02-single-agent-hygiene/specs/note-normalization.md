# Spec: Note Normalization

## Scope
Defines deterministic normalization rules implemented in `src/notefmt/core.py`.

## Rules
1. **Line endings:** Convert `\r\n` and bare `\r` to `\n`.
2. **Trailing whitespace:** Strip trailing spaces and horizontal tabs (`" \t"`) from every line.
3. **Blank line collapsing:** Any sequence of two or more consecutive empty lines collapses to a single empty line.
4. **EOF newline:** Non-empty normalized output ends with exactly one `\n`. Empty or whitespace-only input returns `""`.
5. **Heading extraction:** ATX headings (`#` through `######` followed by space/tab) inside fenced code blocks (` ``` ` or `~~~`) MUST be ignored.

## Verification
```bash
python3 -m unittest -v
```
