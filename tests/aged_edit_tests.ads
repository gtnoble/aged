------------------------------------------------------------------------
--  Integration tests for Aged_Edit — testing internal helpers directly
--  without spawning a subprocess.  (Full CLI testing done via shell
--  in the acceptance test suite.)
------------------------------------------------------------------------

with AUnit;
with AUnit.Simple_Test_Cases;

package Aged_Edit_Tests is

   type Test is new AUnit.Simple_Test_Cases.Test_Case with null record;

   overriding function Name (T : Test) return AUnit.Message_String;

   overriding procedure Run_Test (T : in out Test);

end Aged_Edit_Tests;
