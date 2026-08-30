---
title: Software Design Description — aged
project: aged
component: aged (sole component)
version: 1.1
date: 2026-06-27
status: author control
---

# Software Design Description — aged

## 1. Scope

### 1.1 Component identifier

`aged` — the sole software component in the aged project.

### 1.2 Document overview

This document describes the component-wide design decisions, the architectural
decomposition into packages, and the detailed design of each software unit
within the `aged` binary implementing the edit functionality per [SRS].

## 2. Referenced Documents

| Ref | Document |
|---|---|
| [PP]  | Project Plan (`plan/project_plan.md`) |
| [SRS] | Requirements Spec (`requirements/srs.md`) |
| [VCC] | vscode-copilot-chat `editFileToolUtils.tsx` — reference algorithm |

---

## 3. Component-Wide Design Decisions

### 3.1 Behavioral design

aged is a one-shot Unix filter: it reads arguments and
optionally stdin, edits a file in place, and emits a unified diff to stdout.
It does not run as a daemon, maintain sessions, or accept interactive input.

### 3.2 Error handling approach

Errors are reported to stderr prefixed with `"error: "`.  The program exits
with a non-zero status code on every error.  There is no attempt to recover
from errors — the file is not modified when any error occurs.  Exceptions
propagate to the top-level handler in the main procedure, which converts
them to stderr messages and exit codes.

### 3.3 Memory and processing allocation

The entire file is read into an `Unbounded_String` in memory (R-060).
No streaming or mmap.  The Levenshtein similarity matrix for tier 4 is
allocated on the stack or heap per-comparison; it is limited by the
per-line length guard (1000 chars, 20 lines max for old_str).

### 3.4 EOL conventions

EOL is detected by scanning the first 4096 bytes of the file content for
the presence of `\r\n`.  If any CRLF sequence is found, the file is treated
as CRLF.  Otherwise LF.  Empty files default to LF.  Input `old_str` and
`new_str` are normalised to the file's EOL before comparison.

### 3.5 Binary detection

The first 8000 bytes of the file are scanned for the null byte (0x00).
If found, the file is rejected as binary.

### 3.6 File size limit

Files larger than 10 MiB (10 * 1024 * 1024 bytes) are rejected.

### 3.7 Regex approach

Tier 3 (fuzzy match) requires per-line regex matching with flexible trailing
whitespace and newline handling.  The design uses `GNAT.Regpat` for regex
compilation and matching.  Pattern construction: each line of `old_str` is
regex-escaped, then `[ \t]*\r?\n` is appended as a suffix.  The last line
appends `[ \t]*` (no newline) to allow the match at end-of-file without a
trailing newline.  The global flag (`g` in JavaScript) is emulated by
repeated calls to `Match` with an advancing offset.

### 3.8 Diff algorithm

Since the `edit` tool makes a single contiguous replacement (not arbitrary
multiple hunks), the unified diff can be generated line-by-line without a
full Myers diff engine.  The algorithm:

1. Split old file content and new file content into lines.
2. Find the start of the change: the first line where `old_lines[i] /= new_lines[i]`.
3. Find the end of the change: the last line where the suffix differs.
4. Emit context lines (3 lines before and after the change, where available).
5. Emit removed lines prefixed `-`, added lines prefixed `+`.
6. Emit the file header with `---` and `+++` markers.

### 3.9 Identical leading/trailing stripping

Before computing the diff, identical leading and trailing lines are stripped
from `old_str` and `new_str` per [VCC] `getIndenticalLines`.  Identical
leading/trailing characters are also computed per `getIdenticalChars` for
the exact match tier.  These are used to narrow the edit region shown in
the diff — the identical wrapper lines are not shown as changes.


### 3.10 Man page

The man page (`share/man/man1/aged.1`) shall be produced per R-073.
It shall be authored in `mdoc(7)` or `roff(7)` format and installed
to the standard manual section directory.  The man page documents
invocation, options, input/output protocol, exit codes, error
conditions, and the four-tier matching algorithm.
---

### 3.11 Character encoding

All text files are assumed to be encoded in UTF-8 (R-080).  No other
character encodings are supported.  The tool operates on byte strings
for tiers 1–3, line splitting, and EOL detection — all of which are
safe for UTF-8 because the encoding is self-synchronizing and line
terminators (LF, CR) are single-byte values that never appear inside
a multi-byte sequence.

