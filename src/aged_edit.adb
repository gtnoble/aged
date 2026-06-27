------------------------------------------------------------------------
--  Edit subcommand orchestrator for aged.
------------------------------------------------------------------------

with Ada.Command_Line;
with Ada.Directories;
with Ada.Exceptions;
with Ada.IO_Exceptions;
with Ada.Text_IO;

with Ada.Strings.Unbounded;

with Aged_Match;
with Aged_Diff;
with Aged_Utilities;

package body Aged_Edit is

   use Ada.Strings.Unbounded;
   use Aged_Utilities;

   Max_File_Size : constant Long_Long_Integer := 10_485_760;

   procedure Error (Msg : String) is
   begin
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error, "error: " & Msg);
      Ada.Command_Line.Set_Exit_Status
         (Ada.Command_Line.Failure);
   end Error;

   procedure Usage is
   begin
      Error
         ("usage: aged edit [-d DELIM] <file>"
          & " [<old_str> <new_str>]"
          & ASCII.LF
          & "  aged edit -d DELIM <file>"
          & "     -- reads old_str and new_str from stdin,"
          & " separated by a line matching DELIM");
   end Usage;

   procedure Run is
      N_Args     : constant Natural := Ada.Command_Line.Argument_Count;
      Next_Arg   : Natural := 2;
      Delimiter  : Unbounded_String;
      File_Path  : Unbounded_String;
      Old_Str    : Unbounded_String;
      New_Str    : Unbounded_String;
      Mode_Stdin : Boolean := False;
   begin
      if N_Args < 2 then
         Usage;
         return;
      end if;

      declare
         Arg : constant String :=
            Ada.Command_Line.Argument (Next_Arg);
      begin
         if Arg = "--delimiter" or else Arg = "-d" then
            if N_Args < 4 then
               Error ("--delimiter requires a delimiter value"
                   & " and a file path");
               return;
            end if;
            Mode_Stdin := True;
            Delimiter  := To_Unbounded_String
               (Ada.Command_Line.Argument (Next_Arg + 1));
            File_Path  := To_Unbounded_String
               (Ada.Command_Line.Argument (Next_Arg + 2));
            Next_Arg   := Next_Arg + 3;
         else
            File_Path := To_Unbounded_String (Arg);
            Next_Arg  := Next_Arg + 1;
         end if;
      end;

      if Mode_Stdin then
         if Next_Arg <= N_Args then
            Error ("unexpected extra argument in delimiter mode");
            return;
         end if;

         Read_Stdin :
         declare
            Line        : Unbounded_String;
            Delim_Str   : constant String := To_String (Delimiter);
            Delim_Found : Boolean := False;
         begin
            Stdin_Loop :
            loop
               begin
                  Line := To_Unbounded_String
                     (Ada.Text_IO.Get_Line);
               exception
                  when Ada.IO_Exceptions.End_Error =>
                     if not Delim_Found then
                        Error ("stdin exhausted"
                            & " before delimiter");
                        return;
                     end if;
                     exit Stdin_Loop;
               end;

               if not Delim_Found then
                  declare
                     LStr : constant String :=
                        Trim_Trailing_Whitespace
                           (To_String (Line));
                  begin
                     if LStr = Delim_Str then
                        Delim_Found := True;
                     else
                        if Old_Str /= Null_Unbounded_String then
                           Append (Old_Str, ASCII.LF);
                        end if;
                        Append (Old_Str, Line);
                     end if;
                  end;
               else
                  if New_Str /= Null_Unbounded_String then
                     Append (New_Str, ASCII.LF);
                  end if;
                  Append (New_Str, Line);
               end if;
            end loop Stdin_Loop;
         end Read_Stdin;

      else
         if Next_Arg + 1 > N_Args then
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

         File_Size := Ada.Directories.Size (File_Val);

         if Long_Long_Integer (File_Size) > Max_File_Size then
            Error (File_Val & ": file too large (>10 MiB)");
            return;
         end if;

         if Old_Str_Val'Length = 0 and then File_Size > 0 then
            Error ("old_str is empty but file exists and is"
                & " non-empty. An empty old_str is ambiguous"
                & " (it could match everywhere).");
            return;
         end if;

         Read_File :
         declare
            File_Content : Unbounded_String;
            Ch           : Character;
            File         : Ada.Text_IO.File_Type;
         begin
            Ada.Text_IO.Open
               (File, Ada.Text_IO.In_File, File_Val);

            while not Ada.Text_IO.End_Of_File (File) loop
               if Ada.Text_IO.End_Of_Line (File) then
                  Ada.Text_IO.Skip_Line (File);
                  Append (File_Content, ASCII.LF);
               else
                  Ada.Text_IO.Get (File, Ch);
                  Append (File_Content, Ch);
               end if;
            end loop;

            Ada.Text_IO.Close (File);

            declare
               Content_Str : constant String :=
                  To_String (File_Content);
               File_EOL    : constant String :=
                  Detect_EOL (Content_Str);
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
                        (Content_Str, Norm_Old, Norm_New,
                         File_EOL);
               begin
                  case Match_Res.Kind is
                     when No_Match | Multiple =>
                        declare
                           S_Str : constant String :=
                              To_String (Match_Res.Suggestion);
                        begin
                           if S_Str /= "" then
                              Error (S_Str);
                           else
                              Error ("no match found");
                           end if;
                        end;
                        return;

                     when Exact | Whitespace | Fuzzy |
                          Similarity =>
                        declare
                           New_Content_Str : constant String :=
                              To_String (Match_Res.New_Text);
                           Sim_Note : constant String :=
                              (if Match_Res.Kind = Similarity
                               then
                                  "## Similarity match ("
                                  & Natural'Image
                                     (Natural
                                        (Match_Res.Similarity_Score
                                         * 100.0))
                                     (2 .. Natural'Image
                                        (Natural
                                           (Match_Res.Similarity_Score
                                            * 100.0))'Last)
                                  & "% similar)."
                                  & " Verify the replacement."
                               else "");
                           Diff_Out : constant Unbounded_String :=
                              Aged_Diff.Unified_Diff
                                 (Content_Str,
                                  New_Content_Str,
                                  File_Val,
                                  File_EOL,
                                  Similarity_Note => Sim_Note);
                           Out_File : Ada.Text_IO.File_Type;
                        begin
                           --  Delete first to avoid partial
                           --  leftover content from longer file
                           if Ada.Directories.Exists (File_Val) then
                              Ada.Directories.Delete_File
                                 (File_Val);
                           end if;

                           Ada.Text_IO.Create
                              (Out_File, Ada.Text_IO.Out_File,
                               File_Val);
                           Ada.Text_IO.Put
                              (Out_File, New_Content_Str);
                           Ada.Text_IO.Close (Out_File);

                           if Diff_Out /= Null_Unbounded_String
                           then
                              Ada.Text_IO.Put_Line
                                 (To_String (Diff_Out));
                           end if;

                           Ada.Command_Line.Set_Exit_Status
                              (Ada.Command_Line.Success);
                        end;
                  end case;
               end;
            end;
         exception
            when Ada.IO_Exceptions.Name_Error =>
               Error (File_Val & ": file not found or"
                   & " cannot be read");
            when Ada.IO_Exceptions.Use_Error =>
               Error (File_Val & ": permission denied");
            when E : others =>
               Error ("unexpected error: "
                   & Ada.Exceptions.Exception_Message (E));
         end Read_File;
      end;
   end Run;

end Aged_Edit;
