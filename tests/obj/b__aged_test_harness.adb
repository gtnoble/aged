pragma Warnings (Off);
pragma Ada_95;
pragma Source_File_Name (ada_main, Spec_File_Name => "b__aged_test_harness.ads");
pragma Source_File_Name (ada_main, Body_File_Name => "b__aged_test_harness.adb");
pragma Suppress (Overflow_Check);
with Ada.Exceptions;

package body ada_main is

   E073 : Short_Integer; pragma Import (Ada, E073, "system__os_lib_E");
   E005 : Short_Integer; pragma Import (Ada, E005, "ada__exceptions_E");
   E011 : Short_Integer; pragma Import (Ada, E011, "system__soft_links_E");
   E022 : Short_Integer; pragma Import (Ada, E022, "system__exception_table_E");
   E038 : Short_Integer; pragma Import (Ada, E038, "ada__containers_E");
   E068 : Short_Integer; pragma Import (Ada, E068, "ada__io_exceptions_E");
   E029 : Short_Integer; pragma Import (Ada, E029, "ada__numerics_E");
   E053 : Short_Integer; pragma Import (Ada, E053, "ada__strings_E");
   E055 : Short_Integer; pragma Import (Ada, E055, "ada__strings__maps_E");
   E058 : Short_Integer; pragma Import (Ada, E058, "ada__strings__maps__constants_E");
   E043 : Short_Integer; pragma Import (Ada, E043, "interfaces__c_E");
   E023 : Short_Integer; pragma Import (Ada, E023, "system__exceptions_E");
   E084 : Short_Integer; pragma Import (Ada, E084, "system__object_reader_E");
   E048 : Short_Integer; pragma Import (Ada, E048, "system__dwarf_lines_E");
   E018 : Short_Integer; pragma Import (Ada, E018, "system__soft_links__initialize_E");
   E037 : Short_Integer; pragma Import (Ada, E037, "system__traceback__symbolic_E");
   E105 : Short_Integer; pragma Import (Ada, E105, "ada__strings__utf_encoding_E");
   E113 : Short_Integer; pragma Import (Ada, E113, "ada__tags_E");
   E103 : Short_Integer; pragma Import (Ada, E103, "ada__strings__text_buffers_E");
   E211 : Short_Integer; pragma Import (Ada, E211, "gnat_E");
   E133 : Short_Integer; pragma Import (Ada, E133, "ada__streams_E");
   E195 : Short_Integer; pragma Import (Ada, E195, "system__file_control_block_E");
   E135 : Short_Integer; pragma Import (Ada, E135, "system__finalization_root_E");
   E131 : Short_Integer; pragma Import (Ada, E131, "ada__finalization_E");
   E194 : Short_Integer; pragma Import (Ada, E194, "system__file_io_E");
   E160 : Short_Integer; pragma Import (Ada, E160, "system__storage_pools_E");
   E162 : Short_Integer; pragma Import (Ada, E162, "system__storage_pools__subpools_E");
   E121 : Short_Integer; pragma Import (Ada, E121, "ada__strings__unbounded_E");
   E227 : Short_Integer; pragma Import (Ada, E227, "system__regpat_E");
   E183 : Short_Integer; pragma Import (Ada, E183, "ada__calendar_E");
   E190 : Short_Integer; pragma Import (Ada, E190, "ada__text_io_E");
   E156 : Short_Integer; pragma Import (Ada, E156, "system__pool_global_E");
   E150 : Short_Integer; pragma Import (Ada, E150, "aged_utilities_E");
   E148 : Short_Integer; pragma Import (Ada, E148, "aged_diff_E");
   E224 : Short_Integer; pragma Import (Ada, E224, "aged_match_E");
   E168 : Short_Integer; pragma Import (Ada, E168, "aunit_E");
   E170 : Short_Integer; pragma Import (Ada, E170, "aunit__memory_E");
   E177 : Short_Integer; pragma Import (Ada, E177, "aunit__memory__utils_E");
   E174 : Short_Integer; pragma Import (Ada, E174, "ada_containers__aunit_lists_E");
   E210 : Short_Integer; pragma Import (Ada, E210, "aunit__tests_E");
   E181 : Short_Integer; pragma Import (Ada, E181, "aunit__time_measure_E");
   E179 : Short_Integer; pragma Import (Ada, E179, "aunit__test_results_E");
   E172 : Short_Integer; pragma Import (Ada, E172, "aunit__assertions_E");
   E217 : Short_Integer; pragma Import (Ada, E217, "aunit__test_filters_E");
   E214 : Short_Integer; pragma Import (Ada, E214, "aunit__simple_test_cases_E");
   E119 : Short_Integer; pragma Import (Ada, E119, "aged_diff_tests_E");
   E222 : Short_Integer; pragma Import (Ada, E222, "aged_edit_tests_E");
   E231 : Short_Integer; pragma Import (Ada, E231, "aged_match__tests_E");
   E233 : Short_Integer; pragma Import (Ada, E233, "aged_utilities_tests_E");
   E235 : Short_Integer; pragma Import (Ada, E235, "aunit__reporter_E");
   E237 : Short_Integer; pragma Import (Ada, E237, "aunit__reporter__text_E");
   E244 : Short_Integer; pragma Import (Ada, E244, "aunit__test_suites_E");
   E242 : Short_Integer; pragma Import (Ada, E242, "aunit__run_E");

   Sec_Default_Sized_Stacks : array (1 .. 1) of aliased System.Secondary_Stack.SS_Stack (System.Parameters.Runtime_Default_Sec_Stack_Size);

   Local_Priority_Specific_Dispatching : constant String := "";
   Local_Interrupt_States : constant String := "";

   Is_Elaborated : Boolean := False;

   procedure finalize_library is
   begin
      E244 := E244 - 1;
      declare
         procedure F1;
         pragma Import (Ada, F1, "aunit__test_suites__finalize_spec");
      begin
         F1;
      end;
      E237 := E237 - 1;
      declare
         procedure F2;
         pragma Import (Ada, F2, "aunit__reporter__text__finalize_spec");
      begin
         F2;
      end;
      E233 := E233 - 1;
      declare
         procedure F3;
         pragma Import (Ada, F3, "aged_utilities_tests__finalize_spec");
      begin
         F3;
      end;
      E231 := E231 - 1;
      declare
         procedure F4;
         pragma Import (Ada, F4, "aged_match__tests__finalize_spec");
      begin
         F4;
      end;
      E222 := E222 - 1;
      declare
         procedure F5;
         pragma Import (Ada, F5, "aged_edit_tests__finalize_spec");
      begin
         F5;
      end;
      E119 := E119 - 1;
      declare
         procedure F6;
         pragma Import (Ada, F6, "aged_diff_tests__finalize_spec");
      begin
         F6;
      end;
      E217 := E217 - 1;
      E214 := E214 - 1;
      declare
         procedure F7;
         pragma Import (Ada, F7, "aunit__simple_test_cases__finalize_spec");
      begin
         F7;
      end;
      declare
         procedure F8;
         pragma Import (Ada, F8, "aunit__test_filters__finalize_spec");
      begin
         F8;
      end;
      E172 := E172 - 1;
      declare
         procedure F9;
         pragma Import (Ada, F9, "aunit__assertions__finalize_spec");
      begin
         F9;
      end;
      E179 := E179 - 1;
      declare
         procedure F10;
         pragma Import (Ada, F10, "aunit__test_results__finalize_spec");
      begin
         F10;
      end;
      declare
         procedure F11;
         pragma Import (Ada, F11, "aunit__tests__finalize_spec");
      begin
         E210 := E210 - 1;
         F11;
      end;
      E150 := E150 - 1;
      declare
         procedure F12;
         pragma Import (Ada, F12, "aged_utilities__finalize_spec");
      begin
         F12;
      end;
      E156 := E156 - 1;
      declare
         procedure F13;
         pragma Import (Ada, F13, "system__pool_global__finalize_spec");
      begin
         F13;
      end;
      E190 := E190 - 1;
      declare
         procedure F14;
         pragma Import (Ada, F14, "ada__text_io__finalize_spec");
      begin
         F14;
      end;
      E121 := E121 - 1;
      declare
         procedure F15;
         pragma Import (Ada, F15, "ada__strings__unbounded__finalize_spec");
      begin
         F15;
      end;
      E162 := E162 - 1;
      declare
         procedure F16;
         pragma Import (Ada, F16, "system__storage_pools__subpools__finalize_spec");
      begin
         F16;
      end;
      declare
         procedure F17;
         pragma Import (Ada, F17, "system__file_io__finalize_body");
      begin
         E194 := E194 - 1;
         F17;
      end;
      declare
         procedure Reraise_Library_Exception_If_Any;
            pragma Import (Ada, Reraise_Library_Exception_If_Any, "__gnat_reraise_library_exception_if_any");
      begin
         Reraise_Library_Exception_If_Any;
      end;
   end finalize_library;

   procedure adafinal is
      procedure s_stalib_adafinal;
      pragma Import (Ada, s_stalib_adafinal, "system__standard_library__adafinal");

      procedure Runtime_Finalize;
      pragma Import (C, Runtime_Finalize, "__gnat_runtime_finalize");

   begin
      if not Is_Elaborated then
         return;
      end if;
      Is_Elaborated := False;
      Runtime_Finalize;
      s_stalib_adafinal;
   end adafinal;

   type No_Param_Proc is access procedure;
   pragma Favor_Top_Level (No_Param_Proc);

   procedure adainit is
      Main_Priority : Integer;
      pragma Import (C, Main_Priority, "__gl_main_priority");
      Time_Slice_Value : Integer;
      pragma Import (C, Time_Slice_Value, "__gl_time_slice_val");
      WC_Encoding : Character;
      pragma Import (C, WC_Encoding, "__gl_wc_encoding");
      Locking_Policy : Character;
      pragma Import (C, Locking_Policy, "__gl_locking_policy");
      Queuing_Policy : Character;
      pragma Import (C, Queuing_Policy, "__gl_queuing_policy");
      Task_Dispatching_Policy : Character;
      pragma Import (C, Task_Dispatching_Policy, "__gl_task_dispatching_policy");
      Priority_Specific_Dispatching : System.Address;
      pragma Import (C, Priority_Specific_Dispatching, "__gl_priority_specific_dispatching");
      Num_Specific_Dispatching : Integer;
      pragma Import (C, Num_Specific_Dispatching, "__gl_num_specific_dispatching");
      Main_CPU : Integer;
      pragma Import (C, Main_CPU, "__gl_main_cpu");
      Interrupt_States : System.Address;
      pragma Import (C, Interrupt_States, "__gl_interrupt_states");
      Num_Interrupt_States : Integer;
      pragma Import (C, Num_Interrupt_States, "__gl_num_interrupt_states");
      Unreserve_All_Interrupts : Integer;
      pragma Import (C, Unreserve_All_Interrupts, "__gl_unreserve_all_interrupts");
      Detect_Blocking : Integer;
      pragma Import (C, Detect_Blocking, "__gl_detect_blocking");
      Default_Stack_Size : Integer;
      pragma Import (C, Default_Stack_Size, "__gl_default_stack_size");
      Default_Secondary_Stack_Size : System.Parameters.Size_Type;
      pragma Import (C, Default_Secondary_Stack_Size, "__gnat_default_ss_size");
      Bind_Env_Addr : System.Address;
      pragma Import (C, Bind_Env_Addr, "__gl_bind_env_addr");
      Interrupts_Default_To_System : Integer;
      pragma Import (C, Interrupts_Default_To_System, "__gl_interrupts_default_to_system");

      procedure Runtime_Initialize (Install_Handler : Integer);
      pragma Import (C, Runtime_Initialize, "__gnat_runtime_initialize");

      Finalize_Library_Objects : No_Param_Proc;
      pragma Import (C, Finalize_Library_Objects, "__gnat_finalize_library_objects");
      Binder_Sec_Stacks_Count : Natural;
      pragma Import (Ada, Binder_Sec_Stacks_Count, "__gnat_binder_ss_count");
      Default_Sized_SS_Pool : System.Address;
      pragma Import (Ada, Default_Sized_SS_Pool, "__gnat_default_ss_pool");

   begin
      if Is_Elaborated then
         return;
      end if;
      Is_Elaborated := True;
      Main_Priority := -1;
      Time_Slice_Value := -1;
      WC_Encoding := '8';
      Locking_Policy := ' ';
      Queuing_Policy := ' ';
      Task_Dispatching_Policy := ' ';
      Priority_Specific_Dispatching :=
        Local_Priority_Specific_Dispatching'Address;
      Num_Specific_Dispatching := 0;
      Main_CPU := -1;
      Interrupt_States := Local_Interrupt_States'Address;
      Num_Interrupt_States := 0;
      Unreserve_All_Interrupts := 0;
      Detect_Blocking := 0;
      Default_Stack_Size := -1;

      ada_main'Elab_Body;
      Default_Secondary_Stack_Size := System.Parameters.Runtime_Default_Sec_Stack_Size;
      Binder_Sec_Stacks_Count := 1;
      Default_Sized_SS_Pool := Sec_Default_Sized_Stacks'Address;

      Runtime_Initialize (1);

      Finalize_Library_Objects := finalize_library'access;

      Ada.Exceptions'Elab_Spec;
      System.Soft_Links'Elab_Spec;
      System.Exception_Table'Elab_Body;
      E022 := E022 + 1;
      Ada.Containers'Elab_Spec;
      E038 := E038 + 1;
      Ada.Io_Exceptions'Elab_Spec;
      E068 := E068 + 1;
      Ada.Numerics'Elab_Spec;
      E029 := E029 + 1;
      Ada.Strings'Elab_Spec;
      E053 := E053 + 1;
      Ada.Strings.Maps'Elab_Spec;
      E055 := E055 + 1;
      Ada.Strings.Maps.Constants'Elab_Spec;
      E058 := E058 + 1;
      Interfaces.C'Elab_Spec;
      E043 := E043 + 1;
      System.Exceptions'Elab_Spec;
      E023 := E023 + 1;
      System.Object_Reader'Elab_Spec;
      E084 := E084 + 1;
      System.Dwarf_Lines'Elab_Spec;
      E048 := E048 + 1;
      System.Os_Lib'Elab_Body;
      E073 := E073 + 1;
      System.Soft_Links.Initialize'Elab_Body;
      E018 := E018 + 1;
      E011 := E011 + 1;
      System.Traceback.Symbolic'Elab_Body;
      E037 := E037 + 1;
      E005 := E005 + 1;
      Ada.Strings.Utf_Encoding'Elab_Spec;
      E105 := E105 + 1;
      Ada.Tags'Elab_Spec;
      Ada.Tags'Elab_Body;
      E113 := E113 + 1;
      Ada.Strings.Text_Buffers'Elab_Spec;
      E103 := E103 + 1;
      Gnat'Elab_Spec;
      E211 := E211 + 1;
      Ada.Streams'Elab_Spec;
      E133 := E133 + 1;
      System.File_Control_Block'Elab_Spec;
      E195 := E195 + 1;
      System.Finalization_Root'Elab_Spec;
      E135 := E135 + 1;
      Ada.Finalization'Elab_Spec;
      E131 := E131 + 1;
      System.File_Io'Elab_Body;
      E194 := E194 + 1;
      System.Storage_Pools'Elab_Spec;
      E160 := E160 + 1;
      System.Storage_Pools.Subpools'Elab_Spec;
      E162 := E162 + 1;
      Ada.Strings.Unbounded'Elab_Spec;
      E121 := E121 + 1;
      System.Regpat'Elab_Spec;
      E227 := E227 + 1;
      Ada.Calendar'Elab_Spec;
      Ada.Calendar'Elab_Body;
      E183 := E183 + 1;
      Ada.Text_Io'Elab_Spec;
      Ada.Text_Io'Elab_Body;
      E190 := E190 + 1;
      System.Pool_Global'Elab_Spec;
      E156 := E156 + 1;
      Aged_Utilities'Elab_Spec;
      E150 := E150 + 1;
      E148 := E148 + 1;
      E224 := E224 + 1;
      E170 := E170 + 1;
      E168 := E168 + 1;
      E177 := E177 + 1;
      E174 := E174 + 1;
      Aunit.Tests'Elab_Spec;
      E210 := E210 + 1;
      Aunit.Time_Measure'Elab_Spec;
      E181 := E181 + 1;
      Aunit.Test_Results'Elab_Spec;
      E179 := E179 + 1;
      Aunit.Assertions'Elab_Spec;
      Aunit.Assertions'Elab_Body;
      E172 := E172 + 1;
      Aunit.Test_Filters'Elab_Spec;
      Aunit.Simple_Test_Cases'Elab_Spec;
      E214 := E214 + 1;
      E217 := E217 + 1;
      Aged_Diff_Tests'Elab_Spec;
      Aged_Diff_Tests'Elab_Body;
      E119 := E119 + 1;
      Aged_Edit_Tests'Elab_Spec;
      Aged_Edit_Tests'Elab_Body;
      E222 := E222 + 1;
      Aged_Match.Tests'Elab_Spec;
      Aged_Match.Tests'Elab_Body;
      E231 := E231 + 1;
      Aged_Utilities_Tests'Elab_Spec;
      Aged_Utilities_Tests'Elab_Body;
      E233 := E233 + 1;
      Aunit.Reporter'Elab_Spec;
      E235 := E235 + 1;
      Aunit.Reporter.Text'Elab_Spec;
      E237 := E237 + 1;
      Aunit.Test_Suites'Elab_Spec;
      E244 := E244 + 1;
      E242 := E242 + 1;
   end adainit;

   procedure Ada_Main_Program;
   pragma Import (Ada, Ada_Main_Program, "_ada_aged_test_harness");

   function main
     (argc : Integer;
      argv : System.Address;
      envp : System.Address)
      return Integer
   is
      procedure Initialize (Addr : System.Address);
      pragma Import (C, Initialize, "__gnat_initialize");

      procedure Finalize;
      pragma Import (C, Finalize, "__gnat_finalize");
      SEH : aliased array (1 .. 2) of Integer;

      Ensure_Reference : aliased System.Address := Ada_Main_Program_Name'Address;
      pragma Volatile (Ensure_Reference);

   begin
      if gnat_argc = 0 then
         gnat_argc := argc;
         gnat_argv := argv;
      end if;
      gnat_envp := envp;

      Initialize (SEH'Address);
      adainit;
      Ada_Main_Program;
      adafinal;
      Finalize;
      return (gnat_exit_status);
   end;

--  BEGIN Object file/option list
   --   /home/gtnoble/Projects/aged/obj/development/aged_utilities.o
   --   /home/gtnoble/Projects/aged/obj/development/aged_diff.o
   --   /home/gtnoble/Projects/aged/obj/development/aged_match.o
   --   /home/gtnoble/Projects/aged/tests/obj/aged_diff_tests.o
   --   /home/gtnoble/Projects/aged/tests/obj/aged_edit_tests.o
   --   /home/gtnoble/Projects/aged/tests/obj/aged_match-tests.o
   --   /home/gtnoble/Projects/aged/tests/obj/aged_utilities_tests.o
   --   /home/gtnoble/Projects/aged/tests/obj/aged_test_harness.o
   --   -L/home/gtnoble/Projects/aged/tests/obj/
   --   -L/home/gtnoble/Projects/aged/tests/obj/
   --   -L/home/gtnoble/Projects/aged/obj/development/
   --   -L/home/gtnoble/.local/share/alire/builds/aunit_26.0.0_b882e96a/78c67a8b011e08e5500962fc633efb7809a9c7391b64fc383bbaebb1096eadc4/lib/aunit/native-full/
   --   -L/home/gtnoble/.local/share/alire/toolchains/gnat_native_15.2.1_4640d4b3/lib/gcc/x86_64-pc-linux-gnu/15.2.0/adalib/
   --   -static
   --   -lgnat
   --   -ldl
--  END Object file/option list   

end ada_main;
