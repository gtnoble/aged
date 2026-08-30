# Component Development Log â aged

## Build 1 â 2026-06-27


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
| `tests/aged_edit_tests.ads` / `.adb` | Internal edit-pipeline tests |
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
   (exactly 1 match) used `P` â now 0 â to compute the replacement position.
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
  (no `Multiple_Lines` flag needed â `\n` in pattern handles cross-line).
- **Tier 4 (Similarity):** Levenshtein similarity over sliding window of lines.
  Threshold 0.95. Guard on old_str >1000 chars, >20 lines, file >1000 lines.

### Test coverage

| Test suite | Tests | Status |
|---|---|---|
| Aged_Utilities | 20 sub-tests (including UTF-8 code-point checks) | PASS |
| Aged_Match | 17 sub-tests (four tiers, UTF-8 limits, boundary guards) | PASS |
| Aged_Diff | 5 sub-tests (basic replacement, addition, deletion, no-change, similarity note) | PASS |
| Aged_Edit | 7 sub-tests (internal edit-pipeline checks) | PASS |


### R-073 man page â 2026-06-27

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

### R-074 agent skill â 2026-06-27

Agent skill (`share/agents/skills/aged/SKILL.md`) written for the Agentskills.io
ecosystem.  Provides AI coding agents with reference documentation for using
the `aged` command: invocation (ARGV and delimiter modes), the four-tier
matching algorithm (exact, whitespace, fuzzy, similarity), exit codes,
output format, constraints (file size, binary, empty old_str), EOL handling,
integration patterns for the shell tool, and common pitfalls.

### R-080âR-082 UTF-8 implementation â 2026-06-27

**R-080 (UTF-8 encoding):** Already satisfied by design â tiers 1â3, line
splitting, and EOL detection operate on bytes and are safe for UTF-8 because
the encoding is self-synchronizing and line terminators (LF, CR) are
single-byte values that never appear inside multi-byte sequences.  No code
changes needed for R-080.

**R-081 (Code-point-aware similarity):** Replaced the byte-level Levenshtein
distance in `Aged_Utilities.Similarity` with a code-point-aware implementation:

- Added `Code_Point_Length` function: counts Unicode code points in a UTF-8
  string by decoding the leading byte of each sequence (1â4 bytes per code
  point).  Uses `type Byte is mod 256` for bitwise operations (Ada requires
  modular types for `and`/`or` on non-Boolean values).
- Added `Decode_UTF8` helper: decodes a UTF-8 string into an array of code
  point values (Natural), handling 1â4 byte sequences with proper continuation
  byte extraction.
- Rewrote `Similarity` to decode both input strings into code-point arrays,
  then compute Levenshtein distance on the arrays.  A multi-byte UTF-8
  sequence (2â4 bytes) now counts as a single unit of edit distance.
- Added early-exit optimization: if both strings have the same code-point
  count, check for exact equality before allocating the DP matrix.

**R-082 (Code-point-aware length limits):** Changed the 1000-character guard
in `Try_Similarity_Match` from `Old_Str'Length > 1000` (byte count) to
`Code_Point_Length (Old_Str) > 1000` (code-point count).  A string of 1001
ASCII characters (1001 bytes) is now correctly rejected, while a string of
500 two-byte characters (1000 bytes, 500 code points) is accepted.

**Files modified:**
- `src/aged_utilities.ads`: Added `Code_Point_Length` declaration
- `src/aged_utilities.adb`: Added `Byte` type, `Code_Point_Length` function,
  `Decode_UTF8` helper, rewrote `Similarity` for code-point awareness
- `src/aged_match.adb`: Changed `Old_Str'Length > 1000` to
  `Code_Point_Length (Old_Str) > 1000` in `Try_Similarity_Match`
- `tests/aged_utilities_tests.adb`: Added 4 new sub-tests:
  `Test_Similarity_Code_Points`, `Test_Similarity_UTF8_Identical`,
  `Test_Similarity_UTF8_One_Diff`, `Test_Code_Point_Length`
- `tests/aged_match-tests.adb`: Added 4 new sub-tests:
  R-081 similarity match with UTF-8 code points, R-082 ASCII length limit,
  R-082 1000 code points OK, R-082 multi-byte length limit

**Test results:** All 4 test suites pass (Aged_Utilities: 20 sub-tests,
Aged_Match: 17 sub-tests, Aged_Diff: 5, Aged_Edit: 7).  No compiler warnings.


## Build 2 — 2026-08-06

