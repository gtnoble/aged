---
title: Project Plan — aged edit subcommand
project: aged
version: 1.0
date: 2026-06-27
status: draft (author control)
---

# Project Plan — aged `edit` subcommand

## 1. Overview

### 1.1 Purpose

This project delivers the `edit` subcommand of the `aged` Ada CLI application.
The `edit` tool performs a string-replacement edit on a single file, implementing
the same multi-tier matching algorithm used by the vscode-copilot-chat extension's
`replace_string_in_file` / `edit` tool.  The binary accepts ARGV and stdin
following traditional Unix CLI conventions — no JSON protocol — so that an
LLM coding agent can invoke it directly as a shell tool.

### 1.2 Scope

- **In scope:** One subcommand, `aged edit <file>`, that reads an `old_str` and
  `new_str` from stdin (separated by a delimiter), matches `old_str` in the file
  using a four-tier strategy, replaces it with `new_str`, writes the file, and
  emits a unified diff to stdout. A man page (`aged(1)`) shall be produced and installed to `share/man/man1/`.
- **Out of scope for this build:** All other subcommands (`read`, `create`,
  `grep`, `glob`, `ls`, `bash`, `insert`).  These remain available to agents
  through standard shell tools.

### 1.3 Relationship to other plans

This document is the sole project plan.  A Test Plan is incorporated within it
(§5).  No separate Installation Plan or Handover Plan exists (both tailored out).

## 2. Referenced Documents

| Reference | Document |
|---|---|
| [PP] | This Project Plan |
| [SRS] | Software Requirements Spec (`requirements/srs.md`, to be produced) |
| [SDD] | Software Design Description (`design/sdd.md`, to be produced) |
| [STD] | Test Description (`tests/test_description.md`, to be produced) |
| [STR] | Test Report (`tests/test_report.md`, to be produced) |
| [SDF] | Component development log (`sdfs/edit_tool.sdf.md`) |
| [PL]  | Problem/change log (`sdfs/problem_log.md`) |
| [VCC] | vscode-copilot-chat source: `src/extension/tools/node/editFileToolUtils.tsx` |

## 3. Overview of Required Work

### 3.1 Software products

A single executable, `bin/aged`, containing one subcommand `edit`, and a man page (`share/man/man1/aged.1`).

### 3.2 Prerequisite analysis

The matching algorithm in [VCC] implements four strategies tried in sequence:

1. **Exact match** — `indexOf(oldStr)` in file content.
2. **Whitespace-flexible match** — trim each line, rejoin, search for trimmed block.
3. **Line-by-line fuzzy match** — per-line regex with flexible trailing whitespace and newlines.
4. **Similarity match** — Levenshtein distance over a sliding window of lines; threshold 0.95.

After matching, leading and trailing lines identical between `oldStr` and `newStr`
are stripped from the diff.  A unified diff is generated and returned.

### 3.3 Build strategy

**Single build.**  One delivery of the `edit` subcommand, fully tested.

## 4. Plans for Each Active Activity

### 4.1 Development process

**Lifecycle model:** Modified waterfall with iteration within phases.

**Activity sequencing (planned):**

| Phase | Activity | Output | Estimated effort |
|---|---|---|---|
| 1 | Requirements analysis (§5.5) | [SRS] | 1 session |
| 2 | Software design (§5.6) | [SDD] | 1 session |
| 3 | Implementation & unit testing (§5.7) | source + [SDF] | 2–3 sessions, plus man page authoring |
| 4 | Integration testing (§5.8) | [SDF] updates | 1 session |
| 5 | Acceptance testing (§5.9) | [STD], [STR] | 1 session |
| — | Joint reviews (§5.18) | Review records | At end of each phase |

### 4.2 General requirements

- **Development methods:** Ada 2012, GNAT FSF toolchain via Alire.
- **Standards:** Ada Quality and Style Guide (formatting, naming, comments).
  Indentation 3 spaces. Line length 72 characters primary, 79 alternate.
  All `-gnaty*` compiler style checks enabled per `aged_config.gpr`.
