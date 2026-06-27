------------------------------------------------------------------------
--  Unified diff generator for the aged edit subcommand.
--  Produces a unified diff between old and new file content after
--  a single contiguous edit.
------------------------------------------------------------------------

with Ada.Strings.Unbounded;

package Aged_Diff is

   --  Generate a unified diff.
   --
   --  Old_Content : full file content before the edit
   --  New_Content : full file content after the edit
   --  File_Name   : used for the --- / +++ header markers
   --  EOL         : end-of-line to use in output
   --  Context_Lines : unchanged lines to show around the change
   --  Similarity_Note : if non-empty, emitted as a comment before
   --                    the diff (used by tier 4 similarity match)
   --
   --  Returns empty string if the two contents are identical after
   --  trimming (no effective change).
   function Unified_Diff
      (Old_Content      : String;
       New_Content      : String;
       File_Name        : String;
       EOL              : String;
       Context_Lines    : Natural := 3;
       Similarity_Note  : String := "")
      return Ada.Strings.Unbounded.Unbounded_String;

end Aged_Diff;
