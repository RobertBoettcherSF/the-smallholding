--  Open fields, date-palm shade orchards, water need, salt tolerance,
--  yields, fallow and reclamation (design sections 8 and 9).
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Crops is

   --  Water units a tile of the crop needs in a season.
   function Need (C : Crop) return Natural is
     (case C is
         when No_Crop => 0, when Barley => 4, when Emmer => 5,
         when Millet => 3, when Sesame => 4, when Date_Palm => 6);

   --  Litres per 10 m x 10 m tile at full water, no salt, full labour.
   --  Barley 22 L/tile follows about 2,179 L/ha.
   function Base_Yield (C : Crop) return Natural is
     (case C is
         when No_Crop => 0, when Barley => 22, when Emmer => 18,
         when Millet => 14, when Sesame => 6, when Date_Palm => 0);

   Palm_Dates  : constant := 30;   --  dates per tile from palm year 4
   Palm_Garden : constant := 8;    --  understory garden produce per tile
   Palm_Bearing_Age : constant := 4;

   --  Barley withstands salt better than wheat.
   function Salt_Factor (C : Crop; S : Percent) return Percent is
     (case C is
         when No_Crop => 0,
         when Barley => Clamp (100 - Integer'Max (0, S - 40) * 100 / 60, 0, 100),
         when Emmer => Clamp (100 - Integer'Max (0, S - 20) * 100 / 50, 0, 100),
         when Millet => Clamp (100 - Integer'Max (0, S - 25) * 100 / 55, 0, 100),
         when Sesame => Clamp (100 - Integer'Max (0, S - 20) * 100 / 60, 0, 100),
         when Date_Palm => Clamp (100 - Integer'Max (0, S - 50) * 2, 0, 100));

   function Seed_Of (C : Crop) return Natural is
     (case C is
         when Barley | Emmer | Millet => 2, when Sesame => 1,
         when others => 0);

   --  Tiles of the rectangle that took the crop (or were made fallow).
   function Plant (X0, Y0, X1, Y1 : Coord; C : Crop) return Natural;

   procedure Sow;
   procedure Harvest (Labour_F : Percent; Locust_Pct : Percent);
   --  Seed the planted plots need next year, and what is not yet set aside.
   function Seed_Need return Amount;
   function Seed_Gap return Amount;
   procedure Update_Soil;
   procedure Count_Fields;

end Smallholding.Crops;
