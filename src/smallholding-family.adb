with Smallholding.State; use Smallholding.State;
with Smallholding.Names;

package body Smallholding.Family is

   function At_Home (P : Person_Id) return Boolean is
     (G.People (P).St = Living);

   function Ration_Of (P : Person_Id) return Natural is
      A : constant Integer := Age (P);
   begin
      if A < 5 then
         return 15;
      elsif A < 12 then
         return 20;
      elsif A < 16 or else A >= Aging_Warning_Age or else G.People (P).Female then
         return 30;
      else
         return 40;
      end if;
   end Ration_Of;

   function Labour_Of (P : Person_Id) return Natural is
      A : constant Integer := Age (P);
      L : Natural;
   begin
      if not At_Home (P)
        or else G.People (P).Office not in No_Office | Head_Of_Household
      then
         return 0;
      end if;
      if A < 6 then
         L := 0;
      elsif A < 12 then
         L := 10;
      elsif A < 16 then
         L := 50;
      elsif A >= 70 then
         L := 10;
      elsif A >= 60 then
         L := 40;
      elsif G.People (P).Female then
         L := 80;
      else
         L := 100;
      end if;
      if G.People (P).Health < 40 then
         L := L / 2;
      end if;
      return L;
   end Labour_Of;

   function Food_Need return Amount is
      N : Amount := 0;
   begin
      for P in Person_Id loop
         if At_Home (P) then
            N := N + Ration_Of (P) * 12;
         end if;
      end loop;
      --  Communal meals in the Dining Hall waste a tenth less.
      return (if Count_Built (Dining_Hall) > 0 then N * 90 / 100 else N);
   end Food_Need;

   function Living_Count return Natural is
      N : Natural := 0;
   begin
      for P in Person_Id loop
         if At_Home (P) then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Living_Count;

   function Candidate (P : Person_Id) return Boolean is
      H : constant Person_Ref := G.Head;
   begin
      return At_Home (P) and then G.People (P).Blood and then P /= H
        and then (H = 0 or else not G.People (H).Blood
                  or else G.People (P).Born > G.People (H).Born);
   end Candidate;

   --  Seniority: men before women, then elder before younger.
   function Before (A, B : Person_Id) return Boolean is
      PA : Person renames G.People (A);
      PB : Person renames G.People (B);
   begin
      if PA.Female /= PB.Female then
         return not PA.Female;
      elsif PA.Born /= PB.Born then
         return PA.Born < PB.Born;
      else
         return A < B;
      end if;
   end Before;

   function Heir_Rank (P : Person_Id) return Natural is
      R : Natural := 1;
   begin
      if not Candidate (P) then
         return 0;
      end if;
      for Q in Person_Id loop
         if Q /= P and then Candidate (Q) and then Before (Q, P) then
            R := R + 1;
         end if;
      end loop;
      return R;
   end Heir_Rank;

   function Office_Ref (P : Person_Id) return Natural;

   function Location_Code (P : Person_Id) return Natural is
   begin
      case G.People (P).St is
         when Dead => return 3;
         when Married_Out => return 2;
         when Unused => return 3;
         when Living =>
            return (if Office_Ref (P) /= 0 then 1
                    elsif G.People (P).Chamber /= 0 then 4 else 0);
      end case;
   end Location_Code;

   function Office_Building (O : Office_Kind) return Structure_Kind is
     (case O is
         when Canal_Overseer => Canal_Gatehouse,
         when Gang_Foreman => Foremans_Yard,
         when Granary_Steward => Granary,
         when Scribe => Tablet_House,
         when City_Steward => Council_Hall,
         when others => No_Structure);

   function Location_Ref (P : Person_Id) return Natural is
   begin
      case G.People (P).St is
         when Married_Out =>
            return G.People (P).Out_House;
         when Living =>
            return (if Office_Ref (P) /= 0 then Office_Ref (P)
                    else G.People (P).Chamber);
         when others =>
            return 0;
      end case;
   end Location_Ref;

   --  The office building a family officeholder lives in (0 = none).
   function Office_Ref (P : Person_Id) return Natural is
      K : Structure_Kind;
   begin
      case G.People (P).St is
         when Living =>
            K := Office_Building (G.People (P).Office);
            if K /= No_Structure then
               for S in Struct_Id loop
                  if G.Structs (S).Used and then G.Structs (S).Done
                    and then G.Structs (S).Kind = K
                  then
                     return S;
                  end if;
               end loop;
            end if;
            return 0;
         when others =>
            return 0;
      end case;
   end Office_Ref;

   --  Sleep Chambers: grown members other than the Head and the Head's
   --  spouse, not living at an office building, two to a chamber.
   function Needs_Chamber (P : Person_Id) return Boolean is
     (G.People (P).St = Living and then P /= G.Head
      and then (G.Head = 0 or else G.People (G.Head).Spouse /= P)
      and then Age (P) >= Adult_Age and then Office_Ref (P) = 0);

   function Rested return Boolean is
   begin
      if Count_Built (Sleep_Chamber) = 0 then
         return False;
      end if;
      for P in Person_Id loop
         if Needs_Chamber (P) and then G.People (P).Chamber = 0 then
            return False;
         end if;
      end loop;
      return True;
   end Rested;

   function Homestead_Dwellers return Natural is
      N : Natural := 0;
   begin
      for P in Person_Id loop
         if G.People (P).St = Living and then Location_Ref (P) = 0 then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Homestead_Dwellers;

   function Illness_Pct return Natural is
      Good_Pit : Boolean := False;
   begin
      if Count_Built (Washroom) = 0 then
         return 100;
      end if;
      for S of G.Structs loop
         if S.Used and then S.Done and then S.Kind = Waste_Disposal
           and then S.Fill < 60 and then S.Condition >= 50
         then
            Good_Pit := True;
         end if;
      end loop;
      return (if Good_Pit then 50 else 70);
   end Illness_Pct;

   function Morale_Drop return Natural is
      Deaths : constant Natural := Integer'Min (3, Integer'Max (0, G.Report (L_Deaths)));
      D : Natural := 0;
   begin
      if G.River = Drought then
         D := D + 15;
      elsif G.River = Destructive then
         D := D + 15;
      end if;
      D := D + 8 * Deaths;
      if G.Short_Pct >= 25 then
         D := D + 10;
      end if;
      return (if Count_Built (Prayer_Room) > 0 then D / 2 else D);
   end Morale_Drop;

   function Morale_Lift return Natural is
     ((if Count_Built (Dining_Hall) > 0 then 5 else 0)
      + (if Rested then 5 else 0));

   procedure Year_Morale is
      M : Integer := G.Morale;
   begin
      if M < 70 then
         M := Integer'Min (70, M + 5);   --  spirits recover
      end if;
      M := M - Morale_Drop + Morale_Lift;
      G.Morale := Clamp (M, 0, 100);
   end Year_Morale;

   procedure New_House (Id : out House_Ref) is
      N, E : Natural;
   begin
      Id := 0;
      for H in House_Id loop
         if not G.Houses (H).Used then
            Id := H;
            exit;
         end if;
      end loop;
      if Id = 0 then
         return;
      end if;
      N := Names.First_Male + Random (Names.Last_Male - Names.First_Male + 1);
      E := 1 + Random (999);
      G.Houses (Id) := (Used => True, Name => N, Emblem => E,
                        Founded => G.Year - 30);
   end New_House;

   function Free_Slot return Person_Ref is
   begin
      for P in Person_Id loop
         if G.People (P).St = Unused then
            return P;
         end if;
      end loop;
      return 0;
   end Free_Slot;

   function Random_Name (Female : Boolean) return Name_Ref is
   begin
      if Female then
         return Names.First_Female
           + Random (Names.Last_Female - Names.First_Female + 1);
      else
         return Names.First_Male
           + Random (Names.Last_Male - Names.First_Male + 1);
      end if;
   end Random_Name;

   procedure Init_Household is
      procedure Add (Slot : Person_Id; Name : Name_Ref; Female : Boolean;
                     Age_Now : Integer; Rel : Relation; Blood : Boolean;
                     Gen : Natural; House : House_Ref; Health : Percent) is
      begin
         G.People (Slot) := (others => <>);
         G.People (Slot).St := Living;
         G.People (Slot).Name := Name;
         G.People (Slot).Female := Female;
         G.People (Slot).Born := G.Year - Age_Now;
         G.People (Slot).Rel := Rel;
         G.People (Slot).Blood := Blood;
         G.People (Slot).Gen := Gen;
         G.People (Slot).House := House;
         G.People (Slot).Health := Health;
      end Add;
   begin
      --  House 1: the founding house, black dot on a white banner.
      G.Houses (1) := (Used => True, Name => Names.Ur_Bau, Emblem => 0,
                       Founded => G.Year - 40);
      G.Houses (2) := (Used => True, Name => Names.Lu_Duga, Emblem => 317,
                       Founded => G.Year - 60);
      G.Houses (3) := (Used => True, Name => Names.Lu_Duga + 1, Emblem => 542,
                       Founded => G.Year - 80);
      Add (1, Names.Ur_Bau, False, 32, Founder, True, 1, 1, 90);
      Add (2, Names.Nin_Kagina, True, 29, Spouse_In, False, 1, 2, 90);
      Add (3, Names.Lugal_Ushum, False, 58, Parent_Of_Founder, True, 0, 1, 60);
      Add (4, Names.Nin_Shubur, True, 61, Spouse_In, False, 0, 3, 0);
      Add (5, Names.En_Metena, False, 13, Child, True, 2, 1, 90);
      Add (6, Names.Geme_Nanna, True, 9, Child, True, 2, 1, 90);
      Add (7, Names.Ur_Namma, False, 4, Child, True, 2, 1, 90);
      G.People (1).Spouse := 2;
      G.People (2).Spouse := 1;
      G.People (1).Married_Year := G.Year - 14;
      G.People (2).Married_Year := G.Year - 14;
      G.People (3).Spouse := 4;
      G.People (4).Spouse := 3;
      G.People (3).Married_Year := G.Year - 40;
      G.People (4).Married_Year := G.Year - 40;
      G.People (4).St := Dead;
      G.People (4).Died := G.Year - 3;
      G.People (4).Cause := Illness;
      G.People (1).Father := 3;
      G.People (1).Mother := 4;
      for C in 5 .. 7 loop
         G.People (C).Father := 1;
         G.People (C).Mother := 2;
      end loop;
      G.People (1).Literate := False;
      G.People (1).Office := Head_Of_Household;
      G.Head := 1;
      G.Max_Gen := 2;
   end Init_Household;

   procedure Vacate (P : Person_Id) is
   begin
      for O in Real_Office loop
         if G.Offices (O).Holder = Family_Member
           and then G.Offices (O).Who = P
         then
            G.Offices (O).Holder := Vacant;
            G.Offices (O).Who := 0;
            if O /= Head_Of_Household then
               Chronicle (Ch_Left_Office, P, Office_Kind'Pos (O));
            end if;
         end if;
      end loop;
      G.People (P).Office := No_Office;
   end Vacate;

   procedure Die (P : Person_Id; C : Death_Cause) is
   begin
      G.People (P).St := Dead;
      G.People (P).Died := G.Year;
      G.People (P).Cause := C;
      G.People (P).Health := 0;
      Vacate (P);
      G.Death_Count := G.Death_Count + 1;
      Add_Line (L_Deaths, 1);
      Chronicle (Ch_Death, P, Death_Cause'Pos (C));
      Push_Cue (Cue_Death);
   end Die;

   procedure Make_Head (P : Person_Id) is
   begin
      if G.People (P).Office /= No_Office then
         Vacate (P);
      end if;
      G.Head := P;
      G.People (P).Office := Head_Of_Household;
      G.Offices (Head_Of_Household).Holder := Family_Member;
      G.Offices (Head_Of_Household).Who := P;
      Chronicle (Ch_Succession, P, 0);
   end Make_Head;

   procedure Succession is
      Best : Person_Ref := 0;
      Old  : constant Person_Ref := G.Head;
   begin
      if Old /= 0 and then At_Home (Old) and then G.People (Old).Blood then
         return;   --  the head lives; nothing to do
      end if;
      --  1. ranked heirs of age.
      for P in Person_Id loop
         if Heir_Rank (P) > 0 and then Age (P) >= Adult_Age
           and then (Best = 0 or else Heir_Rank (P) < Heir_Rank (Best))
         then
            Best := P;
         end if;
      end loop;
      --  A regent (married-in) head hands over once an heir is of age.
      if Old /= 0 and then At_Home (Old) then
         if Best /= 0 then
            G.People (Old).Office := No_Office;
            Make_Head (Best);
         end if;
         return;
      end if;
      --  2. any blood adult at home, eldest first.
      if Best = 0 then
         for P in Person_Id loop
            if At_Home (P) and then G.People (P).Blood
              and then Age (P) >= Adult_Age
              and then (Best = 0 or else G.People (P).Born < G.People (Best).Born)
            then
               Best := P;
            end if;
         end loop;
      end if;
      --  3. regency by the widowed spouse, then any adult at home.
      if Best = 0 and then Old /= 0 and then G.People (Old).Spouse /= 0
        and then At_Home (G.People (Old).Spouse)
        and then Age (G.People (Old).Spouse) >= Adult_Age
      then
         Best := G.People (Old).Spouse;
      end if;
      if Best = 0 then
         for P in Person_Id loop
            if At_Home (P) and then Age (P) >= Adult_Age
              and then (Best = 0 or else G.People (P).Born < G.People (Best).Born)
            then
               Best := P;
            end if;
         end loop;
      end if;
      if Best = 0 then
         G.Head := 0;
         G.Offices (Head_Of_Household).Holder := Vacant;
         G.Offices (Head_Of_Household).Who := 0;
         G.Ended := No_Successor;
         Chronicle (Ch_End, End_Reason'Pos (No_Successor), 0);
      else
         Make_Head (Best);
      end if;
   end Succession;

   procedure Spend (P : Person_Id; V : Amount) is
   begin
      G.People (P).Spent_Yr := Sat_Add (G.People (P).Spent_Yr, V);
      G.People (P).Spent_Life := Sat_Add (G.People (P).Spent_Life, V);
   end Spend;

   procedure Earn (P : Person_Id; V : Amount) is
   begin
      G.People (P).Earned_Yr := Sat_Add (G.People (P).Earned_Yr, V);
      G.People (P).Earned_Life := Sat_Add (G.People (P).Earned_Life, V);
   end Earn;

   procedure Year_Pass (Works_On : Boolean) is
      Hungry : constant Boolean := G.Short_Pct >= 25;
      Head_Died : Boolean := False;
      Rest : constant Boolean := Rested;
      Crowded : constant Boolean := Homestead_Dwellers > 12;
      Ill_Pct : constant Natural := Illness_Pct;
      Birth_Pct : constant Natural :=
        15 + (if Rest then 3 else 0) - (if G.Morale < 40 then 3 else 0);
   begin
      --  Health.
      for P in Person_Id loop
         if At_Home (P) then
            declare
               H : Integer := G.People (P).Health;
            begin
               if Hungry then
                  H := H - 20;
               end if;
               if G.Epidemic_Now then
                  H := H - 40;
               end if;
               if not Hungry and then not G.Epidemic_Now then
                  H := H + 15;
               end if;
               if Age (P) >= 60 then
                  H := H - 3;
               end if;
               if Rest then
                  H := H + 3;
               elsif Crowded and then Location_Ref (P) = 0 then
                  H := H - 3;   --  too many under one roof
               end if;
               G.People (P).Health := Clamp (H, 5, 100);
            end;
         end if;
      end loop;
      --  Deaths: the cause is the slice the roll falls into.
      for P in Person_Id loop
         if At_Home (P) then
            declare
               A : constant Integer := Age (P);
               Base0 : constant Natural :=
                 (if A < 5 then 40 elsif A < 16 then 8 elsif A < 50 then 8
                  elsif A < 60 then 25 elsif A < 70 then 60
                  elsif A < 80 then 140 else 300);
               --  The Washroom cuts illness (not old age).
               Base : constant Natural :=
                 (if A >= 60 then Base0 else Base0 * Ill_Pct / 100);
               Hun : constant Natural := (if Hungry then 30 else 0);
               Epi : constant Natural :=
                 (if G.Epidemic_Now then (if G.Short_Pct = 0 then 40 else 80)
                  else 0) * Ill_Pct / 100;
               Inj : constant Natural :=
                 (if Works_On and then not G.People (P).Female
                    and then A in 16 .. 59
                    and then G.People (P).Office = No_Office then 3 else 0);
               Weak : constant Natural :=
                 (if G.People (P).Health < 30 then 20 else 0);
               R : constant Natural := Random (1000);
            begin
               if R < Base then
                  Die (P, (if A >= 60 then Old_Age else Illness));
               elsif R < Base + Hun then
                  Die (P, Hunger);
               elsif R < Base + Hun + Epi then
                  Die (P, Illness);
               elsif R < Base + Hun + Epi + Inj then
                  Die (P, Earthworks_Injury);
               elsif R < Base + Hun + Epi + Inj + Weak then
                  Die (P, (if Hungry then Hunger else Illness));
               end if;
               if G.People (P).St = Dead and then P = G.Head then
                  Head_Died := True;
               end if;
            end;
         end if;
      end loop;
      if Head_Died or else (G.Head /= 0 and then not G.People (G.Head).Blood) then
         Succession;
      end if;
      if G.Ended /= Running then
         return;
      end if;
      --  Marriages.
      for P in Person_Id loop
         if At_Home (P) and then G.People (P).Blood
           and then G.People (P).Spouse = 0
           and then Age (P) in 16 .. 30
           and then Chance (25)
         then
            declare
               H : House_Ref;
               S : Person_Ref;
               Brothers : Boolean := False;
            begin
               for Q in Person_Id loop
                  if Q /= P and then At_Home (Q) and then G.People (Q).Blood
                    and then not G.People (Q).Female
                    and then G.People (Q).Gen = G.People (P).Gen
                  then
                     Brothers := True;
                  end if;
               end loop;
               New_House (H);
               --  When the ledger has no free house row, a couple lives on
               --  in the parent's house (or an unrecorded house, marrying out).
               if G.Ended = Running then
                  if not G.People (P).Female
                    or else (Heir_Rank (P) = 1 and then not Brothers)
                  then
                     S := Free_Slot;
                     if S /= 0 then
                        G.People (S) := (others => <>);
                        G.People (S).St := Living;
                        G.People (S).Female := not G.People (P).Female;
                        G.People (S).Name := Random_Name (G.People (S).Female);
                        G.People (S).Born := G.Year - (15 + Random (6));
                        G.People (S).Rel := Spouse_In;
                        G.People (S).Blood := False;
                        G.People (S).Gen := G.People (P).Gen;
                        G.People (S).House := (if H /= 0 then H else G.People (P).House);
                        G.People (S).Spouse := P;
                        G.People (S).Married_Year := G.Year;
                        G.People (S).Health := 85;
                        G.People (P).Spouse := S;
                        G.People (P).Married_Year := G.Year;
                        --  Bride-price paid by the groom's household.
                        declare
                           Pay : constant Amount :=
                             Integer'Min (300, G.Stores (Barley_Grain));
                        begin
                           G.Stores (Barley_Grain) := G.Stores (Barley_Grain) - Pay;
                           Spend (P, Pay);
                           Add_Line (L_Marriage_Payments, Pay);
                        end;
                        Chronicle (Ch_Marriage_In, P, S);
                        Add_Line (L_Marriages, 1);
                        G.Married_Count := G.Married_Count + 1;
                     end if;
                  else
                     --  Married out into another house: dowry out, bride-price in.
                     G.People (P).St := Married_Out;
                     G.People (P).Out_House := H;
                     G.People (P).Out_Spouse := Random_Name (False);
                     G.People (P).Married_Year := G.Year;
                     Vacate (P);
                     G.Stores (Barley_Grain) := Sat_Add (G.Stores (Barley_Grain), 100);
                     Earn (P, 300);
                     Spend (P, 200);
                     Add_Line (L_Marriage_Payments, 200);
                     Chronicle (Ch_Marriage_Out, P, H);
                     Add_Line (L_Marriages, 1);
                     G.Married_Count := G.Married_Count + 1;
                  end if;
               end if;
            end;
         end if;
      end loop;
      --  Births.
      for M in Person_Id loop
         if At_Home (M) and then G.People (M).Female
           and then Age (M) in 17 .. 40
           and then G.People (M).Spouse /= 0
           and then At_Home (G.People (M).Spouse)
           and then Living_Count < 30
           and then not Hungry
           and then Chance (Birth_Pct)
         then
            declare
               C : constant Person_Ref := Free_Slot;
               F : constant Person_Id := G.People (M).Spouse;
               Blood_Parent : constant Person_Id :=
                 (if G.People (M).Blood then M else F);
               Gen : constant Natural := G.People (Blood_Parent).Gen + 1;
            begin
               if C /= 0 then
                  G.People (C) := (others => <>);
                  G.People (C).St := Living;
                  G.People (C).Female := Random (2) = 1;
                  G.People (C).Name := Random_Name (G.People (C).Female);
                  G.People (C).Born := G.Year;
                  G.People (C).Rel :=
                    (if Gen <= 2 then Child elsif Gen = 3 then Grandchild
                     else Descendant);
                  G.People (C).Blood := True;
                  G.People (C).Gen := Gen;
                  G.People (C).House := 1;
                  G.People (C).Father := F;
                  G.People (C).Mother := M;
                  G.People (C).Health := 80;
                  G.Born_Count := G.Born_Count + 1;
                  G.Max_Gen := Natural'Max (G.Max_Gen, Gen);
                  Add_Line (L_Births, 1);
                  Chronicle (Ch_Birth, C, M);
                  Push_Cue (Cue_Birth);
                  if Chance_Mille (15) then
                     Die (M, Childbirth);
                     if M = G.Head then
                        Succession;
                     end if;
                  end if;
               end if;
            end;
         end if;
      end loop;
      --  Schooling at the tablet house.
      if Count_Built (Tablet_House) > 0 and then Filled (Scribe) then
         for P in Person_Id loop
            if At_Home (P) and then Age (P) in 8 .. 15
              and then not G.People (P).Literate and then Chance (30)
            then
               G.People (P).Literate := True;
               if G.Stores (Barley_Grain) >= 60 then
                  G.Stores (Barley_Grain) := G.Stores (Barley_Grain) - 60;
                  Spend (P, 60);
               end if;
            end if;
         end loop;
      end if;
   end Year_Pass;

   function Kin_Code (P : Person_Id) return Natural is
      H : constant Person_Ref := G.Head;
      R : Person renames G.People (P);
      function Child_Of_Head (Q : Person_Ref) return Boolean is
        (Q /= 0 and then H /= 0
         and then (G.People (Q).Father = H or else G.People (Q).Mother = H));
   begin
      if H = 0 then
         return 7;
      elsif P = H then
         return 0;
      elsif G.People (H).Spouse = P then
         return 1;
      elsif Child_Of_Head (P) then
         return 2;
      elsif G.People (H).Father = P or else G.People (H).Mother = P then
         return 3;
      elsif Child_Of_Head (R.Father) or else Child_Of_Head (R.Mother) then
         return 4;
      elsif (R.Father /= 0 and then R.Father = G.People (H).Father)
        or else (R.Mother /= 0 and then R.Mother = G.People (H).Mother)
      then
         return 5;
      elsif Child_Of_Head (R.Spouse) then
         return 6;
      else
         return 7;
      end if;
   end Kin_Code;

   function Rank_Code (P : Person_Id) return Natural is
     (Rank_Kind'Pos (Rank_Of (P)));

   procedure Assign_Chambers is
      Beds : array (Struct_Id) of Natural := [others => 0];

      function Free_Chamber (Need : Natural) return Natural is
      begin
         for C in Struct_Id loop
            if G.Structs (C).Used and then G.Structs (C).Done
              and then G.Structs (C).Kind = Sleep_Chamber
              and then Beds (C) + Need <= 2
            then
               return C;
            end if;
         end loop;
         return 0;
      end Free_Chamber;
   begin
      for P in Person_Id loop
         G.People (P).Chamber := 0;
      end loop;
      --  Couples first, together; then single grown members.
      for P in Person_Id loop
         declare
            Sp : constant Person_Ref := G.People (P).Spouse;
            C : Natural;
         begin
            if Needs_Chamber (P) and then G.People (P).Chamber = 0
              and then Sp /= 0 and then Needs_Chamber (Sp)
              and then G.People (Sp).Chamber = 0
            then
               C := Free_Chamber (2);
               if C /= 0 then
                  G.People (P).Chamber := C;
                  G.People (Sp).Chamber := C;
                  Beds (C) := 2;
               end if;
            end if;
         end;
      end loop;
      for P in Person_Id loop
         if Needs_Chamber (P) and then G.People (P).Chamber = 0 then
            declare
               C : constant Natural := Free_Chamber (1);
            begin
               if C /= 0 then
                  G.People (P).Chamber := C;
                  Beds (C) := Beds (C) + 1;
               end if;
            end;
         end if;
      end loop;
   end Assign_Chambers;

   procedure Place_At_Home is
      S : constant Struct_Ref := Home_Struct;
      type Offs is array (1 .. 8) of Integer;
      Inner_X : constant Offs := [2, 1, 2, 3, 1, 1, 2, 3];
      Inner_Y : constant Offs := [2, 1, 1, 1, 2, 3, 3, 3];
      Next : Natural := 1;

      function Lives_Home (P : Person_Id) return Boolean is
        (G.People (P).St = Living and then P /= G.Head
         and then (Location_Ref (P) = 0 or else Location_Ref (P) = S));

      function Free_Outside (X, Y : Integer) return Boolean is
        (X in Coord and then Y in Coord
         and then G.Map (X, Y).Terr /= River
         and then G.Map (X, Y).Canal = No_Canal
         and then G.Map (X, Y).Struct = 0
         and then not G.Map (X, Y).Track
         and then not (X = G.Player_X and then Y = G.Player_Y)
         and then Person_At (X, Y) = 0);

      procedure Stand (P : Person_Id) is
         X0 : constant Integer := G.Structs (S).X;
         Y0 : constant Integer := G.Structs (S).Y;
      begin
         --  Inside first: eight floor tiles.
         while Next <= 8 loop
            declare
               X : constant Integer := X0 + Inner_X (Next);
               Y : constant Integer := Y0 + Inner_Y (Next);
            begin
               Next := Next + 1;
               if not (X = G.Player_X and then Y = G.Player_Y) then
                  G.People (P).Pos_X := X;
                  G.People (P).Pos_Y := Y;
                  return;
               end if;
            end;
         end loop;
         --  A large family: the ring of ground around the walls.
         for D in 1 .. 2 loop
            for DY in -D .. 4 + D loop
               for DX in -D .. 4 + D loop
                  if (DX in -D | 4 + D or else DY in -D | 4 + D)
                    and then Free_Outside (X0 + DX, Y0 + DY)
                  then
                     G.People (P).Pos_X := X0 + DX;
                     G.People (P).Pos_Y := Y0 + DY;
                     return;
                  end if;
               end loop;
            end loop;
         end loop;
      end Stand;
   begin
      for P in Person_Id loop
         G.People (P).Pos_X := 0;
         G.People (P).Pos_Y := 0;
      end loop;
      Assign_Chambers;
      --  The first resident of each chamber rests on the bed tile.
      for P in Person_Id loop
         declare
            C : constant Natural := G.People (P).Chamber;
         begin
            if C /= 0 and then G.People (P).St = Living
              and then Person_At (G.Structs (C).X + 1, G.Structs (C).Y + 1) = 0
              and then not (G.Player_X = G.Structs (C).X + 1
                            and then G.Player_Y = G.Structs (C).Y + 1)
            then
               G.People (P).Pos_X := G.Structs (C).X + 1;
               G.People (P).Pos_Y := G.Structs (C).Y + 1;
            end if;
         end;
      end loop;
      if S = 0 then
         return;
      end if;
      --  The spouse first, then the others in ledger order.
      if G.Head /= 0 and then G.People (G.Head).Spouse /= 0
        and then Lives_Home (G.People (G.Head).Spouse)
      then
         Stand (G.People (G.Head).Spouse);
      end if;
      for P in Person_Id loop
         if Lives_Home (P) and then G.People (P).Pos_X = 0 then
            Stand (P);
         end if;
      end loop;
   end Place_At_Home;

end Smallholding.Family;
