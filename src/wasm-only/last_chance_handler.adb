package body Last_Chance_Handler is

   procedure Js_Abort (Line : Integer)
     with Import, Convention => C, External_Name => "sh_abort";

   procedure Handler (File : System.Address; Line : Integer) is
      pragma Unreferenced (File);
   begin
      Js_Abort (Line);
      loop
         null;   --  sh_abort throws in the page; never reached
      end loop;
   end Handler;

end Last_Chance_Handler;
