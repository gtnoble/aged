---
title: Software Requirements Specification — aged
project: aged
component: aged (sole component)
version: 1.1
date: 2026-06-27
status: author control
---

# Software Requirements Specification — aged

## 1. Scope

### 1.1 Component identifier

`aged` — the sole software component in the aged project.

### 1.2 System context

`aged` is a Unix CLI program invoked by human users or automated agents
(LLM coding agents).  It reads files from the local filesystem, applies
string-replacement edits, writes modified files, and reports results to
stdout/stderr.

### 1.3 Document overview

This document specifies the functional behaviour, input/output formats
and protocol, error conditions, performance bounds, and resource constraints
of the `aged` tool.

## 2. Referenced Documents

| Ref | Document |
|---|---|
| [PP] | Project Plan (`plan/project_plan.md`) |
| [VCC] | vscode-copilot-chat `editFileToolUtils.tsx` — reference implementation |

## 3. Requirements

Each requirement is identified by a tag `R-NNN`.  The verification method
is stated in brackets.

---

### 3.1 Capability requirements — invocation and I/O

**R-001 — Direct invocation.**  The program shall accept direct invocation
without a subcommand.  Valid forms are `aged <file> <old_str> <new_str>`
and `aged -d <delimiter> <file>`.  [Test]

**R-002 — File operand.**  In ARGV mode the file is the first operand.  In
delimiter mode the file follows the delimiter value.  The path may be relative
or absolute.  [Test]

**R-003 — ARGV mode.**  ARGV mode shall require exactly three operands:
`<file>`, `<old_str>`, and `<new_str>`.  Each string is literal.  [Test]

**R-004 — Delimiter flag.**  The program shall accept a `--delimiter` (short
form `-d`) option whose value is a string used to separate `old_str` from
`new_str` on stdin.  [Test]

**R-005 — Stdin protocol (delimiter mode).**  When `--delimiter` is given,
stdin shall contain exactly one line that matches the delimiter string
exactly (after stripping any trailing whitespace from that line).  All
lines before that delimiter constitute `old_str`, and all lines after it
to end-of-file constitute `new_str`.  The delimiter line itself is not
part of either string.  Missing and repeated delimiter lines are handled
by R-052 and R-057 respectively.  [Test]

**R-006 — Exit code.**  The program shall exit with code 0 on successful edit.
It shall exit with a non-zero code on any error.  [Test]

**R-007 — Stdout.**  On success, stdout shall contain a unified diff of the
change.  On error, stderr shall contain a human-readable error message.
Stdout on error shall be empty or contain only diagnostic context.  [Test]

**R-008 — File mutation.**  On success, the target file on disk shall contain
the post-edit content.  Replacement shall use a same-directory temporary file
and atomic rename; original mode bits shall be preserved.  Symbolic-link paths
shall be rejected without changing the link or its referent.  No backup file is
created.  [Test]

---

### 3.2 Capability requirements — matching algorithm

**R-010 — Four-tier strategy.**  The program shall attempt to locate `old_str`
within the file content using up to four matching strategies, tried in order.
Each strategy is tried only if the preceding strategy produced zero matches.
The strategies are: (1) exact match, (2) whitespace-flexible match,
(3) line-by-line fuzzy match, (4) similarity/Levenshtein match.  [Test]

**R-011 — Exact match (tier 1).**  The program shall search the file content
for the literal byte sequence of `old_str`.  If exactly one occurrence is
found, it shall be replaced.  If multiple occurrences are found, the program
shall report an error indicating the count and advising the user to narrow
the search string.  [Test]

**R-012 — Whitespace-flexible match (tier 2).**  The program shall trim
trailing whitespace (spaces, tabs) from every line of both the file content
and `old_str`, then attempt to match the trimmed block.  Leading whitespace
on each line is preserved; only trailing whitespace is flexible.  EOL
sequences are normalised to LF before comparison.  Multi-match errors apply
as in R-011.  [Test]

