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

   --  Location code for the ledger: 0 Homestead, 1 office building
   --  (Location_Ref = structure), 2 married out (Location_Ref = house),
   --  3 ancestors.
   function Location_Code (P : Person_Id) return Natural;
   function Location_Ref (P : Person_Id) return Natural;

   procedure New_House (Id : out House_Ref);
   procedure Year_Pass (Works_On : Boolean);
   procedure Succession;
   procedure Die (P : Person_Id; C : Death_Cause);
   procedure Spend (P : Person_Id; V : Amount);
   procedure Earn (P : Person_Id; V : Amount);

end Smallholding.Family;
