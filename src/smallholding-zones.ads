--  Zoning: the 84 x 84 tract in four exact 42 x 42 quarters (NW, NE,
--  SW, SE), each with a zone that says what may be built there, and live
--  statistics per quarter.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Zones is

   function Quarter_Of (X, Y : Coord) return Quarter is
     (if Y < Half then (if X < Half then Q_NW else Q_NE)
      else (if X < Half then Q_SW else Q_SE));

   function Get_Quarter_Zone (Q : Quarter) return Zone_Kind;
   procedure Set_Quarter_Zone (Q : Quarter; Z : Zone_Kind);
   function Zone_At (X, Y : Coord) return Zone_Kind;

   --  Primary canals and drains are trunk lines and may cross any
   --  quarter; secondary, tertiary and field canals belong to Irrigation
   --  or Reclamation quarters.
   function Allows_Canal (T : Tier; Z : Zone_Kind) return Boolean is
     (if T in Primary | Drain then True
      elsif T = No_Canal then False
      else Z in Irrigation_Zone | Reclamation_Zone);
   --  New plots (reclaimed land) only in Irrigation or Reclamation.
   function Allows_Plot (Z : Zone_Kind) return Boolean is
     (Z in Irrigation_Zone | Reclamation_Zone);
   --  Residential takes every building; the others only what they need.
   function Allows_Structure (K : Structure_Kind; Z : Zone_Kind) return Boolean is
     (case Z is
         when Residential_Zone => True,
         when Irrigation_Zone => K in Well | Shaduf | Canal_Gatehouse,
         when Reclamation_Zone => K in Well | Shaduf,
         when Pasture_Zone => K in Well | Shaduf | Sheepfold,
         when Reserve_Zone => False);

   type Quarter_Stat is
     (St_Tiles, St_Irrigated, St_Planted, St_Plots, St_Buildings,
      St_Avg_Salt, St_Salt_Flats, St_Marshes, St_Canal_Tiles);
   type Stat_Array is array (Quarter_Stat) of Natural;
   --  Irrigated = planted plots that hold water; buildings counted by
   --  their corner tile; average salinity over the land (river excluded).
   procedure Survey (Q : Quarter; S : out Stat_Array);
   function Stat (Q : Quarter; S : Quarter_Stat) return Natural;

end Smallholding.Zones;
