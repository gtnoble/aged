------------------------------------------------------------------------
--  Four-tier string-matching engine for aged.
------------------------------------------------------------------------

with Ada.Strings.Fixed;

with GNAT.Regpat;

pragma Warnings (Off);
with Ada.Strings.Unbounded;
pragma Warnings (On);

package body Aged_Match is

   use Ada.Strings.Unbounded;
   use Aged_Utilities;
   use type GNAT.Regpat.Match_Location;

   Sim_Threshold : constant Float := 0.95;
   Max_Map       : constant := 2000;

   type OA is array (Natural range <>) of Natural;
   type LA is array (Natural range <>) of Natural;

   type Line_Map is record
      N       : Natural;
      Offsets : OA (0 .. Max_Map);
      Lengths : LA (0 .. Max_Map);
   end record;

   function Build_Line_Map
      (Text : String; EOL : String) return Line_Map
   is
      LV : constant Line_Vector := Split_Lines (Text, EOL);
      NL : constant Natural     := LV_Length (LV);
      Map : Line_Map;
      Off : Natural := Text'First;
   begin
      Map.N := NL;
      for I in 0 .. NL - 1 loop
         Map.Offsets (I) := Off;
         Map.Lengths (I) := Length (LV_Element (LV, I));
         Off := Off + Map.Lengths (I) + EOL'Length;
      end loop;

      return Map;
   end Build_Line_Map;

   --  Tier 1 ---------------------------------------------------------

   function Try_Exact_Match
      (Text, Old_Str, New_Str : String) return Match_Result
   is
      C : Natural := 0;
      I : Natural := Text'First;
      P : Natural;
      Best_P : Natural := 0;
      R       : Match_Result;
   begin
      if Old_Str'Length = 0 then
         R.Kind := No_Match;
         R.Suggestion := To_Unbounded_String ("Empty search string");
         return R;
      end if;

      P := Ada.Strings.Fixed.Index (Text, Old_Str);
      if P = 0 then
         R.Kind := No_Match;
         return R;
      end if;

      Best_P := P;
      C := 1;
      I := P + Old_Str'Length;

      while I <= Text'Last loop
         P := Ada.Strings.Fixed.Index
            (Text (I .. Text'Last), Old_Str);
         exit when P = 0;
         C := C + 1;
         I := P + Old_Str'Length;
      end loop;

      if C > 1 then
         declare
            S : constant String := Natural'Image (C);
         begin
            R.Kind       := Multiple;
            R.Suggestion := To_Unbounded_String
               ("Multiple exact matches (" & S (2 .. S'Last)
                & "). Make it more specific.");
         end;
         return R;
      end if;

      R.Kind := Exact;
      declare
         Lead, Trail : Natural;
      begin
         Identical_Chars (Old_Str, New_Str, Lead, Trail);
         declare
            NLS : constant String := New_Str
               (New_Str'First + Lead .. New_Str'Last - Trail);
            Before : constant String :=
               (if Best_P = Text'First then ""
                else Text (Text'First .. Best_P - 1));
            After  : constant String :=
               (if Best_P + Old_Str'Length > Text'Last then ""
                else Text
                   (Best_P + Old_Str'Length .. Text'Last));
         begin
            R.Position.Start_Index := Best_P + Lead;
            R.Position.End_Index   :=
               Best_P + Old_Str'Length - Trail - 1;
            R.Position.Text := To_Unbounded_String (NLS);
            R.New_Text := To_Unbounded_String
               (Before & New_Str & After);
         end;
      end;

      return R;
   end Try_Exact_Match;

   --  Tier 2 ---------------------------------------------------------

   function Try_Whitespace_Match
      (Text, Old_Str, New_Str : String; EOL : String)
      return Match_Result
   is
      HL : constant Line_Vector := Split_Lines (Text, EOL);
      OL : constant Line_Vector := Split_Lines (Old_Str, EOL);
      NL : constant Line_Vector := Split_Lines (New_Str, EOL);
      NH : constant Natural     := LV_Length (HL);
      NO : constant Natural     := LV_Length (OL);
      HT : Line_Vector;
      ND : Line_Vector;
      R  : Match_Result;
      BL : Natural := 0;
   begin
      for I in 0 .. NH - 1 loop
         LV_Append (HT, To_Unbounded_String
            (Trim_Trailing_Whitespace
               (To_String (LV_Element (HL, I)))));
      end loop;

      for I in 0 .. NO - 1 loop
         LV_Append (ND, To_Unbounded_String
            (Trim_Trailing_Whitespace
               (To_String (LV_Element (OL, I)))));
      end loop;
      if LV_Length (ND) > 0 and then
         To_String (LV_Element (ND, LV_Length (ND) - 1)) /= ""
      then
         LV_Append (ND, Null_Unbounded_String);
      end if;

      declare
         NS : constant String  :=
            To_String (Join_Lines (ND, "" & ASCII.LF));
         NI : constant Integer := Integer (LV_Length (HT));
         NJ : constant Integer := Integer (LV_Length (ND));
         CT : Natural := 0;
      begin
         for I in 0 .. NI - NJ loop
            declare
               W : constant String := To_String (Join_Lines
                  (LV_Slice (HT, I, I + NJ - 1), "" & ASCII.LF));
            begin
               if W = NS then
                  CT := CT + 1;
                  BL := I;
               end if;
            end;
         end loop;

         if CT = 0 then
            R.Kind := No_Match;
            R.Suggestion :=
               To_Unbounded_String ("No whitespace-flexible match.");
            return R;
         elsif CT > 1 then
            R.Kind := Multiple;
            R.Suggestion := To_Unbounded_String
               ("Multiple whitespace-flexible matches."
                & " Make more unique.");
            return R;
         end if;
      end;

      declare
         Lead, Trail : Natural;
         Map : constant Line_Map := Build_Line_Map (Text, EOL);
         TO  : Line_Vector;
      begin
         for I in 0 .. NO - 1 loop
            LV_Append (TO, To_Unbounded_String
               (Trim_Trailing_Whitespace
                  (To_String (LV_Element (OL, I)))));
         end loop;

         Identical_Lines (TO, NL, Lead, Trail);

         declare
            SL : constant Natural := BL + Lead;
            EL : constant Natural := BL + NO - Trail;
            SI : Natural;
            EI : Natural;
            MN : Line_Vector;
         begin
            for I in Lead .. LV_Length (NL) - 1 - Trail loop
               LV_Append (MN, LV_Element (NL, I));
            end loop;

            SI := Map.Offsets (SL);
            if EL >= NH then
               EI := Text'Last + 1;
            else
               EI := Map.Offsets (EL);
            end if;

            R.Kind := Whitespace;
            R.Position.Start_Index := SI;
            R.Position.End_Index   := EI - 1;
            R.Position.Text        := Join_Lines (MN, EOL);

            declare
               B : constant String :=
                  Text (Text'First .. SI - 1);
               A : constant String :=
                  (if EI > Text'Last then ""
                   else Text (EI .. Text'Last));
               M : constant String :=
                  To_String (Join_Lines (MN, EOL));
            begin
               R.New_Text := To_Unbounded_String (B & M & A);
            end;

            return R;
         end;
      end;
   end Try_Whitespace_Match;

   --  Tier 3 ---------------------------------------------------------

   function Try_Fuzzy_Match
      (Text, Old_Str, New_Str : String; EOL : String)
      return Match_Result
   is
      function Img (N : Natural) return String is
         S : constant String := Natural'Image (N);
      begin
         return S (2 .. S'Last);
      end Img;

      OT_Trim : constant String :=
         (if Old_Str'Length > EOL'Length
            and then Old_Str
               (Old_Str'Last - EOL'Length + 1 .. Old_Str'Last)
               = EOL
          then Old_Str
               (Old_Str'First .. Old_Str'Last - EOL'Length)
          else Old_Str);
      HTE : constant Boolean := OT_Trim'Length < Old_Str'Length;
   begin

      declare
         OL  : constant Line_Vector := Split_Lines (OT_Trim, EOL);
         NL  : constant Natural     := LV_Length (OL);
         Ptn : Unbounded_String;
         R   : Match_Result;
      begin
         for I in 0 .. NL - 1 loop
            declare
               Esc : constant String :=
                  Escape_Regex (To_String (LV_Element (OL, I)));
            begin
               Append (Ptn, Esc);
               if I < NL - 1 or else HTE then
                  Append (Ptn, "[ \t]*\r?\n");
               else
                  Append (Ptn, "[ \t]*");
               end if;
            end;
         end loop;

         declare
            CT : Natural := 0;
            BS : Natural := 0;
            BE : Natural := 0;
            SO : Natural := Text'First;
            MA : GNAT.Regpat.Match_Array (0 .. 0)
               := (0 => GNAT.Regpat.No_Match);
            MC : constant GNAT.Regpat.Pattern_Matcher
               := GNAT.Regpat.Compile
                  (To_String (Ptn), GNAT.Regpat.Multiple_Lines);
         begin
            loop
               GNAT.Regpat.Match (MC, Text, MA, SO);
               exit when MA (0) = GNAT.Regpat.No_Match;
               CT := CT + 1;
               BS := MA (0).First;
               BE := MA (0).Last;
               SO := MA (0).Last + 1;
               exit when SO > Text'Last;
            end loop;

            if CT = 0 then
               R.Kind := No_Match;
               R.Suggestion :=
                  To_Unbounded_String ("No fuzzy match found.");
               return R;
            elsif CT > 1 then
               R.Kind := Multiple;
               R.Suggestion := To_Unbounded_String
                  ("Multiple fuzzy matches (" & Img (CT)
                   & "). Try including more context.");
               return R;
            end if;

            R.Kind := Fuzzy;
            R.Position.Start_Index := BS;
            R.Position.End_Index   := BE;
            R.Position.Text        := To_Unbounded_String (New_Str);
            declare
               B : constant String :=
                  (if BS = Text'First then ""
                   else Text (Text'First .. BS - 1));
               A : constant String :=
                  (if BE = Text'Last then ""
                   else Text (BE + 1 .. Text'Last));
            begin
               R.New_Text := To_Unbounded_String
                  (B & New_Str & A);
            end;

            return R;
         end;
      end;
   end Try_Fuzzy_Match;

   --  Tier 4 ---------------------------------------------------------

   function Try_Similarity_Match
      (Text, Old_Str, New_Str : String; EOL : String)
      return Match_Result
   is
      OL : constant Line_Vector := Split_Lines (Old_Str, EOL);
      NO : constant Natural     := LV_Length (OL);
      FL : constant Line_Vector := Split_Lines (Text, EOL);
      NF : constant Natural     := LV_Length (FL);
      R  : Match_Result;
   begin
      if Code_Point_Length (Old_Str) > 1000 or else NO > 20 then
         R.Kind := No_Match;
         return R;
      elsif NF > 1000 or else NO = 0 or else NF < NO then
         R.Kind := No_Match;
         return R;
      end if;

      declare
         NW : constant Line_Vector := Split_Lines (New_Str, EOL);
         Lead, Trail : Natural;
         B_Ln   : Integer := -1;
         B_Off  : Natural := 0;
         B_Len  : Natural := 0;
         B_Sim  : Float   := 0.0;
         S_Off  : Natural := Text'First;
         Map    : constant Line_Map := Build_Line_Map (Text, EOL);
      begin
         Identical_Lines (OL, NW, Lead, Trail);

         if Lead + Trail >= NO then
            R.Kind := No_Match;
            return R;
         end if;

         for I in 0 .. NF - NO loop
            declare
               TS : Float   := 0.0;
               WL : Natural := 0;
               SI : Natural := 0;
               EI : Natural := 0;
            begin
               for J in 0 .. NO - 1 loop
                  declare
                     Sim : constant Float := Similarity
                        (To_String (LV_Element (OL, J)),
                         To_String (LV_Element (FL, I + J)));
                     Len : constant Natural := Length
                        (LV_Element (FL, I + J));
                  begin
                     TS := TS + Sim;
                     WL := WL + Len;
                     if J < Lead then
                        SI := SI + Len + EOL'Length;
                     end if;
                     if J >= NO - Trail then
                        EI := EI + Len + EOL'Length;
                     end if;
                  end;
               end loop;

               declare
                  AV : constant Float := TS / Float (NO);
               begin
                  if AV > Sim_Threshold and then AV > B_Sim then
                     B_Sim := AV;
                     B_Ln  := I + Lead;
                     B_Off := S_Off + SI;
                     B_Len := WL + (NO - 1) * EOL'Length - SI - EI;
                  end if;
               end;
            end;

            S_Off := S_Off + Map.Lengths (I) + EOL'Length;
         end loop;

         if B_Ln < 0 then
            R.Kind := No_Match;
            return R;
         end if;

         declare
            MN : Line_Vector;
            MS : constant Natural := B_Ln - Lead;
            AI : constant Natural := MS + NO - Trail;
         begin
            for K in Lead .. LV_Length (NW) - 1 - Trail loop
               LV_Append (MN, LV_Element (NW, K));
            end loop;

            declare
               Before_Str : constant String :=
                  (if B_Ln = 0 then ""
                   else To_String (Join_Lines
                      (LV_Slice (FL, 0, B_Ln - 1), EOL)));
               Middle_Str : constant String :=
                  To_String (Join_Lines (MN, EOL));
               Full_After : constant String :=
                  (if AI >= NF then ""
                   else EOL & To_String (Join_Lines
                      (LV_Slice (FL, AI, LV_Length (FL) - 1), EOL)));
            begin
               R.New_Text := To_Unbounded_String
                  (Before_Str & Middle_Str & Full_After);
            end;

            R.Kind             := Similarity;
            R.Similarity_Score := B_Sim;
            R.Position.Start_Index := B_Off;
            R.Position.End_Index   := B_Off + B_Len - 1;
            R.Position.Text        := Join_Lines (MN, EOL);

            declare
               Pct : constant String :=
                  Natural'Image (Natural (B_Sim * 100.0));
            begin
               R.Suggestion := To_Unbounded_String
                  ("Used similarity matching ("
                   & Pct (2 .. Pct'Last)
                   & "% similar). Verify the replacement.");
            end;

            return R;
         end;
      end;
   end Try_Similarity_Match;

   --  Main entry point -----------------------------------------------

   function Find_And_Replace
      (File_Content, Old_Str, New_Str : String;
       File_EOL : String) return Match_Result
   is
      R : Match_Result;
   begin
      if Old_Str'Length = 0 then
         R.Kind := No_Match;
         R.Suggestion := To_Unbounded_String ("Empty search string");
         return R;
      end if;
      R := Try_Exact_Match (File_Content, Old_Str, New_Str);
      if R.Kind /= No_Match then
         return R;
      end if;

      R := Try_Whitespace_Match
         (File_Content, Old_Str, New_Str, File_EOL);
      if R.Kind /= No_Match then
         return R;
      end if;

      R := Try_Fuzzy_Match
         (File_Content, Old_Str, New_Str, File_EOL);
      if R.Kind /= No_Match then
         return R;
      end if;

      R := Try_Similarity_Match
         (File_Content, Old_Str, New_Str, File_EOL);
      if R.Kind /= No_Match then
         return R;
      end if;

      R.Kind       := No_Match;
      R.Suggestion := To_Unbounded_String
         ("No match found. Try making your search string more"
          & " specific or checking for whitespace differences.");
      return R;
   end Find_And_Replace;

end Aged_Match;
