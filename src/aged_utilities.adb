------------------------------------------------------------------------
--  Shared helpers for the aged edit subcommand.
------------------------------------------------------------------------

with Ada.Characters.Latin_1;
with Ada.Strings.Fixed;

package body Aged_Utilities is

   use Ada.Characters.Latin_1;
   use Ada.Strings.Unbounded;

   LF_Str   : constant String := "" & LF;
   CRLF_Str : constant String := "" & CR & LF;

   procedure LV_Append
      (LV   : in out Line_Vector;
       Item :        Unbounded_String)
   is
   begin
      US_Vectors.Append (LV.V, Item);
   end LV_Append;

   function LV_Element
      (LV    : Line_Vector;
       Index : Natural) return Unbounded_String
   is
   begin
      return US_Vectors.Element (LV.V, Index);
   end LV_Element;

   function LV_Length (LV : Line_Vector) return Natural is
   begin
      return Natural (US_Vectors.Length (LV.V));
   end LV_Length;

   function LV_Slice
      (LV    : Line_Vector;
       First : Natural;
       Last  : Natural) return Line_Vector
   is
      Result : Line_Vector;
   begin
      for I in First .. Last loop
         LV_Append (Result, LV_Element (LV, I));
      end loop;

      return Result;
   end LV_Slice;

   function Detect_EOL (Content : String) return String is
      Limit : constant Natural :=
         Natural'Min (Content'Length, 4096);
   begin
      for I in Content'First .. Content'First + Limit - 1 loop
         if Content (I) = CR
           and then I + 1 <= Content'First + Limit - 1
           and then Content (I + 1) = LF
         then
            return CRLF_Str;
         end if;
      end loop;

      return LF_Str;
   end Detect_EOL;

   function Is_Binary (Content : String) return Boolean is
      Limit : constant Natural :=
         Natural'Min (Content'Length, 8000);
   begin
      for I in Content'First .. Content'First + Limit - 1 loop
         if Content (I) = NUL then
            return True;
         end if;
      end loop;

      return False;
   end Is_Binary;

   type Row_Type is array (Natural range <>) of Natural;

   function Similarity (A, B : String) return Float is

      function Min (X, Y, Z : Natural) return Natural is
         M : constant Natural := Natural'Min (X, Y);
      begin
         return Natural'Min (M, Z);
      end Min;

   begin
      if A = B then
         return 1.0;
      elsif A'Length = 0 or else B'Length = 0 then
         return 0.0;
      end if;

      declare
         Prev : Row_Type (0 .. B'Length);
         Curr : Row_Type (0 .. B'Length);
         Max_Len : constant Float :=
            Float'Max (Float (A'Length), Float (B'Length));
      begin
         for J in 0 .. B'Length loop
            Prev (J) := J;
         end loop;

         for I in 1 .. A'Length loop
            Curr (0) := I;
            for J in 1 .. B'Length loop
               declare
                  Cost : constant Natural :=
                     (if A (A'First + I - 1)
                        = B (B'First + J - 1)
                      then 0 else 1);
               begin
                  Curr (J) := Min
                     (Prev (J) + 1,
                      Curr (J - 1) + 1,
                      Prev (J - 1) + Cost);
               end;
            end loop;
            Prev (0 .. B'Length) := Curr (0 .. B'Length);
         end loop;

         return 1.0 - Float (Prev (B'Length)) / Max_Len;
      end;
   end Similarity;

   function Split_Lines
      (S   : String;
       EOL : String) return Line_Vector
   is
      Result : Line_Vector;
      Start  : Natural := S'First;
      Pos    : Natural;
   begin
      if S'Length = 0 then
         LV_Append (Result, Null_Unbounded_String);
         return Result;
      end if;

      loop
         Pos := Ada.Strings.Fixed.Index
            (S (Start .. S'Last), EOL);

         if Pos = 0 then
            LV_Append (Result,
               To_Unbounded_String (S (Start .. S'Last)));
            exit;
         else
            LV_Append (Result,
               To_Unbounded_String (S (Start .. Pos - 1)));
            Start := Pos + EOL'Length;

            if Start > S'Last then
               LV_Append (Result, Null_Unbounded_String);
               exit;
            end if;
         end if;
      end loop;

      return Result;
   end Split_Lines;

   function Join_Lines
      (LV  : Line_Vector;
       EOL : String) return Unbounded_String
   is
      Result : Unbounded_String;
   begin
      if LV_Length (LV) = 0 then
         return Null_Unbounded_String;
      end if;

      for I in 0 .. LV_Length (LV) - 1 loop
         if I > 0 then
            Append (Result, EOL);
         end if;
         Append (Result, LV_Element (LV, I));
      end loop;

      return Result;
   end Join_Lines;

   function Trim_Trailing_Whitespace (S : String) return String is
      Last : Natural := S'Last;
   begin
      while Last >= S'First
        and then (S (Last) = ' ' or else S (Last) = HT)
      loop
         Last := Last - 1;
      end loop;

      if Last < S'First then
         return "";
      else
         return S (S'First .. Last);
      end if;
   end Trim_Trailing_Whitespace;

   procedure Identical_Lines
      (A, B     :        Line_Vector;
       Leading  :    out Natural;
       Trailing :    out Natural)
   is
      L       : Natural := 0;
      T       : Natural := 0;
      A_Last  : constant Natural := LV_Length (A);
      B_Last  : constant Natural := LV_Length (B);
   begin
      while L < A_Last
        and then L < B_Last
        and then LV_Element (A, L) = LV_Element (B, L)
      loop
         L := L + 1;
      end loop;

      while L + T < A_Last
        and then L + T < B_Last
        and then LV_Element (A, A_Last - 1 - T)
               = LV_Element (B, B_Last - 1 - T)
      loop
         T := T + 1;
      end loop;

      Leading  := L;
      Trailing := T;
   end Identical_Lines;

   procedure Identical_Chars
      (A, B     :        String;
       Leading  :    out Natural;
       Trailing :    out Natural)
   is
      L : Natural := 0;
      T : Natural := 0;
      A_Len : constant Natural := A'Length;
      B_Len : constant Natural := B'Length;
   begin
      while L < A_Len
        and then L < B_Len
        and then A (A'First + L) = B (B'First + L)
      loop
         L := L + 1;
      end loop;

      while L + T < A_Len
        and then L + T < B_Len
        and then A (A'Last - T) = B (B'Last - T)
      loop
         T := T + 1;
      end loop;

      Leading  := L;
      Trailing := T;
   end Identical_Chars;

   function Normalise_EOL
      (S  : String;
       To : String) return String
   is
      Result : Unbounded_String;
      I      : Natural := S'First;
   begin
      while I <= S'Last loop
         if S (I) = CR
           and then I + 1 <= S'Last
           and then S (I + 1) = LF
         then
            Append (Result, To);
            I := I + 2;
         elsif S (I) = CR then
            Append (Result, To);
            I := I + 1;
         elsif S (I) = LF then
            Append (Result, To);
            I := I + 1;
         else
            Append (Result, S (I));
            I := I + 1;
         end if;
      end loop;

      return To_String (Result);
   end Normalise_EOL;

   function Escape_Regex (S : String) return String is
      Result : Unbounded_String;
   begin
      for I in S'Range loop
         case S (I) is
            when '.' | '*' | '+' | '?' | '^' | '$' |
                 '{' | '}' | '(' | ')' | '|' | '[' | ']' | '\' =>
               Append (Result, '\');
               Append (Result, S (I));
            when others =>
               Append (Result, S (I));
         end case;
      end loop;

      return To_String (Result);
   end Escape_Regex;

end Aged_Utilities;
