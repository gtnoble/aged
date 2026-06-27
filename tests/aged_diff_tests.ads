------------------------------------------------------------------------
--  Unit tests for Aged_Diff — unified diff generator.
------------------------------------------------------------------------

with AUnit;
with AUnit.Simple_Test_Cases;

package Aged_Diff_Tests is

   type Test is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding function Name (T : Test) return AUnit.Message_String;

   overriding procedure Run_Test (T : in out Test);

end Aged_Diff_Tests;