### Files modified

- `src/aged_edit.adb`: strict argument parsing, byte-preserving stdin,
  atomic same-directory replacement, mode preservation, symlink rejection,
  no-op detection, standard-output writing, and empty-file insertion.
- `src/aged_match.adb`: dynamic line maps, corrected exact-match occurrence
  offsets, fuzzy line-boundary validation, and byte-offset similarity splice.
- `tests/cli_tests.sh`: process-level acceptance suite.
- Requirements, design, plan, agent skill, man page, test description, and
  project logs synchronized with the direct CLI contract.

### Algorithm and safety notes

The matcher no longer allocates a fixed 2,000-entry line map. Similarity
replacement uses the computed byte offset and length rather than rebuilding the
file from line vectors, preserving separators before and after the replacement.
Writes use an exclusive temporary file in the target directory, copy source
permissions, close successfully, and rename atomically. Symbolic links are
rejected before matching to prevent replacement of the link itself.

### Verification

- Production build: PASS via `alr exec -- gprbuild -P aged.gpr`.
- CLI acceptance: PASS via `bash tests/cli_tests.sh`.
- AUnit suite: PASS, 4 registered tests, 0 failures, 0 unexpected errors.
- CLI coverage includes argument errors, delimiter protocol, no-op,
  multiline/fuzzy/similarity tiers, empty-file insertion, CRLF, UTF-8, large
  line counts, binary input, symlink safety, and missing files.

### Corrected coverage record

The current unit-suite logical counts are 20 utility checks, 17 matcher
checks, 5 diff checks, and 7 edit checks, plus the process-level CLI suite.
The earlier Build 1 table retained stale 16/13/5 counts and is superseded by
this record.

### Agent skill synchronization — 2026-08-06

Updated `share/agents/skills/aged/SKILL.md` to document exact operand counts,
byte-safe delimiter stdin, Unicode similarity limits, actual similarity-note
placement, empty-file insertion, no-op and symbolic-link errors, atomic
replacement, mode preservation, and the real diff header paths. Validated the
skill with the installed pi loader: loaded successfully with no diagnostics.

## Build 3 — 2026-08-22

### Files modified

- `src/aged_edit.adb`: changed diff stdout emission from `Ada.Text_IO.Put`
  to the existing raw-byte `Write_All` helper using `GNAT.OS_Lib.Standout`.
- `tests/cli_tests.sh`: added UTF-8 old/new diff-line assertions.
- `sdfs/problem_log.md`: recorded PL-010, the double-encoding defect.

### Defect and algorithm note

Diff content is held in byte-oriented Ada `String` values. Text-mode output
re-encoded each UTF-8 byte as a separate character, turning `c3 a9` into
`c3 83 c2 a9` (`Ã©`). The descriptor write preserves the original bytes while
retaining the existing chunking and partial-write handling.

### Verification

- Production rebuild: PASS via `alr exec -- gprbuild -P aged.gpr -f`.
- AUnit suite: PASS; 4 suites, 0 failures, 0 unexpected errors.
- CLI acceptance tests: PASS via `bash tests/cli_tests.sh`.
- UTF-8 stdout byte regression: PASS; stdout preserves UTF-8 bytes and contains no double-encoded sequence.

## Build 4 — 2026-08-30

### Files modified

- `src/aged_edit.adb`: delimiter parsing now distinguishes no, one, and
  multiple matching delimiter lines and rejects repeated delimiters.
- `tests/cli_tests.sh`: added repeated-delimiter failure coverage, including
  trailing whitespace on the second delimiter and unchanged-file checks.
- Requirements, design, test description, agent guidance, man page, and
  problem/component logs: synchronized the exactly-one-delimiter contract.

### Algorithm and contract note

The parser preserves the existing literal line matching rules, including
CRLF handling and ignored trailing spaces or tabs. It transitions from
`No_Delimiter` to `One_Delimiter`; any later matching line transitions to
`Multiple_Delimiters` and returns before consuming it as replacement text.

### Verification

- Production build: PASS via `alr exec -- gprbuild -P aged.gpr -f`; no
  production compiler warnings.
- CLI acceptance tests: PASS via `bash tests/cli_tests.sh`, including the
  repeated-delimiter case.
- AUnit suite: PASS; 4 suites, 0 failures, 0 unexpected errors. The known
  test-harness anonymous-access warnings remain unchanged.
- No AUnit source changes were required because the parser is private and
  CLI-level coverage exercises the behavior.
