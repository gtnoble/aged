with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO;

with Aged_Edit;

procedure Aged is
begin
   if Ada.Command_Line.Argument_Count < 1 then
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error,
          "usage: aged <command> [options] <args>");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      return;
   end if;

   declare
      Command : constant String := Ada.Command_Line.Argument (1);
   begin
      if Command = "edit" then
         Aged_Edit.Run;
      else
         Ada.Text_IO.Put_Line
            (Ada.Text_IO.Standard_Error,
             "error: unknown command: " & Command);
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      end if;
   end;
exception
   when E : others =>
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error,
          "error: " & Ada.Exceptions.Exception_Message (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Aged;
