# aged — Agent Editor for LLM Coding Agents

You are working on **aged**, an Ada command-line tool that performs
string-replacement edits on files.  It implements the same multi-tier matching
algorithm used by vscode-copilot-chat's `editFileToolUtils.tsx`.

The sole implemented functionality is the edit operation.  Future (read, create,
grep, glob, etc.) are out of scope for the current build.

---

## Project Identity

| Field | Value |
|---|---|
| Language | Ada (GNAT 15.2.1 via Alire toolchain) |
| Build system | gprbuild 25.0.0 (GPR projects) |
| Test framework | AUnit 26.0.0 |
| License | MIT OR Apache-2.0 WITH LLVM-exception |
| Process | Structured (MIL-STD-498 adapted, see `plan/project_plan.md`) |

---

## Source Layout

```
src/
├── aged.adb                  # Main entry point
├── aged_edit.ads / .adb      # CLI edit orchestrator
├── aged_match.ads / .adb     # Four-tier matching engine
├── aged_diff.ads / .adb      # Unified diff generator
└── aged_utilities.ads / .adb # Shared helpers (EOL, binary, similarity, lines)

tests/
├── aged_tests.gpr            # Test project (aggregate of aged.gpr)
├── aged_test_harness.adb     # AUnit runner
├── aged_utilities_tests.*    # 20 unit tests
├── aged_match-tests.*        # 17 unit tests (child of Aged_Match)
├── aged_diff_tests.*         # 5 unit tests
├── aged_edit_tests.*         # 7 internal integration tests
├── cli_tests.sh              # process-level CLI acceptance tests
└── test_description.md       # Test plan (STD)

share/man/man1/aged.1         # Man page

design/sdd.md                 # Software Design Description
requirements/srs.md           # Software Requirements Specification
plan/project_plan.md          # Project Plan (SDP)
sdfs/component_log.md         # Component development log (SDF)
sdfs/problem_log.md           # Problem/change log
config/aged_config.gpr        # Alire-generated config (read-only)
config/aged_config.ads        # Ada config package
config/aged_config.h          # C header
```

---

## Architecture: The aged edit operation

### Invocation

```
aged [-d DELIM] <file> [<old_str> <new_str>]
```

Two modes:
- **ARGV mode:** `aged <file> <old_str> <new_str>`
- **Stdin delimiter mode:** `aged -d DELIM <file>` — reads old_str and
  new_str from stdin, separated by exactly one line matching DELIM.

### Processing Pipeline

1. Parse arguments, detect mode
2. Validate file: exists, ≤10 MiB, not binary (no NUL bytes in first 8000 chars)
3. Detect file EOL (CRLF if found in first 4096 chars, else LF)
4. Normalise old_str and new_str to file EOL
5. Run four-tier matching engine (`Aged_Match.Find_And_Replace`)
6. On match: write new content to file, emit unified diff to stdout
7. On no-match or multiple-match: write error to stderr, exit non-zero

### Four-Tier Matching Engine

Each tier falls through to the next on no match.  All stop on first success
or on a multiple-match error.

| Tier | Strategy | Implementation |
|---|---|---|
| 1 — Exact | `Ada.Strings.Fixed.Index` substring search | `Try_Exact_Match` |
| 2 — Whitespace | Line-split, trim trailing whitespace, slide trimmed needle over trimmed haystack | `Try_Whitespace_Match` |
| 3 — Fuzzy | Per-line regex with `[ \t]*\r?\n` between lines, using GNAT.Regpat | `Try_Fuzzy_Match` |
| 4 — Similarity | Sliding-window per-line Levenshtein similarity; threshold 0.95 | `Try_Similarity_Match` |

### Output

- Unified diff on stdout (line-oriented, single contiguous edit)
- Similarity matches emit a `## Similarity match (XX% similar)` note before the diff
- All errors go to stderr

---

## Development Rules

### Compiler Flags (Strict)

All code must compile clean with the flags in `aged.gpr`:
`-Og -g -gnatwa -gnatVa -gnaty3 -gnatya -gnatyA -gnatyB -gnatyb -gnatyc`
`-gnaty-d -gnatye -gnatyf -gnatyh -gnatyi -gnatyI -gnatyk -gnatyl -gnatym`
`-gnatyn -gnatyO -gnatyp -gnatyr -gnatyS -gnatyt -gnatyu -gnatyx -gnatW8`