- **Reusable software:** None incorporated.  All code written fresh in Ada,
  using only standard library packages (`Ada.Command_Line`, `Ada.Text_IO`,
  `Ada.Directories`, `Ada.Strings.Unbounded`, `GNAT.Regpat` for regex,
  `GNAT.OS_Lib` for subprocess spawning if needed).
- **Critical requirements:** None designated.
- **Rationale recording:** Significant algorithm decisions recorded in [SDD]
  and in component development log [SDF].

### 4.3 Project planning & oversight

- Project Plan reviewed and acknowledged by user before proceeding.
- Requirements Spec and Design Description presented to user for separate
  acknowledgement at their respective gates.
- Progress reviewed at end of each phase via informal joint review.

### 4.4 Development environment

| Element | Tool |
|---|---|
| OS | Linux (Ubuntu, x86_64) |
| Compiler | GNAT FSF (via `gcc-gnat`) |
| Build | `gprbuild` with Alire-managed project |
| Editor | acme / plan9port |
| Version control | git |
| Project library | This repository (`/home/gtnoble/Projects/aged`) |
| Test environment | Same machine, same GNAT toolchain |
| Non-deliverable tools | `gprbuild`, `gcc-gnat`, shell script test harness |

### 4.5 Tailoring record

| § Activity | Active? | Rationale |
|---|---|---|
| §5.1 Project planning | Yes | Always |
| §5.2 Dev environment | Yes | Always |
| §5.3 System requirements | **Waived** | Software-only system, single component — no system-level reqs distinct from component reqs |
| §5.4 System design | **Waived** | Same rationale |
| §5.5 Software requirements | Yes | Always |
| §5.6 Software design | Yes | Always |
| §5.7 Implementation & unit | Yes | Always |
| §5.8 Integration & testing | Yes | Always |
| §5.9 Acceptance testing | Yes | Always |
| §5.10 HW/SW integration | **Waived** | No hardware components |
| §5.11 System acceptance | **Waived** | Single-component system |
| §5.12 Prepare for use | **Waived** | Developer-use tool only, no user deployment sites |
| §5.13 Prepare for handover | **Waived** | No separate maintenance team |
| §5.14 Configuration mgmt | Yes | Always |
| §5.15 Product evaluation | Yes | Always |
| §5.16 Quality assurance | Yes (inline) | Per independence limitation |
| §5.17 Corrective action | Yes | Always |
| §5.18 Joint reviews | Yes | At phase gates |
| §5.19.1 Risk management | Yes | |
| §5.19.2 Management indicators | Yes | At each review |
| §5.19.3 Security & privacy | **Waived** | No security/privacy reqs on dev process or product |
| §5.19.4 Subagent management | **Waived** | No subagents planned |
| §5.19.7 Process improvement | Yes | After build completion |

### 4.6 Software requirements analysis

Approach: Derive requirements from [VCC] algorithm description.  Produce [SRS]
covering functional behaviour, input/output format, algorithmic strategy,
error conditions, and resource constraints.  Verification method specified
per requirement.

### 4.7 Software design

Approach: Ada packages organised around concerns — CLI argument parsing,
stdin protocol handling, file I/O, the four-tier match algorithm, diff
generation, and error reporting.  Produce [SDD] with component-wide decisions,
architectural design (package diagram), and detailed design (subprogram
signatures and algorithm descriptions).

### 4.8 Implementation & unit testing

**Coding standards:** Ada Quality and Style Guide as loaded.  Strict `-gnaty*`
checks enforced.  Named blocks, named loops, one declaration/statement per
line, named `end` statements.

**Unit test approach:** Test each subprogram in isolation.  Test the matching
algorithm with hand-crafted cases covering: exact match, no match, multiple
exact matches, whitespace-flexible match, fuzzy match, similarity match,
empty strings, binary content, EOL variants (LF / CRLF).

**Records:** Test cases and results in [SDF].

The man page (`share/man/man1/aged.1`) shall be authored in
`mdoc(7)` or `roff(7)` format during implementation, concurrent
with interface stabilisation.

