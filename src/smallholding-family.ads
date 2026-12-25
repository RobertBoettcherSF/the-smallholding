--  The named founding family: household, Family Ledger, aging, real
--  named causes of death, marriages, births and seniority succession.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Family is

   Aging_Warning_Age : constant := 55;
   Adult_Age         : constant := 16;

   procedure Init_Household;

   function At_Home (P : Person_Id) return Boolean;
   function Ration_Of (P : Person_Id) return Natural;   --  litres a month
   function Labour_Of (P : Person_Id) return Natural;   --  field labour x100
   function Food_Need return Amount;                     --  litres a year
   function Living_Count return Natural;
   function Heir_Rank (P : Person_Id) return Natural;   --  0 = not an heir
   --  Ledger rank: 0 Head of Household, 1 officeholder, 2 the Head's
   --  spouse, 3 heir / child / kin.
   function Rank_Code (P : Person_Id) return Natural;

   --  Location code for the ledger: 0 Homestead, 1 office building
   --  (Location_Ref = structure), 2 married out (Location_Ref = house),
   --  3 ancestors, 4 a Sleep Chamber (Location_Ref = the chamber).
   function Location_Code (P : Person_Id) return Natural;
   function Location_Ref (P : Person_Id) return Natural;

   --  Residential courtyard rooms.
   function Needs_Chamber (P : Person_Id) return Boolean;
   function Rested return Boolean;          --  every grown member has a bed
   function Homestead_Dwellers return Natural;
   function Illness_Pct return Natural;     --  illness deaths, per cent
   function Morale_Drop return Natural;     --  this year's blows (Prayer halves)
   function Morale_Lift return Natural;
   procedure Year_Morale;
   --  Gives grown members a bed in the built Sleep Chambers (two each).
   procedure Assign_Chambers;

   procedure New_House (Id : out House_Ref);
   procedure Year_Pass (Works_On : Boolean);
   procedure Succession;
   procedure Die (P : Person_Id; C : Death_Cause);
   procedure Spend (P : Person_Id; V : Amount);
   procedure Earn (P : Person_Id; V : Amount);

   --  Stands the household members who live at the homestead on its
   --  floor (the tile inside the door stays free), the rest beside it.
   procedure Place_At_Home;
   --  Kinship to the Head of Household: 0 the head, 1 spouse, 2 child,
   --  3 parent, 4 grandchild, 5 sibling, 6 child's spouse, 7 other kin.
   function Kin_Code (P : Person_Id) return Natural;

end Smallholding.Family;
