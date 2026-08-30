# Test Description — aged

## Test environment

- OS: Linux x86_64
- Compiler: GNAT FSF via Alire
- Build: `alr exec -- gprbuild`
- Test framework: AUnit 26.0.0
- Acceptance driver: `tests/cli_tests.sh`

## Test suites

### Aged_Utilities_Tests (20 sub-tests)

Covers LF/CRLF/empty EOL detection, binary detection, UTF-8 code-point
similarity and length, line splitting/joining, whitespace trimming, identical
line/character detection, EOL normalization, and regex escaping.

### Aged_Match.Tests (17 sub-tests)

Covers exact success/no-match/multiple/empty cases, whitespace matching,
fuzzy matching and no-match cases, similarity matching and size limits, full
pipeline tier selection, UTF-8 code-point limits, and the old/new equality
similarity guard.

### Aged_Diff_Tests (5 sub-tests)

Covers basic replacement, addition, deletion, no-change output, and similarity
notes.

### Aged_Edit_Tests (7 logical checks)

Covers EOL detection, binary checking, EOL normalization, match-engine
integration, diff generation, empty search rejection for non-empty content, and
multiple-match rejection.  These tests exercise packages directly and do not
spawn a subprocess.

### CLI acceptance tests

`tests/cli_tests.sh` executes the built `bin/aged` process once per case and
captures stdout, stderr, exit status, and resulting bytes.  It covers:

| Case | Expected result |
|---|---|
| ARGV edit | exit 0, diff on stdout, file changed |
| Extra ARGV argument | exit 1, usage error, file unchanged |
| No effective change | exit 1, diagnostic on stderr |
| Delimiter edit | exit 0, delimiter excluded from both strings |
| Multiple delimiter lines | exit 1, diagnostic, file unchanged |
| Missing delimiter | exit 1, file unchanged |
| Multiline ARGV edit | exact multiline replacement |
| Fuzzy prefix rejection | longer non-whitespace suffix is not matched |
| Similarity edit | line boundary preserved and similarity note emitted |
| Empty-file insertion | empty `old_str` inserts `new_str` |
| Empty replacement | delimiter mode deletes matched content |
| CRLF edit | CRLF bytes preserved |
| UTF-8 delimiter edit | UTF-8 bytes preserved |
| >2,000-line whitespace edit | no fixed line-map ceiling |
| Binary file | exit 1 and file unchanged |
| Symbolic-link path | exit 1; link, target, and mode unchanged |
| Missing file | exit 1 and file-not-found diagnostic |

## Requirements traceability

| Requirement | Verification |
|---|---|
| R-001–R-008 | CLI acceptance cases |
| R-010–R-016 | Aged_Match.Tests and CLI tier cases |
| R-020–R-022 | Aged_Diff_Tests and CLI diff/no-op cases |
| R-030–R-031 | Aged_Utilities_Tests and CLI CRLF case |
| R-040 | Aged_Utilities_Tests and CLI binary case |
| R-050–R-057 | CLI error, delimiter, empty, argument, and symlink cases |
| R-060–R-062 | Source inspection and CLI large-file case |
| R-071–R-073 | Source/test/man-page inspection |
| R-080–R-082 | Aged_Utilities.Tests, Aged_Match.Tests, and CLI UTF-8 case |

## Execution

From the repository root:

```sh
alr exec -- gprbuild -P aged.gpr
bash tests/cli_tests.sh
alr exec -- gprbuild -P tests/aged_tests.gpr
./tests/aged_test_harness
```
