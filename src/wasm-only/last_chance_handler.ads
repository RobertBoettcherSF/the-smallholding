--  wasm only: a failed run-time check reports its line to the page
--  (env.sh_abort) and traps. Native builds keep GNAT's own handler.
with System;

package Last_Chance_Handler is
   procedure Handler (File : System.Address; Line : Integer)
     with Export, Convention => C,
          External_Name => "__gnat_last_chance_handler", No_Return;
end Last_Chance_Handler;
