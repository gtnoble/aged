# Problem/Change Log — aged edit subcommand

## Open Items

None.

## Closed Items

### PL-001: File reading drops newlines
- **Category:** Defect — algorithm implementation
- **Priority:** Critical
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** `Ada.Text_IO.Get` silently skips LF/CRLF line terminators,
  causing the entire file to be read as a single line. This broke all
  line-based matching tiers and made diffs show everything on one line.
- **Resolution:** Replaced `loop Get/Append` with `End_Of_File`/`End_Of_Line`
  loop that inserts `ASCII.LF` at each line boundary.

### PL-002: Try_Exact_Match uses stale P variable
- **Category:** Defect — variable lifetime
- **Priority:** Critical
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** The counting loop reused `P`, setting it to 0 when the
  search is exhausted. The `else` branch (exactly one match) then used `P`
  (now 0) as the match position, causing replacements to be spliced at
  position 0 instead of the actual match location.
- **Resolution:** Introduced `Best_P` variable captured before the counting
  loop terminates.

### PL-003: Try_Fuzzy_Match CONSTRAINT_ERROR
- **Category:** Defect — Ada language (constrained String assignment)
- **Priority:** High
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** `OT` was a constrained `String` variable initialized from
  `Old_Str`. When the trailing EOL was stripped, assigning the shorter slice
  back to `OT` raised a CONSTRAINT_ERROR (length check failed) because the
  new slice was shorter than the original constrained bounds.
- **Resolution:** Replaced with `OT_Trim` constant expression and `HTE`
  constant Boolean computed at declaration time.

### PL-004: Try_Fuzzy_Match early exit prevents match counting
- **Category:** Defect — loop logic
- **Priority:** High
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** `exit when MA(0).Last >= Text'Last` was placed before
  `CT := CT + 1`, exiting the loop before the match was counted. This caused
  fuzzy match to always report No_Match even when the regex matched.
- **Resolution:** Removed the premature exit. The `exit when SO > Text'Last`
  guard suffices to prevent infinite loops on zero-length matches.

### PL-005: LV_Slice range check failure with B_Ln=0
- **Category:** Defect — boundary condition
- **Priority:** High
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** In Try_Similarity_Match, when the best matching window
  starts at line 0 (`B_Ln = 0`), `LV_Slice(FL, 0, -1)` was called because
  `B_Ln - 1` underflows to Natural'Last in the Before_Str construction,
  causing a CONSTRAINT_ERROR range check failure.
- **Resolution:** Added `if B_Ln = 0 then ""` guard; only construct the
  Before_Str slice when lines precede the match.

### PL-006: Compiler warnings
- **Category:** Quality — style compliance
- **Priority:** Low
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** Multiple `-gnatw*` and `-gnaty*` warnings:
  redundant with clauses, duplicate blank lines, unreferenced exception
  names, unused use clauses.
- **Resolution:** Each warning addressed individually. Remaining warnings
  in test harness (`-gnatw_a` for anonymous access allocators) are acceptable
  in test code.

### PL-007: Similarity match test data had low similarity
- **Category:** Quality — test data
- **Priority:** Low
- **Opened:** 2026-06-27
- **Closed:** 2026-06-27
- **Description:** Original similarity test used "kitten"/"sitting" variants
  with per-line Levenshtein similarity well below the 0.95 threshold.
- **Resolution:** Replaced test data with long nearly-identical strings
  (30-char repeating patterns with single character difference) to ensure
  per-line similarity exceeds 0.95.
