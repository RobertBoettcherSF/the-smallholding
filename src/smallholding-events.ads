--  Yearly events as data with seeded choice and partial protection:
--  nothing cancels an event completely (protection is capped at 75 %).
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Events is

   Max_Protection : constant := 75;

   --  Chance (per cent) of each event in a difficulty band.
   function Base_Chance (E : Event_Kind; B : Band) return Natural is
     (case E is
         when Flood_Breach => 0,     --  depends on the flood class
         when Drought_Year => 0,     --  drawn with the river
         when Silt_Choke => (case B is when Soft => 6, when Moderate => 10, when Harsh => 14),
         when Locusts => (case B is when Soft => 3, when Moderate => 6, when Harsh => 10),
         when Upstream_Dispute => (case B is when Soft => 6, when Moderate => 9, when Harsh => 14),
         when Creditor_Call => (case B is when Soft => 8, when Moderate => 12, when Harsh => 18),
         when Raid => (case B is when Soft => 4, when Moderate => 7, when Harsh => 12),
         when Epidemic => (case B is when Soft => 3, when Moderate => 5, when Harsh => 8));

   --  Scales a chance or a loss by a protection, never below 25 %.
   function Protect (V : Natural; Prot : Natural) return Natural is
     (V * (100 - Integer'Min (Max_Protection, Prot)) / 100);

   --  Step 1: the year's river (the forecast the player reads) and any
   --  upstream dispute.
   procedure Draw_River;
   procedure Flood_Breach_Check;
   procedure Silt_Choke_Roll;
   function Locust_Roll (Labour_F : Percent) return Percent;
   procedure Post_Harvest (Waste_Overflow : Natural);

end Smallholding.Events;