**R-013 — Line-by-line fuzzy match (tier 3).**  The program shall construct
a regex pattern where each line of `old_str` is matched literally but
trailing spaces/tabs on each line are optional and newline sequences are
flexible (`\r?\n`).  The final search line shall not match a prefix of a
longer line.  If exactly one match is found, it shall be used.  Multi-match
errors apply as in R-011.  [Test]

**R-014 — Similarity match (tier 4).**  If all preceding tiers fail, and
`old_str` is 1000 Unicode code points or fewer and contains 20 or fewer lines,
and the file contains 1000 or fewer lines, the program shall compute
Levenshtein distance on each line against a sliding window of lines in the file.
If the average per-line similarity exceeds 0.95, the best-matching window
shall be replaced.  [Test]

**R-015 — Similarity match reporting.**  When tier 4 succeeds, the unified
diff shall include a header line noting the similarity percentage and
advising verification.  [Test]

**R-016 — No match.**  If all four tiers fail, the program shall report
an error indicating that no match was found and suggesting that the search
string be narrowed or checked for whitespace differences.  [Test]

---

### 3.3 Capability requirements — diff output

**R-020 — Unified diff format.**  The unified diff shall use the standard
format: lines prefixed with `-` for removed content, `+` for added content,
and space for context.  It shall include a header identifying the file.  [Test]

**R-021 — Identical leading/trailing stripping.**  Lines at the start and end
of `old_str` and `new_str` that are identical shall be excluded from the diff
output; only the changed interior shall be shown, with appropriate context
lines.  [Test]

**R-022 — No-change detection.**  If after normalisation the replacement
would produce identical file content, the program shall report an error
indicating no effective change.  [Test]

---

### 3.4 Capability requirements — EOL handling

**R-030 — EOL preservation.**  If the original file uses CRLF line endings,
the program shall preserve CRLF in the modified file.  If the file uses LF,
the program shall preserve LF.  If the file is empty, LF shall be the
default.  [Test]

**R-031 — EOL normalisation in comparison.**  Before comparing strings,
`\r\n` sequences in `old_str` and `new_str` shall be normalised to match the
file's prevailing EOL convention.  [Test]

---

### 3.5 Capability requirements — binary content

**R-040 — Binary detection.**  If the file content contains a null byte
(0x00) within the first 8000 bytes, the program shall treat the file as
binary and refuse to edit it, reporting an error.  [Test]

---

### 3.6 Error conditions

**R-050 — File not found.**  If the target file does not exist, the program
shall report `"error: <path>: file not found"` to stderr and exit non-zero.
[Test]

**R-051 — Permission denied.**  If the file exists but cannot be read or
written, the program shall report an appropriate error and exit non-zero.
[Test]

**R-052 — Missing delimiter on stdin.**  When `--delimiter` is given and
stdin is exhausted without encountering the delimiter line, the program
shall report an error and exit non-zero.  [Test]

**R-053 — Empty new_str after delimiter.**  When `--delimiter` is given and
no content follows the delimiter line, `new_str` shall be treated as the
empty string (replacement = deletion).  This is not an error condition.
[Test]

**R-057 — Multiple delimiters on stdin.**  When `--delimiter` is given and
stdin contains more than one matching delimiter line, the program shall
report an error to stderr, exit non-zero, emit no edit diff, and leave the
target file unchanged.  [Test]

**R-054 — Empty old_str.**  If `old_str` is empty and the target file is
non-empty, the program shall report an error.  If the target file is empty,
an empty `old_str` shall insert `new_str`.  [Test]

**R-056 — Symbolic links.**  The program shall reject a symbolic-link path
before editing and leave both the link and its referent unchanged.  [Test]

**R-055 — Wrong argument count.**  If the wrong number of arguments is
provided for the chosen mode, the program shall report a usage message to
stderr and exit non-zero.  [Test]

---

### 3.7 Resource requirements

**R-060 — Memory.**  The program shall read the entire file into memory.
No streaming.  [Inspection]

**R-061 — File size.**  The program shall refuse to edit files larger than
10 MiB, reporting an error.  [Test]

