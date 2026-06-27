------------------------------------------------------------------------
--  Shared helpers for aged. EOL detection, binary
--  detection, Levenshtein similarity, line I/O, and string utilities.
------------------------------------------------------------------------

with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Unbounded;

package Aged_Utilities is

   type Match_Kind is
      (No_Match, Exact, Whitespace, Fuzzy, Similarity, Multiple);

   type Edit_Position is record
      Start_Index : Natural;
      End_Index   : Natural;
      Text        : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   type Match_Result is record
      Kind             : Match_Kind := No_Match;
      New_Text         : Ada.Strings.Unbounded.Unbounded_String;
      Position         : Edit_Position;
      Similarity_Score : Float;
      Suggestion       : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   type Line_Vector is private;

   procedure LV_Append
      (LV   : in out Line_Vector;
       Item :        Ada.Strings.Unbounded.Unbounded_String);

   function LV_Element
      (LV    : Line_Vector;
       Index : Natural) return Ada.Strings.Unbounded.Unbounded_String;

   function LV_Length (LV : Line_Vector) return Natural;

   function LV_Slice
      (LV    : Line_Vector;
       First : Natural;
       Last  : Natural) return Line_Vector;

   function Split_Lines
      (S   : String;
       EOL : String) return Line_Vector;

   function Join_Lines
      (LV  : Line_Vector;
       EOL : String) return Ada.Strings.Unbounded.Unbounded_String;

   function Detect_EOL (Content : String) return String;

   function Is_Binary (Content : String) return Boolean;

   function Code_Point_Length (S : String) return Natural;

   function Similarity (A, B : String) return Float;

   function Trim_Trailing_Whitespace (S : String) return String;

   procedure Identical_Lines
      (A, B     :        Line_Vector;
       Leading  :    out Natural;
       Trailing :    out Natural);

   procedure Identical_Chars
      (A, B     :        String;
       Leading  :    out Natural;
       Trailing :    out Natural);

   function Normalise_EOL (S : String; To : String) return String;

   function Escape_Regex (S : String) return String;

private

   use type Ada.Strings.Unbounded.Unbounded_String;

   package US_Vectors is
     new Ada.Containers.Indefinite_Vectors
          (Natural, Ada.Strings.Unbounded.Unbounded_String);

   type Line_Vector is record
      V : US_Vectors.Vector;
   end record;

end Aged_Utilities;
