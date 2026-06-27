------------------------------------------------------------------------
--  Unified diff generator for the aged edit subcommand.
------------------------------------------------------------------------

with Aged_Utilities;

package body Aged_Diff is

   use Ada.Strings.Unbounded;
   use Aged_Utilities;

   function Img (N : Natural) return String is
      S : constant String := Natural'Image (N);
   begin
      return S (2 .. S'Last);
   end Img;

   function Unified_Diff
      (Old_Content     : String;
       New_Content     : String;
       File_Name       : String;
       EOL             : String;
       Context_Lines   : Natural := 3;
       Similarity_Note : String := "")
      return Unbounded_String
   is
      Old_Lines : constant Line_Vector := Split_Lines (Old_Content, EOL);
      New_Lines : constant Line_Vector := Split_Lines (New_Content, EOL);
      N_Old     : constant Natural := LV_Length (Old_Lines);
      N_New     : constant Natural := LV_Length (New_Lines);

      Prefix : Natural := 0;
      Suffix : Natural := 0;
   begin
      while Prefix < N_Old
        and then Prefix < N_New
        and then LV_Element (Old_Lines, Prefix)
               = LV_Element (New_Lines, Prefix)
      loop
         Prefix := Prefix + 1;
      end loop;

      while Suffix + Prefix < N_Old
        and then Suffix + Prefix < N_New
        and then LV_Element (Old_Lines, N_Old - 1 - Suffix)
               = LV_Element (New_Lines, N_New - 1 - Suffix)
      loop
         Suffix := Suffix + 1;
      end loop;

      if Prefix + Suffix >= N_Old
        and then Prefix + Suffix >= N_New
      then
         return Null_Unbounded_String;
      end if;

      declare
         Old_Start : constant Natural := Prefix + 1;
         Old_End   : constant Natural := N_Old - Suffix;
         New_Start : constant Natural := Prefix + 1;
         New_End   : constant Natural := N_New - Suffix;

         Ctx_OS : constant Natural :=
            (if Old_Start > Context_Lines
             then Old_Start - Context_Lines else 1);
         Ctx_OE : constant Natural :=
            Natural'Min (Old_End + Context_Lines, N_Old);

         Old_Len : constant Natural := Old_End - Old_Start + 1;
         New_Len : constant Natural := New_End - New_Start + 1;

         Result : Unbounded_String;
      begin
         Append (Result, "--- " & File_Name & EOL);
         Append (Result, "+++ " & File_Name & EOL);

         if Similarity_Note /= "" then
            Append (Result, Similarity_Note & EOL);
         end if;

         Append (Result, "@@ -"
            & Img (Old_Start) & "," & Img (Old_Len)
            & " +" & Img (New_Start) & "," & Img (New_Len)
            & " @@" & EOL);

         for I in Ctx_OS .. Old_Start - 1 loop
            Append (Result,
               " " & To_String (LV_Element (Old_Lines, I - 1)) & EOL);
         end loop;

         for I in Old_Start .. Old_End loop
            Append (Result,
               "-" & To_String (LV_Element (Old_Lines, I - 1)) & EOL);
         end loop;

         for I in New_Start .. New_End loop
            Append (Result,
               "+" & To_String (LV_Element (New_Lines, I - 1)) & EOL);
         end loop;

         for I in Old_End + 1 .. Ctx_OE loop
            Append (Result,
               " " & To_String (LV_Element (Old_Lines, I - 1)) & EOL);
         end loop;

         return Result;
      end;
   end Unified_Diff;

end Aged_Diff;
