------------------------------------------------------------------------
--  Unit tests for Aged_Match — four-tier string-matching engine.
--  Child package so we can test private Try_* subprograms.
------------------------------------------------------------------------

with AUnit;
with AUnit.Simple_Test_Cases;

package Aged_Match.Tests is

   type Test is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding function Name (T : Test) return AUnit.Message_String;

   overriding procedure Run_Test (T : in out Test);

end Aged_Match.Tests;
