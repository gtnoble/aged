with Ada.Command_Line;
with Ada.Exceptions;
with Ada.Text_IO;

with Aged_Edit;

procedure Aged is
begin
   Aged_Edit.Run;
exception
   when E : others =>
      Ada.Text_IO.Put_Line
         (Ada.Text_IO.Standard_Error,
          "error: " & Ada.Exceptions.Exception_Message (E));
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
end Aged;