Two areas require code-point-aware processing:

- **Levenshtein distance (tier 4).**  The similarity computation in
  `Aged_Utilities.Similarity` shall operate on Unicode code points, not
  raw bytes.  A multi-byte UTF-8 sequence (2–4 bytes) counts as a single
  unit of edit distance (R-081).
- **Length limits (tier 4).**  The 1000-character guard on `old_str` in
  `Try_Similarity_Match` shall be measured in code points, not bytes
  (R-082).


## 4. Architectural Design

### 4.1 Package decomposition

```
aged (main binary)
├── Aged_Edit                  -- orchestrator
│   ├── Aged_Match             -- four-tier string-matching engine
│   ├── Aged_Diff              -- unified diff generator
│   └── Aged_Utilities         -- shared helpers
│
tests/ (separate GPR project, withs aged.gpr)
├── aged_test_harness (AUnit test runner)
│   ├── Aged_Utilities_Tests  -- unit tests for shared helpers
│   ├── Aged_Match.Tests      -- child package unit tests for match engine
│   ├── Aged_Diff_Tests        -- unit tests for diff generator
│   ├── Aged_Edit_Tests        -- internal integration tests
│   └── cli_tests.sh            -- process-level CLI acceptance tests
```

### 4.2 Package interfaces — summary

| Package | Provides | Depends on |
|---|---|---|
| `Aged_Utilities` | EOL detection, binary detection, Levenshtein distance, string helpers, line splitting/joining | `Ada.Strings.Unbounded` |
| `Aged_Match` | `Find_And_Replace` — four-tier match returning a result record | `Aged_Utilities`, `GNAT.Regpat` |
| `Aged_Diff` | `Unified_Diff` — produce a unified diff string | `Aged_Utilities` |
| `Aged_Edit` | `Run` — parse ARGV, read stdin if needed, read file, call match, call diff, write file | `Aged_Match`, `Aged_Diff`, `Aged_Utilities`, `Ada.Command_Line` |

### 4.3 Concept of execution

```
main (aged.adb)
  1. Call Aged_Edit.Run
  2. Call Aged_Edit.Run
       a. Parse --delimiter / -d if present
       b. Extract file path, old_str, new_str from ARGV (or stdin)
       c. Call Aged_Utilities to read file, detect EOL, detect binary
       d. Normalise old_str/new_str EOL
       e. Call Aged_Match.Find_And_Replace
       f. On success: write modified content to file
       g. Call Aged_Diff.Unified_Diff
       h. Write unified diff to stdout
       i. On error: write error to stderr, exit non-zero
```

### 4.4 Static relationships

`Aged_Edit` depends on all three child packages.  `Aged_Match` depends on
`Aged_Utilities` and `GNAT.Regpat`.  `Aged_Diff` depends on `Aged_Utilities`.
`Aged_Utilities` depends only on standard library packages.

Test packages depend on the corresponding source packages plus AUnit.

---

## 5. Detailed Design

### 5.1 `Aged_Utilities` — Shared helpers

**Unit type:** Package (spec + body)

**Purpose:** Provide string utilities, EOL detection, binary detection,
Levenshtein distance computation, and line-splitting helpers used by
all other packages.

**Data types:**

```ada
-- Result of edit matching
type Match_Kind is (No_Match, Exact, Whitespace, Fuzzy, Similarity, Multiple);

type Edit_Position is record
   Start_Index : Natural;  -- byte offset in file
   End_Index   : Natural;  -- byte offset in file
   Text        : Unbounded_String;  -- replacement text
end record;

type Match_Result is record
   Kind             : Match_Kind := No_Match;
   New_Text         : Unbounded_String;
   Position         : Edit_Position;
   Similarity_Score : Float;
   Suggestion       : Unbounded_String;
end record;
```

**Subprograms:**

