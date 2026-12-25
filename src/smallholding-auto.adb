with Smallholding.State; use Smallholding.State;
with Smallholding.Sim;
with Smallholding.Crops;
with Smallholding.Family;
with Smallholding.Offices;
with Smallholding.Economy;
with Smallholding.Hydraulics;
with Smallholding.Grid;

package body Smallholding.Auto is

   --  Behaviour randomness that does not touch the game's PRNG.
   function Mix (B : Unsigned_32; K : Natural) return Natural is
      X : Unsigned_32 := B xor (Unsigned_32 (K) * 16#9E37_79B9#);
   begin
      X := X xor Shift_Right (X, 16);
      X := X * 16#85EB_CA6B#;
      X := X xor Shift_Right (X, 13);
      return Natural (X mod 1000);
   end Mix;

   procedure Ignore (R : Integer) is null;

   function Sign (V : Integer) return Integer is
     (if V > 0 then 1 elsif V < 0 then -1 else 0);

   procedure Walk_To (X, Y : Coord) is
      Steps : Natural := 0;
      R : Integer;
   begin
      while (G.Player_X /= X or else G.Player_Y /= Y) and then Steps < 200 loop
         Steps := Steps + 1;
         R := Sim.Move_Player (Sign (X - G.Player_X), Sign (Y - G.Player_Y));
         if R /= 0 then
            R := Sim.Move_Player (Sign (X - G.Player_X), 0);
            if R /= 0 then
               R := Sim.Move_Player (0, Sign (Y - G.Player_Y));
               exit when R /= 0;
            end if;
         end if;
      end loop;
   end Walk_To;

   function Pending (K : Work_Kind; Ref : Natural) return Boolean is
   begin
      for W of G.Works loop
         if W.Used and then W.Kind = K and then W.Ref = Ref then
            return True;
         end if;
      end loop;
      return False;
   end Pending;

   function Unapproved_Plan return Natural is
      N : Natural := 0;
   begin
      for W of G.Works loop
         if W.Used and then not W.Approved then
            N := N + W.Plan_Cost;
         end if;
      end loop;
      return N;
   end Unapproved_Plan;

   function Count_Any (K : Structure_Kind) return Natural is
      N : Natural := 0;
   begin
      for S of G.Structs loop
         if S.Used and then S.Kind = K then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count_Any;

   --  A building site on the levee band, off the template canal rows.
   function Place_Building (K : Structure_Kind) return Integer is
      F : constant Positive := Footprint (K);
   begin
      for Pass in 1 .. 2 loop
         for Y in 14 .. 70 - F loop
            for X in 3 .. 9 loop
               if Y + F - 1 < 40 or else Y > 50 then
                  declare
                     Ok : Boolean := True;
                  begin
                     for DX in 0 .. F - 1 loop
                        for DY in 0 .. F - 1 loop
                           if not Grid.In_Map (X + DX, Y + DY)
                             or else not Grid.Free (X + DX, Y + DY)
                             or else (Pass = 1 and then G.Map (X + DX, Y + DY).Plot)
                             or else Y + DY in 9 .. 12 | 71 .. 74
                           then
                              Ok := False;
                           end if;
                        end loop;
                     end loop;
                     if Ok and then Hydraulics.Check_Structure (K, X, Y) = 0 then
                        return Sim.Place (K, X, Y);
                     end if;
                  end;
               end if;
            end loop;
         end loop;
      end loop;
      return E_Occupied;
   end Place_Building;

   --  Tries to lay one template canal; True if it was laid now.
   function Try (T : Tier; X0, Y0, X1, Y1 : Coord; PX, PY : Integer;
                 Budget : in out Integer) return Boolean
   is
      Parent : Seg_Ref := 0;
      R : Integer;
   begin
      if Budget <= 0 or else G.Map (X0, Y0).Canal /= No_Canal then
         return False;
      end if;
      if PX >= 0 then
         Parent := G.Map (PX, PY).Seg;
         if Parent = 0 or else not G.Segs (Parent).Done then
            return False;
         end if;
      end if;
      R := Sim.Plan_Canal (T, X0, Y0, X1, Y1, Parent);
      if R > 0 then
         Budget := Budget - Hydraulics.Plan_Cost (T, Hydraulics.Seg_Len (R));
         return True;
      end if;
      return False;
   end Try;

   procedure Expand (Budget_In : Integer) is
      Budget : Integer := Budget_In;
      Done_Any : Boolean;
      pragma Unreferenced (Done_Any);
      type Cols is array (1 .. 6) of Coord;
      Sec : constant Cols := [24, 32, 40, 48, 56, 64];
      type Rows is array (1 .. 4) of Coord;
      North_T : constant Rows := [38, 33, 28, 23];
      South_T : constant Rows := [45, 50, 55, 60];
      type Rows3 is array (1 .. 3) of Coord;
      North_D : constant Rows3 := [36, 31, 26];
      South_D : constant Rows3 := [47, 52, 57];
      Field_X : constant Cols := [8, 14, 20, 26, 32, 38];
   begin
      Done_Any := Try (Drain, 7, 51, 19, 51, -1, 0, Budget);
      Done_Any := Try (Primary, 19, 41, 34, 41, 18, 41, Budget);
      Done_Any := Try (Drain, 7, 32, 19, 32, -1, 0, Budget);
      Done_Any := Try (Primary, 35, 41, 50, 41, 34, 41, Budget);
      Done_Any := Try (Primary, 51, 41, 66, 41, 50, 41, Budget);
      for XS of Sec loop
         Done_Any := Try (Secondary, XS, 40, XS, 21, XS, 41, Budget);
         Done_Any := Try (Secondary, XS, 43, XS, 62, XS, 42, Budget);
         for I in Rows'Range loop
            Done_Any := Try (Tertiary, XS + 1, North_T (I), XS + 7, North_T (I),
                             XS, North_T (I), Budget);
            Done_Any := Try (Tertiary, XS + 1, South_T (I), XS + 7, South_T (I),
                             XS, South_T (I), Budget);
         end loop;
         for I in Rows3'Range loop
            if G.Map (XS, 40).Seg /= 0 and then G.Segs (G.Map (XS, 40).Seg).Done then
               Done_Any := Try (Drain, XS + 1, North_D (I), XS + 7, North_D (I),
                                -1, 0, Budget);
               Done_Any := Try (Drain, XS + 1, South_D (I), XS + 7, South_D (I),
                                -1, 0, Budget);
            end if;
         end loop;
      end loop;
      if G.Irrigated >= 400 then
         Done_Any := Try (Primary, 3, 72, 40, 72, -1, 0, Budget);
         Done_Any := Try (Primary, 3, 10, 40, 10, -1, 0, Budget);
         for X of Field_X loop
            Done_Any := Try (Field_Canal, X, 71, X, 65, X, 72, Budget);
            Done_Any := Try (Field_Canal, X, 74, X, 80, X, 73, Budget);
            Done_Any := Try (Field_Canal, X, 9, X, 3, X, 10, Budget);
            Done_Any := Try (Field_Canal, X, 12, X, 18, X, 11, Budget);
         end loop;
      end if;
   end Expand;

   function Crop_For (X, Y : Coord; Salt : Percent) return Crop is
      K : constant Natural := (X * 7 + Y * 3) mod 10;
   begin
      if G.Map (X, Y).Elev >= 2 and then X <= 9 then
         return Date_Palm;
      elsif Salt >= 35 then
         return Barley;
      elsif K = 0 then
         return Sesame;
      elsif K in 1 .. 2 and then Salt < 25 then
         return Emmer;
      elsif K = 3 or else (K = 4 and then G.River in Drought | Low) then
         return Millet;
      else
         return Barley;
      end if;
   end Crop_For;

   procedure Plant_Fields (Cap_Tiles : Natural) is
      Used : Natural := 0;
      R : Integer := 0;
      pragma Warnings (Off, R);
   begin
      for Pass in 1 .. 2 loop
         for X in Coord loop
            for Y in Coord loop
               declare
                  M : constant Tile := G.Map (X, Y);
                  Watered : constant Boolean :=
                    M.Command /= 0 or else M.Lifted or else M.Water > 0;
               begin
                  if M.Plot and then M.Canal = No_Canal and then M.Struct = 0 then
                     if Pass = 1 and then Watered and then M.Salinity < 35 then
                        if Used < Cap_Tiles then
                           Used := Used + 1;
                           if M.Crop_Now /= Crop_For (X, Y, M.Salinity)
                             and then M.Crop_Now /= Date_Palm
                           then
                              R := Sim.Plant (X, Y, X, Y, Crop_For (X, Y, M.Salinity));
                           end if;
                        elsif M.Crop_Now /= No_Crop and then M.Crop_Now /= Date_Palm then
                           R := Sim.Plant (X, Y, X, Y, No_Crop);   --  over the cap: fallow
                        end if;
                     elsif Pass = 2 and then M.Crop_Now /= Date_Palm
                       and then not (Watered and then M.Salinity < 35)
                     then
                        if Watered and then M.Salinity < 60 and then Used < Cap_Tiles then
                           Used := Used + 1;
                           if M.Crop_Now /= Barley and then M.Crop_Now /= Date_Palm then
                              R := Sim.Plant (X, Y, X, Y, Barley);
                           end if;
                        elsif M.Crop_Now /= No_Crop then
                           R := Sim.Plant (X, Y, X, Y, No_Crop);   --  fallow
                        end if;
                     end if;
                  end if;
               end;
            end loop;
         end loop;
      end loop;
      Ignore (R);
   end Plant_Fields;

   procedure Play_Year (Behaviour : Unsigned_32) is
      B : constant Natural := Mix (Behaviour, G.Year);
      Style : constant Natural := Mix (Behaviour, 0) mod 3;   --  0 careful .. 2 bold
      Need : constant Amount := Family.Food_Need;
      R : Integer;
      Gangs : Natural;
      Free_Grain : Amount;
      Family_Workers : Natural := 0;
      pragma Warnings (Off, R);   --  action results are read only where they matter
   begin
      if G.Ended /= Running then
         return;
      end if;
      Sim.Survey;
      --  Ration slider.
      if Grain < Need + Need / 2 then
         R := Sim.Set_Ration (30);
      else
         R := Sim.Set_Ration (35 + 5 * Style);
      end if;
      --  Offices: family first while enough hands stay in the fields.
      for P in Person_Id loop
         if Family.At_Home (P) and then Family.Labour_Of (P) >= 80 then
            Family_Workers := Family_Workers + 1;
         end if;
      end loop;
      for O in Canal_Overseer .. City_Steward loop
         if G.Offices (O).Unlocked and then G.Offices (O).Holder = Vacant then
            declare
               Pick : Person_Ref := 0;
            begin
               if Family_Workers >= 3 then
                  for P in Person_Id loop
                     if Pick = 0 and then Offices.Can_Hold (P)
                       and then Age (P) in 16 .. 59 and then P /= G.Head
                     then
                        Pick := P;
                     end if;
                  end loop;
               end if;
               if Pick /= 0 then
                  R := Sim.Appoint (O, Pick);
                  Family_Workers := Family_Workers - 1;
               elsif Grain > Need * 2 + Offices.Hired_Wage * 2 then
                  R := Sim.Appoint (O, 0);
               end if;
            end;
         end if;
      end loop;
      --  Crews.
      Free_Grain := Sat_Sub (Grain, Need + Crops.Seed_Gap + 200);
      Gangs := Integer'Min (Offices.Max_Gangs, 1 + G.Irrigated / 100 + Style);
      while Gangs > 0 and then Economy.Gang_Cost (Gangs) > Free_Grain + G.Stores (Beer) / 2 loop
         Gangs := Gangs - 1;
      end loop;
      --  Credit: borrow to feed the household in a lean year (bold
      --  players also borrow to keep one gang); repay when the granary
      --  is full.
      if Grain < Need / 2 + Crops.Seed_Gap and then G.Debt = 0 then
         R := Sim.Borrow (Integer'Min (Need / 2 + Crops.Seed_Gap - Grain
                                       + (if Style = 2 and then Gangs = 0 and then G.Debt = 0
                                          then Economy.Gang_Cost (1) else 0),
                                       Sat_Sub (Economy.Credit_Limit / 2, G.Debt)));
         if R > 0 and then Style = 2 and then Gangs = 0 then
            Gangs := 1;
         end if;
      elsif G.Debt > 0 and then Grain > Need * 3 / 4 + Crops.Seed_Gap then
         R := Sim.Repay (Integer'Min (G.Debt, Grain - Need * 3 / 4 - Crops.Seed_Gap));
         Free_Grain := (if G.Debt > 0 then 0
                        else Sat_Sub (Grain, Need + Crops.Seed_Gap + 200));
         while Gangs > 0 and then Economy.Gang_Cost (Gangs) > Free_Grain + G.Stores (Beer) / 2 loop
            Gangs := Gangs - 1;
         end loop;
      end if;
      R := Sim.Set_Gangs (Gangs);
      --  Work share: whatever the fields do not need goes to the works.
      declare
         Plots : Natural := 0;
         Units : constant Natural := Family_Workers * 90 + G.Oxen * 25
           + Economy.Gang_Units (Gangs, Economy.Efficiency (G.Ration));
      begin
         for X in Coord loop
            for Y in Coord loop
               if G.Map (X, Y).Plot and then G.Map (X, Y).Salinity < 60
                 and then (G.Map (X, Y).Command /= 0 or else G.Map (X, Y).Water > 0)
               then
                  Plots := Plots + 1;
               end if;
            end loop;
         end loop;
         R := Sim.Set_Work_Share
           ((if Sim.Works_Pending = 0 then 0
             else Clamp (100 - Plots * 100 / Integer'Max (1, Units),
                    (if Sim.Works_Pending > 6 then 15 else 10), 85)));
      end;
      --  Gates and regulators for the forecast river.
      for S in 1 .. G.Seg_Count loop
         declare
            Sg : constant Segment := G.Segs (S);
         begin
            if Sg.Used and then Sg.Done and then Sg.T = Primary and then Sg.Parent = 0 then
               R := Sim.Set_Inlet
                 (S, (if G.River = Destructive
                        or else (G.River = High and then Sg.Embank < 60)
                      then Part else Open));
            end if;
            if Sg.Used and then Sg.Has_Reg then
               R := Sim.Set_Regulator
                 (S, (if Hydraulics.Stage_Of (G.River) <= 1 then Raise_Head else Pass));
            end if;
            if Sg.Used and then Sg.Done and then Sg.T /= Drain then
               if Sg.Silt >= 40 and then not Pending (Desilt, S) then
                  R := Sim.Desilt (S);
               end if;
               if Sg.T in Primary | Secondary and then Sg.Embank < 50
                 and then not Pending (Repair_Embankment, S)
               then
                  R := Sim.Repair (S);
               end if;
               if not Sg.Claimed then
                  R := Sim.Reclaim_Along (S);
               end if;
               if Sg.T = Secondary and then not Sg.Has_Reg
                 and then Filled (Canal_Overseer)
                 and then not Pending (Fit_Regulator, S)
                 and then B mod 2 = 0
               then
                  R := Sim.Fit (S, Fit_Regulator);
               end if;
            end if;
         end;
      end loop;
      --  Buildings, wells, the shaduf and waste pits.
      if Count_Any (Granary) = 0 and then Grain >= 5000 then
         R := Place_Building (Granary);
      end if;
      if Count_Any (Brewery) = 0 and then G.Ever_Gangs then
         R := Place_Building (Brewery);
      end if;
      if (Count_Any (Sheepfold) = 0 and then G.Sheep >= 18)
        or else (Count_Any (Sheepfold) = 1 and then G.Sheep >= 75)
      then
         R := Place_Building (Sheepfold);
      end if;
      if Count_Any (Foremans_Yard) = 0 and then Filled (Gang_Foreman) then
         R := Place_Building (Foremans_Yard);
      end if;
      if Count_Any (Canal_Gatehouse) = 0 and then Filled (Canal_Overseer) then
         R := Place_Building (Canal_Gatehouse);
      end if;
      if Count_Any (Tablet_House) = 0 and then G.Offices (Scribe).Unlocked then
         R := Place_Building (Tablet_House);
      end if;
      if Count_Any (Council_Hall) = 0 and then G.Offices (City_Steward).Unlocked then
         R := Place_Building (Council_Hall);
      end if;
      if Count_Any (Well) < Integer'Min (6, 1 + G.Irrigated / 300) then
         R := Place_Building (Well);
      end if;
      if Count_Any (Waste_Disposal) < 1 + Family.Living_Count / 10 then
         R := Place_Building (Waste_Disposal);
      end if;
      if Count_Any (Shaduf) = 0 and then G.Year >= 3 then
         R := Sim.Place (Shaduf, 5, 43);
      end if;
      --  New canals within this year's spare planning capacity.
      if Sim.Works_Pending < 8 then
         Expand (Integer (Offices.Planning_Capacity) - Integer (Unapproved_Plan));
      end if;
      --  The @ avatar: compost a filling pit, issue the dispenser ration.
      for S in Struct_Id loop
         if G.Structs (S).Used and then G.Structs (S).Done
           and then G.Structs (S).Kind = Waste_Disposal
           and then G.Structs (S).Fill >= 40
         then
            Walk_To (G.Structs (S).X, G.Structs (S).Y);
            R := Sim.Interact;
         end if;
      end loop;
      if G.Stores (Beer) > 600 and then B mod 3 = 0 then
         for S in Struct_Id loop
            if G.Structs (S).Used and then G.Structs (S).Done
              and then G.Structs (S).Kind = Food_Dispenser
              and then G.Dispensed_Year /= G.Year
            then
               Walk_To (G.Structs (S).X, G.Structs (S).Y);
               if Sim.Interact = 1 then
                  R := Sim.Dispense;
               end if;
            end if;
         end loop;
      end if;
      --  Fields: as many tiles as the hands can work, fallow the salty.
      declare
         Units : constant Natural := Family_Workers * 90
           + Economy.Gang_Units (Gangs, Economy.Efficiency (G.Ration));
         Field : constant Natural := Units * (100 - G.Work_Share) / 100 + G.Oxen * 25;
      begin
         --  Plant no more than the water reached last year plus a margin,
         --  less in a dry forecast: seed sown on dry ground is lost.
         Plant_Fields (Integer'Min
           (Field * Sim.Tiles_Per_Unit / 100 * 110 / 100,
            (G.Irrigated * 11 / 10 + 40)
            * (if G.River in Drought | Low then 7 else 10) / 10));
      end;
      Ignore (R);
      Sim.End_Year;
   end Play_Year;

   procedure Run (Seed, Behaviour : Unsigned_32; Diff : Band;
                  Max_Years : Positive := Year_Cap) is
   begin
      Sim.New_Game (Seed, Diff);
      for Y in 1 .. Max_Years loop
         exit when G.Ended /= Running;
         Play_Year (Behaviour);
      end loop;
   end Run;

end Smallholding.Auto;