**R-062 — Line-map scalability.**  Matching shall support every line count
permitted by the 10 MiB file-size limit without a fixed 2,000-line ceiling.
[Inspection/Test]

---

### 3.8 Design and implementation constraints

**R-070 — Language.**  Ada 2012, compiled with GNAT FSF.  [Inspection]

**R-071 — No external dependencies.**  The program shall use only packages
from the GNAT standard library.  No Alire crates beyond the GNAT toolchain
itself — test-only dependencies (AUnit) are excluded from this restriction.  [Inspection]


**R-072 — AUnit testing.**  All unit and integration tests shall be written
using the AUnit test framework.  [Inspection]
---
### 3.9 Capability requirements — documentation

**R-073 — Man page.**  The program shall provide a man page (`aged(1)`)
documenting invocation, options, input/output protocol, exit codes, error
conditions, and the four-tier matching algorithm.  The man page shall be
installed to a standard manual section directory (e.g. `share/man/man1/`).
[Inspection]


### 3.10 Capability requirements — character encoding

**R-080 — UTF-8 encoding.**  The tool shall assume all text files are
encoded in UTF-8.  No other character encodings are required.  [Inspection]

**R-081 — Code-point-aware similarity.**  The Levenshtein distance
computation in tier 4 shall operate on Unicode code points, not raw bytes.
A multi-byte UTF-8 sequence shall count as a single unit of edit distance.
[Test]

**R-082 — Code-point-aware length limits.**  The 1000-character limit for
`old_str` in tier 4 (R-014) shall be measured in Unicode code points, not
bytes.  [Test]


## 4. Qualification Provisions

| Requirement | Verification method | Test case(s) |
|---|---|---|
| R-001 | Test | TC-001, TC-002 |
| R-002 | Test | TC-002, TC-011 |
| R-003 | Test | TC-002, TC-055, TC-056 |
| R-004 | Test | TC-011 |
| R-005 | Test | TC-011–TC-014 |
| R-057 | Test | TC-060 |
| R-006 | Test | all |
| R-007 | Test | TC-020–TC-023 |
| R-008 | Test | all |
| R-010 | Test | TC-100 |
| R-011 | Test | TC-101, TC-102 |
| R-012 | Test | TC-103 |
| R-013 | Test | TC-104, TC-107 |
| R-014 | Test | TC-105 |
| R-015 | Test | TC-105 |
| R-016 | Test | TC-106 |
| R-020 | Test | TC-020–TC-023 |
| R-021 | Test | TC-020, TC-022 |
| R-022 | Test | TC-024 |
| R-030 | Test | TC-030, TC-031 |
| R-031 | Test | TC-030 |
| R-040 | Test | TC-040 |
| R-050 | Test | TC-050 |
| R-051 | Test | TC-051 |
| R-052 | Test | TC-052 |
| R-053 | Test | TC-053 |
| R-054 | Test | TC-054, TC-057 |
| R-055 | Test | TC-055, TC-056 |
| R-060 | Inspection | — |
| R-061 | Test | TC-061 |
| R-062 | Inspection/Test | TC-108 |
| R-071 | Inspection | — |
| R-072 | Inspection | — |
| R-073 | Inspection | — |
| R-080 | Inspection | — |
| R-081 | Test | TC-080 |
| R-082 | Test | TC-081 |
| R-056 | Test | TC-059 |

## 5. Requirements Traceability

All requirements derive from the referenced implementation [VCC]
`editFileToolUtils.tsx`, adapted for the configurable-delimiter
protocol per the project brief.

## 6. Notes

- The reference implementation uses JavaScript regex (`RegExp`), which supports
  backslash-escaped special characters.  The Ada implementation shall use
  `GNAT.Regpat` or manual string searching with equivalent semantics.
  Any difference in regex behaviour shall be documented in the design.
- The reference implementation computes diffs via the VS Code `IDiffService`
  (a Myers-diff-based engine).  The Ada implementation shall produce an
  equivalent unified diff, possibly using a simpler line-based diff algorithm
  since only a single contiguous replacement is made.