```ada
-- Detect EOL from first 4096 bytes of content; return ASCII.LF or CRLF string
function Detect_EOL (Content : String) return String;

-- Return True if content contains NUL in first 8000 bytes
function Is_Binary (Content : String) return Boolean;

-- Levenshtein similarity ratio (0.0 to 1.0), computed on Unicode code points
function Similarity (A, B : String) return Float;

-- Split string into lines on EOL, preserving empty trailing lines
function Split_Lines (S : String; EOL : String) return Unbounded_String_Array;

-- Join lines with EOL separator
function Join_Lines (Lines : Unbounded_String_Array; EOL : String) return Unbounded_String;

-- Strip trailing spaces and tabs from a line
function Trim_Trailing (S : String) return String;

-- Count leading and trailing identical lines between two line arrays
procedure Identical_Lines
   (A, B    : in     Unbounded_String_Array;
    Leading :    out Natural;
    Trailing :   out Natural);

-- Count leading and trailing identical characters between two strings
procedure Identical_Chars
   (A, B    : in     String;
    Leading :    out Natural;
    Trailing :   out Natural);

-- Normalise CRLF to LF (or vice versa)
function Normalise_EOL (S : String; To : String) return String;
```

---

### 5.2 `Aged_Match` — Four-tier matching engine

**Unit type:** Package (spec + body)

**Purpose:** Implement `Find_And_Replace` per [SRS] R-010–R-016 and [VCC]
`findAndReplaceOne`.  Try tiers in order; fall through on no match; stop
on first success or multiple-match error.

**Subprograms:**

```ada
-- Main entry point.  Returns the match result.
function Find_And_Replace
   (File_Content : String;
    Old_Str      : String;
    New_Str      : String;
    File_EOL     : String) return Match_Result;

-- Tier 1: exact substring match
function Try_Exact_Match
   (Text, Old_Str, New_Str : String) return Match_Result;

-- Tier 2: whitespace-flexible line-based match
function Try_Whitespace_Match
   (Text, Old_Str, New_Str : String; EOL : String) return Match_Result;

-- Tier 3: line-by-line fuzzy regex match
function Try_Fuzzy_Match
   (Text, Old_Str, New_Str : String; EOL : String) return Match_Result;

-- Tier 4: sliding-window Levenshtein similarity match
function Try_Similarity_Match
   (Text, Old_Str, New_Str : String; EOL : String) return Match_Result;
```

**Algorithm detail — Try_Exact_Match:**

1. Search `Text` for `Old_Str` using `Ada.Strings.Fixed.Index` repeatedly.
2. Count occurrences.  If 0 → return `No_Match`.  If > 1 → return `Multiple`
   with suggestion.  If exactly 1 → compute `Identical_Chars`, build
   `Edit_Position`, construct new text by splicing `New_Str` in place.
3. Return `Exact` with `New_Text` and `Position`.

**Algorithm detail — Try_Whitespace_Match:**

1. Split both file content and `Old_Str` into lines on EOL (using LF normalised).
2. For each line, trim trailing whitespace (spaces, tabs).
3. Build a "needle" array from trimmed old lines, with a trailing empty string
   sentinel (to match to the end of a line).
4. Slide the needle over the haystack; compare trimmed-joined blocks.
5. If exactly one match → build edit position using offset computation,
   splice `New_Str` in place.  If multiple → error with suggestion.

**Algorithm detail — Try_Fuzzy_Match:**

1. Split `Old_Str` on EOL.  Escape each line for regex special chars.
2. Construct pattern: for each line except the last, append `[ \t]*\r?\n`.
   For the last line: append `[ \t]*` (no newline required).
3. Compile with `GNAT.Regpat.Compile`.  Execute with global matching:
   repeatedly call `Match` advancing the start offset past each match.
4. If exactly one match → build edit position, splice `New_Str`.
   If multiple → error.

**Algorithm detail — Try_Similarity_Match:**

1. Guard: if `Old_Str` > 1000 code points or > 20 lines, or file > 1000 lines,
   return `No_Match`.
2. Split file and old/new into lines on EOL.
3. Compute identical leading/trailing lines via `Identical_Lines`.
4. Sliding window: for each window in the file of old-lines length,
   compute per-line `Similarity` and accumulate the average.
   Track the best-matching window (start line, start byte offset, similarity).
5. If best similarity > 0.95 → replace the best-matching window with new
   lines (minus the identical leading/trailing wrapper).  Return `Similarity`
   with score and a verification suggestion.
6. If best ≤ 0.95 → return `No_Match`.

**Internal subprograms:**

```ada
-- Escape regex special characters in a string
function Escape_Regex (S : String) return String;
```

---

### 5.3 `Aged_Diff` — Unified diff generator

**Unit type:** Package (spec + body)

