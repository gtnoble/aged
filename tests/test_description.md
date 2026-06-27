# Test Description — aged

## Test environment

- OS: Linux x86_64
- Compiler: GNAT 15.2.1 (Alire toolchain)
- Build: gprbuild 25.0.0
- Test framework: AUnit 26.0.0
- Machine: same as development

## Test suites

### Aged_Utilities_Tests (17 sub-tests)

| # | Test | Input | Expected | Tier |
|---|---|---|---|---|
| 1 | Detect_EOL LF | "hello\nworld" | returns "\n" | Unit |
| 2 | Detect_EOL CRLF | "hello\r\nworld" | returns "\r\n" | Unit |
| 3 | Detect_EOL empty | "" | returns "\n" (default) | Unit |
| 4 | Is_Binary no | "hello world" | False | Unit |
| 5 | Is_Binary yes | "abc\0def" | True | Unit |
| 6 | Similarity identical | "abc", "abc" | 1.0 | Unit |
| 7 | Similarity empty | "", "abc" | 0.0 | Unit |
| 8 | Similarity partial | "kitten", "sitting" | 0.3 < x < 0.8 | Unit |
| 9 | Split_Lines LF | "a\nb" | 2 lines: "a", "b" | Unit |
| 10 | Split_Lines empty | "" | 1 empty line | Unit |
| 11 | Join_Lines | ["a","b"] with "\n" | "a\nb" | Unit |
| 12 | Trim_Trailing spaces | "abc   " | "abc" | Unit |
| 13 | Trim_Trailing tabs | "abc\t\t" | "abc" | Unit |
| 14 | Identical_Lines | 3 lines vs 3 matching ends | lead=1, trail=1 | Unit |
| 15 | Identical_Chars | "abcXYZdef", "abc123def" | lead=3, trail=3 | Unit |
| 16 | Normalise_EOL | "a\r\nb" to LF | "a\nb" | Unit |
| 17 | Escape_Regex | "a.b", "a*b", "a(b" | "a\\.b", "a\\*b", "a\\(b" | Unit |

### Aged_Match.Tests (13 sub-tests)

| # | Test | Input | Expected | Tier |
|---|---|---|---|---|
| 1 | Exact match single | "hello world", old="hello", new="HELLO" | Kind=Exact, New="HELLO world" | Unit |
| 2 | Exact no match | "hello", old="world", new="XXX" | Kind=No_Match | Unit |
| 3 | Exact multiple | "aaa bbb aaa", old="aaa", new="XXX" | Kind=Multiple | Unit |
| 4 | Exact empty old | "text", old="", new="XXX" | Kind=No_Match | Unit |
| 5 | Whitespace match | "foo  \nbar\t\n", old="foo\nbar\n", new="FOO\nBAR\n" | Kind=Whitespace, New="FOO\nBAR" | Unit |
| 6 | Whitespace no match | "aaa\nbbb\n", old="ccc\n", new="" | Kind=No_Match | Unit |
| 7 | Fuzzy match | "line1  \nline2\t\n", old="line1\nline2\n", new="L1\nL2\n" | Kind=Fuzzy, New="L1\nL2\n" | Unit |
| 8 | Fuzzy no match | "aaa\nbbb\n", old="ccc\n", new="" | Kind=No_Match | Unit |
| 9 | Similarity match | long nearly identical strings (~30 chars, 1 diff) | Kind=Similarity, score >0.95 | Unit |
| 10 | Similarity too large | old_str 1001 chars | Kind=No_Match | Unit |
| 11 | FnR chooses tier 1 | "hello world", old="world", new="earth" | Kind=Exact | Integration |
| 12 | FnR falls back to tier 2 | "foo   \nbar\t\n", old="foo\nbar\n", new="F\nB\n" | Kind=Whitespace | Integration |
| 13 | FnR no match all tiers | "hello", old="xyznonexistent", new="XXX" | Kind=No_Match | Integration |

### Aged_Diff_Tests (5 sub-tests)

| # | Test | Input | Expected | Tier |
|---|---|---|---|---|
| 1 | Basic replacement | old="hello\nworld\n", new="hello\nWORLD\n" | valid unified diff with ---/+++ header, @@ hunk, - + lines | Unit |
| 2 | Addition | old="line1\n", new="line1\nline2\n" | non-empty diff | Unit |
| 3 | Deletion | old="line1\nline2\n", new="line1\n" | non-empty diff | Unit |
| 4 | No change | old="same\n", new="same\n" | empty string | Unit |
| 5 | Similarity note | old="old\n", new="new\n", note="## 95%" | non-empty diff with note | Unit |

### Aged_Edit_Tests (5 sub-tests)

| # | Test | Input | Expected | Tier |
|---|---|---|---|---|
| 1 | EOL detection | "hello\nthis is line 2\nthis is line 3\n" | Detect_EOL = "\n" | Integration |
| 2 | Binary check | same content | Is_Binary = False | Integration |
| 3 | EOL normalise no-op | "line 2" to LF | same string | Integration |
| 4 | Match engine | same content, old="line 2", new="replaced line" | Kind=Exact, new content non-empty | Integration |
| 5 | Diff generation | old/new file content | non-empty diff | Integration |
| 6 | Empty old_str rejection | old="", new="something" | Kind=No_Match | Integration |
| 7 | Multiple matches | "x x", old="x", new="y" | Kind=Multiple | Integration |

## Requirements traceability

| Requirement | Test(s) |
|---|---|
| R-010 (four-tier) | Aged_Match tests 1-10 |
| R-011 (exact match) | Aged_Match tests 1-4 |
| R-012 (whitespace match) | Aged_Match tests 5-6 |
| R-013 (fuzzy match) | Aged_Match tests 7-8 |
| R-014 (similarity match) | Aged_Match tests 9-10 |
| R-016 (no match) | Aged_Match test 13 |
| R-020 (unified diff) | Aged_Diff tests 1-5 |
| R-030 (EOL detection) | Aged_Utilities tests 1-3 |
| R-031 (EOL normalisation) | Aged_Utilities test 16 |
| R-040 (binary detection) | Aged_Utilities tests 4-5 |
| R-073 (man page) | Inspection |
| R-080 (UTF-8 encoding) | Inspection |
| R-081 (code-point similarity) | Aged_Utilities tests (to be added) |
| R-082 (code-point length limits) | Aged_Match tests (to be added) |

## Acceptance test cases (manual / CLI)

| TC | Command | Expected out | Expected exit |
|---|---|---|---|
| TC-001 | `aged` (no args) | usage to stderr | 1 |
| TC-002 | `aged test.txt "old" "new"` | unified diff to stdout | 0 |
| TC-010 | `aged test.txt "old" "new"` (ARGV mode) | diff to stdout | 0 |
| TC-011 | `aged -d DELIM test.txt` with stdin | diff to stdout | 0 |
| TC-020 | `aged test.txt "old" "new"` | valid unified diff format | 0 |
| TC-050 | `aged /nonexistent "old" "new"` | "error: file not found" to stderr | 1 |
| TC-054 | `aged test.txt "" "new"` | "error: empty old_str" to stderr | 1 |
| TC-055 | `aged test.txt` (wrong args) | usage to stderr | 1 |