### 4.9 Integration testing

Integrate all packages into the final binary.  Test the full `edit`
subcommand end-to-end via shell invocation.  Cover: one-line edit, multi-line
edit, edit at file boundaries, edit with Unicode, edit on empty file, error
cases (file not found, no match, multiple matches).

### 4.10 Acceptance testing

Test the binary as a black box against the requirements in [SRS].  Produce
[STD] (test cases with inputs, expected outputs, evaluation criteria) and
[STR] (results).  Apply independence limitation: state that I am evaluating
my own work and invite user independent review.

### 4.11 Configuration management

- **Levels:** Author control (working drafts) → project-level (committed to git).
- **Identification:** Each artifact identified by filename + git commit hash.
- **Change control:** All changes to committed artifacts recorded in [PL].
- **Status accounting:** Git log + [PL] for open items.
- **Audits:** Informal review at phase gates; no formal audit.
- **Master copies:** git repository.

### 4.12 Product evaluation

Before presenting each work product to the user, evaluate against the
criteria in `documents.md` Part 2.  Record evaluation outcome.  Deficiencies
resolved before presentation or noted with a plan.

### 4.13 Quality assurance

Performed inline with product evaluation.  Independence limitation flagged
at each evaluation.  QA records kept in [SDF].

### 4.14 Corrective action

Problem/change log maintained in `sdfs/problem_log.md`.  Each entry assigned
category and priority per `documents.md` Part 3.  Closed-loop: report,
track, resolve, verify, close.

### 4.15 Joint reviews

| Review | When | Type |
|---|---|---|
| Requirements review | After [SRS] delivered | Software requirements review |
| Design review | After [SDD] delivered | Software design review |
| Test readiness | Before acceptance testing | Test readiness review |
| Test results | After acceptance testing | Test results review |

### 4.16 Risk management

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| String-matching algorithm differs from VSCode behaviour in edge cases | Medium | High — agent trust depends on correctness | Comprehensive unit tests of each tier; fuzz testing with random edits |
| GNAT regex differences from JavaScript (RegExp vs Regpat) | Medium | Medium — affects fuzzy match tier | Test with known Copilot-like patterns; document differences |
| Unicode / multi-byte character handling | Low | Medium — most code edits are ASCII | Test with UTF-8 content; Ada's Wide_Wide_String if needed |

### 4.17 Management indicators

Will be reported at each joint review:
- Requirements volatility
- Component progress
- Open problems
- Milestone status

### 4.18 Process improvement

After build completion, assess the process and propose improvements for any
future builds.  Record in Project Plan update.

## 5. Test Plan

### 5.1 Scope

Component acceptance testing of the `aged edit` subcommand.  Combined with
unit and integration testing.

### 5.2 Test environment

Same development machine: Linux x86_64, GNAT FSF, `gprbuild`.

### 5.3 Test identification

| Level | Scope |
|---|---|
| Unit | Each Ada subprogram in isolation |
| Integration | `aged edit` end-to-end via shell |
| Acceptance | Black-box against [SRS] requirements |

### 5.4 Classes of tests

- Functional: correct edit for each match tier.
- Boundary: empty file, single line, file edges.
- Erroneous input: no match, multiple matches, missing arguments, binary content.
- Regression: all tests re-run after any change.

### 5.5 Requirements traceability

To be completed in [STD] after [SRS] is baselined.

## 6. Resources

| Resource | Specification |
|---|---|
| Development machine | Linux x86_64, GNAT FSF 13+ |
| Build tool | gprbuild via Alire |
| Test data | Hand-crafted test files in `tests/` |
| External dependencies | None beyond standard GNAT libraries |

## 7. Risk Register

See §4.16 above.  Updated at each review.

## 8. Notes

- The workspace is `/home/gtnoble/Projects/aged`.
- The existing `aged.gpr` will be updated to add new source files as they are created.
- The reference implementation in vscode-copilot-chat at `editFileToolUtils.tsx` is the
  authoritative source for the algorithm.  The Ada implementation traces to it.
