with Smallholding.State; use Smallholding.State;

package body Smallholding.Crops is

   function Plant (X0, Y0, X1, Y1 : Coord; C : Crop) return Natural is
      N : Natural := 0;
   begin
      for X in Integer'Min (X0, X1) .. Integer'Max (X0, X1) loop
         for Y in Integer'Min (Y0, Y1) .. Integer'Max (Y0, Y1) loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               if M.Plot and then M.Canal = No_Canal and then M.Struct = 0 then
                  if M.Crop_Now /= C then
                     M.Crop_Now := C;
                     M.Palm_Age := 0;
                  end if;
                  N := N + 1;
               end if;
            end;
         end loop;
      end loop;
      return N;
   end Plant;

   function Store_Of (C : Crop) return Good is
     (case C is
         when Emmer => Emmer_Grain, when Millet => Millet_Grain,
         when Sesame => Sesame_Seed, when others => Barley_Grain);

   function Seed_Need return Amount is
      N : Amount := 0;
   begin
      for X in Coord loop
         for Y in Coord loop
            if G.Map (X, Y).Plot and then G.Map (X, Y).Crop_Now /= No_Crop then
               N := N + Seed_Of (G.Map (X, Y).Crop_Now);
            end if;
         end loop;
      end loop;
      return N;
   end Seed_Need;

   function Seed_Gap return Amount is (Sat_Sub (Seed_Need, G.Seed_Kept));

   procedure Sow is
      Used : Natural := 0;
   begin
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
               S : constant Natural := Seed_Of (M.Crop_Now);
               K : constant Good := Store_Of (M.Crop_Now);
            begin
               M.Sown := False;
               if M.Plot and then M.Crop_Now /= No_Crop then
                  if S = 0 then
                     M.Sown := True;
                  elsif G.Seed_Kept >= S then
                     G.Seed_Kept := G.Seed_Kept - S;
                     M.Sown := True;
                     Used := Used + S;
                  elsif G.Stores (K) >= S then
                     G.Stores (K) := G.Stores (K) - S;
                     M.Sown := True;
                     Used := Used + S;
                  elsif Grain >= S then
                     --  Any grain in store serves as seed.
                     for K2 in Barley_Grain .. Millet_Grain loop
                        if G.Stores (K2) >= S and then not M.Sown then
                           G.Stores (K2) := G.Stores (K2) - S;
                           M.Sown := True;
                           Used := Used + S;
                        end if;
                     end loop;
                  end if;
               end if;
            end;
         end loop;
      end loop;
      Add_Line (L_Seed, Used);
   end Sow;

   procedure Harvest (Labour_F : Percent; Locust_Pct : Percent) is
      Dry_Year : constant Boolean := G.River in Drought | Low;
   begin
      for X in Coord loop
         for Y in Coord loop
            declare
               M  : Tile renames G.Map (X, Y);
               C  : constant Crop := M.Crop_Now;
               N  : constant Natural := Need (C);
               WF : Integer;
               SF : Percent;
               Y_Full, Y_Got, Lost, Flood : Natural;
               Dates_Got, Garden_Got : Natural := 0;
            begin
               M.Yield := 0;
               if M.Plot and then C /= No_Crop and then not M.Sown then
                  M.Compost_Bonus := False;
               end if;
               if M.Plot and then C /= No_Crop and then M.Sown then
                  WF := (if N = 0 then 100
                         else Integer'Min (100, M.Water * 100 / N));
                  if M.Water * 2 > N * 3 then
                     WF := WF - 10;
                     M.Waterlogged := True;
                  end if;
                  WF := Integer'Max (0, WF);
                  SF := Salt_Factor (C, M.Salinity);
                  if C = Date_Palm then
                     if M.Palm_Age >= Palm_Bearing_Age then
                        Dates_Got := Palm_Dates * WF * SF * Labour_F / 1_000_000;
                     end if;
                     Garden_Got := Palm_Garden * WF * SF * Labour_F / 1_000_000;
                     Y_Full := (if M.Palm_Age >= Palm_Bearing_Age
                                then Palm_Dates else 0) + Palm_Garden;
                     Y_Full := Y_Full * SF * Labour_F / 10_000;
                     Y_Got := Dates_Got + Garden_Got;
                  else
                     Y_Full := Base_Yield (C) * SF * Labour_F / 10_000;
                     Y_Got := Base_Yield (C) * WF * SF * Labour_F / 1_000_000;
                  end if;
                  if Dry_Year and then Y_Full > Y_Got then
                     Add_Line (L_Loss_Drought, Y_Full - Y_Got);
                  end if;
                  if M.Flood_Hit then
                     Flood := Y_Got * 40 / 100;
                     Add_Line (L_Loss_Flood_Breach, Flood);
                     Y_Got := Y_Got - Flood;
                     Dates_Got := Dates_Got - Dates_Got * 40 / 100;
                     Garden_Got := Y_Got - Dates_Got;
                  end if;
                  if M.Compost_Bonus then
                     --  Composted waste nearby: +10 % this year.
                     Y_Got := Y_Got + Y_Got / 10;
                     if C = Date_Palm then
                        Garden_Got := Y_Got - Dates_Got;
                     end if;
                  end if;
                  if C in Barley | Emmer | Millet and then Locust_Pct > 0 then
                     Lost := Y_Got * Locust_Pct / 100;
                     Add_Line (L_Loss_Locusts, Lost);
                     Y_Got := Y_Got - Lost;
                  end if;
                  M.Yield := Y_Got;
                  M.Compost_Bonus := False;
                  case C is
                     when Barley =>
                        G.Stores (Barley_Grain) := Sat_Add (G.Stores (Barley_Grain), Y_Got);
                        Add_Line (L_Harvest_Barley, Y_Got);
                     when Emmer =>
                        G.Stores (Emmer_Grain) := Sat_Add (G.Stores (Emmer_Grain), Y_Got);
                        Add_Line (L_Harvest_Emmer, Y_Got);
                     when Millet =>
                        G.Stores (Millet_Grain) := Sat_Add (G.Stores (Millet_Grain), Y_Got);
                        Add_Line (L_Harvest_Millet, Y_Got);
                     when Sesame =>
                        G.Stores (Sesame_Seed) := Sat_Add (G.Stores (Sesame_Seed), Y_Got);
                        Add_Line (L_Harvest_Sesame, Y_Got);
                     when Date_Palm =>
                        G.Stores (Dates) := Sat_Add (G.Stores (Dates), Dates_Got);
                        G.Stores (Garden_Produce) :=
                          Sat_Add (G.Stores (Garden_Produce), Garden_Got);
                        Add_Line (L_Harvest_Dates, Dates_Got);
                        Add_Line (L_Harvest_Garden, Garden_Got);
                     when No_Crop =>
                        null;
                  end case;
               end if;
            end;
         end loop;
      end loop;
   end Harvest;

   procedure Update_Soil is
   begin
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
               D : Integer := 0;
            begin
               if M.Plot then
                  if M.Crop_Now = No_Crop then
                     D := (if M.Near_Drain then -6 else -3);
                     M.Fallow := Integer'Min (999, M.Fallow + 1);
                  elsif M.Sown and then M.Water > 0 then
                     D := (if M.Near_Drain then 0 else 2);
                     M.Fallow := 0;
                  end if;
                  if M.Waterlogged then
                     D := D + 2;
                  end if;
                  if M.Crop_Now = Date_Palm then
                     M.Palm_Age := Integer'Min (999, M.Palm_Age + 1);
                  end if;
               elsif M.Reclaim then
                  if M.Terr = Salt_Flat then
                     if M.Water > 0 and then M.Near_Drain then
                        D := -10;
                     end if;
                     if M.Salinity + D <= 35 then
                        M.Terr := Alluvium;
                        M.Elev := 1;
                        M.Plot := True;
                        M.Reclaim := False;
                     end if;
                  elsif M.Terr = Marsh then
                     if M.Near_Drain then
                        M.Drained_Years := Integer'Min (999, M.Drained_Years + 1);
                     end if;
                     if M.Drained_Years >= 2 then
                        M.Terr := Alluvium;
                        M.Elev := 1;
                        M.Plot := True;
                        M.Reclaim := False;
                     end if;
                  end if;
               end if;
               if M.Overdrawn then
                  D := D + 1;
               end if;
               M.Salinity := Clamp (M.Salinity + D, 0, 100);
            end;
         end loop;
      end loop;
   end Update_Soil;

   procedure Count_Fields is
      P, I : Natural := 0;
      Salt_Sum : Natural := 0;
   begin
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               if M.Plot and then M.Crop_Now /= No_Crop then
                  P := P + 1;
                  Salt_Sum := Salt_Sum + M.Salinity;
                  if M.Water > 0 then
                     I := I + 1;
                  end if;
               end if;
            end;
         end loop;
      end loop;
      G.Planted := P;
      G.Irrigated := I;
      G.Report (L_Planted_Tiles) := P;
      G.Report (L_Irrigated_Tiles) := I;
      G.Report (L_Avg_Salinity) := (if P = 0 then 0 else Salt_Sum / P);
   end Count_Fields;

end Smallholding.Crops;
