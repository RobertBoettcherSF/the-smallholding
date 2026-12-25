--  The public game API: a new game, every player action, the six-step
--  year, the free-roaming @ avatar, score and summaries. The page and the
--  Auto player both use only this package (through Wasm_Api for the page).
with Interfaces; use Interfaces;
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Sim is

   --  One worker-year (100 labour points) tends this many tiles (2 ha).
   Tiles_Per_Unit : constant := 200;

   --  Founder: the Head of Household's name as typed (printable bytes, at
   --  most 24); blank keeps the deterministic Sumerian founder.
   procedure New_Game (Seed : Unsigned_32; Diff : Band; Founder : String := "");

   --  Actions return 0 or a positive id, or a negative error code.
   function Plan_Canal (T : Tier; X0, Y0, X1, Y1 : Integer; Parent : Integer)
     return Integer;
   function Place (K : Structure_Kind; X, Y : Integer) return Integer;
   --  A free building site for K: X + 256 * Y, or E_Occupied. Most kinds
   --  are searched in the Residential quarter outward from the compound;
   --  wells and the shaduf first beside the Irrigation fields.
   function Suggest_Site (K : Structure_Kind) return Integer;
   function Fit (S : Integer; W : Work_Kind) return Integer;
   function Set_Inlet (S : Integer; V : Gate_Setting) return Integer;
   function Set_Share (S : Integer; P : Integer) return Integer;
   function Set_Regulator (S : Integer; M : Regulator_Mode) return Integer;
   function Set_Outlets (S : Integer; V : Gate_Setting) return Integer;
   function Desilt (S : Integer) return Integer;
   function Repair (S : Integer) return Integer;
   function Reclaim (X0, Y0, X1, Y1 : Integer) return Integer;
   function Plant (X0, Y0, X1, Y1 : Integer; C : Crop) return Integer;
   function Set_Gangs (N : Integer) return Integer;
   function Set_Ration (L : Integer) return Integer;
   --  Zoning: quarter 0 NW, 1 NE, 2 SW, 3 SE; zone 0 Residential,
   --  1 Irrigation, 2 Pasture, 3 Reclamation, 4 Reserve. New canals,
   --  reclaimed plots and buildings must suit the quarter's zone (E_Zone).
   function Set_Quarter_Zone (Q, Z : Integer) return Integer;
   function Get_Quarter_Zone (Q : Integer) return Integer;
   function Set_Work_Share (P : Integer) return Integer;
   function Appoint (O : Real_Office; P : Integer) return Integer;
   function Dismiss (O : Real_Office) return Integer;
   function Borrow (N : Integer) return Integer;
   function Repay (N : Integer) return Integer;
   function Cancel_Work (W : Integer) return Integer;
   function Retire return Integer;
   --  Reclaims the land a finished canal can water (once per canal).
   function Reclaim_Along (S : Integer) return Integer;
   --  Refreshes which canal waters which plot (a view, changes nothing
   --  the year will not recompute).
   procedure Survey;

   --  The @ avatar: one step (dx, dy in -1 .. 1); river tiles block.
   function Move_Player (DX, DY : Integer) return Integer;
   --  Interacts with the station underfoot or ahead. Result codes:
   --  1 Food Dispenser, 2 waste composted, 3 waste pit empty, 4 well,
   --  5 gate turned, 6 building, 7 plot, 8 canal, 9 river, 0 nothing,
   --  10 family member (Last_Amount = person), 11 door opened, 12 door
   --  closed, 13 inside the homestead, 14 someone stands in the doorway.
   --  Moving: walls block (E_Wall); bumping the shut door opens it (1);
   --  bumping a family member greets them (2).
   function Interact return Integer;
   function Dispense return Integer;

   --  Steps 2 to 6 of the year, then step 1 of the next.
   procedure End_Year;

   type Score_Item is
     (S_Years, S_Generations, S_Hectares, S_Canals, S_Offices, S_Born,
      S_Married, S_Peak_Stores, S_Debt, S_Hub, S_Total);
   function Score (I : Score_Item) return Integer;
   procedure Snapshot (S : out Summary);
   function Works_Pending return Natural;

end Smallholding.Sim;
