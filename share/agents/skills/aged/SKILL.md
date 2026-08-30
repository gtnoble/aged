---
name: aged
description: "MANDATORY: Load this skill before every use of the aged command or before editing files with aged. It is the reference for aged's CLI syntax, stdin delimiter protocol, four-tier matching, atomic writes, and safety constraints. Use it whenever a task involves aged, aged edits, string replacement, fuzzy matching, or applying search/replace edits. Do not invoke aged until this skill has been loaded. Keywords: aged, edit, string replacement, diff, patch, fuzzy match, similarity match, whitespace match, agent editor, file edit, apply edit."
---


# aged — Agent File Editor

`aged` is a command-line tool that performs string-replacement edits on files
using the same four-tier matching algorithm as vscode-copilot-chat's
`editFileToolUtils.tsx`.  It is designed for LLM coding agents that need to
apply edits where the exact whitespace or formatting may have drifted.

`aged` is a one-shot Unix filter: each invocation
reads the file, finds and replaces the search string, writes the file, emits a
unified diff to stdout, and exits.

---

## Invocation

### ARGV mode

```
aged <file> <old_str> <new_str>
```

ARGV mode requires exactly three operands: `<file>`, `<old_str>`, and
`<new_str>`. Extra operands are rejected.

### Stdin delimiter mode

```
aged -d <DELIM> <file>
```

`old_str` and `new_str` are read from stdin, separated by a line that matches
`<DELIM>` exactly after stripping trailing spaces and tabs. Exactly one
matching delimiter line is permitted. All lines before it constitute
`old_str`; all lines after it constitute `new_str`. A second matching
delimiter line is an error.

Use delimiter mode through the shell tool's `stdin` parameter. Do not use shell
pipelines for multiline content:

```
shell(command="aged -d '---' file.txt",
      stdin="old content here\n---\nnew content here\n")
```

---

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Edit applied successfully; unified diff emitted to stdout |
| 1 | Error: no match, multiple matches, file not found, permission denied, binary file, file too large, empty old_str, missing or multiple delimiter lines in stdin, wrong argument count, no effective change, or symbolic-link path |

All errors are reported to stderr prefixed with `error:`.

---

## Four-Tier Matching Algorithm

The engine tries four strategies in order.  Each tier falls through to the next
on zero matches.  All tiers stop on the first success or on a
**multiple-match error** (exit 1).

| Tier | Strategy | What it does |
|------|----------|--------------|
| 1 — Exact | Literal substring search | Matches `old_str` as a literal byte sequence anywhere in the file |
| 2 — Whitespace | Line-split + trailing-ws trim | Splits both file and `old_str` into lines, trims trailing spaces/tabs from each line, slides the trimmed needle over the trimmed haystack.  Leading whitespace is preserved |
| 3 — Fuzzy | Per-line regex | Constructs a regex where each line of `old_str` is matched literally but trailing `[ \t]*` is optional; newline sequences are `\r?\n`.  Only matches if exactly one hit is found |
| 4 — Similarity | Sliding-window Levenshtein | If `old_str` ≤ 1000 Unicode code points, ≤ 20 lines, and file ≤ 1000 lines: computes per-line similarity over a sliding window. If average > 95%, replaces the best-matching window. The diff includes a `## Similarity match (XX% similar)` note. |

### When each tier triggers

- **Tier 1 (exact)** always runs first.  If the agent's search string matches
  the file literally, the edit succeeds immediately.
- **Tier 2 (whitespace)** handles the common case where trailing whitespace
  differs between the search string and the file.  This is the #1 reason exact
  matches fail in practice — editors strip trailing spaces or convert tabs.
- **Tier 3 (fuzzy)** catches cases where whitespace within lines has changed
  or line endings differ (`\n` vs `\r\n`).
- **Tier 4 (similarity)** is the last resort for heavily modified text.
  It only activates for small files and short search strings.

**Important:** Multiple matches cause exit 1 in every tier.  If you get a
multiple-match error, **narrow your `old_str`** to be more specific — include
more surrounding context lines to disambiguate.

---

## Output

On success, stdout receives a unified diff of the change:

```
--- /path/to/file.txt
+++ /path/to/file.txt
@@ -3,4 +3,4 @@ context line
 context line
-old line
+new line
 context line
 context line
```

The diff is **line-oriented** for a single contiguous edit.  Identical leading
and trailing lines of `old_str` and `new_str` are excluded; only the changed
interior is shown with 3 lines of context by default.