**Purpose:** Produce a unified diff between old and new file content after
a single contiguous edit (R-020–R-022).

**Subprograms:**

```ada
-- Generate a unified diff.  Old and new content are the full file before
-- and after the edit.  File_Name is used for the header markers.
-- Context_Lines controls how many unchanged lines surround the change
-- (default 3).  Returns the diff as a string suitable for stdout.
function Unified_Diff
   (Old_Content   : String;
    New_Content   : String;
    File_Name     : String;
    EOL           : String;
    Context_Lines : Natural := 3;
    Similarity_Note : String := "") return Unbounded_String;
```

**Algorithm:**

1. Split old and new content into lines.
2. If `Old_Content` trimmed equals `New_Content` trimmed → error (no change).
3. Emit header: `--- <file_name>` / `+++ <file_name>`.
4. If `Similarity_Note` is non-empty, emit it as a comment line.
5. Walk through both line arrays.  Find the first differing line (start of
   change region).  Find the last differing line (end of change region).
6. Emit up to `Context_Lines` lines before the change as context.
7. Emit removed lines (those only in old) prefixed `-`.
8. Emit added lines (those only in new) prefixed `+`.
9. Emit up to `Context_Lines` lines after the change as context.

---

### 5.4 `Aged_Edit` — Main entry point

**Unit type:** Package (spec + body)

**Purpose:** Parse arguments, read stdin if
`--delimiter` is given, read the target file, call the matching engine,
write the file, produce the diff, handle errors.

**Subprograms:**

```ada
-- Main entry point for aged.  Parses all ARGV arguments
-- directly (no subcommand dispatch).
-- Returns nothing; writes to stdout/stderr and sets the exit code via
-- Ada.Command_Line.Set_Exit_Status.
procedure Run;
```

**Implementation logic:**

```
1. Parse arguments:
   a. Read the first argument as file path or -d flag.
   b. If ARGV[next] is "-d" or "--delimiter":
        delimiter_value = ARGV[next+1]
        file_path = ARGV[next+2]
        mode = DELIMITER
        next += 3
      Else:
        file_path = ARGV[next]
        old_str = ARGV[next+1]
        new_str = ARGV[next+2]
        mode = ARGV
        next += 3
   c. Verify argument count is correct.
2. Read old_str and new_str:
   a. If mode = ARGV: use the values directly from step 1b.
   b. If mode = DELIMITER: read stdin line by line.
        Track delimiter matches while accumulating old_str before the
        first match and new_str after it.  A second matching line
        causes an immediate error (R-057); EOF before the first match
        causes an error (R-052).
3. Validate: reject empty old_str if file exists and is non-empty (R-054).
4. Read file:
   a. Open file, check existence (R-050).
   b. Check file size ≤ 10 MiB (R-061).
   c. Read entire content into string.
   d. Detect EOL (R-030).
   e. Detect binary (R-040).
5. Normalise: apply file EOL to old_str and new_str (R-031).
6. Call Aged_Match.Find_And_Replace.
7. On No_Match or Multiple → emit error to stderr, exit non-zero.
8. On match success:
   a. Write New_Text to file (R-008).
   b. Call Aged_Diff.Unified_Diff with old content and new content.
   c. Write diff to stdout (R-007).
   d. Exit 0 (R-006).
```

---

### 5.5 Main procedure — `aged.adb`

**Unit type:** Main procedure

**Purpose:** Entry point: calls Aged_Edit.Run directly.

```
```ada

with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO;

with Aged_Edit;

procedure Aged is
begin
   Aged_Edit.Run;
