--  The canal tree (Rost's hierarchy): Head-Gate, primary to field canals,
--  inlets, proportional and gated distributors, regulators, field outlets,
--  drainage; wells, shaduf lifts and building footprints; the
--  deterministic whole-number flow solver and silt.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Hydraulics is

   function Width (T : Tier) return Positive is
     (if T = Primary then 2 else 1);
   --  Water units a canal of the tier carries in a season, unsilted.
   function Capacity (T : Tier) return Natural is
     (case T is
         when Primary => 6000, when Secondary => 2000, when Tertiary => 800,
         when Field_Canal => 400, when others => 0);
   function Seep_Rate (T : Tier) return Natural is
     (case T is
         when Primary => 3, when Secondary => 2, when others => 1);
   --  How far (tiles) outlets of the tier reach plots.
   function Reach (T : Tier) return Natural is
     (case T is
         when Field_Canal => 3, when Tertiary => 2,
         when Primary | Secondary => 1, when others => 0);
   function Weight (T : Tier) return Natural is
     (case T is
         when Primary => 8, when Secondary => 4, when Tertiary => 2,
         when others => 1);
   function Silt_Rate (T : Tier) return Natural is
     (case T is
         when Primary => 1, when Secondary => 2, when Tertiary => 3,
         when Field_Canal => 3, when others => 2);
   --  Crew-days to dig one tile of the tier (a primary tile is two wide).
   function Dig_Per_Tile (T : Tier) return Natural is
     (case T is
         when Primary => 40, when Secondary => 20, when Tertiary => 12,
         when Field_Canal => 8, when Drain => 8, when No_Canal => 0);
   function Plan_Cost (T : Tier; Len : Positive) return Positive is
     (case T is
         when Primary => 3 + Len / 4, when Secondary => 2 + Len / 6,
         when Tertiary => 1 + Len / 8, when others => 1 + Len / 10);
   function Build_Days (K : Structure_Kind) return Natural is
     (case K is
         when Well => 80, when Shaduf => 20, when Homestead => 600,
         when Granary => 300, when Brewery => 250, when Sheepfold => 200,
         when Tablet_House | Foremans_Yard | Canal_Gatehouse => 300,
         when Council_Hall => 900, when Food_Dispenser => 30,
         when Waste_Disposal => 25, when Equipment_Room => 300,
         when Barn => 400, when Sleep_Chamber | Washroom => 60,
         when Prayer_Room => 80, when Dining_Hall => 120,
         when No_Structure => 0);
   function Build_Plan (K : Structure_Kind) return Positive is
     (case K is
         when Well => 2, when Homestead => 6, when Granary | Brewery => 4,
         when Sheepfold | Equipment_Room | Barn => 3, when Council_Hall => 10,
         when Dining_Hall => 2,
         when Tablet_House | Foremans_Yard | Canal_Gatehouse => 5,
         when others => 1);
   function Stage_Of (R : River_Class) return Elev_Band is
     (case R is
         when Drought | Low => 1, when Normal => 2,
         when High | Destructive => 3);
   function Intake_Cap (R : River_Class) return Amount is
     (case R is
         when Drought => 1200, when Low => 2600, when Normal => 5000,
         when High => 7000, when Destructive => 9000);
   --  Grain (L) paid when a courtyard room is ordered (others cost none).
   function Build_Grain (K : Structure_Kind) return Natural is
     (case K is
         when Sleep_Chamber | Washroom => 150, when Prayer_Room => 150,
         when Dining_Hall => 300, when others => 0);
   Well_Yield : constant := 60;
   Well_Radius : constant := 3;
   Shaduf_Radius : constant := 2;

   function Seg_Len (S : Seg_Id) return Positive;
   function Seg_T (S : Seg_Id) return Tier;
   function Tile_Count (S : Seg_Id) return Positive is
     (Seg_Len (S) * Width (Seg_T (S)));
   procedure Seg_Tile (S : Seg_Id; K : Natural; X, Y : out Coord);

   --  0 when the canal may be laid there, else a negative error code.
   function Check_Segment
     (T : Tier; X0, Y0, X1, Y1 : Integer; Parent : Integer) return Integer;
   procedure Add_Segment
     (T : Tier; X0, Y0, X1, Y1 : Coord; Parent : Seg_Ref; Id : out Seg_Ref);
   procedure Complete_Segment (S : Seg_Id);

   function Check_Structure (K : Structure_Kind; X, Y : Integer) return Integer;
   procedure Add_Structure
     (K : Structure_Kind; X, Y : Coord; Id : out Struct_Ref);
   procedure Complete_Structure (S : Struct_Id);

   procedure Mark_Near_Drain;
   procedure Recompute_Command;
   --  Whole-number flow from every Head-Gate downstream, in segment order
   --  (a parent always has a lower index than its children).
   --  Admitted = Delivered + Seeped + Spilled + Returned + Tail.
   procedure Solve_Flow (Cap : Amount);
   procedure Wells;
   procedure Silt_Year;
   function Root_Primaries return Natural;
   function Done_Drains return Boolean;

end Smallholding.Hydraulics;
