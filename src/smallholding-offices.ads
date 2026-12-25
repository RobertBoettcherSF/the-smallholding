--  "New screen, new person who holds that office": six offices, each
--  held by a core family member or a hired specialist, with planning
--  capacity, loyalty and the buildings that house them (section 7).
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Offices is

   function Building_Of (O : Real_Office) return Structure_Kind is
     (case O is
         when Head_Of_Household => Homestead,
         when Canal_Overseer => Canal_Gatehouse,
         when Gang_Foreman => Foremans_Yard,
         when Granary_Steward => Granary,
         when Scribe => Tablet_House,
         when City_Steward => Council_Hall);

   procedure Init;
   procedure Check_Unlocks;
   function Skill_Of (O : Real_Office) return Percent;
   function Planning_Of (O : Real_Office) return Natural;
   function Planning_Capacity return Natural;
   function Filled_Count return Natural;
   --  Barley a hired holder costs a year: about twice a worker's ration.
   function Hired_Wage return Amount;
   function Max_Gangs return Gang_Count;
   function Can_Hold (P : Integer) return Boolean;
   --  P > 0 appoints that family member, P = 0 hires a specialist.
   function Appoint (O : Real_Office; P : Integer) return Integer;
   function Dismiss (O : Real_Office) return Integer;
   --  Loyalty of hired holders and the corruption skim it allows.
   procedure Year_Loyalty;

end Smallholding.Offices;
