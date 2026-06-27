---
name: aged
description: "Reference for aged, the agent editor CLI tool. Performs string-replacement edits on files using a four-tier matching algorithm (exact, whitespace-flexible, fuzzy-regex, similarity). Designed for LLM coding agents to edit files when the exact byte sequence may not match due to whitespace drift or minor formatting changes. Load when using the aged command to apply edits that the vscode-copilot-chat editFileToolUtils algorithm would accept. Keywords: aged, edit, string replacement, diff, patch, fuzzy match, similarity match, whitespace match, agent editor, file edit, apply edit."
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

All three positional arguments are required.  `old_str` and `new_str` are
passed directly on the command line.

### Stdin delimiter mode

```
aged -d <DELIM> <file>
```

`old_str` and `new_str` are read from stdin, separated by a line that matches
`<DELIM>` exactly (after stripping trailing whitespace from that line).  All
lines up to the delimiter constitute `old_str`; all remaining lines constitute
`new_str`.

Use the delimiter mode through the `stdin` parameter of the shell tool — never
via heredocs or `printf` pipelines, which mangle backslash and newline
interpretation:

```
shell(command="aged -d '---' file.txt",
      stdin="old content here\n---\nnew content here\n")
```

---

## Exit Codes

| Code | Meaning |
|------|---------|
| 0 | Edit applied successfully; unified diff emitted to stdout |
| 1 | Error: no match, multiple matches, file not found, permission denied, binary file, file too large, empty old_str, missing delimiter in stdin, wrong argument count |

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
| 4 — Similarity | Sliding-window Levenshtein | If `old_str` ≤ 1000 chars, ≤ 20 lines, and file ≤ 1000 lines: computes per-line similarity over a sliding window.  If average ≥ 95%, replaces the best-matching window.  Diff output prefixed with `## Similarity match (XX% similar)` |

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
--- a/file.txt
+++ b/file.txt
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

For similarity matches (tier 4), a note precedes the diff header:
```
## Similarity match (96.2% similar)
```

---

## Constraints and Validation

| Constraint | Limit | Error on violation |
|------------|-------|--------------------|
| File size | ≤ 10 MiB (10,485,760 bytes) | `error: file too large` |
| Binary files | No NUL bytes in first 8000 chars | `error: binary file` |
| Empty old_str | Must be non-empty (or file empty) | `error: empty old_str` |
| File must exist | — | `error: file not found` |
| Permission | Must be readable and writable | `error: permission denied` |

**No backup file is created.**  `aged` writes the modified content directly
to the file.  If you need a backup, copy the file before the edit or use
version control.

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

```
shell(command="aged src/file.adb",
      stdin="")
```

ARGS: `src/file.adb`, `old_str`, `new_str` are three separate positional
arguments to the `shell` command, or all could be concatenated in `command`.

Actually, the standard pattern is:

```
shell(command="aged <file> <old_str> <new_str>")
```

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
- `old_str` is too long for tier 4 (over 1000 chars or 20 lines) and shorter
  tiers all failed

**Solution:** re-read the file with `cat` or `hgrep` to get current content,
then construct a fresh `old_str` from current text.

### Empty old_str

An empty `old_str` is ambiguous — it matches at every position.  `aged` rejects
it (exit 1).  If you intend to insert text at the beginning or end of a
non-empty file, include a line of context: use `aged file "first line\n" "insertion\nfirst line\n"`.

### File rewrites are not atomic

`aged` writes directly to the file.  If the process is interrupted mid-write,
the file may be truncated.  Run within version control so you can recover.

### Similarity match edge cases

Tier 4 strips identical leading and trailing lines before comparing.  If the
search text shares only its middle content with the file, the splice may produce
an unexpected result.  Always inspect the diff carefully for similarity matches.

### Aged is not an editor

`aged` does one thing: find `old_str` (with some flexibility) and replace it
with `new_str`.  It cannot apply multiple edits in one invocation, operate on
line ranges, or do pattern-based transformations.  For those, use `hed` or
`sed`.
