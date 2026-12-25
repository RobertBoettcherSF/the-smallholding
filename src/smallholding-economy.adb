with Smallholding.State; use Smallholding.State;
with Smallholding.Family;
with Smallholding.Crops;
with Smallholding.Offices;

package body Smallholding.Economy is

   function G_Ration return Ration_L is (G.Ration);

   function Take_Grain (N : Amount) return Amount is
      Left : Amount := N;
      Got  : Amount;
   begin
      for K in Barley_Grain .. Millet_Grain loop
         Got := Integer'Min (Left, G.Stores (K));
         G.Stores (K) := G.Stores (K) - Got;
         Left := Left - Got;
      end loop;
      return N - Left;
   end Take_Grain;

   procedure Take (K : Good; N : Amount; Got : out Amount) is
   begin
      Got := Integer'Min (N, G.Stores (K));
      G.Stores (K) := G.Stores (K) - Got;
   end Take;

   --  Pays a wage of W barley-equivalent (up to a third in beer) plus
   --  Oil litres and Wool kg (short oil or wool is replaced by barley at
   --  10 L per litre and 8 L per kg). False when the grain above the
   --  family's reserve cannot cover it.
   function Pay (W : Amount; Oil, Wool_Kg : Natural; Reserve : Amount)
     return Boolean
   is
      Beer_Part : constant Amount := Integer'Min (G.Stores (Beer), W / 3);
      Grain_Part : constant Amount := W - Beer_Part;
      Oil_Have : constant Natural := Integer'Min (Oil, G.Stores (Sesame_Oil));
      Wool_Have : constant Natural := Integer'Min (Wool_Kg, G.Stores (Wool));
      Subst : constant Amount := (Oil - Oil_Have) * 10 + (Wool_Kg - Wool_Have) * 8;
      Got : Amount;
   begin
      if Sat_Sub (Grain, Reserve) < Grain_Part then
         return False;
      end if;
      G.Stores (Beer) := G.Stores (Beer) - Beer_Part;
      Got := Take_Grain (Grain_Part);
      Add_Line (L_Wage_Barley, Got);
      Add_Line (L_Wage_Beer, Beer_Part);
      G.Stores (Sesame_Oil) := G.Stores (Sesame_Oil) - Oil_Have;
      G.Stores (Wool) := G.Stores (Wool) - Wool_Have;
      Add_Line (L_Wage_Oil, Oil_Have);
      Add_Line (L_Wage_Wool, Wool_Have);
      if Subst > 0 then
         if Sat_Sub (Grain, Reserve) >= Subst then
            Got := Take_Grain (Subst);
            Add_Line (L_Wage_Barley, Got);
         else
            G.Oil_Short := True;
         end if;
      end if;
      return True;
   end Pay;

   procedure Pay_Wages is
      Reserve : constant Amount := Family.Food_Need;
      N : Gang_Count;
   begin
      G.Oil_Short := False;
      for O in Canal_Overseer .. City_Steward loop
         if G.Offices (O).Holder = Hired then
            if Pay (Offices.Hired_Wage, 4, 4, Reserve) then
               Add_Line (L_Office_Wages, Offices.Hired_Wage);
            else
               --  Unpaid specialists leave; the office falls vacant.
               G.Offices (O).Holder := Vacant;
               Chronicle (Ch_Left_Office, 0, Office_Kind'Pos (O));
               Push_Cue (Cue_Alert);
            end if;
         end if;
      end loop;
      N := Integer'Min (G.Gangs_Wanted, Offices.Max_Gangs);
      while N > 0 loop
         declare
            Cost : constant Amount := Gang_Cost (N);
            Beer_Part : constant Amount := Integer'Min (G.Stores (Beer), Cost / 3);
         begin
            exit when Sat_Sub (Grain, Reserve) >= Cost - Beer_Part;
         end;
         N := N - 1;
      end loop;
      if N > 0 then
         if not Pay (Gang_Cost (N), Workers (N), Workers (N), Reserve) then
            N := 0;
         end if;
      end if;
      G.Gangs_Paid := N;
      if N > 0 then
         G.Ever_Gangs := True;
      end if;
      G.Report (L_Gangs_Hired) := G.Gangs_Wanted;
      G.Report (L_Gangs_Paid) := N;
      G.Report (L_Blocked_Wages) := G.Gangs_Wanted - N;
      G.Report (L_Workers) := Workers (N);
   end Pay_Wages;

   procedure Barn_Year is
      S : constant Struct_Ref := Built_Struct (Barn);
      Cond : constant Natural := (if S = 0 then 0 else G.Structs (S).Condition);
      Up : constant Natural := 100 + G.Tend_Bonus;
      M : constant Amount := G.Goats * Milk_Per_Goat * Cond / 100 * Up / 100;
      E : constant Amount := G.Poultry * Eggs_Per_Bird * Cond / 100 * Up / 100;
   begin
      G.Stores (Milk) := Sat_Add (G.Stores (Milk), M);
      G.Stores (Eggs) := Sat_Add (G.Stores (Eggs), E);
      Add_Line (L_Milk, M);
      Add_Line (L_Eggs, E);
      G.Tend_Bonus := 0;
   end Barn_Year;

   function Dairy_Food return Amount is
     (G.Stores (Milk) / Milk_Per_Grain + G.Stores (Eggs) / Eggs_Per_Grain);

   procedure Family_Eat is
      Need : constant Amount := Family.Food_Need;
      --  Seed grain for next year's sowing is kept back while it can be.
      Seed : constant Amount := Crops.Seed_Gap;
      Left : Amount := Need;
      Got  : Amount;
   begin
      Take (Garden_Produce, Left, Got);
      Left := Left - Got;
      Take (Dates, Left, Got);
      Left := Left - Got;
      --  Milk and eggs from the Barn stand in for grain.
      declare
         From_Milk : constant Amount :=
           Integer'Min (Left, G.Stores (Milk) / Milk_Per_Grain);
         From_Eggs : Amount;
      begin
         G.Stores (Milk) := G.Stores (Milk) - From_Milk * Milk_Per_Grain;
         Left := Left - From_Milk;
         From_Eggs := Integer'Min (Left, G.Stores (Eggs) / Eggs_Per_Grain);
         G.Stores (Eggs) := G.Stores (Eggs) - From_Eggs * Eggs_Per_Grain;
         Left := Left - From_Eggs;
         Add_Line (L_Dairy_Food, From_Milk + From_Eggs);
      end;
      Got := Take_Grain (Integer'Min (Left, Sat_Sub (Grain, Seed)));
      Left := Left - Got;
      if Left > 0 and then G.Short_Pct >= 50 then
         --  A second hungry year: the family eats the seed.
         Got := Take_Grain (Left);
         Left := Left - Got;
      end if;
      Add_Line (L_Family_Food, Need - Left);
      Add_Line (L_Family_Short, Left);
      G.Short_Pct := (if Need = 0 then 0 else Left * 100 / Need);
      for P in Person_Id loop
         if Family.At_Home (P) then
            Family.Spend (P, Family.Ration_Of (P) * 12 * (100 - G.Short_Pct) / 100);
         end if;
      end loop;
   end Family_Eat;

   procedure Brew_And_Press is
      Cap : constant Amount := 400 + 3000 * Count_Built (Brewery);
      Target : constant Amount := Gang_Cost (G.Gangs_Wanted) / 3 + 200;
      Want : constant Amount := Integer'Min (Cap, Sat_Sub (Target, G.Stores (Beer)));
      Spare : constant Amount := Sat_Sub (Grain, Family.Food_Need);
      Brew : constant Amount := Integer'Min (Want, Spare);
      Got : Amount;
      Press : Amount;
   begin
      Got := Take_Grain (Brew);
      G.Stores (Beer) := Sat_Add (G.Stores (Beer), Got);
      Add_Line (L_Brewed, Got);
      Press := Sat_Sub (G.Stores (Sesame_Seed), 20);
      G.Stores (Sesame_Seed) := G.Stores (Sesame_Seed) - Press;
      G.Stores (Sesame_Oil) := Sat_Add (G.Stores (Sesame_Oil), Press * 40 / 100);
      Add_Line (L_Oil_Pressed, Press * 40 / 100);
   end Brew_And_Press;

   procedure Livestock is
      Folds : constant Natural := Count_Built (Sheepfold);
      Sheep_Cap : constant Natural := 20 + 60 * Folds;
      Oxen_Cap : constant Natural := 2 + 6 * Folds;
   begin
      if Grain > Family.Food_Need then
         G.Sheep := Integer'Min (Sheep_Cap, G.Sheep + Integer'Max (1, G.Sheep * 15 / 100));
         if G.Year mod 3 = 0 and then G.Oxen < Oxen_Cap then
            G.Oxen := G.Oxen + 1;
         end if;
      else
         G.Sheep := G.Sheep - G.Sheep / 10;
      end if;
      G.Sheep := Integer'Min (G.Sheep, Sheep_Cap);
      --  The Barn flock: kids and chicks in a fed year, losses in a hungry one.
      if G.Short_Pct < 25 then
         G.Goats := Integer'Min (Goat_Cap, G.Goats + G.Year mod 2);
         G.Poultry := Integer'Min (Poultry_Cap, G.Poultry + 2);
      else
         G.Goats := G.Goats - G.Goats / 6;
         G.Poultry := G.Poultry - G.Poultry / 4;
      end if;
      G.Stores (Wool) := Sat_Add (G.Stores (Wool), G.Sheep);
      Add_Line (L_Wool_Shorn, G.Sheep);
   end Livestock;

   procedure Storage is
      Granaries : constant Natural := Count_Built (Granary);
      Pct : constant Natural := (if Granaries > 0 then 2 else 6);
      Cap : constant Amount := 8000 + 25000 * Granaries;
      Loss : Amount := 0;
      L : Amount;
      Over : Amount;
   begin
      for K in Barley_Grain .. Millet_Grain loop
         L := Scale (G.Stores (K), Pct, 100);
         G.Stores (K) := G.Stores (K) - L;
         Loss := Loss + L;
      end loop;
      L := G.Stores (Beer) / 5;
      G.Stores (Beer) := G.Stores (Beer) - L;
      Loss := Loss + L;
      L := G.Stores (Dates) / 10;
      G.Stores (Dates) := G.Stores (Dates) - L;
      Loss := Loss + L;
      --  Milk keeps only as a little cheese; eggs do not keep the year.
      L := G.Stores (Milk) - G.Stores (Milk) / 4 + G.Stores (Eggs) / 2;
      G.Stores (Milk) := G.Stores (Milk) / 4;
      G.Stores (Eggs) := G.Stores (Eggs) - G.Stores (Eggs) / 2;
      Loss := Loss + L;
      L := G.Stores (Garden_Produce) / 2;
      G.Stores (Garden_Produce) := G.Stores (Garden_Produce) - L;
      Loss := Loss + L;
      Add_Line (L_Storage_Loss, Loss);
      Over := Sat_Sub (Grain, Cap);
      if Over > 0 then
         L := Take_Grain (Over);
         Add_Line (L_Spoil_Cap, L);
      end if;
      G.Peak_Grain := Integer'Max (G.Peak_Grain, Grain);
   end Storage;

   function Rate return Percent is
     (Clamp ((if G.Debt <= 8000 then 20 else 30)
             - (if Filled (Scribe) then 5 else 0), 0, 30));

   function Credit_Limit return Amount is
     (4000 + G.Irrigated * 25 + (if Filled (Scribe) then 4000 else 0));

   procedure Interest is
      I : Amount;
   begin
      if G.Debt > 0 then
         --  Barley interest stops once a debt has doubled the credit line
         --  (the old rule that interest may not exceed the principal).
         I := Integer'Min (Scale (G.Debt, Rate, 100),
                           Sat_Sub (2 * Credit_Limit, G.Debt));
         G.Debt := Sat_Add (G.Debt, I);
         Add_Line (L_Interest, I);
      end if;
   end Interest;

   procedure Tribute (Harvest_Grain : Amount) is
      T : Amount;
   begin
      if Filled (City_Steward) then
         T := Take_Grain (Harvest_Grain * 4 / 100);
         Add_Line (L_Tribute, T);
         G.Ever_Tribute := True;
      end if;
   end Tribute;

   function Borrow (N : Integer) return Integer is
   begin
      if N <= 0 or else N > Max_Amount then
         return E_Funds;
      end if;
      if Sat_Add (G.Debt, N) > Credit_Limit then
         return E_Credit;
      end if;
      G.Debt := G.Debt + N;
      G.Stores (Barley_Grain) := Sat_Add (G.Stores (Barley_Grain), N);
      G.Ever_Debt := True;
      Add_Line (L_Credit_Taken, N);
      return N;
   end Borrow;

   function Repay (N : Integer) return Integer is
      M : Amount;
   begin
      if N <= 0 or else N > Max_Amount then
         return E_Funds;
      end if;
      M := Integer'Min (N, G.Debt);
      M := Take_Grain (M);
      G.Debt := G.Debt - M;
      Add_Line (L_Repaid, M);
      return M;
   end Repay;

   function Waste_Per_Year return Natural is
     (Family.Living_Count * 2 + G.Gangs_Paid * 4 + G.Sheep / 6 + G.Oxen);

   procedure Waste_Year (Overflow : out Natural) is
      Pits : Natural := 0;
      Add  : constant Natural := Waste_Per_Year;
      Each : Natural;
   begin
      Overflow := 0;
      for S of G.Structs loop
         if S.Used and then S.Done and then S.Kind = Waste_Disposal then
            Pits := Pits + 1;
         end if;
      end loop;
      Add_Line (L_Waste_Added, Add);
      if Pits = 0 then
         Overflow := Add;
      else
         Each := (Add + Pits - 1) / Pits;
         for S of G.Structs loop
            if S.Used and then S.Done and then S.Kind = Waste_Disposal then
               if S.Fill + Each > 100 then
                  Overflow := Overflow + (S.Fill + Each - 100);
                  S.Fill := 100;
               else
                  S.Fill := S.Fill + Each;
               end if;
            end if;
         end loop;
      end if;
      Add_Line (L_Waste_Overflow, Overflow);
   end Waste_Year;

   procedure Compost (S : Struct_Id; Cleared : out Natural) is
      P : Structure renames G.Structs (S);
   begin
      Cleared := P.Fill;
      if Cleared = 0 then
         return;
      end if;
      P.Fill := 0;
      P.Composted := G.Year;
      Add_Line (L_Waste_Cleared, Cleared);
      for X in Integer'Max (0, P.X - 3) .. Integer'Min (Size - 1, P.X + 3) loop
         for Y in Integer'Max (0, P.Y - 3) .. Integer'Min (Size - 1, P.Y + 3) loop
            if G.Map (X, Y).Plot then
               G.Map (X, Y).Compost_Bonus := True;
            end if;
         end loop;
      end loop;
      Push_Cue (Cue_Compost);
   end Compost;

   function Dispense return Integer is
      People : constant Natural := Family.Living_Count + Workers (G.Gangs_Wanted);
      Need : constant Amount := People * 5;
      Got : Amount;
   begin
      if G.Dispensed_Year = G.Year then
         return E_Full;
      end if;
      if G.Stores (Beer) + G.Stores (Barley_Grain) < Need then
         return E_Funds;
      end if;
      Take (Beer, Need, Got);
      if Got < Need then
         Got := Got + Take_Grain (Need - Got);
      end if;
      G.Dispensed_Year := G.Year;
      for P in Person_Id loop
         if Family.At_Home (P) then
            G.People (P).Health := Clamp (G.People (P).Health + 5, 0, 100);
         end if;
      end loop;
      for O in Real_Office loop
         if G.Offices (O).Holder = Hired then
            G.Offices (O).Loyalty := Clamp (G.Offices (O).Loyalty + 5, 0, 100);
         end if;
      end loop;
      Push_Cue (Cue_Dispense);
      return Got;
   end Dispense;

end Smallholding.Economy;
