with Smallholding.State; use Smallholding.State;
with Smallholding.Names;
with Smallholding.Family;

package body Smallholding.Offices is

   procedure Init is
   begin
      for O in Real_Office loop
         G.Offices (O) := (others => <>);
      end loop;
      G.Offices (Head_Of_Household) :=
        (Unlocked => True, Holder => Family_Member, Who => G.Head,
         Hired_Name => 0, Hired_Female => False, Skill => 0, Loyalty => 100,
         Years => 0);
   end Init;

   procedure Unlock (O : Real_Office) is
   begin
      if not G.Offices (O).Unlocked then
         G.Offices (O).Unlocked := True;
         Add_Line (L_Offices_Unlocked, 1);
         Chronicle (Ch_Unlock, Office_Kind'Pos (O), 0);
         Push_Cue (Cue_Alert);
      end if;
   end Unlock;

   procedure Check_Unlocks is
      Secondary_Planned : Boolean := False;
   begin
      for S of G.Segs loop
         if S.Used and then S.T = Secondary then
            Secondary_Planned := True;
         end if;
      end loop;
      if Secondary_Planned or else G.Ever_Gangs then
         Unlock (Canal_Overseer);
      end if;
      if G.Ever_Gangs then
         Unlock (Gang_Foreman);
      end if;
      if Grain >= 8000 or else Count_Built (Granary) > 0
        or else Count_Built (Brewery) > 0
      then
         Unlock (Granary_Steward);
      end if;
      if G.Ever_Debt or else G.Ever_Tribute then
         Unlock (Scribe);
      end if;
      if G.Irrigated >= 600
        and then Family.Living_Count + G.Gangs_Paid * Gang_Size >= 30
        and then G.Offices (Canal_Overseer).Unlocked
        and then G.Offices (Gang_Foreman).Unlocked
        and then G.Offices (Granary_Steward).Unlocked
        and then G.Offices (Scribe).Unlocked
      then
         Unlock (City_Steward);
      end if;
      declare
         Empty : Natural := 0;
      begin
         for O in Real_Office loop
            if G.Offices (O).Unlocked and then G.Offices (O).Holder = Vacant then
               Empty := Empty + 1;
            end if;
         end loop;
         G.Report (L_Offices_Empty) := Empty;
      end;
   end Check_Unlocks;

   function Skill_Of (O : Real_Office) return Percent is
      R : Office renames G.Offices (O);
   begin
      case R.Holder is
         when Vacant =>
            return 0;
         when Hired =>
            return R.Skill;
         when Family_Member =>
            if R.Who = 0 then
               return 0;
            end if;
            return Clamp (35 + (if G.People (R.Who).Literate then 25 else 0)
                          + Clamp (Age (R.Who) - 16, 0, 20), 0, 100);
      end case;
   end Skill_Of;

   function Planning_Of (O : Real_Office) return Natural is
      Base : constant Natural :=
        (case O is
            when Head_Of_Household => 12, when Canal_Overseer => 20,
            when Gang_Foreman => 6, when Granary_Steward => 4,
            when Scribe => 14, when City_Steward => 12);
      P : Natural;
   begin
      if G.Offices (O).Holder = Vacant then
         return 0;
      end if;
      if O = Head_Of_Household then
         P := Base + Skill_Of (O) / 10;
      else
         P := Base * Skill_Of (O) / 60;
      end if;
      if Count_Built (Building_Of (O)) > 0 then
         P := P + P / 4;
      end if;
      return P;
   end Planning_Of;

   function Planning_Capacity return Natural is
      N : Natural := 0;
   begin
      for O in Real_Office loop
         N := N + Planning_Of (O);
      end loop;
      return N;
   end Planning_Capacity;

   function Filled_Count return Natural is
      N : Natural := 0;
   begin
      for O in Real_Office loop
         if G.Offices (O).Unlocked and then G.Offices (O).Holder /= Vacant then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Filled_Count;

   function Hired_Wage return Amount is (2 * G.Ration * 12);

   function Max_Gangs return Gang_Count is
   begin
      if G.Offices (Gang_Foreman).Holder = Vacant then
         return 1;   --  the head leads one gang alone
      end if;
      return Clamp (3 + Skill_Of (Gang_Foreman) / 25
                    + (if Count_Built (Foremans_Yard) > 0 then 3 else 0)
                    + (if Filled (City_Steward) then 2 else 0), 1, Gang_Count'Last);
   end Max_Gangs;

   function Can_Hold (P : Integer) return Boolean is
     (P in Person_Id and then G.People (P).St = Living
      and then Age (P) >= 14 and then G.People (P).Office = No_Office);

   function Appoint (O : Real_Office; P : Integer) return Integer is
      R : Office renames G.Offices (O);
   begin
      if O = Head_Of_Household then
         return E_Locked;   --  the head comes by succession only
      end if;
      if not R.Unlocked then
         return E_Locked;
      end if;
      if P /= 0 and then not Can_Hold (P) then
         return E_Person;
      end if;
      if R.Holder = Family_Member and then R.Who /= 0 then
         G.People (R.Who).Office := No_Office;
      end if;
      if P = 0 then
         declare
            Fem : constant Boolean := Random (10) < 3;
            N : constant Name_Ref :=
              (if Fem then Names.First_Female
                 + Random (Names.Last_Female - Names.First_Female + 1)
               else Names.First_Male
                 + Random (Names.Last_Male - Names.First_Male + 1));
            Sk : constant Natural := 50 + Random (40);
         begin
            R := (Unlocked => True, Holder => Hired, Who => 0,
                  Hired_Name => N, Hired_Female => Fem, Skill => Sk,
                  Loyalty => 70, Years => 0);
         end;
      else
         R := (Unlocked => True, Holder => Family_Member, Who => P,
               Hired_Name => 0, Hired_Female => False, Skill => 0,
               Loyalty => 100, Years => 0);
         G.People (P).Office := O;
      end if;
      Chronicle (Ch_Office, Office_Kind'Pos (O), P);
      return 0;
   end Appoint;

   function Dismiss (O : Real_Office) return Integer is
      R : Office renames G.Offices (O);
   begin
      if O = Head_Of_Household or else not R.Unlocked then
         return E_Locked;
      end if;
      if R.Holder = Family_Member and then R.Who /= 0 then
         G.People (R.Who).Office := No_Office;
      end if;
      R.Holder := Vacant;
      R.Who := 0;
      return 0;
   end Dismiss;

   procedure Year_Loyalty is
   begin
      for O in Real_Office loop
         declare
            R : Office renames G.Offices (O);
         begin
            if R.Holder /= Vacant then
               R.Years := R.Years + 1;
            end if;
            if R.Holder = Hired then
               if G.Ration < 40 then
                  R.Loyalty := Clamp (R.Loyalty - 10, 0, 100);
               else
                  R.Loyalty := Clamp (R.Loyalty + 5, 0, 100);
               end if;
               if R.Loyalty < 40 then
                  declare
                     Skim : constant Amount := Scale (G.Stores (Barley_Grain), 3, 100);
                  begin
                     G.Stores (Barley_Grain) := G.Stores (Barley_Grain) - Skim;
                     Add_Line (L_Loss_Skim, Skim);
                  end;
               end if;
            end if;
         end;
      end loop;
   end Year_Loyalty;

end Smallholding.Offices;