exception
   when E : others =>
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error,
          "error: " & Ada.Exceptions.Exception_Message (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Aged;
---

### 5.6 Test sub-package — `tests/`

**Unit type:** Separate GPR project with child packages of the source units

**Purpose:** Provide AUnit-based unit and integration tests per R-072.

**Project file** (`tests/aged_tests.gpr`):
```
with "../aged.gpr";
project Aged_Tests is
   for Source_Dirs use (".");
   for Object_Dir use "obj";
   for Exec_Dir use ".";
   for Main use ("aged_test_harness.adb");
   ...
end Aged_Tests;
```

**Test harness** (`tests/aged_test_harness.adb`):
- AUnit test runner that registers all test suites and executes them.

**Test packages:**
- `Aged_Utilities_Tests` — unit tests for EOL detection, binary detection,
  Levenshtein similarity, line splitting/joining, regex escaping
- `Aged_Match.Tests` — child package unit tests for the private `Try_*`
  subprograms and full `Find_And_Replace` pipeline
- `Aged_Diff_Tests` — unit tests for `Unified_Diff`
- `Aged_Edit_Tests` — internal integration tests for the edit pipeline
  (read, match, diff) without spawning a subprocess
- `cli_tests.sh` — black-box process tests for argument parsing, stdin,
  matching, atomic replacement, permissions, symlink rejection, and encoding

---

## 6. Requirements Traceability

| Requirement | Design unit(s) |
|---|---|
| R-001 (direct invocation) | `Aged_Edit.Run` |
| R-002 (file operand) | `Aged_Edit.Run` |
| R-003 (ARGV mode) | `Aged_Edit.Run` |
| R-004 (delimiter flag) | `Aged_Edit.Run` |
| R-005 (stdin protocol) | `Aged_Edit.Run` |
| R-006 (exit code) | `aged.adb`, `Aged_Edit.Run` |
| R-007 (stdout diff) | `Aged_Diff.Unified_Diff` |
| R-008 (file mutation) | `Aged_Edit.Run` |
| R-010 (four-tier strategy) | `Aged_Match.Find_And_Replace` |
| R-011 (exact match) | `Aged_Match.Try_Exact_Match` |
| R-012 (whitespace match) | `Aged_Match.Try_Whitespace_Match` |
| R-013 (fuzzy match) | `Aged_Match.Try_Fuzzy_Match` |
| R-014 (similarity match) | `Aged_Match.Try_Similarity_Match` |
| R-015 (similarity reporting) | `Aged_Diff.Unified_Diff` (Similarity_Note param) |
| R-016 (no match) | `Aged_Match.Find_And_Replace` |
| R-020 (unified diff) | `Aged_Diff.Unified_Diff` |
| R-021 (identical stripping) | `Aged_Utilities.Identical_Lines`, `Aged_Utilities.Identical_Chars` |
| R-022 (no-change detection) | `Aged_Edit.Run` |
| R-030 (EOL preservation) | `Aged_Utilities.Detect_EOL` |
| R-031 (EOL normalisation) | `Aged_Utilities.Normalise_EOL` |
| R-040 (binary detection) | `Aged_Utilities.Is_Binary` |
| R-050 (file not found) | `Aged_Edit.Run` |
| R-051 (permission denied) | `Aged_Edit.Run` |
| R-052 (missing delimiter) | `Aged_Edit.Run` |
| R-057 (multiple delimiters) | `Aged_Edit.Run` |
| R-053 (empty new_str) | `Aged_Edit.Run` |
| R-054 (empty old_str) | `Aged_Edit.Run` |
| R-055 (wrong arg count) | `Aged_Edit.Run` |
| R-060 (memory) | `Aged_Edit.Run` |
| R-061 (file size) | `Aged_Edit.Run` |
| R-062 (line-map scalability) | `Aged_Match` dynamic line map |
| R-070 (Ada 2012) | All units |
| R-071 (no external deps) | All units |
| R-072 (AUnit tests) | `tests/` sub-package |
| R-073 (man page) | `share/man/man1/aged.1` |
| R-080 (UTF-8 encoding) | All units (byte-level safe for tiers 1–3; code-point-aware for tier 4) |
| R-081 (code-point similarity) | `Aged_Utilities.Similarity` |
| R-082 (code-point length limits) | `Aged_Match.Try_Similarity_Match` |
| R-056 (symbolic links) | `Aged_Edit.Run` |

## 7. Notes

- The `Match_Result` record is the central data type connecting
  the matching engine to the edit orchestrator.
- EOL normalisation happens once at the orchestrator level before the match
  engine is called — the match engine works with already-normalised strings.
- The diff generator receives the full old and new file content (pre- and
  post-edit) and computes the diff independently of the match engine's
  internal edit position.
- `GNAT.Regpat` pattern matching uses POSIX Extended Regular Expressions.
  The escapes `\\n`, `\\r`, and `\\t` in Ada string literals are
  interpreted by Regpat as the corresponding ASCII control characters.
  The `\\r?\\n` idiom matches optional CRLF sequences.  Regpat does not
  support `\\s`, `\\d`, lookahead, or other Perl/PCRE extensions.
