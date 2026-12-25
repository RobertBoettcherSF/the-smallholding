--  Plain-text reports built in a fixed buffer (no heap, no Text_IO):
--  the annual report, the year-15 and final summaries, the end screen
--  and the downloadable report with ledger and chronicle.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Report is

   Buffer_Size : constant := 65_536;
   Buf : String (1 .. Buffer_Size);
   Len : Natural := 0;

   procedure Clear;
   procedure Build_Annual;
   procedure Build_Summaries;
   procedure Build_Full;
   procedure Build_Quarters;   --  one line per quarter: zone and stats
   procedure Put_Zone (Z : Zone_Kind);

   --  Append to the buffer (no secondary stack: nothing returns a String).
   procedure Put (S : String);
   procedure Put_Int (V : Integer);
   procedure Put_Label (I : Natural);   --  report line label
   procedure Put_Name (N : Name_Ref);

end Smallholding.Report;
