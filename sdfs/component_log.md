# Component Development Log — aged

## Build 1 — 2026-06-27

### Files authored

| File | Purpose |
|---|---|
| `src/aged.adb` | Main dispatcher |
| `src/aged_edit.ads` / `.adb` | Subcommand orchestrator |
| `src/aged_match.ads` / `.adb` | Four-tier matching engine |
| `src/aged_diff.ads` / `.adb` | Unified diff generator |
| `src/aged_utilities.ads` / `.adb` | Shared helpers |
| `tests/aged_test_harness.adb` | AUnit test runner |
| `tests/aged_utilities_tests.ads` / `.adb` | Unit tests: utilities |
| `tests/aged_match-tests.ads` / `.adb` | Unit tests: match engine (child package) |
| `tests/aged_diff_tests.ads` / `.adb` | Unit tests: diff generator |
| `tests/aged_edit_tests.ads` / `.adb` | Integration tests: edit pipeline |
| `tests/aged_tests.gpr` | Test project file |
| `sdfs/component_log.md` | This log |
| `sdfs/problem_log.md` | Problem/change log |
| `share/man/man1/aged.1` | Man page |

### Bug fixes

1. **File reading lost newlines** (`aged_edit.adb`):
   `Ada.Text_IO.Get` silently skips line terminators. Replaced `loop Get/Append`
   with `End_Of_File`/`End_Of_Line`/`Skip_Line` loop that inserts `ASCII.LF`
   at each line boundary.

2. **Try_Exact_Match used stale P variable** (`aged_match.adb`):
   Counting loop reused `P`, setting it to 0 when exhausted. The `else` branch
   (exactly 1 match) used `P` — now 0 — to compute the replacement position.
   Introduced `Best_P` to capture the match position before the loop terminates.

3. **Try_Fuzzy_Match CONSTRAINT_ERROR at line 261** (`aged_match.adb`):
   `OT` was a constrained `String` variable; assigning a shorter slice raised
   a length check failure. Replaced with `OT_Trim` constant expression and
   `HTE` constant Boolean.

4. **Try_Fuzzy_Match early exit bug** (`aged_match.adb` line ~293):
   `exit when MA(0).Last >= Text'Last` was placed before `CT := CT + 1`,
   preventing the loop from counting the match. Removed the premature exit;
   the `exit when SO > Text'Last` guard suffices.

5. **LV_Slice range check failure** (`aged_match.adb`):
   `B_Ln - 1` underflows to Natural'Last when `B_Ln = 0` (match at start of file).
   Added `if B_Ln = 0 then ""` guard for the Before_Str construction.

6. **Compiler warnings**:
   - `aged_utilities.adb`: removed redundant `with Ada.Strings.Unbounded;`
   - `aged_diff.adb`: removed duplicate blank line
   - `aged_edit.adb`: removed unreferenced `E` in `when E :` exception handlers
   - `aged_match.adb`: removed redundant `with Aged_Utilities;` (spec provides it)

7. **Regex pattern construction** (`aged_match.adb`):
   GNAT.Regpat interprets `\r`, `\n` escapes correctly in string literals.
   Using embedded `ASCII.LF` bytes in the pattern string raises "junk on end"
   Expression_Error. The pattern `"line1[ \\t]*\\r?\\nline2[ \\t]*"` works
   correctly because Ada's `\n` in a string literal produces the escape
   sequence that Regpat interprets as a newline metacharacter.

### Algorithm notes

- **Tier 1 (Exact):** Uses `Ada.Strings.Fixed.Index` with `Best_P` capture.
- **Tier 2 (Whitespace):** Splits into lines, trims trailing whitespace, slides
  trimmed needle over trimmed haystack. Conditional sentinel append avoids
  double empty-line matching.
- **Tier 3 (Fuzzy):** Constructs regex with per-line escapes and flexible
  trailing whitespace/linebreak suffixes. Uses GNAT.Regpat with `Compile`
  (no `Multiple_Lines` flag needed — `\n` in pattern handles cross-line).
- **Tier 4 (Similarity):** Levenshtein similarity over sliding window of lines.
  Threshold 0.95. Guard on old_str >1000 chars, >20 lines, file >1000 lines.

### Test coverage

| Test suite | Tests | Status |
|---|---|---|
| Aged_Utilities | 16 sub-tests (EOL, binary, similarity, split/join, trim, identical lines/chars, normalise, escape) | PASS |
| Aged_Match | 13 sub-tests (exact, whitespace, fuzzy, similarity, full pipeline) | PASS |
| Aged_Diff | 5 sub-tests (basic replacement, addition, deletion, no-change, similarity note) | PASS |
| Aged_Edit | 5 sub-tests (EOL detect, binary check, normalise, match, diff integration) | PASS |


### R-073 man page — 2026-06-27

Man page (`share/man/man1/aged.1`) written in mdoc(7) format.  Covers:
invocation (ARGV and delimiter modes), options (`-d`/`--delimiter`),
input/output protocol, exit codes (0 on success, 1 on error), all error
conditions (file not found, permission denied, file too large, binary,
empty old_str, missing delimiter, no match, multiple matches, wrong
argument count), the four-tier matching algorithm (exact, whitespace,
fuzzy, similarity), unified diff output format, and end-of-line
handling.  Installed to `share/man/man1/aged.1` per R-073 and the GPR
`Install` artifact entry.  Verified with `man -l share/man/man1/aged.1`
(exit 0, clean rendering).
### Known limitations

1. `GNAT.Regpat` uses POSIX ERE syntax, not JavaScript regex. The `\r?\n`
   idiom works but `\s`, `\d`, lookahead/lookbehind are not available.
   PCRE2 binding would provide full JavaScript regex compatibility.

2. The unified diff algorithm is line-oriented for a single contiguous edit.
   If the user supplies `new_str` with a different number of lines than
   `old_str`, the diff still shows line-oriented `-`/`+` ranges.

3. The similarity match assumes `New_Str` is the replacement for the best
   window. Identical leading/trailing lines in old/new are stripped before
   similarity comparison but the replacement splice logic may not handle
   all edge cases with leading/trailing mismatches.

### Compiler

GNAT 15.2.1 (via Alire toolchain), gprbuild 25.0.0.

### R-074 agent skill — 2026-06-27

Agent skill (`.coyote/skills/aged/SKILL.md`) written for the Agentskills.io
ecosystem.  Provides AI coding agents with reference documentation for using
the `aged` command: invocation (ARGV and delimiter modes), the four-tier
matching algorithm (exact, whitespace, fuzzy, similarity), exit codes,
output format, constraints (file size, binary, empty old_str), EOL handling,
integration patterns for the shell tool, and common pitfalls.

### Files authored

| File | Purpose |
|---|---|
| `.coyote/skills/aged/SKILL.md` | Agent skill reference for `aged` |
