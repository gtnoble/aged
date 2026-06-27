------------------------------------------------------------------------
--  Shared helpers for aged.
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

   type Byte is mod 256;

   function Code_Point_Length (S : String) return Natural is
      Count : Natural := 0;
      I     : Natural := S'First;
   begin
      while I <= S'Last loop
         Count := Count + 1;
         declare
            B0 : constant Byte := Byte (Character'Pos (S (I)));
         begin
            if (B0 and 16#80#) = 0 then
               I := I + 1;
            elsif (B0 and 16#E0#) = 16#C0# then
               I := I + 2;
            elsif (B0 and 16#F0#) = 16#E0# then
               I := I + 3;
            elsif (B0 and 16#F8#) = 16#F0# then
               I := I + 4;
            else
               I := I + 1;
            end if;
         end;
      end loop;
      return Count;
   end Code_Point_Length;

   function Similarity (A, B : String) return Float is

      type Code_Point_Array is array (Natural range <>) of Natural;

      function Decode_UTF8 (S : String) return Code_Point_Array is
         Len    : constant Natural := Code_Point_Length (S);
         Result : Code_Point_Array (0 .. Len - 1);
         I      : Natural := S'First;
         J      : Natural := 0;
      begin
         while I <= S'Last loop
            declare
               B0 : constant Byte := Byte (Character'Pos (S (I)));
               CP : Natural;
               BC : Natural;
            begin
               if (B0 and 16#80#) = 0 then
                  CP := Natural (B0);
                  BC := 1;
               elsif (B0 and 16#E0#) = 16#C0# then
                  CP := Natural (B0 and 16#1F#);
                  BC := 2;
               elsif (B0 and 16#F0#) = 16#E0# then
                  CP := Natural (B0 and 16#0F#);
                  BC := 3;
               elsif (B0 and 16#F8#) = 16#F0# then
                  CP := Natural (B0 and 16#07#);
                  BC := 4;
               else
                  CP := Natural (B0);
                  BC := 1;
               end if;

               for K in 1 .. BC - 1 loop
                  if I + K <= S'Last then
                     CP := CP * 64
                        + Natural
                           (Byte (Character'Pos (S (I + K)))
                            and 16#3F#);
                  end if;
               end loop;

               Result (J) := CP;
               J := J + 1;
               I := I + BC;
            end;
         end loop;
         return Result;
      end Decode_UTF8;

      function Min (X, Y, Z : Natural) return Natural is
         M : constant Natural := Natural'Min (X, Y);
      begin
         return Natural'Min (M, Z);
      end Min;

   begin
      if A = B then
         return 1.0;
      end if;

      declare
         CPA   : constant Code_Point_Array := Decode_UTF8 (A);
         CPB   : constant Code_Point_Array := Decode_UTF8 (B);
         ALen  : constant Natural := CPA'Length;
         BLen  : constant Natural := CPB'Length;
      begin
         if ALen = 0 and then BLen = 0 then
            return 1.0;
         elsif ALen = 0 or else BLen = 0 then
            return 0.0;
         end if;

         if ALen = BLen then
            declare
               Same : Boolean := True;
            begin
               for I in CPA'Range loop
                  if CPA (I) /= CPB (I) then
                     Same := False;
                     exit;
                  end if;
               end loop;
               if Same then
                  return 1.0;
               end if;
            end;
         end if;

         declare
            type Row_Type is array (Natural range <>) of Natural;
            Prev    : Row_Type (0 .. BLen);
            Curr    : Row_Type (0 .. BLen);
            Max_Len : constant Float :=
               Float'Max (Float (ALen), Float (BLen));
         begin
            for J in 0 .. BLen loop
               Prev (J) := J;
            end loop;

            for I in 1 .. ALen loop
               Curr (0) := I;
               for J in 1 .. BLen loop
                  declare
                     Cost : constant Natural :=
                        (if CPA (I - 1) = CPB (J - 1)
                         then 0 else 1);
                  begin
                     Curr (J) := Min
                        (Prev (J) + 1,
                         Curr (J - 1) + 1,
                         Prev (J - 1) + Cost);
                  end;
               end loop;
               Prev (0 .. BLen) := Curr (0 .. BLen);
            end loop;

            return 1.0 - Float (Prev (BLen)) / Max_Len;
         end;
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
