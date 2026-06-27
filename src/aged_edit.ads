------------------------------------------------------------------------
--  Edit subcommand orchestrator for aged.
--  Parses arguments, reads stdin (delimiter mode) or ARGV strings,
--  reads the target file, calls the matching engine, writes the
--  modified file, and emits a unified diff.
------------------------------------------------------------------------

package Aged_Edit is

   --  Entry point for the "edit" subcommand.
   --  Assumes that "edit" has already been consumed from ARGV by the
   --  main dispatcher.  Parses the remaining arguments, executes the
   --  edit, and writes the diff to stdout.  On error writes to stderr
   --  and sets a non-zero exit status.
   procedure Run;

end Aged_Edit;
