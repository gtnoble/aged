------------------------------------------------------------------------
--  Main entry point for aged.
------------------------------------------------------------------------

with Ada.Command_Line;
with Ada.Directories;
with Ada.Exceptions;
with Ada.IO_Exceptions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Ada.Streams.Stream_IO;

with GNAT.OS_Lib;

with Aged_Diff;
with Aged_Match;
with Aged_Utilities;

package body Aged_Edit is

   use Ada.Strings.Unbounded;
   use Aged_Utilities;
   use type GNAT.OS_Lib.File_Descriptor;

   Max_File_Size : constant Long_Long_Integer := 10_485_760;

   type Delimiter_Parse_Status is
     (No_Delimiter, One_Delimiter, Multiple_Delimiters);

   procedure Error (Msg : String) is
   begin
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error, "error: " & Msg);
      Ada.Command_Line.Set_Exit_Status
         (Ada.Command_Line.Failure);
   end Error;

   function Image (Value : Integer) return String is
      Result : constant String := Integer'Image (Value);
   begin
      return Result (Result'First + 1 .. Result'Last);
   end Image;

   procedure Usage is
   begin
      Error
         ("usage: aged <file> <old_str> <new_str>"
          & ASCII.LF
          & "       aged -d DELIM <file>"
          & ASCII.LF
          & "  delimiter mode reads old_str and new_str from stdin,"
          & ASCII.LF
          & "  separated by exactly one line matching DELIM");
   end Usage;

   function Read_Standard_Input return String is
      Buffer : String (1 .. 4096);
      Result : Unbounded_String;
      Count  : Integer;
   begin
      loop
         Count := GNAT.OS_Lib.Read
            (GNAT.OS_Lib.Standin, Buffer'Address, Buffer'Length);
         exit when Count = 0;
         if Count < 0 then
            raise Ada.IO_Exceptions.Use_Error;
         end if;
         Append (Result, Buffer (Buffer'First .. Buffer'First + Count - 1));
      end loop;

      return To_String (Result);
   end Read_Standard_Input;

   procedure Parse_Standard_Input
      (Input     : String;
       Delimiter : String;
       Old_Str   : out Unbounded_String;
       New_Str   : out Unbounded_String;
       Status    : out Delimiter_Parse_Status)
   is
      function Is_Delimiter
         (First : Natural; Last : Natural) return Boolean
      is
         Trimmed_Last : Natural := Last;
      begin
         while Trimmed_Last >= First
           and then (Input (Trimmed_Last) = ' '
             or else Input (Trimmed_Last) = ASCII.HT)
         loop
            Trimmed_Last := Trimmed_Last - 1;
         end loop;

         if Trimmed_Last < First then
            return Delimiter'Length = 0;
         elsif Trimmed_Last - First + 1 /= Delimiter'Length then
            return False;
         else
            return Input (First .. Trimmed_Last) = Delimiter;
         end if;
      end Is_Delimiter;

      Start      : Natural := Input'First;
      Line_End   : Natural;
      Next_Start : Natural;
      Line_Last  : Natural;
      Is_Last    : Boolean;
   begin
      Old_Str := Null_Unbounded_String;
      New_Str := Null_Unbounded_String;
      Status := No_Delimiter;

      while Start <= Input'Last loop
         Line_End := Start;
         while Line_End <= Input'Last
           and then Input (Line_End) /= ASCII.LF
         loop
            Line_End := Line_End + 1;
         end loop;

         Is_Last := Line_End > Input'Last;
         if Is_Last then
            Line_Last := Input'Last;
            Next_Start := Input'Last + 1;
         else
            Line_Last := Line_End - 1;
            Next_Start := Line_End + 1;
         end if;

         if Line_Last >= Start and then Input (Line_Last) = ASCII.CR then
            Line_Last := Line_Last - 1;
         end if;

         if Is_Delimiter (Start, Line_Last) then
            if Status = No_Delimiter then
               Status := One_Delimiter;
            else
               Status := Multiple_Delimiters;
               return;
            end if;
         elsif Status = One_Delimiter then
            Append (New_Str, Input (Start .. Next_Start - 1));
         else
            Append (Old_Str, Input (Start .. Next_Start - 1));
         end if;

         Start := Next_Start;
      end loop;
   end Parse_Standard_Input;

   procedure Write_All
      (FD : GNAT.OS_Lib.File_Descriptor;
       Content : String)
   is
      Chunk_Size : constant Positive := 4096;
      Chunk      : String (1 .. Chunk_Size);
      Offset     : Natural := Content'First;
      Amount     : Natural;
      Written    : Integer;
      Done       : Natural;
   begin
      while Offset <= Content'Last loop
         Amount := Natural'Min
            (Chunk_Size, Content'Last - Offset + 1);
         Done := 0;
         while Done < Amount loop
            Chunk (1 .. Amount - Done) :=
               Content (Offset + Done .. Offset + Amount - 1);
            Written := GNAT.OS_Lib.Write
               (FD, Chunk'Address, Integer (Amount - Done));
            if Written <= 0 then
               raise Ada.IO_Exceptions.Use_Error;
            end if;
            Done := Done + Natural (Written);
         end loop;
         Offset := Offset + Amount;
      end loop;
   end Write_All;

   procedure Atomic_Write
      (File_Path : String;
       Content   : String;
       Success   : out Boolean)
   is
      Directory : constant String :=
         Ada.Directories.Containing_Directory (File_Path);
      Pid       : constant String :=
         Image
            (GNAT.OS_Lib.Pid_To_Integer
               (GNAT.OS_Lib.Current_Process_Id));
      FD        : GNAT.OS_Lib.File_Descriptor := GNAT.OS_Lib.Invalid_FD;
      Temp_Path : Unbounded_String;
      Temp_Exists : Boolean := False;
      FD_Open     : Boolean := False;
      Created     : Boolean := False;
   begin
      Success := False;

      for Attempt in 1 .. 100 loop
         declare
            Candidate : constant String := Directory
               & "/.aged-" & Pid
               & "-" & Image (Attempt) & ".tmp";
         begin
            FD := GNAT.OS_Lib.Create_New_File
               (Candidate, GNAT.OS_Lib.Binary);
            if FD /= GNAT.OS_Lib.Invalid_FD then
               Temp_Path := To_Unbounded_String (Candidate);
               Temp_Exists := True;
               FD_Open := True;
               Created := True;
               exit;
            end if;
         end;
      end loop;

      if not Created then
         return;
      end if;

      Write_All (FD, Content);
      declare
         Closed : Boolean;
      begin
         GNAT.OS_Lib.Close (FD, Closed);
         FD_Open := False;
         if not Closed then
            raise Ada.IO_Exceptions.Use_Error;
         end if;
      end;

      declare
         Attributes_Copied : Boolean;
      begin
         GNAT.OS_Lib.Copy_File_Attributes
            (File_Path, To_String (Temp_Path), Attributes_Copied,
             Copy_Timestamp => False, Copy_Permissions => True);
         if not Attributes_Copied then
            raise Ada.IO_Exceptions.Use_Error;
         end if;
      end;

      declare
         Renamed : Boolean;
      begin
         GNAT.OS_Lib.Rename_File
            (To_String (Temp_Path), File_Path, Renamed);
         if not Renamed then
            raise Ada.IO_Exceptions.Use_Error;
         end if;
      end;

      Temp_Exists := False;
      Success := True;
   exception
      when others =>
         if FD_Open then
            GNAT.OS_Lib.Close (FD);
         end if;
         if Temp_Exists then
            declare
               Deleted : Boolean;
            begin
               GNAT.OS_Lib.Delete_File
                  (To_String (Temp_Path), Deleted);
            end;
         end if;
   end Atomic_Write;

   procedure Run is
      N_Args     : constant Natural := Ada.Command_Line.Argument_Count;
      Next_Arg   : Natural := 1;
      Delimiter  : Unbounded_String;
      File_Path  : Unbounded_String;
      Old_Str    : Unbounded_String;
      New_Str    : Unbounded_String;
      Mode_Stdin : Boolean := False;
      Delim_Status : Delimiter_Parse_Status := No_Delimiter;
   begin
      if N_Args < 1 then
         Usage;
         return;
      end if;

      declare
         Arg : constant String :=
            Ada.Command_Line.Argument (Next_Arg);
      begin
         if Arg = "--delimiter" or else Arg = "-d" then
            if N_Args < 3 then
               Error ("--delimiter requires a delimiter value"
                   & " and a file path");
               return;
            end if;
            Mode_Stdin := True;
            Delimiter := To_Unbounded_String
               (Ada.Command_Line.Argument (Next_Arg + 1));
            File_Path := To_Unbounded_String
               (Ada.Command_Line.Argument (Next_Arg + 2));
            Next_Arg := Next_Arg + 3;
         else
            File_Path := To_Unbounded_String (Arg);
            Next_Arg := Next_Arg + 1;
         end if;
      end;

      if Mode_Stdin then
         if Next_Arg <= N_Args then
            Error ("unexpected extra argument in delimiter mode");
            return;
         end if;

         declare
            Input : constant String := Read_Standard_Input;
         begin
            Parse_Standard_Input
               (Input, To_String (Delimiter), Old_Str, New_Str,
                Status => Delim_Status);
            case Delim_Status is
               when No_Delimiter =>
                  Error ("stdin exhausted before delimiter");
                  return;
               when Multiple_Delimiters =>
                  Error ("stdin contains multiple delimiter lines");
                  return;
               when One_Delimiter =>
                  null;
            end case;
         end;
      else
         if N_Args /= Next_Arg + 1 then
            Usage;
            return;
         end if;

         Old_Str := To_Unbounded_String
            (Ada.Command_Line.Argument (Next_Arg));
         New_Str := To_Unbounded_String
            (Ada.Command_Line.Argument (Next_Arg + 1));
      end if;

      declare
         Old_Str_Val : constant String := To_String (Old_Str);
         New_Str_Val : constant String := To_String (New_Str);
         File_Val    : constant String := To_String (File_Path);
         use type Ada.Directories.File_Size;
         File_Size : Ada.Directories.File_Size;
      begin
         if not Ada.Directories.Exists (File_Val) then
            Error (File_Val & ": file not found");
            return;
         end if;

         if GNAT.OS_Lib.Is_Symbolic_Link (File_Val) then
            Error (File_Val & ": symbolic links are not supported");
            return;
         end if;

         File_Size := Ada.Directories.Size (File_Val);
         if Long_Long_Integer (File_Size) > Max_File_Size then
            Error (File_Val & ": file too large (>10 MiB)");
            return;
         end if;

         if Old_Str_Val'Length = 0 and then File_Size > 0 then
            Error ("old_str is empty but file exists and is"
                & " non-empty. An empty old_str is ambiguous");
            return;
         end if;

         Read_File :
         declare
            File_Content : Unbounded_String;
            In_File      : Ada.Streams.Stream_IO.File_Type;
            In_Stream    : Ada.Streams.Stream_IO.Stream_Access;
            Byte_Count   : Ada.Streams.Stream_IO.Count;
         begin
            Ada.Streams.Stream_IO.Open
               (In_File, Ada.Streams.Stream_IO.In_File, File_Val);
            Byte_Count := Ada.Streams.Stream_IO.Size (In_File);
            In_Stream := Ada.Streams.Stream_IO.Stream (In_File);

            for I in 1 .. Byte_Count loop
               declare
                  C : Character;
               begin
                  Character'Read (In_Stream, C);
                  Append (File_Content, C);
               end;
            end loop;

            Ada.Streams.Stream_IO.Close (In_File);

            declare
               Content_Str : constant String := To_String (File_Content);
               File_EOL    : constant String := Detect_EOL (Content_Str);
               Norm_Old    : constant String :=
                  Normalise_EOL (Old_Str_Val, File_EOL);
               Norm_New    : constant String :=
                  Normalise_EOL (New_Str_Val, File_EOL);
            begin
               if Is_Binary (Content_Str) then
                  Error (File_Val & ": file is binary"
                      & " (contains null bytes)");
                  return;
               end if;

               declare
                  Match_Res : constant Match_Result :=
                     Aged_Match.Find_And_Replace
                        (Content_Str, Norm_Old, Norm_New, File_EOL);
               begin
                  case Match_Res.Kind is
                     when No_Match | Multiple =>
                        declare
                           Suggestion : constant String :=
                              To_String (Match_Res.Suggestion);
                        begin
                           if Suggestion /= "" then
                              Error (Suggestion);
                           else
                              Error ("no match found");
                           end if;
                        end;
                        return;

                     when Exact | Whitespace | Fuzzy | Similarity =>
                        declare
                           New_Content_Str : constant String :=
                              To_String (Match_Res.New_Text);
                           Sim_Note : constant String :=
                              (if Match_Res.Kind = Similarity
                               then
                                  "## Similarity match ("
                                  & Image
                                       (Natural
                                          (Match_Res.Similarity_Score
                                           * 100.0))
                                  & "% similar). Verify the replacement."
                               else "");
                           Diff_Out : constant Unbounded_String :=
                              Aged_Diff.Unified_Diff
                                 (Content_Str, New_Content_Str, File_Val,
                                  File_EOL, Similarity_Note => Sim_Note);
                           Write_Ok : Boolean;
                        begin
                           if New_Content_Str = Content_Str then
                              Error ("no effective change");
                              return;
                           end if;

                           Atomic_Write (File_Val, New_Content_Str, Write_Ok);
                           if not Write_Ok then
                              Error (File_Val
                                  & ": unable to replace file safely");
                              return;
                           end if;

                           if Diff_Out /= Null_Unbounded_String then
                              Write_All
                                 (GNAT.OS_Lib.Standout,
                                  To_String (Diff_Out));
                           end if;

                           Ada.Command_Line.Set_Exit_Status
                              (Ada.Command_Line.Success);
                        end;
                  end case;
               end;
            end;
         exception
            when Ada.IO_Exceptions.Name_Error =>
               Error (File_Val & ": file not found or cannot be read");
            when Ada.IO_Exceptions.Use_Error =>
               Error (File_Val & ": permission denied");
            when E : others =>
               Error ("unexpected error: "
                   & Ada.Exceptions.Exception_Message (E));
         end Read_File;
      end;
   end Run;

end Aged_Edit;
