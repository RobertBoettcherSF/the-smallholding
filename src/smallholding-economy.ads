--  Stores, rations and wages (a hard gate), brewing, pressing,
--  livestock, storage, credit up to 30 %, tribute, the Food Dispenser
--  and the Waste Disposal pits.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Economy is

   --  Worker efficiency (per cent) at a ration: 20 L -> 70, 40 -> 100,
   --  60 -> 130.
   function Efficiency (R : Ration_L) return Natural is (40 + R * 3 / 2);
   function Foremen (N : Gang_Count) return Natural is ((N + 2) / 3);
   function Workers (N : Gang_Count) return Natural is
     (N * Gang_Size + Foremen (N));
   --  Barley a year for N gangs (foremen paid twice a worker's ration).
   --  A hired gang is paid for the digging season (balanced: 4 months).
   Season_Months : constant := 4;
   function G_Ration return Ration_L;
   function Gang_Cost (N : Gang_Count) return Amount is
     (N * Gang_Size * G_Ration * Season_Months
      + Foremen (N) * 2 * G_Ration * Season_Months);
   --  Gang labour in points (100 = one worker-year).
   function Gang_Units (N : Gang_Count; Eff : Natural) return Natural is
     (N * Gang_Size * Eff * Season_Months / 12);

   function Take_Grain (N : Amount) return Amount;
   procedure Pay_Wages;
   --  The Barn: milk per goat (L) and eggs per bird a year at full
   --  condition; grain-equivalents (3 L milk or 30 eggs stand in for 1 L).
   Milk_Per_Goat  : constant := 150;
   Eggs_Per_Bird  : constant := 80;
   Milk_Per_Grain : constant := 3;
   Eggs_Per_Grain : constant := 30;
   Goat_Cap       : constant := 8;
   Poultry_Cap    : constant := 20;
   procedure Barn_Year;
   --  Grain-equivalent of the milk and eggs in store.
   function Dairy_Food return Amount;
   procedure Family_Eat;
   procedure Brew_And_Press;
   procedure Livestock;
   procedure Storage;
   procedure Interest;
   procedure Tribute (Harvest_Grain : Amount);

   function Rate return Percent;
   function Credit_Limit return Amount;
   function Borrow (N : Integer) return Integer;
   function Repay (N : Integer) return Integer;

   --  Waste: household, crews and flocks fill the pits each year.
   function Waste_Per_Year return Natural;
   procedure Waste_Year (Overflow : out Natural);
   --  Clears a pit to compost: nearby plots get a yield bonus this year.
   procedure Compost (S : Struct_Id; Cleared : out Natural);
   --  Food Dispenser: an extra beer ration for household and crews,
   --  once a year (health and loyalty up). Returns litres or an error.
   function Dispense return Integer;

end Smallholding.Economy;
