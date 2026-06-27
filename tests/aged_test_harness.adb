------------------------------------------------------------------------
--  AUnit test runner for the aged project.
------------------------------------------------------------------------

with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Suites;       use AUnit.Test_Suites;

with Aged_Utilities_Tests;
with Aged_Match.Tests;
with Aged_Diff_Tests;
with Aged_Edit_Tests;

procedure Aged_Test_Harness is
   function Suite return Access_Test_Suite is
      S : constant Access_Test_Suite := new Test_Suite;
   begin
      S.Add_Test (new Aged_Utilities_Tests.Test);
      S.Add_Test (new Aged_Match.Tests.Test);
      S.Add_Test (new Aged_Diff_Tests.Test);
      S.Add_Test (new Aged_Edit_Tests.Test);
      return S;
   end Suite;

   procedure Runner is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Runner (Reporter);
end Aged_Test_Harness;