For similarity matches, the note is emitted between the `---`/`+++` file
headers and the hunk:
```
--- file.txt
+++ file.txt
## Similarity match (97% similar). Verify the replacement.
@@ ...
```

---

## Constraints and Validation

| Constraint | Limit | Error on violation |
|------------|-------|--------------------|
| File size | ≤ 10 MiB (10,485,760 bytes) | `error: file too large` |
| Binary files | No NUL bytes in first 8000 chars | `error: binary file` |
| Empty old_str | Rejected for non-empty files; inserts into empty files | `error: empty old_str` |
| File must exist | — | `error: file not found` |
| Permission | Must be readable and writable | `error: permission denied` |
| Symbolic link | Path is rejected without changing the link or target | `error: symbolic links are not supported` |

**No backup file is created.** The complete result is written to a
same-directory temporary file and atomically renamed over the target. Original
mode bits are preserved; symbolic-link paths are rejected. If you need a
backup, copy the file before the edit or use version control.

---

## End-of-Line Handling

`aged` detects the file's prevailing end-of-line convention:

- If any CRLF (`\r\n`) is found in the first 4096 characters, the file is
  treated as CRLF
- Otherwise, LF (`\n`) is used
- Empty files default to LF

`old_str` and `new_str` are **normalised** to match the file's EOL convention
before comparison.  You do not need to worry about whether your strings use
`\n` or `\r\n` — `aged` handles the conversion automatically.

---

## When to Use aged vs hed vs other tools

| Tool | Use when |
|------|----------|
| `aged` | You have a `search/replace` pair from a code-generation step and the search text might not match exactly due to whitespace or formatting drift — **aged's multi-tier matching finds the closest match.** |
| `hed` | You know the exact location of the change (by hash, regex address, or unique literal text) and want precise, single-line control |
| `sed` | You are doing bulk pattern-based transformations across many lines |
| `patch` | You have a unified diff file to apply |

**Use aged when applying an edit produced by another LLM step** — this is its
primary purpose.  The search string might be slightly stale (different
whitespace, different line endings, minor formatting changes), and aged's
four-tier matching will find it anyway.

**Use aged when the search text is a multi-line block** — aged handles
multi-line search and replacement directly.  No need to split into
per-line operations.

---

## Integration Pattern for Agent Tool Calls

### Basic ARGV invocation

The command must contain exactly three operands:

```
shell(command="aged <file> <old_str> <new_str>")
```

Do not add an `edit` subcommand.  Extra operands are rejected.

But for multi-line strings, use the delimiter mode:

```
shell(command="aged -d '---' src/file.adb",
      stdin="procedure Old_Name is\nbegin\n   null;\nend Old_Name;\n---\nprocedure New_Name is\nbegin\n   null;\nend New_Name;\n")
```

### Check exit code and output

- Exit 0 → edit succeeded, diff is on stdout
- Exit 1 → error message on stderr; read it to diagnose
- For similarity matches, verify the `## Similarity match` note in stdout and
  inspect the diff carefully — the match may not be what you intended

---

## Common Pitfalls

### Multiple matches

`aged` exits with error on **any** multiple match.  If your `old_str` is too
short or generic (e.g. just `end;` in Ada, `}` in C, a single short line), it
will match multiple locations and fail.  **Solution:** include more surrounding
context lines in `old_str` to make the match unique.

### No match at all

All four tiers failed.  This can happen when:
- The file doesn't contain anything resembling `old_str`
- The file has been modified beyond what similarity matching can detect (< 95%)
- `old_str` is too long for tier 4 (over 1000 Unicode code points or 20
  lines) and shorter tiers all failed

**Solution:** re-read the file with `cat` or `hgrep` to get current content,
then construct a fresh `old_str` from current text.

### Empty old_str

An empty `old_str` is rejected for non-empty files because it is ambiguous.
For an empty file, `aged file "" "new content"` inserts `new content`.

### File replacement safety

`aged` writes the complete result to an exclusive temporary file in the target
directory, copies the original mode bits, closes the file, and atomically
renames it over the target. The target is never deleted first. Failed writes
clean up the temporary file. Symbolic-link paths are rejected rather than
replaced. No backup file is created.

### Similarity match edge cases

Tier 4 strips identical leading and trailing lines before comparing, then
splices the replacement using byte offsets.  The implementation preserves line
boundaries, but similarity edits are inherently approximate; inspect the diff
carefully.

### Aged is not an editor

`aged` does one thing: find `old_str` (with some flexibility) and replace it
with `new_str`.  It cannot apply multiple edits in one invocation, operate on
line ranges, or do pattern-based transformations.  For those, use `hed` or
`sed`.
