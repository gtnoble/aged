------------------------------------------------------------------------
--  Unit tests for Aged_Utilities — EOL detection, binary detection,
--  Levenshtein similarity, line splitting/joining, EOL normalisation,
--  identical lines/chars, regex escaping.
------------------------------------------------------------------------

with AUnit;
with AUnit.Simple_Test_Cases;

package Aged_Utilities_Tests is

   type Test is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding function Name (T : Test) return AUnit.Message_String;

   overriding procedure Run_Test (T : in out Test);

end Aged_Utilities_Tests;
