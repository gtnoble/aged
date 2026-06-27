------------------------------------------------------------------------
--  Main entry point for aged.
--  Parses arguments, reads stdin (delimiter mode) or ARGV strings,
--  reads the target file, calls the matching engine, writes the
--  modified file, and emits a unified diff.
------------------------------------------------------------------------

package Aged_Edit is

   --  Entry point for aged.
   --  Reads arguments from ARGV directly.
   --  Parses the arguments, executes the edit pipeline,
   --  and writes the diff to stdout.  On error writes to stderr
   --  and sets a non-zero exit status.
   procedure Run;

end Aged_Edit;
