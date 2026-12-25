with Smallholding.State; use Smallholding.State;
with Smallholding.Grid;
with Smallholding.Hydraulics;
with Smallholding.Crops;
with Smallholding.Family;
with Smallholding.Offices;
with Smallholding.Economy;
with Smallholding.Events;
with Smallholding.Names;
with Smallholding.Zones;

package body Smallholding.Sim is

   procedure Log (K : Natural; A, B, C, D, E : Integer) is
   begin
      G.Action_Count := G.Action_Count + 1;
      Fold (G.Action_Hash, K);
      Fold (G.Action_Hash, A);
      Fold (G.Action_Hash, B);
      Fold (G.Action_Hash, C);
      Fold (G.Action_Hash, D);
      Fold (G.Action_Hash, E);
   end Log;

   function Add_Work (K : Work_Kind; Ref : Natural; Days, Plan : Natural;
                      X0, Y0, X1, Y1 : Coord := 0) return Integer is
   begin
      for W in Work_Id loop
         if not G.Works (W).Used then
            G.Works (W) := (Used => True, Kind => K, Ref => Ref,
                            X0 => X0, Y0 => Y0, X1 => X1, Y1 => Y1,
                            Remaining => Integer'Max (1, Days),
                            Total => Integer'Max (1, Days),
                            Plan_Cost => Plan, Approved => False);
            return W;
         end if;
      end loop;
      return E_Full;
   end Add_Work;

   function Free_Works return Natural is
      N : Natural := 0;
   begin
      for W of G.Works loop
         if not W.Used then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Free_Works;

   function Works_Pending return Natural is (Max_Works - Free_Works);

   procedure Starting_Holding is
      Id : Seg_Ref;
      St : Struct_Ref;
      N : Natural;
      pragma Unreferenced (N);
   begin
      --  Zoning: the house stands in the NW (Residential) quarter, the
      --  fields and their canals lie wholly in the SW (Irrigation) quarter
      --  (Y 42 and below); the primary runs along Y 50 .. 51.
      for X in 7 .. 19 loop
         for Y in 43 .. 58 loop
            G.Map (X, Y).Plot := True;
         end loop;
      end loop;
      for X in 4 .. 6 loop
         for Y in 52 .. 58 loop
            G.Map (X, Y).Plot := True;
         end loop;
      end loop;
      Hydraulics.Add_Segment (Primary, 3, 50, 18, 50, 0, Id);
      Hydraulics.Complete_Segment (Id);
      Hydraulics.Add_Segment (Field_Canal, 10, 49, 10, 43, 1, Id);
      Hydraulics.Complete_Segment (Id);
      Hydraulics.Add_Segment (Field_Canal, 10, 52, 10, 58, 1, Id);
      Hydraulics.Complete_Segment (Id);
      Hydraulics.Add_Segment (Field_Canal, 16, 49, 16, 43, 1, Id);
      Hydraulics.Complete_Segment (Id);
      Hydraulics.Add_Segment (Field_Canal, 16, 52, 16, 58, 1, Id);
      Hydraulics.Complete_Segment (Id);
      --  The walk-in homestead: a 5 x 5 mudbrick hull on the levee with
      --  its door at (7, 36) facing the fields; the Food Dispenser and the
      --  Waste Disposal pit flank the beaten path just outside the door.
      Hydraulics.Add_Structure (Homestead, 3, 34, St);
      Hydraulics.Complete_Structure (St);
      --  The Wohnstallhaus compound: the Equipment Room and the Barn share
      --  walls with the homestead; the Equipment Room's south door opens
      --  onto a packed-earth track running south towards the fields.
      Hydraulics.Add_Structure (Equipment_Room, 8, 34, St);
      Hydraulics.Complete_Structure (St);
      Hydraulics.Add_Structure (Barn, 12, 34, St);
      Hydraulics.Complete_Structure (St);
      for Y in 39 .. 41 loop
         G.Map (9, Y).Track := True;
      end loop;
      Hydraulics.Add_Structure (Food_Dispenser, 8, 39, St);
      Hydraulics.Complete_Structure (St);
      Hydraulics.Add_Structure (Well, 7, 54, St);
      Hydraulics.Complete_Structure (St);
      Hydraulics.Add_Structure (Waste_Disposal, 10, 39, St);
      Hydraulics.Complete_Structure (St);
      --  A kitchen strip just north of the primary canal.
      for X in 3 .. 8 loop
         for Y in 48 .. 49 loop
            G.Map (X, Y).Plot := True;
         end loop;
      end loop;
      N := Crops.Plant (7, 52, 13, 58, Barley);
      N := Crops.Plant (7, 43, 13, 49, Barley);
      N := Crops.Plant (3, 48, 6, 49, Barley);
      N := Crops.Plant (14, 52, 15, 58, Emmer);
      N := Crops.Plant (14, 43, 15, 46, Sesame);
      N := Crops.Plant (4, 53, 6, 56, Date_Palm);
      for X in 4 .. 6 loop
         for Y in 53 .. 56 loop
            G.Map (X, Y).Palm_Age := 6;   --  an old family garden
         end loop;
      end loop;
      G.Stores (Barley_Grain) := 4000;
      G.Stores (Emmer_Grain) := 600;
      G.Stores (Sesame_Seed) := 60;
      G.Stores (Sesame_Oil) := 20;
      G.Stores (Wool) := 15;
      G.Stores (Beer) := 200;
      G.Stores (Dates) := 300;
      G.Stores (Silver) := 10;
      G.Sheep := 12;
      G.Oxen := 2;
      G.Goats := 6;
      G.Poultry := 12;
      G.Stores (Milk) := 120;
      G.Stores (Eggs) := 60;
      G.Player_X := 9;     --  on the track, at the compound's door
      G.Player_Y := 39;
      G.Cue_Count := 0;
   end Starting_Holding;

   procedure New_Game (Seed : Unsigned_32; Diff : Band; Founder : String := "") is
   begin
      Reset (Seed, Diff);
      for C of Founder loop
         if G.Founder_Len < G.Founder'Last
           and then Character'Pos (C) >= 32 and then Character'Pos (C) /= 127
           and then (G.Founder_Len > 0 or else C /= ' ')
         then
            G.Founder_Len := G.Founder_Len + 1;
            G.Founder (G.Founder_Len) := C;
         end if;
      end loop;
      while G.Founder_Len > 0 and then G.Founder (G.Founder_Len) = ' ' loop
         G.Founder_Len := G.Founder_Len - 1;
      end loop;
      Grid.Generate;
      Family.Init_Household;
      if G.Founder_Len > 0 then
         G.People (G.Head).Name := Names.Custom;
         G.Houses (1).Name := Names.Custom;
      end if;
      Offices.Init;
      Starting_Holding;
      Crops.Count_Fields;
      Events.Draw_River;
      G.Peak_Grain := Grain;
      Chronicle (Ch_Founding, G.Head, 0);
      Family.Place_At_Home;
   end New_Game;

   function Running return Boolean is (G.Ended = Running);

   function Plan_Canal (T : Tier; X0, Y0, X1, Y1 : Integer; Parent : Integer)
     return Integer
   is
      R : Integer;
      Id : Seg_Ref;
      W : Integer;
   begin
      Log (1, Tier'Pos (T), X0 + 100 * Y0, X1 + 100 * Y1, Parent, 0);
      if not Running then
         return E_Ended;
      end if;
      R := Hydraulics.Check_Segment (T, X0, Y0, X1, Y1, Parent);
      if R /= 0 then
         return R;
      end if;
      if Free_Works = 0 then
         return E_Full;
      end if;
      Hydraulics.Add_Segment (T, X0, Y0, X1, Y1, Parent, Id);
      W := Add_Work (Dig_Segment, Id,
                     Hydraulics.Dig_Per_Tile (T) * Hydraulics.Tile_Count (Id) / Hydraulics.Width (T),
                     Hydraulics.Plan_Cost (T, Hydraulics.Seg_Len (Id)));
      pragma Assert (W > 0);
      if T = Secondary then
         Offices.Check_Unlocks;
      end if;
      return Id;
   end Plan_Canal;

   function Place (K : Structure_Kind; X, Y : Integer) return Integer is
      R : Integer;
      Id : Struct_Ref;
      W : Integer;
   begin
      Log (2, Structure_Kind'Pos (K), X, Y, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      R := Hydraulics.Check_Structure (K, X, Y);
      if R /= 0 then
         return R;
      end if;
      if Free_Works = 0 then
         return E_Full;
      end if;
      if Hydraulics.Build_Grain (K) > 0 then
         if Grain < Hydraulics.Build_Grain (K) then
            return E_Funds;
         end if;
         R := Economy.Take_Grain (Hydraulics.Build_Grain (K));
      end if;
      Hydraulics.Add_Structure (K, X, Y, Id);
      W := Add_Work (Build_Structure, Id, Hydraulics.Build_Days (K),
                     Hydraulics.Build_Plan (K));
      pragma Assert (W > 0);
      return Id;
   end Place;

   function Suggest_Site (K : Structure_Kind) return Integer is
      F : constant Positive := Footprint (K);
      FH : constant Positive := Footprint_H (K);
      Fields_First : constant Boolean := K in Well | Shaduf;
      Y : Integer;

      function Bad_Row (Y : Integer) return Boolean is
        (Y in 20 .. 21 | 42 | 50 .. 51 | 60);
   begin
      for Pass in 1 .. 2 loop
         for Part in 1 .. 2 loop
            for Step in 0 .. Half - 1 loop
               Y := (if (Part = 1) = Fields_First then Half + 1 + Step
                     else Half - FH - Step);
               for X in 3 .. 20 loop
                  declare
                     Ok : Boolean := True;
                  begin
                     for DX in 0 .. F - 1 loop
                        for DY in 0 .. FH - 1 loop
                           if not Grid.In_Map (X + DX, Y + DY)
                             or else not Grid.Free (X + DX, Y + DY)
                             or else (Pass = 1 and then G.Map (X + DX, Y + DY).Plot)
                             or else Bad_Row (Y + DY)
                             or else (X + DX in 2 .. 18 and then Y + DY in 33 .. 41)
                             or else (Grid.In_Map (X + DX, Y + DY - 1)
                                      and then Home_Part_At (X + DX, Y + DY - 1) = Door)
                           then
                              Ok := False;
                           end if;
                        end loop;
                     end loop;
                     --  A courtyard room keeps the ground before its door clear.
                     if Ok and then K in Courtyard_Room then
                        Ok := Grid.In_Map (X + 1, Y + F)
                          and then Grid.Free (X + 1, Y + F)
                          and then not G.Map (X + 1, Y + F).Plot
                          and then not Bad_Row (Y + F);
                     end if;
                     if Ok and then Hydraulics.Check_Structure (K, X, Y) = 0 then
                        return X + 256 * Y;
                     end if;
                  end;
               end loop;
            end loop;
         end loop;
      end loop;
      return E_Occupied;
   end Suggest_Site;

   function Seg_Ok (S : Integer) return Boolean is
     (S in Seg_Id and then G.Segs (S).Used);

   function Fit (S : Integer; W : Work_Kind) return Integer is
   begin
      Log (3, S, Work_Kind'Pos (W), 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      if not Seg_Ok (S) or else G.Segs (S).T = Drain then
         return E_Unknown;
      end if;
      if Free_Works = 0 then
         return E_Full;
      end if;
      case W is
         when Fit_Inlet_Gate =>
            if G.Segs (S).Inlet_Gated then
               return E_Fitted;
            end if;
            return Add_Work (W, S, 40, 2);
         when Fit_Gated_Distributor =>
            if G.Segs (S).Dist = Gated then
               return E_Fitted;
            end if;
            return Add_Work (W, S, 60, 3);
         when Fit_Regulator =>
            if G.Segs (S).Has_Reg then
               return E_Fitted;
            end if;
            return Add_Work (W, S, 50, 3);
         when others =>
            return E_Unknown;
      end case;
   end Fit;

   function Set_Inlet (S : Integer; V : Gate_Setting) return Integer is
   begin
      Log (4, S, Gate_Setting'Pos (V), 0, 0, 0);
      if not Seg_Ok (S) then
         return E_Unknown;
      end if;
      if not G.Segs (S).Inlet_Gated then
         return E_Not_Done;
      end if;
      G.Segs (S).Inlet := V;
      Push_Cue (Cue_Gate);
      return 0;
   end Set_Inlet;

   function Set_Share (S : Integer; P : Integer) return Integer is
   begin
      Log (5, S, P, 0, 0, 0);
      if not Seg_Ok (S) or else P not in Percent then
         return E_Unknown;
      end if;
      G.Segs (S).Share := P;
      return 0;
   end Set_Share;

   function Set_Regulator (S : Integer; M : Regulator_Mode) return Integer is
   begin
      Log (6, S, Regulator_Mode'Pos (M), 0, 0, 0);
      if not Seg_Ok (S) then
         return E_Unknown;
      end if;
      if not G.Segs (S).Has_Reg then
         return E_Not_Done;
      end if;
      G.Segs (S).Reg := M;
      Push_Cue (Cue_Gate);
      return 0;
   end Set_Regulator;

   function Set_Outlets (S : Integer; V : Gate_Setting) return Integer is
   begin
      Log (7, S, Gate_Setting'Pos (V), 0, 0, 0);
      if not Seg_Ok (S) or else G.Segs (S).T = Drain then
         return E_Unknown;
      end if;
      G.Segs (S).Outlets := V;
      Push_Cue (Cue_Gate);
      return 0;
   end Set_Outlets;

   function Has_Work (K : Work_Kind; Ref : Natural) return Boolean is
   begin
      for W of G.Works loop
         if W.Used and then W.Kind = K and then W.Ref = Ref then
            return True;
         end if;
      end loop;
      return False;
   end Has_Work;

   function Desilt (S : Integer) return Integer is
   begin
      Log (8, S, 0, 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      if not Seg_Ok (S) or else not G.Segs (S).Done then
         return E_Not_Done;
      end if;
      if Has_Work (Desilt, S) then
         return E_Fitted;
      end if;
      return Add_Work (Desilt, S,
                       Integer'Max (5, Hydraulics.Tile_Count (S) * 4 * G.Segs (S).Silt / 100), 1);
   end Desilt;

   function Repair (S : Integer) return Integer is
   begin
      Log (9, S, 0, 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      if not Seg_Ok (S) or else not G.Segs (S).Done then
         return E_Not_Done;
      end if;
      if Has_Work (Repair_Embankment, S) then
         return E_Fitted;
      end if;
      return Add_Work (Repair_Embankment, S,
                       Integer'Max (5, Hydraulics.Seg_Len (S) * 2 * (100 - G.Segs (S).Embank) / 100), 1);
   end Repair;

   function Reclaim (X0, Y0, X1, Y1 : Integer) return Integer is
      Days : Natural := 0;
      Tiles : Natural := 0;
      Barred : Natural := 0;
   begin
      Log (10, X0, Y0, X1, Y1, 0);
      if not Running then
         return E_Ended;
      end if;
      if not (Grid.In_Map (X0, Y0) and then Grid.In_Map (X1, Y1)) then
         return E_Bounds;
      end if;
      for X in Integer'Min (X0, X1) .. Integer'Max (X0, X1) loop
         for Y in Integer'Min (Y0, Y1) .. Integer'Max (Y0, Y1) loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               if not M.Plot and then not M.Reclaim and then M.Terr /= River
                 and then M.Canal = No_Canal and then M.Struct = 0
                 and then not Zones.Allows_Plot (Zones.Zone_At (X, Y))
               then
                  Barred := Barred + 1;
               elsif not M.Plot and then not M.Reclaim and then M.Terr /= River
                 and then M.Canal = No_Canal and then M.Struct = 0
               then
                  Tiles := Tiles + 1;
                  Days := Days + (case M.Terr is
                                     when Marsh => 15, when Salt_Flat => 10,
                                     when Steppe => 8, when others => 5);
               end if;
            end;
         end loop;
      end loop;
      if Tiles = 0 then
         return (if Barred > 0 then E_Zone else E_Occupied);
      end if;
      return Add_Work (Reclaim_Land, Tiles, Days, 1 + Tiles / 20,
                       Integer'Min (X0, X1), Integer'Min (Y0, Y1),
                       Integer'Max (X0, X1), Integer'Max (Y0, Y1));
   end Reclaim;

   function Plant (X0, Y0, X1, Y1 : Integer; C : Crop) return Integer is
   begin
      Log (11, X0, Y0, X1 + 100 * Y1, Crop'Pos (C), 0);
      if not Running then
         return E_Ended;
      end if;
      if not (Grid.In_Map (X0, Y0) and then Grid.In_Map (X1, Y1)) then
         return E_Bounds;
      end if;
      return Crops.Plant (X0, Y0, X1, Y1, C);
   end Plant;

   function Set_Gangs (N : Integer) return Integer is
   begin
      Log (12, N, 0, 0, 0, 0);
      if N not in Gang_Count then
         return E_Bounds;
      end if;
      G.Gangs_Wanted := N;
      return 0;
   end Set_Gangs;

   function Set_Quarter_Zone (Q, Z : Integer) return Integer is
   begin
      Log (23, Q, Z, 0, 0, 0);
      if Q not in 0 .. Quarter'Pos (Quarter'Last) then
         return E_Bounds;
      end if;
      if Z not in 0 .. Zone_Kind'Pos (Zone_Kind'Last) then
         return E_Unknown;
      end if;
      Zones.Set_Quarter_Zone (Quarter'Val (Q), Zone_Kind'Val (Z));
      return Z;
   end Set_Quarter_Zone;

   function Get_Quarter_Zone (Q : Integer) return Integer is
     (if Q in 0 .. Quarter'Pos (Quarter'Last)
      then Zone_Kind'Pos (Zones.Get_Quarter_Zone (Quarter'Val (Q)))
      else E_Bounds);

   function Set_Ration (L : Integer) return Integer is
   begin
      Log (13, L, 0, 0, 0, 0);
      G.Ration := Clamp (L, Ration_L'First, Ration_L'Last);
      return G.Ration;
   end Set_Ration;

   function Set_Work_Share (P : Integer) return Integer is
   begin
      Log (14, P, 0, 0, 0, 0);
      G.Work_Share := Clamp (P, 0, 100);
      return G.Work_Share;
   end Set_Work_Share;

   function Appoint (O : Real_Office; P : Integer) return Integer is
   begin
      Log (15, Office_Kind'Pos (O), P, 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      return R : constant Integer := Offices.Appoint (O, P) do
         Family.Place_At_Home;
      end return;
   end Appoint;

   function Dismiss (O : Real_Office) return Integer is
   begin
      Log (16, Office_Kind'Pos (O), 0, 0, 0, 0);
      return R : constant Integer := Offices.Dismiss (O) do
         Family.Place_At_Home;
      end return;
   end Dismiss;

   function Borrow (N : Integer) return Integer is
      R : Integer;
   begin
      Log (17, N, 0, 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      R := Economy.Borrow (N);
      if R > 0 then
         Offices.Check_Unlocks;
      end if;
      return R;
   end Borrow;

   function Repay (N : Integer) return Integer is
   begin
      Log (18, N, 0, 0, 0, 0);
      return Economy.Repay (N);
   end Repay;

   function Cancel_Work (W : Integer) return Integer is
   begin
      Log (19, W, 0, 0, 0, 0);
      if W not in Work_Id or else not G.Works (W).Used then
         return E_Unknown;
      end if;
      if G.Works (W).Kind in Dig_Segment | Build_Structure then
         return E_Locked;   --  dug or laid-out ground stays reserved
      end if;
      G.Works (W).Used := False;
      return 0;
   end Cancel_Work;

   procedure Finish (Reason : End_Reason) is
   begin
      if G.Ended = Running then
         G.Ended := Reason;
         Chronicle (Ch_End, End_Reason'Pos (Reason), 0);
      end if;
   end Finish;

   function Retire return Integer is
   begin
      Log (20, 0, 0, 0, 0, 0);
      if G.Hub_Year = 0 then
         return E_Locked;   --  retiring is the optional end after the hub
      end if;
      Finish (Retired_As_Hub);
      Snapshot (G.Final);
      G.Have_Final := True;
      return 0;
   end Retire;

   function Reclaim_Along (S : Integer) return Integer is
      R : Integer;
      X0, Y0, X1, Y1 : Integer;
      Rch : Natural;
   begin
      if not Seg_Ok (S) or else not G.Segs (S).Done
        or else G.Segs (S).T = Drain
      then
         return E_Not_Done;
      end if;
      if G.Segs (S).Claimed then
         return E_Fitted;
      end if;
      Rch := Hydraulics.Reach (G.Segs (S).T);
      X0 := Clamp (Integer'Min (G.Segs (S).X0, G.Segs (S).X1) - Rch, 0, Size - 1);
      Y0 := Clamp (Integer'Min (G.Segs (S).Y0, G.Segs (S).Y1) - Rch, 0, Size - 1);
      X1 := Clamp (Integer'Max (G.Segs (S).X0, G.Segs (S).X1) + Rch
                   + (if G.Segs (S).T = Primary then 1 else 0), 0, Size - 1);
      Y1 := Clamp (Integer'Max (G.Segs (S).Y0, G.Segs (S).Y1) + Rch
                   + (if G.Segs (S).T = Primary then 1 else 0), 0, Size - 1);
      R := Reclaim (X0, Y0, X1, Y1);
      if R > 0 or else R = E_Occupied or else R = E_Zone then
         G.Segs (S).Claimed := True;
      end if;
      return R;
   end Reclaim_Along;

   procedure Survey is
   begin
      Hydraulics.Mark_Near_Drain;
      Hydraulics.Recompute_Command;
   end Survey;

   --  The tool rack: hands free -> bronze spade -> milk pail -> sickle.
   procedure Use_Rack is
   begin
      G.Gear := (if G.Gear = Gear_Kind'Last then Gear_Kind'First
                 else Gear_Kind'Succ (G.Gear));
      G.Last_Act := 15;
      G.Last_Amount := Gear_Kind'Pos (G.Gear);
      Push_Cue (Cue_Step);
   end Use_Rack;

   --  Tending the barn animals once a year raises the year's milk and
   --  eggs by 10 % (20 % for the goats with the milk pail in hand).
   procedure Tend (Animal : Natural) is
      Bonus : constant Natural :=
        (if Animal = 1 and then G.Gear = Milk_Pail then 20 else 10);
   begin
      G.Tend_Bonus := Integer'Max (G.Tend_Bonus, Bonus);
      G.Last_Act := 15 + Animal;
      G.Last_Amount := G.Tend_Bonus;
      Push_Cue (Cue_Dispense);
   end Tend;

   --  The @ avatar.
   function Move_Player (DX, DY : Integer) return Integer is
      NX, NY : Integer;
   begin
      if DX not in -1 .. 1 or else DY not in -1 .. 1 then
         return E_Bounds;
      end if;
      if DX /= 0 or else DY /= 0 then
         G.Face_X := DX;
         G.Face_Y := DY;
      end if;
      NX := G.Player_X + DX;
      NY := G.Player_Y + DY;
      if not Grid.In_Map (NX, NY) then
         return E_Bounds;
      end if;
      if G.Map (NX, NY).Terr = River then
         return E_River;
      end if;
      case Home_Part_At (NX, NY) is
         when Wall =>
            return E_Wall;
         when Door =>
            if not G.Map (NX, NY).Door_Open then
               --  Bumping the shut door opens it; the @ stays put.
               G.Map (NX, NY).Door_Open := True;
               G.Last_Act := 11;
               Push_Cue (Cue_Gate);
               return 1;
            end if;
         when Rack =>
            --  Bumping the tool rack takes the next piece of gear.
            Use_Rack;
            return 3;
         when others =>
            null;
      end case;
      if Animal_At (NX, NY) /= 0 then
         --  Bumping an animal tends it.
         Tend (Animal_At (NX, NY));
         return 4;
      end if;
      declare
         P : constant Person_Ref := Person_At (NX, NY);
      begin
         if P /= 0 then
            --  Bumping a family member greets them.
            G.Last_Act := 10;
            G.Last_Amount := P;
            return 2;
         end if;
      end;
      G.Player_X := NX;
      G.Player_Y := NY;
      Push_Cue (Cue_Step);
      return 0;
   end Move_Player;

   function Interact_At (X, Y : Coord) return Integer is
      M : constant Tile := G.Map (X, Y);
      Cleared : Natural;
   begin
      case Home_Part_At (X, Y) is
         when Room_Floor =>
            case G.Structs (M.Struct).Kind is
               when Sleep_Chamber =>
                  G.Last_Amount := M.Struct;
                  return 20;   --  resting, checking the sleepers
               when Dining_Hall =>
                  G.Last_Amount := G.Morale;
                  return 21;   --  a meal at the hearth
               when Washroom =>
                  G.Last_Amount := Family.Illness_Pct;
                  return 22;   --  washing up
               when others =>
                  G.Last_Amount := G.Morale;
                  return 23;   --  a quiet prayer
            end case;
         when Floor =>
            G.Last_Amount := Family.Living_Count;
            return 13;   --  inside the homestead
         when Barn_Floor =>
            G.Last_Amount := G.Goats + 1000 * G.Poultry;
            return 18;   --  inside the Barn
         when Equip_Floor =>
            G.Last_Amount := Gear_Kind'Pos (G.Gear);
            return 19;   --  inside the Equipment Room
         when others =>
            null;
      end case;
      if M.Struct /= 0 and then G.Structs (M.Struct).Done then
         case G.Structs (M.Struct).Kind is
            when Food_Dispenser =>
               G.Last_Amount := 0;
               return 1;
            when Waste_Disposal =>
               Economy.Compost (M.Struct, Cleared);
               G.Last_Amount := Cleared;
               return (if Cleared > 0 then 2 else 3);
            when Well =>
               G.Last_Amount := Hydraulics.Well_Yield;
               return 4;
            when others =>
               G.Last_Amount := G.Structs (M.Struct).Condition;
               return 6;
         end case;
      end if;
      if M.Seg /= 0 then
         declare
            S : Segment renames G.Segs (M.Seg);
         begin
            if S.Inlet_Gated and then S.Done then
               S.Inlet := (case S.Inlet is
                              when Open => Part, when Part => Shut,
                              when Shut => Open);
               G.Last_Amount := Gate_Setting'Pos (S.Inlet);
               Push_Cue (Cue_Gate);
               return 5;
            end if;
            G.Last_Amount := S.Silt;
            return 8;
         end;
      end if;
      if M.Terr = River then
         return 9;
      end if;
      if M.Plot then
         G.Last_Amount := M.Salinity;
         return 7;
      end if;
      return 0;
   end Interact_At;

   function Interact return Integer is
      R : Integer;
      AX : constant Integer := G.Player_X + G.Face_X;
      AY : constant Integer := G.Player_Y + G.Face_Y;
   begin
      Log (21, G.Player_X, G.Player_Y, G.Face_X, G.Face_Y, 0);
      --  Facing a family member or the homestead door comes first.
      if Grid.In_Map (AX, AY) and then (G.Face_X /= 0 or else G.Face_Y /= 0) then
         if Person_At (AX, AY) /= 0 then
            G.Last_Amount := Person_At (AX, AY);
            G.Last_Act := 10;
            return 10;
         end if;
         if Home_Part_At (AX, AY) = Rack then
            Use_Rack;
            return 15;
         end if;
         if Animal_At (AX, AY) /= 0 then
            Tend (Animal_At (AX, AY));
            return G.Last_Act;
         end if;
      end if;
      for K in 1 .. 2 loop
         declare
            X : constant Integer := (if K = 1 then AX else G.Player_X);
            Y : constant Integer := (if K = 1 then AY else G.Player_Y);
         begin
            if Home_Part_At (X, Y) = Door then
               declare
                  Dr : Tile renames G.Map (X, Y);
               begin
                  if not Dr.Door_Open then
                     Dr.Door_Open := True;
                     R := 11;
                  elsif (X = G.Player_X and then Y = G.Player_Y)
                    or else Person_At (X, Y) /= 0
                  then
                     R := 14;   --  someone stands in the doorway
                  else
                     Dr.Door_Open := False;
                     R := 12;
                  end if;
                  Push_Cue (Cue_Gate);
                  G.Last_Act := R;
                  return R;
               end;
            end if;
         end;
      end loop;
      R := Interact_At (G.Player_X, G.Player_Y);
      if R = 0 or else R = 7 then
         if Grid.In_Map (AX, AY) then
            declare
               R2 : constant Integer := Interact_At (AX, AY);
            begin
               if R2 /= 0 and then R2 /= 7 and then R2 /= 9 then
                  R := R2;
               end if;
            end;
         end if;
      end if;
      G.Last_Act := R;
      return R;
   end Interact;

   function Dispense return Integer is
   begin
      Log (22, 0, 0, 0, 0, 0);
      if not Running then
         return E_Ended;
      end if;
      return Economy.Dispense;
   end Dispense;

   --  Applies a finished work.
   procedure Complete (W : Work_Id) is
      K : constant Work := G.Works (W);
   begin
      case K.Kind is
         when Dig_Segment =>
            Hydraulics.Complete_Segment (K.Ref);
         when Build_Structure =>
            Hydraulics.Complete_Structure (K.Ref);
         when Fit_Inlet_Gate =>
            G.Segs (K.Ref).Inlet_Gated := True;
         when Fit_Gated_Distributor =>
            G.Segs (K.Ref).Dist := Gated;
         when Fit_Regulator =>
            G.Segs (K.Ref).Has_Reg := True;
         when Desilt =>
            G.Segs (K.Ref).Silt := 0;
         when Repair_Embankment =>
            G.Segs (K.Ref).Embank := 100;
            for St of G.Structs loop
               if St.Used and then St.Done and then St.Condition < 100 then
                  St.Condition := Integer'Min (100, St.Condition + 25);
               end if;
            end loop;
         when Reclaim_Land =>
            for X in K.X0 .. K.X1 loop
               for Y in K.Y0 .. K.Y1 loop
                  declare
                     M : Tile renames G.Map (X, Y);
                  begin
                     if not M.Plot and then M.Terr /= River
                       and then M.Canal = No_Canal and then M.Struct = 0
                       and then Zones.Allows_Plot (Zones.Zone_At (X, Y))
                     then
                        if M.Terr in Levee | Alluvium | Steppe then
                           M.Plot := True;
                        else
                           M.Reclaim := True;
                        end if;
                     end if;
                  end;
               end loop;
            end loop;
      end case;
      G.Works (W).Used := False;
      Add_Line (L_Works_Done, 1);
   end Complete;

   procedure Mark_Crew (W : Work_Id) is
      K : Work renames G.Works (W);
      X, Y : Coord;
   begin
      case K.Kind is
         when Dig_Segment | Fit_Inlet_Gate | Fit_Gated_Distributor
            | Fit_Regulator | Desilt | Repair_Embankment =>
            if K.Ref in Seg_Id and then G.Segs (K.Ref).Used then
               Hydraulics.Seg_Tile (K.Ref, 0, X, Y);
               G.Map (X, Y).Crew := True;
               Hydraulics.Seg_Tile (K.Ref, Hydraulics.Tile_Count (K.Ref) - 1, X, Y);
               G.Map (X, Y).Crew := True;
            end if;
         when Build_Structure =>
            if K.Ref in Struct_Id then
               G.Map (G.Structs (K.Ref).X, G.Structs (K.Ref).Y).Crew := True;
            end if;
         when Reclaim_Land =>
            G.Map (K.X0, K.Y0).Crew := True;
            G.Map (K.X1, K.Y1).Crew := True;
      end case;
   end Mark_Crew;

   procedure Compact_Works is
      To : Work_Ref := 0;
   begin
      for W in Work_Id loop
         if G.Works (W).Used then
            To := To + 1;
            if To /= W then
               G.Works (To) := G.Works (W);
               G.Works (W) := (others => <>);
            end if;
         end if;
      end loop;
   end Compact_Works;

   procedure End_Year is
      Left_Plan : Natural;
      Days : Natural;
      Labour_F : Percent;
      Locust : Percent;
      Harvest_Grain : Amount;
      Overflow : Natural;
      Total_Units : Natural;
   begin
      if not Running then
         return;
      end if;
      for L in Line loop
         G.Report (L) := 0;
      end loop;
      G.Report (L_River_Class) := River_Class'Pos (G.River);
      for P in Person_Id loop
         G.People (P).Earned_Yr := 0;
         G.People (P).Spent_Yr := 0;
      end loop;
      for X in Coord loop
         for Y in Coord loop
            G.Map (X, Y).Crew := False;
            G.Map (X, Y).Flood_Hit := False;
         end loop;
      end loop;

      --  Step 2: plan and calculate waterworks.
      G.Planning_Cap := Offices.Planning_Capacity;
      Left_Plan := G.Planning_Cap;
      for W in Work_Id loop
         if G.Works (W).Used and then not G.Works (W).Approved then
            if G.Works (W).Plan_Cost <= Left_Plan then
               Left_Plan := Left_Plan - G.Works (W).Plan_Cost;
               G.Works (W).Approved := True;
            else
               Add_Line (L_Blocked_Planning, 1);
            end if;
         end if;
      end loop;
      G.Planning_Used := G.Planning_Cap - Left_Plan;

      --  Steps 3 and 4: crews and wages (a hard gate).
      Economy.Pay_Wages;
      G.Family_Units := 0;
      for P in Person_Id loop
         G.Family_Units := G.Family_Units + Family.Labour_Of (P);
      end loop;
      G.Gang_Units := Economy.Gang_Units
        (G.Gangs_Paid, Economy.Efficiency (G.Ration) - (if G.Oil_Short then 10 else 0));
      if G.Ration < 30 then
         G.Gang_Units := G.Gang_Units * 9 / 10;   --  desertion
      end if;
      if G.Morale < 40 then
         G.Gang_Units := G.Gang_Units * 85 / 100;   --  low spirits
      end if;
      Total_Units := G.Family_Units + G.Gang_Units;
      --  Family and hired hands split between the works and the fields.
      G.Works_Units := Total_Units * G.Work_Share / 100;
      G.Field_Units := Total_Units - G.Works_Units + G.Oxen * 25;
      G.Shaduf_Ops := 0;
      for St of G.Structs loop
         if St.Used and then St.Done and then St.Kind = Shaduf
           and then G.Field_Units >= 50
         then
            G.Shaduf_Ops := G.Shaduf_Ops + 1;
            G.Field_Units := G.Field_Units - 50;
         end if;
      end loop;

      --  Step 5: regulate the flood, water the plots, run the works.
      Hydraulics.Mark_Near_Drain;
      Hydraulics.Recompute_Command;
      Crops.Sow;
      declare
         Base : constant Amount := Hydraulics.Intake_Cap (G.River);
         Cut  : constant Amount := Base * G.Dispute_Pct / 100;
      begin
         if Cut > 0 then
            Add_Line (L_Loss_Dispute, Cut);
         end if;
         Hydraulics.Solve_Flow (Base - Cut);
      end;
      Hydraulics.Wells;
      Events.Flood_Breach_Check;
      Days := G.Works_Units * 250 / 100;
      --  Maintenance and fittings first, then new works, in queue order.
      for Pass in 1 .. 2 loop
      for W in Work_Id loop
         exit when Days = 0;
         if G.Works (W).Used and then G.Works (W).Approved
           and then (G.Works (W).Kind in Desilt | Repair_Embankment
                       | Fit_Inlet_Gate | Fit_Gated_Distributor | Fit_Regulator)
                    = (Pass = 1)
         then
            declare
               K : Work renames G.Works (W);
               Mult : constant Natural :=
                 (if K.Kind = Desilt and then K.Ref in Seg_Id
                    and then G.Segs (K.Ref).Has_Reg
                    and then G.Segs (K.Ref).Reg = Drain_Canal then 2 else 1);
               Use_Days : constant Natural :=
                 Integer'Min (Days, (K.Remaining + Mult - 1) / Mult);
            begin
               Mark_Crew (W);
               Days := Days - Use_Days;
               K.Remaining := Sat_Sub (K.Remaining, Use_Days * Mult);
               if K.Remaining = 0 then
                  Complete (W);
               end if;
            end;
         end if;
      end loop;
      end loop;

      --  Step 6: harvest, brew and scale the bureaucracy.
      Crops.Count_Fields;
      Labour_F := (if G.Planted = 0 then 100
                   else Integer'Min (100, G.Field_Units * Tiles_Per_Unit / G.Planted));
      Locust := Events.Locust_Roll (Labour_F);
      Crops.Harvest (Labour_F, Locust);
      Harvest_Grain := G.Report (L_Harvest_Barley) + G.Report (L_Harvest_Emmer)
        + G.Report (L_Harvest_Millet);
      --  Seed corn is set aside first: no one eats it and no creditor takes it.
      G.Seed_Kept := G.Seed_Kept
        + Economy.Take_Grain (Integer'Min (Crops.Seed_Gap, Harvest_Grain));
      if Harvest_Grain > 0 then
         Push_Cue (Cue_Harvest);
      end if;
      --  Earned: each working family member's share of the harvest, plus
      --  an office share for family officeholders.
      declare
         Value : constant Amount := Harvest_Grain + G.Report (L_Harvest_Dates)
           + G.Report (L_Harvest_Garden) + G.Report (L_Harvest_Sesame);
         Units : constant Natural := Integer'Max (1, Total_Units);
      begin
         for P in Person_Id loop
            if Family.At_Home (P) then
               Family.Earn (P, Scale (Value, Family.Labour_Of (P), Units));
               if G.People (P).Office /= No_Office then
                  Family.Earn (P, 200);
               end if;
            end if;
         end loop;
      end;
      Economy.Barn_Year;
      if G.Year = 1 or else G.Year mod 5 = 0 then
         Chronicle (Ch_Barn, G.Report (L_Milk), G.Report (L_Eggs));
      end if;
      Economy.Family_Eat;
      Economy.Tribute (Harvest_Grain);
      Economy.Brew_And_Press;
      Economy.Livestock;
      Economy.Waste_Year (Overflow);
      --  Paid crews clear full pits to compost.
      if G.Gangs_Paid > 0 then
         for S in Struct_Id loop
            if G.Structs (S).Used and then G.Structs (S).Done
              and then G.Structs (S).Kind = Waste_Disposal
              and then G.Structs (S).Fill >= 60
            then
               declare
                  C : Natural;
               begin
                  Economy.Compost (S, C);
               end;
            end if;
         end loop;
      end if;
      Economy.Storage;
      Economy.Interest;
      Events.Post_Harvest (Overflow);
      Offices.Year_Loyalty;
      Events.Silt_Choke_Roll;
      Hydraulics.Silt_Year;
      Crops.Update_Soil;
      Family.Year_Pass (G.Works_Units > 0);
      Family.Year_Morale;
      Crops.Count_Fields;
      Offices.Check_Unlocks;
      if G.Short_Pct >= 50 then
         G.Starve_Years := G.Starve_Years + 1;
         if G.Starve_Years >= 3 then
            Finish (Starvation);
         end if;
      else
         G.Starve_Years := 0;
      end if;
      G.Report (L_Grain_End) := Grain;
      G.Report (L_Beer_End) := G.Stores (Beer);
      G.Report (L_Debt_End) := G.Debt;
      G.Report (L_Family_Living) := Family.Living_Count;
      --  City-state hub milestone (optional continue).
      if G.Hub_Year = 0 and then G.Irrigated >= 800
        and then Offices.Filled_Count = 6
        and then Count_Built (Council_Hall) > 0
        and then Grain >= 15000
      then
         G.Hub_Year := G.Year;
         Chronicle (Ch_Hub, G.Year, 0);
         Push_Cue (Cue_Alert);
      end if;
      if G.Year = First_Report_Year then
         Snapshot (G.Y15);
         G.Have_Y15 := True;
      end if;
      Compact_Works;
      if G.Ended = Running and then G.Year >= Year_Cap then
         Finish (Year_Cap_Reached);
      end if;
      if G.Ended /= Running then
         Snapshot (G.Final);
         G.Have_Final := True;
         Push_Cue (Cue_Alert);
         return;
      end if;
      Family.Place_At_Home;
      --  Step 1 of the next year.
      G.Year := G.Year + 1;
      Events.Draw_River;
      Push_Cue (Cue_Year);
   end End_Year;

   function Canal_Points return Natural is
      N : Natural := 0;
   begin
      for S of G.Segs loop
         if S.Used and then S.Done then
            N := N + (case S.T is
                         when Primary => 30, when Secondary => 15,
                         when Tertiary => 8, when Field_Canal | Drain => 4,
                         when No_Canal => 0);
         end if;
      end loop;
      return N;
   end Canal_Points;

   function Score (I : Score_Item) return Integer is
   begin
      case I is
         when S_Years => return 10 * (if G.Ended = Running then G.Year - 1 else G.Year);
         when S_Generations => return 50 * G.Max_Gen;
         when S_Hectares => return G.Irrigated * 20 / 100;
         when S_Canals => return Canal_Points;
         when S_Offices => return 40 * Offices.Filled_Count;
         when S_Born => return 10 * G.Born_Count;
         when S_Married => return 10 * G.Married_Count;
         when S_Peak_Stores => return G.Peak_Grain / 100;
         when S_Debt => return -(G.Debt / 100);
         when S_Hub => return (if G.Hub_Year > 0 then 500 else 0);
         when S_Total =>
            declare
               T : Integer := 0;
            begin
               for K in S_Years .. S_Hub loop
                  T := T + Score (K);
               end loop;
               return T;
            end;
      end case;
   end Score;

   procedure Snapshot (S : out Summary) is
      Segs : Natural := 0;
      Gangs : constant Natural := G.Gangs_Paid;
   begin
      for R of G.Segs loop
         if R.Used and then R.Done then
            Segs := Segs + 1;
         end if;
      end loop;
      S := (Year => G.Year, Living => Family.Living_Count,
            Irrigated => G.Irrigated, Planted => G.Planted, Grain => Grain,
            Debt => G.Debt, Offices_Filled => Offices.Filled_Count,
            Gangs => Gangs, Canal_Segments => Segs,
            Avg_Salinity => G.Report (L_Avg_Salinity),
            Score => Score (S_Total), Hub_Year => G.Hub_Year,
            Generations => G.Max_Gen, Deaths => G.Death_Count);
   end Snapshot;

end Smallholding.Sim;