No compiler warnings of any kind are tolerated in production code.  Use
`pragma Warnings (Off/On)` only when unavoidable and document why.

### Build Commands

```sh
# Build production and tests
alr exec -- gprbuild -P aged.gpr
alr exec -- gprbuild -P tests/aged_tests.gpr
./tests/aged_test_harness

# CLI acceptance tests
bash tests/cli_tests.sh

# Quick smoke test
printf 'hello world\n' > /tmp/test.txt
printf 'hello\n---\nHELLO\n' | ./bin/aged -d --- /tmp/test.txt
cat /tmp/test.txt
```

### Editing Discipline

1. **Spec-first.** When adding a new subprogram, declare it in the `.ads`
   specification before implementing in the `.adb` body.
2. **One package per file pair.** Each public package has its own `.ads`+`.adb`.
3. **Private helper units.** Subprograms used only within a package body go
   in the package body's declarative part, not in the spec.
4. **No `use` clauses in spec files** except for private parts.  Use
   qualified names (`Aged_Utilities.Detect_EOL`) or local renames.
5. **3-space indentation** (enforced by `-gnaty3`).
6. **No horizontal tabs** (`-gnatyh`).  Use spaces.
7. **No trailing blanks** at end of lines (`-gnatyb`).
8. **LF line endings only** (not CRLF; `-gnaty-d` disables CRLF check since
   the tool must handle CRLF in *input* files, but source must be LF).
9. **Keyword casing:** all-lowercase (`-gnatyk`).
10. **Identifier casing:** consistent with declaration (`-gnatyr`).

### Testing Discipline

1. Every new subprogram must have at least one corresponding test.
2. Tests live in `tests/` with the naming convention `aged_<unit>_tests.ads/.adb`.
3. Test packages are **child packages** of the unit under test when they
   need access to private declarations (e.g. `Aged_Match.Tests`).
4. Run the full test suite before committing: `alr exec -- gprbuild -P aged.gpr && alr exec -- gprbuild -P tests/aged_tests.gpr && ./tests/aged_test_harness && bash tests/cli_tests.sh`.
5. All tests must pass clean — no failures, no errors.

### Problem/Change Log

Every defect, design change, or significant issue discovered during
development must be logged in `sdfs/problem_log.md` following the format:

```
### PL-NNN: Short title
- **Category:** <category> — <subcategory>
- **Priority:** Critical / High / Medium / Low
- **Opened:** YYYY-MM-DD
- **Closed:** YYYY-MM-DD (or blank if open)
- **Description:** ...
- **Resolution:** ...
```

### Component Development Log

Update `sdfs/component_log.md` at the end of each work session with:
- New files authored or modified
- Bug fixes with brief descriptions
- Algorithm notes for any non-obvious design decisions
- Updated test coverage status

### Structural Rules

1. Do not modify `config/aged_config.gpr` — it is auto-generated by Alire.
2. Do not change the public API of `Aged_Utilities` without updating all
   callers in both `src/` and `tests/`.
3. `Aged_Match.Find_And_Replace` is the sole public entry point to the
   matching engine.  The four `Try_*` functions are private.

---

## Known Limitations (Do Not Re-litigate Without Cause)

1. **GNAT.Regpat is POSIX ERE, not JavaScript regex.**  `\r?\n`, `[ \t]*`
   work but `\s`, `\d`, lookahead/lookbehind do not exist.  A PCRE2 binding
   would be required for full JavaScript regex compatibility.  This is a
   deliberate constraint for this build.
2. **Unified diff is line-oriented** for a single contiguous edit.  If
   old_str and new_str differ in line count, the diff still shows `-`/`+` ranges.
3. **Similarity match** strips identical leading/trailing lines before
   comparing and then splices by byte offset.  It is approximate by design;
   inspect similarity diffs carefully when modifying tier 4.
4. **No session/daemon mode.**  The tool is a one-shot Unix filter.  Each
   invocation reads the file, edits, writes, and exits.

## CLI safety and invocation rules

Use exactly one invocation per edit.  The canonical forms are:

```text
aged <file> <old_str> <new_str>
aged -d <delimiter> <file>
```

There is no `edit` subcommand.  Delimiter input must contain exactly one
delimiter line and should be supplied through the shell tool's `stdin` field.
Additional matching delimiter lines are errors.  Extra arguments
are rejected.  Successful writes are atomic, preserve mode bits, and reject
symbolic-link paths.
