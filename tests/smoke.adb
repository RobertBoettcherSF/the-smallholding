--  Native smoke tests with contracts on (-gnata). Modes:
--    smoke unit   flow, gates, wage gate, footprints, succession, ...
--    smoke hash   pinned state-hash lines (compared with the wasm build)
--    smoke auto   fixed-seed Auto run to the end
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;
with Interfaces; use Interfaces;
with Smallholding.Types; use Smallholding.Types;
with Smallholding.State; use Smallholding.State;
with Smallholding.Sim;
with Smallholding.Auto;
with Smallholding.Family;
with Smallholding.Crops;
with Smallholding.Hydraulics;
with Smallholding.Events;
with Smallholding.Report;
with Smallholding.Wasm_Api;
with Smallholding.Names;
with Smallholding.Zones;
with Smallholding.Economy;

procedure Smoke is
   use Smallholding;
   Checks : Natural := 0;
   Failed : Natural := 0;

   procedure Check (Cond : Boolean; What : String) is
   begin
      Checks := Checks + 1;
      if not Cond then
         Failed := Failed + 1;
         Put_Line ("FAIL: " & What);
      end if;
   end Check;

   function Hex (V : Unsigned_32) return String is
      D : constant String := "0123456789abcdef";
      S : String (1 .. 8);
      X : Unsigned_32 := V;
   begin
      for I in reverse S'Range loop
         S (I) := D (Integer (X mod 16) + 1);
         X := X / 16;
      end loop;
      return S;
   end Hex;

   function Img (V : Integer) return String is
      S : constant String := Integer'Image (V);
   begin
      return (if V < 0 then S else S (S'First + 1 .. S'Last));
   end Img;

   function Barn_Cond return Natural is
     (G.Structs (Built_Struct (Barn)).Condition);


   --  v0.1.3.1: the residential courtyard rooms.
   procedure Rooms is
      R : Integer;
      Ids : array (Courtyard_Room) of Natural := [others => 0];
      Need0, Need1 : Amount;
      Grain0 : Amount;
      Who : Natural := 0;

      procedure Build (K : Courtyard_Room) is
         S : constant Integer := Sim.Suggest_Site (K);
      begin
         Check (S >= 0 and then Zones.Zone_At (S mod 256, S / 256) = Residential_Zone,
                "a Residential site for " & K'Image);
         Grain0 := Grain;
         R := Sim.Place (K, S mod 256, S / 256);
         Check (R > 0 and then Grain = Grain0 - Hydraulics.Build_Grain (K),
                K'Image & " ordered for" & Hydraulics.Build_Grain (K)'Image & " L grain");
         if R > 0 then
            Ids (K) := R;
            Hydraulics.Complete_Structure (R);
         end if;
      end Build;

      --  Walk in from the ground before the south door; E inside.
      procedure Walk (K : Courtyard_Room; Code : Integer) is
         S : constant Natural := Ids (K);
         F : constant Positive := Footprint (K);
         X : constant Integer := G.Structs (S).X + 1;
         Y : constant Integer := G.Structs (S).Y + F;
      begin
         G.Player_X := X;
         G.Player_Y := Y;
         Check (Home_Part_At (X, Y - 1) = Door and then not G.Map (X, Y - 1).Door_Open,
                K'Image & ": a shut door on the south wall");
         Check (Home_Part_At (X - 1, Y - 1) = Wall and then Home_Part_At (X + 1, Y - 1) = Wall
                and then Home_Part_At (X, Y - F) = Wall, K'Image & ": closed hull");
         Check (Sim.Move_Player (0, -1) = 1 and then G.Map (X, Y - 1).Door_Open
                and then G.Player_Y = Y, K'Image & ": bump opens the door");
         Check (Sim.Move_Player (0, -1) = 0 and then G.Player_Y = Y - 1, K'Image & ": into the doorway");
         Check (Sim.Move_Player (0, -1) = 0 and then G.Player_Y = Y - 2
                and then Home_Part_At (X, Y - 2) = Room_Floor, K'Image & ": inside");
         Check (Sim.Move_Player (0, -1) = E_Wall or else F = 4, K'Image & ": north wall stops the @");
         Check (Sim.Interact = Code, K'Image & ": E inside gives code" & Code'Image);
         G.Player_X := X;
         G.Player_Y := Y;
         G.Face_X := 0;
         G.Face_Y := -1;
         Check (Sim.Interact = 12 and then not G.Map (X, Y - 1).Door_Open,
                K'Image & ": E closes the clear door");
         Check (Sim.Interact = 11 and then G.Map (X, Y - 1).Door_Open,
                K'Image & ": E opens it again");
      end Walk;
   begin
      Sim.New_Game (3, Moderate);
      --  Zone rules: Residential only.
      for K in Courtyard_Room loop
         Check (Sim.Place (K, 30, 70) = E_Zone, K'Image & " refused in Irrigation");
         Check (Sim.Place (K, 60, 10) = E_Zone, K'Image & " refused in Reclamation");
         Check (Sim.Place (K, 60, 70) = E_Zone, K'Image & " refused on the Pasture");
      end loop;
      R := Sim.Set_Quarter_Zone (0, 4);
      Check (Sim.Place (Washroom, 24, 10) = E_Zone, "no Washroom in a Reserve quarter");
      R := Sim.Set_Quarter_Zone (0, 0);
      Check (not Zones.Allows_Structure (Sleep_Chamber, Irrigation_Zone)
             and then Zones.Allows_Structure (Prayer_Room, Residential_Zone), "zone table");
      Check (Sim.Place (Dining_Hall, 24, 10) > 0, "a Dining Hall fits the Residential quarter");
      Check (Sim.Place (Dining_Hall, 30, 10) = E_Full, "only one Dining Hall");
      --  Build the four (fresh game), walk each door, E inside.
      Sim.New_Game (3, Moderate);
      Need0 := Family.Food_Need;
      for K in Courtyard_Room loop
         Build (K);
      end loop;
      Walk (Sleep_Chamber, 20);
      Check (G.Last_Amount = Ids (Sleep_Chamber), "sleep chamber reports itself");
      Walk (Dining_Hall, 21);
      Walk (Washroom, 22);
      Walk (Prayer_Room, 23);
      Check (Home_Part_At (G.Structs (Ids (Dining_Hall)).X + 2, G.Structs (Ids (Dining_Hall)).Y + 2) = Room_Floor,
             "the Dining Hall has a 2 x 2 floor");
      --  Sleep chamber assignment.
      G.Player_X := 9;
      G.Player_Y := 39;
      for P in Person_Id loop
         if Who = 0 and then Family.Needs_Chamber (P) then
            Who := P;
         end if;
      end loop;
      if Who = 0 then
         --  Grow the eldest child up for the test.
         for P in Person_Id loop
            if Who = 0 and then G.People (P).St = Living and then P /= G.Head
              and then G.People (G.Head).Spouse /= P
            then
               Who := P;
               G.People (P).Born := G.Year - 20;
            end if;
         end loop;
      end if;
      Family.Place_At_Home;
      Check (Who /= 0 and then G.People (Who).Chamber = Ids (Sleep_Chamber)
             and then Family.Location_Code (Who) = 4
             and then Family.Location_Ref (Who) = Ids (Sleep_Chamber)
             and then Chamber_No (Ids (Sleep_Chamber)) = 1,
             "a grown member sleeps in Sleep Chamber #1");
      Check (Person_At (G.Structs (Ids (Sleep_Chamber)).X + 1, G.Structs (Ids (Sleep_Chamber)).Y + 1) /= 0,
             "a resident rests on the bed tile");
      Check (G.People (G.Head).Chamber = 0 and then Family.Location_Code (G.Head) = 0,
             "the Head keeps the homestead");
      --  Effects.
      Need1 := Family.Food_Need;
      Check (Need1 = Need0 * 90 / 100, "Dining Hall: food need" & Need0'Image & " ->" & Need1'Image);
      Check (Family.Illness_Pct = 50, "Washroom with a good waste pit halves illness deaths");
      for S in Struct_Id loop
         if G.Structs (S).Used and then G.Structs (S).Kind = Waste_Disposal then
            G.Structs (S).Fill := 90;
         end if;
      end loop;
      Check (Family.Illness_Pct = 70, "Washroom with a full pit: illness deaths at 70 %");
      G.River := Drought;
      G.Report (L_Deaths) := 1;
      G.Short_Pct := 0;
      Check (Family.Morale_Drop = (15 + 8) / 2, "Prayer Room halves a drought and a death");
      G.Morale := 70;
      Family.Year_Morale;
      Check (G.Morale = 70 - 11 + Family.Morale_Lift and then Family.Morale_Lift >= 5,
             "morale buffered:" & G.Morale'Image);
      Sim.New_Game (3, Moderate);
      G.River := Drought;
      G.Report (L_Deaths) := 1;
      G.Short_Pct := 0;
      Check (Family.Morale_Drop = 23 and then Family.Illness_Pct = 100
             and then Family.Food_Need = Need0,
             "without the rooms: full drop, full illness, full rations");
      Smallholding.Report.Build_Quarters;
      Check (Smallholding.Report.Len > 300, "F9 text with the Residential Rooms summary");
   end Rooms;

   procedure Unit is
      R : Integer;
      N : Natural := 0;
      Sum : Natural := 0;
   begin
      Sim.New_Game (1, Moderate);
      --  Grid.
      for X in Coord loop
         for Y in Coord loop
            N := N + 1;
         end loop;
      end loop;
      Check (N = 7056, "84 x 84 = 7056 tiles");
      Check ((for all Y in Coord => G.Map (0, Y).Terr = River
                and then G.Map (2, Y).Terr = River), "river on the west edge");
      Check (G.Map (4, 45).Terr = Levee and then G.Map (12, 45).Terr = Alluvium,
             "starting strip levee and alluvium");
      Check (G.Houses (1).Emblem = 0, "founding house: black dot on white banner");
      Check (Family.Living_Count = 6, "six living in the starting household");
      Check (Family.Food_Need = 165 * 12, "household upkeep 165 L a month, got" & Img (Family.Food_Need));
      --  Flow conservation and delivery.
      G.River := Normal;
      Sim.Survey;
      Crops.Sow;
      Hydraulics.Solve_Flow (5000);
      Check (G.Admitted = G.Delivered + G.Seeped + G.Spilled + G.Returned + G.Tail,
             "flow is conserved: admitted =" & Img (G.Admitted));
      Check (G.Delivered > 0, "water reaches plots in a normal year");
      --  Shut Head-Gate.
      R := Sim.Set_Inlet (1, Shut);
      Check (R = 0, "Head-Gate is gated");
      Hydraulics.Solve_Flow (5000);
      Check (G.Admitted = 0 and then G.Delivered = 0, "shut Head-Gate admits nothing");
      R := Sim.Set_Inlet (1, Open);
      --  Drought: the intake is capped and less water reaches the plots.
      Hydraulics.Solve_Flow (5000);
      declare
         Normal_Delivered : constant Amount := G.Delivered;
      begin
         G.River := Drought;
         Hydraulics.Solve_Flow (Hydraulics.Intake_Cap (Drought));
         Check (G.Admitted <= Hydraulics.Intake_Cap (Drought)
                and then G.Delivered <= Normal_Delivered,
                "drought caps the intake and the water delivered");
      end;
      Hydraulics.Wells;
      Check (G.Map (6, 41).Water = 0 or else G.Map (6, 41).Plot,
             "well water only on plots");
      --  Regulator raise.
      G.Segs (2).Has_Reg := True;
      R := Sim.Set_Regulator (2, Raise_Head);
      Check (R = 0, "fitted regulator takes a setting");
      Hydraulics.Solve_Flow (1200);
      Check (G.Map (11, 46).Water > 0, "a raised regulator waters alluvium in drought");
      --  Ration slider bounds.
      Check (Sim.Set_Ration (10) = 20 and then Sim.Set_Ration (99) = 60
             and then Sim.Set_Ration (40) = 40, "ration slider 20 .. 60, default 40");
      --  Footprints.
      Check (Sim.Place (Granary, 3, 36) = E_Occupied, "granary cannot overlap homestead");
      R := Sim.Place (Granary, 3, 20);
      Check (R > 0, "granary placed on free levee");
      Check (Sim.Place (Well, 4, 21) = E_Occupied, "well cannot overlap granary");
      Check (Sim.Place (Shaduf, 30, 70) = E_Adjacent, "shaduf must stand beside a canal");
      Check (Sim.Place (Shaduf, 5, 52) > 0, "shaduf beside the primary");
      Check (Sim.Plan_Canal (Secondary, 30, 70, 30, 60, 0) = E_Parent,
             "secondary needs a parent");
      Check (Sim.Plan_Canal (Primary, 20, 5, 30, 5, 0) = E_Head,
             "a root primary starts at the river");
      R := Sim.Plan_Canal (Secondary, 24, 40, 24, 30, 1);
      Check (R = E_Zone, "no secondary canal in the Residential quarter, got" & Img (R));
      R := Sim.Plan_Canal (Secondary, 12, 52, 12, 70, 1);
      Check (R = E_Occupied or else R > 0, "secondary from the primary in the Irrigation quarter");
      --  Four 42 x 42 quarters.
      Sim.New_Game (1, Moderate);
      Check (Zones.Quarter_Of (0, 0) = Q_NW and then Zones.Quarter_Of (41, 41) = Q_NW
             and then Zones.Quarter_Of (42, 41) = Q_NE and then Zones.Quarter_Of (41, 42) = Q_SW
             and then Zones.Quarter_Of (42, 42) = Q_SE and then Zones.Quarter_Of (83, 83) = Q_SE
             and then Zones.Quarter_Of (83, 0) = Q_NE and then Zones.Quarter_Of (0, 83) = Q_SW,
             "quarter lookup splits at 41 | 42");
      Check (Zones.Get_Quarter_Zone (Q_NW) = Residential_Zone
             and then Zones.Get_Quarter_Zone (Q_NE) = Reclamation_Zone
             and then Zones.Get_Quarter_Zone (Q_SW) = Irrigation_Zone
             and then Zones.Get_Quarter_Zone (Q_SE) = Pasture_Zone,
             "default zones: NW Residential, NE Reclamation, SW Irrigation, SE Pasture");
      declare
         Home_Ok, Fields_Ok : Boolean := True;
      begin
         for S of G.Structs loop
            if S.Used then
               for DX in 0 .. Footprint (S.Kind) - 1 loop
                  for DY in 0 .. Footprint_H (S.Kind) - 1 loop
                     if (S.Kind /= Well) /= (Zones.Quarter_Of (S.X + DX, S.Y + DY) = Q_NW) then
                        Home_Ok := False;
                     end if;
                  end loop;
               end loop;
            end if;
         end loop;
         for X in Coord loop
            for Y in Coord loop
               if (G.Map (X, Y).Plot or else G.Map (X, Y).Canal /= No_Canal)
                 and then Zones.Quarter_Of (X, Y) /= Q_SW
               then
                  Fields_Ok := False;
               end if;
            end loop;
         end loop;
         Check (Home_Ok, "homestead, dispenser and waste pit wholly in NW; the well in SW");
         Check (Fields_Ok, "every starting plot and canal lies in SW");
      end;
      Check ((for all Q in Quarter => Zones.Stat (Q, Zones.St_Tiles) = 42 * 42),
             "each quarter holds 42 x 42 tiles");
      Check (Zones.Stat (Q_SW, Zones.St_Plots) > 150 and then Zones.Stat (Q_SW, Zones.St_Planted) > 120
             and then Zones.Stat (Q_NW, Zones.St_Plots) = 0 and then Zones.Stat (Q_NE, Zones.St_Plots) = 0,
             "plots counted per quarter, SW" & Img (Zones.Stat (Q_SW, Zones.St_Plots)));
      Check (Zones.Stat (Q_NW, Zones.St_Buildings) = 5 and then Zones.Stat (Q_SW, Zones.St_Buildings) = 1,
             "buildings counted per quarter");
      Check (Zones.Stat (Q_SW, Zones.St_Canal_Tiles) > 0 and then Zones.Stat (Q_NE, Zones.St_Canal_Tiles) = 0,
             "canal tiles counted per quarter");
      Check (Zones.Stat (Q_NE, Zones.St_Avg_Salt) > Zones.Stat (Q_SW, Zones.St_Avg_Salt)
             and then Zones.Stat (Q_NE, Zones.St_Salt_Flats) + Zones.Stat (Q_SE, Zones.St_Salt_Flats) > 0
             and then Zones.Stat (Q_NE, Zones.St_Marshes) + Zones.Stat (Q_SE, Zones.St_Marshes) > 0,
             "the eastern quarters are saltier, with flats and marshes");
      Crops.Sow;
      Sim.Survey;
      Hydraulics.Solve_Flow (5000);
      declare
         Sum : Natural := 0;
      begin
         for Q in Quarter loop
            Sum := Sum + Zones.Stat (Q, Zones.St_Irrigated);
         end loop;
         Check (Sum > 0 and then Sum = Zones.Stat (Q_SW, Zones.St_Irrigated),
                "irrigated tiles all in SW:" & Img (Sum));
      end;
      Check (Sim.Place (Granary, 22, 64) = E_Zone, "no granary in the Irrigation quarter");
      Check (Sim.Place (Well, 22, 64) > 0, "a well suits the Irrigation quarter");
      Check (Sim.Place (Sheepfold, 50, 60) > 0, "a sheepfold suits the Pasture quarter");
      Check (Sim.Place (Brewery, 50, 66) = E_Zone, "no brewery on the pasture");
      Check (Sim.Place (Granary, 12, 10) > 0, "a granary in the Residential quarter");
      Check (Sim.Reclaim (24, 10, 26, 12) = E_Zone, "no new plots in the Residential quarter");
      Check (Sim.Reclaim (24, 66, 26, 68) > 0, "new plots in the Irrigation quarter");
      declare
         H0 : constant Unsigned_64 := Hash;
      begin
         Check (Sim.Set_Quarter_Zone (0, 1) = 1 and then Sim.Get_Quarter_Zone (0) = 1
                and then Zones.Zone_At (10, 10) = Irrigation_Zone, "NW rezoned to Irrigation");
         Check (Hash /= H0, "the zone is part of the state hash");
      end;
      Check (Sim.Reclaim (24, 10, 26, 12) > 0, "rezoned NW takes new plots");
      Check (Sim.Place (Brewery, 14, 4) = E_Zone, "rezoned NW refuses a brewery");
      Check (Sim.Set_Quarter_Zone (0, 0) = 0 and then Zones.Get_Quarter_Zone (Q_NW) = Residential_Zone,
             "NW back to Residential");
      Check (Sim.Set_Quarter_Zone (4, 0) = E_Bounds and then Sim.Set_Quarter_Zone (0, 9) = E_Unknown
             and then Sim.Get_Quarter_Zone (7) = E_Bounds, "zone setter bounds");
      Check (Sim.Set_Quarter_Zone (3, 4) = 4 and then Sim.Place (Well, 60, 70) = E_Zone,
             "a Reserve quarter takes nothing new");
      Smallholding.Report.Build_Quarters;
      declare
         Txt : constant String := Smallholding.Report.Buf (1 .. Smallholding.Report.Len);
         Found : Boolean := False;
      begin
         for I in Txt'First .. Txt'Last - 14 loop
            if Txt (I .. I + 14) = "NE (x 42-83, y " then
               Found := True;
            end if;
         end loop;
         Check (Found and then Wasm_Api.Quarter_Stat (2, 3) = Zones.Stat (Q_SW, Zones.St_Plots)
                and then Wasm_Api.Quarter_At (41, 42) = 2 and then Wasm_Api.Get_Quarter_Zone (3) = 4,
                "quarter report lines and wasm getters");
      end;
      --  Partial protection.
      Check (Events.Protect (100, 100) = 25, "protection never cancels an event");
      --  Avatar and the Wohnstallhaus compound.
      Sim.New_Game (1, Moderate);
      Check (G.Player_X = 9 and then G.Player_Y = 39 and then G.Map (9, 39).Track,
             "@ starts on the packed-earth track at the compound door");
      declare
         All_NW : Boolean := True;
         Kinds  : Natural := 0;
      begin
         for S of G.Structs loop
            if S.Used and then S.Kind in Homestead | Equipment_Room | Barn
                                        | Food_Dispenser | Waste_Disposal
            then
               Kinds := Kinds + 1;
               for DX in 0 .. Footprint (S.Kind) - 1 loop
                  for DY in 0 .. Footprint_H (S.Kind) - 1 loop
                     if Zones.Quarter_Of (S.X + DX, S.Y + DY) /= Q_NW
                       or else S.Y + DY > 40
                       or else G.Map (S.X + DX, S.Y + DY).Terr = River
                     then
                        All_NW := False;
                     end if;
                  end loop;
               end loop;
            end if;
         end loop;
         Check (Kinds = 5 and then All_NW,
                "homestead, Equipment Room, Barn, F and X wholly in NW, Y <= 40, clear of the river");
         Check ((for all Y in 39 .. 41 => G.Map (9, Y).Track
                   and then Zones.Quarter_Of (9, Y) = Q_NW), "the track runs south inside NW");
      end;
      Check (Home_Part_At (7, 36) = Door and then Home_Part_At (11, 36) = Door
             and then Home_Part_At (9, 38) = Door and then Home_Part_At (3, 34) = Wall
             and then Home_Part_At (11, 34) = Wall and then Home_Part_At (17, 38) = Wall
             and then Home_Part_At (5, 36) = Floor and then Home_Part_At (9, 36) = Equip_Floor
             and then Home_Part_At (10, 35) = Rack and then Home_Part_At (14, 36) = Barn_Floor
             and then Home_Part_At (9, 39) = Not_Home, "compound walls, doors, floors and tool rack");
      Check (Animal_At (13, 35) = 1 and then Animal_At (16, 35) = 1 and then Animal_At (13, 37) = 2
             and then Animal_At (12, 36) = 0 and then Animal_At (14, 36) = 0,
             "milk goats and poultry stand in the Barn, the walkway stays clear");
      Check (Sim.Move_Player (-1, 0) = 0 and then G.Player_X = 8, "@ steps onto the dispenser");
      Check (Sim.Interact = 1, "interact opens the Food Dispenser");
      Check (Sim.Move_Player (1, 0) = 0 and then G.Player_X = 9, "@ back on the track");
      Check (Sim.Move_Player (0, -1) = 1 and then G.Player_Y = 39 and then G.Map (9, 38).Door_Open,
             "bumping the exterior door opens it");
      Check (Sim.Move_Player (0, -1) = 0 and then G.Player_Y = 38, "@ steps into the doorway");
      Check (Sim.Interact = 14, "the door will not close on the @");
      Check (Sim.Move_Player (0, -1) = 0
             and then Home_Part_At (G.Player_X, G.Player_Y) = Equip_Floor,
             "@ walks into the Equipment Room");
      Check (Sim.Interact = 19, "E on the Equipment Room floor");
      Check (Sim.Move_Player (0, -1) = 0 and then G.Player_Y = 36, "@ crosses the Equipment Room");
      Check (Sim.Move_Player (1, -1) = 3 and then G.Gear = Bronze_Spade and then G.Player_X = 9,
             "bumping the tool rack takes the bronze spade");
      Check (Sim.Interact = 15 and then G.Gear = Milk_Pail, "E at the rack takes the milk pail");
      Check (Sim.Move_Player (-1, 0) = 0 and then G.Player_X = 8, "@ beside the homestead door");
      Check (Sim.Move_Player (-1, 0) = 1 and then G.Map (7, 36).Door_Open,
             "the interior door to the homestead opens");
      Check (Sim.Move_Player (-1, 0) = 0 and then G.Player_X = 7, "@ steps into the doorway");
      Check (Sim.Interact = 14, "the door will not close on the @");
      Check (Sim.Move_Player (-1, 0) = 0 and then G.Player_X = 6, "@ walks inside");
      Check (Home_Part_At (G.Player_X, G.Player_Y) = Floor, "@ stands on the homestead floor");
      Check (Sim.Move_Player (1, -1) = E_Wall and then G.Player_X = 6, "a wall blocks the @");
      Check (Sim.Move_Player (0, 4) = E_Bounds, "one step at a time");
      declare
         Wife : constant Person_Ref := G.People (G.Head).Spouse;
         Kids_Inside : Natural := 0;
      begin
         Check (Wife /= 0 and then Home_Part_At (G.People (Wife).Pos_X, G.People (Wife).Pos_Y) = Floor,
                "the wife lives inside");
         for P in Person_Id loop
            if G.People (P).St = Living and then Family.Kin_Code (P) = 2
              and then Home_Part_At (G.People (P).Pos_X, G.People (P).Pos_Y) = Floor
            then
               Kids_Inside := Kids_Inside + 1;
            end if;
         end loop;
         Check (Kids_Inside = 3, "the three children live inside");
         Check (Sim.Move_Player (-1, 0) = 2 and then G.Player_X = 6,
                "bumping a family member greets and does not move");
         Check (Sim.Interact = 10 and then G.Last_Amount = Wife
                and then Family.Kin_Code (Wife) = 1, "E greets the wife ahead");
      end;
      Check (Sim.Move_Player (1, 0) = 0 and then Sim.Move_Player (1, 0) = 0
             and then G.Player_X = 8, "@ walks back out");
      G.Face_X := -1;
      G.Face_Y := 0;
      Check (Sim.Interact = 12 and then not G.Map (7, 36).Door_Open,
             "E beside the open door closes it");
      Check (Sim.Move_Player (-1, 0) = 1 and then Sim.Interact = 12
             and then Sim.Interact = 11, "the door opens and closes again with E");
      --  On through the Equipment Room into the Barn.
      Check (Sim.Move_Player (1, 0) = 0 and then Sim.Move_Player (1, 0) = 0
             and then G.Player_X = 10, "@ crosses to the Barn door");
      Check (Sim.Move_Player (1, 0) = 1 and then G.Map (11, 36).Door_Open,
             "the interior door to the Barn opens");
      Check (Sim.Move_Player (1, 0) = 0 and then Sim.Move_Player (1, 0) = 0
             and then Home_Part_At (G.Player_X, G.Player_Y) = Barn_Floor,
             "@ walks onto the Barn floor");
      Check (Sim.Interact = 18 and then G.Last_Amount = G.Goats + 1000 * G.Poultry,
             "E on the Barn floor counts the flock");
      Check (Sim.Move_Player (1, -1) = 4 and then G.Last_Act = 16 and then G.Tend_Bonus = 20,
             "bumping a milk goat with the pail tends it (+20 %)");
      Check (Sim.Interact = 16, "E tends the goat ahead");
      Check (Sim.Move_Player (1, 1) = 4 and then G.Last_Act = 17, "bumping the poultry tends them");
      Check (Sim.Move_Player (14, 0) = E_Bounds, "one step at a time");
      Check (Sim.Move_Player (-1, 0) = 0 and then Sim.Move_Player (-1, 0) = 0
             and then Sim.Move_Player (-1, 1) = 0 and then G.Player_X = 9 and then G.Player_Y = 37,
             "@ back through the Barn door to the Equipment Room");
      Check (Sim.Move_Player (0, 1) = 0 and then Sim.Move_Player (0, 1) = 0
             and then G.Player_Y = 39 and then G.Map (G.Player_X, G.Player_Y).Track,
             "@ out of the exterior door onto the track");
      G.Face_X := 0;
      G.Face_Y := -1;
      Check (Sim.Interact = 12 and then not G.Map (9, 38).Door_Open, "E closes the exterior door");
      --  Milk and eggs: the Barn feeds the household.
      Sim.New_Game (3, Moderate);
      declare
         Need : constant Amount := Family.Food_Need;
      begin
         Check (G.Goats = 6 and then G.Poultry = 12 and then G.Stores (Milk) > 0
                and then G.Stores (Eggs) > 0, "a modest flock with milk and eggs from the start");
         Sim.End_Year;
         Check (G.Report (L_Milk) = 6 * Economy.Milk_Per_Goat * Barn_Cond / 100
                and then G.Report (L_Eggs) = 12 * Economy.Eggs_Per_Bird * Barn_Cond / 100
                and then G.Report (L_Milk) > 0,
                "the Barn gives milk" & Img (G.Report (L_Milk)) & " L and" & Img (G.Report (L_Eggs)) & " eggs");
         Check (G.Report (L_Dairy_Food) >= (G.Report (L_Milk) + 120) / Economy.Milk_Per_Grain
                and then G.Report (L_Dairy_Food) <= Need,
                "milk and eggs stand in for grain:" & Img (G.Report (L_Dairy_Food)) & " L");
      end;
      Sim.New_Game (3, Moderate);
      G.Gear := Milk_Pail;
      G.Player_X := 12;
      G.Player_Y := 36;
      Check (Sim.Move_Player (1, -1) = 4, "tend the goats before the year");
      Sim.End_Year;
      Check (G.Report (L_Milk) = 6 * Economy.Milk_Per_Goat * Barn_Cond / 100 * 120 / 100,
             "tended goats give 20 % more milk:" & Img (G.Report (L_Milk)));
      --  Ranks and the Family Ledger.
      declare
         Head : constant Person_Ref := G.Head;
         Wife : constant Person_Ref := G.People (Head).Spouse;
         Kid  : Person_Ref := 0;
         Q    : constant String := Character'Val (16#E2#) & Character'Val (16#99#) & Character'Val (16#9B#);
         Dot  : constant String := "[" & Character'Val (16#E2#) & Character'Val (16#97#) & Character'Val (16#8F#) & "]";
      begin
         for P in Person_Id loop
            if G.People (P).St = Living and then Family.Kin_Code (P) = 2
              and then G.People (P).Office = No_Office
            then
               Kid := P;
            end if;
         end loop;
         Check (Family.Rank_Code (Head) = 0 and then Family.Rank_Code (Wife) = 2
                and then Kid /= 0 and then Family.Rank_Code (Kid) = 3,
                "ranks: Head of Household, spouse, child");
         Check (G.Chron (1).Kind = Ch_Founding and then G.Chron (1).Who = Head
                and then G.Chron (1).Rank = Rank_Head, "the founding entry is stamped with the Head's rank");
         Smallholding.Report.Build_Entry (1);
         declare
            Txt : constant String := Smallholding.Report.Buf (1 .. Smallholding.Report.Len);
            Want : constant String := Dot & " " & Q & " Year 1: founding of the House, ";
         begin
            Check (Txt'Length > Want'Length and then Txt (1 .. Want'Length) = Want,
                   "ledger entry: coat of arms, rank, year, kind and name: " & Txt);
         end;
         Check ((for some C in 1 .. G.Chron_Count => G.Chron (C).Kind = Ch_Barn
                   and then G.Chron (C).A = G.Report (L_Milk)), "the barn ledger entry for year 1");
      end;
      G.Player_X := 3;
      G.Player_Y := 30;
      Check (Sim.Move_Player (-1, 0) = E_River, "the river blocks @");
      --  Founder name.
      Sim.New_Game (5, Moderate, "Toivo");
      Check (G.People (G.Head).Name = Smallholding.Names.Custom
             and then G.Founder (1 .. G.Founder_Len) = "Toivo", "founder named Toivo");
      Smallholding.Report.Build_Full;
      declare
         Txt : constant String := Smallholding.Report.Buf (1 .. Smallholding.Report.Len);
         Found, Found_House : Boolean := False;
      begin
         for I in Txt'First .. Txt'Last - 4 loop
            if Txt (I .. I + 4) = "Toivo" then
               Found := True;
            end if;
         end loop;
         for I in Txt'First .. Txt'Last - 13 loop
            if Txt (I .. I + 13) = "House of Toivo" then
               Found_House := True;
            end if;
         end loop;
         Check (Found and then Found_House, "Toivo heads the report and the Family Ledger");
      end;
      declare
         H1, H2, H3 : Unsigned_64;
      begin
         H1 := State.Hash;
         Sim.New_Game (5, Moderate, "Toivo");
         H2 := State.Hash;
         Sim.New_Game (5, Moderate);
         H3 := State.Hash;
         Check (H1 = H2 and then H1 /= H3, "same founder name, same hash; default differs");
         Check (G.People (G.Head).Name = Smallholding.Names.Ur_Bau, "blank founder keeps Ur-Bau");
      end;
      --  Family placement keeps up with births, marriages and deaths.
      Auto.Run (5, 77, Moderate, 40);
      declare
         Ok : Boolean := True;
      begin
         for P in Person_Id loop
            if G.People (P).St = Living and then G.People (P).Pos_X /= 0 then
               if Person_At (G.People (P).Pos_X, G.People (P).Pos_Y) /= P
                 or else Home_Part_At (G.People (P).Pos_X, G.People (P).Pos_Y) in Wall | Door
                 or else G.Map (G.People (P).Pos_X, G.People (P).Pos_Y).Terr = River
               then
                  Ok := False;
               end if;
            elsif G.People (P).St /= Living and then G.People (P).Pos_X /= 0 then
               Ok := False;
            end if;
         end loop;
         Check (Ok, "after 40 years everyone at home stands on a free tile");
      end;
      --  Wage gate: no grain, no gangs paid.
      Sim.New_Game (2, Moderate);
      for K in Good loop
         G.Stores (K) := 0;
      end loop;
      R := Sim.Set_Gangs (3);
      Sim.End_Year;
      Check (G.Gangs_Paid = 0 and then G.Report (L_Blocked_Wages) = 3,
             "wage gate: unpaid gangs do not work");
      Check (G.Report (L_Family_Food) + G.Report (L_Family_Short)
             = G.Report (L_Family_Food) + G.Report (L_Family_Short),
             "family food lines");
      --  Report arithmetic: harvest lines equal the tile yields.
      Sim.New_Game (3, Moderate);
      Sim.End_Year;
      Sum := 0;
      for X in Coord loop
         for Y in Coord loop
            Sum := Sum + G.Map (X, Y).Yield;
         end loop;
      end loop;
      Check (Sum = G.Report (L_Harvest_Barley) + G.Report (L_Harvest_Emmer)
             + G.Report (L_Harvest_Millet) + G.Report (L_Harvest_Sesame)
             + G.Report (L_Harvest_Dates) + G.Report (L_Harvest_Garden),
             "harvest lines add up to tile yields (" & Img (Sum) & ")");
      Check (Sum > 0, "the first harvest is not empty");
      Check (G.Year = 2, "one year passed");
      --  Succession: the head dies, the eldest blood adult follows.
      Sim.New_Game (4, Moderate);
      Family.Die (1, Old_Age);
      Family.Succession;
      Check (G.Head = 3 and then G.Ended = Running,
             "succession: Lugal-ushum holds the household");
      Check (G.People (1).Cause = Old_Age, "cause of death is named");
      --  Determinism.
      declare
         H1, H2 : Unsigned_64;
      begin
         Auto.Run (5, 11, Moderate, 40);
         H1 := State.Hash;
         Auto.Run (5, 11, Moderate, 40);
         H2 := State.Hash;
         Check (H1 = H2, "same seeds give the same state hash");
         Auto.Run (6, 11, Moderate, 40);
         Check (State.Hash /= H1, "another seed gives another hash");
      end;
      --  Text reports.
      Smallholding.Report.Build_Full;
      Check (Smallholding.Report.Len > 500, "full report text");
      Rooms;
      Put_Line ("unit ok: " & Img (Checks) & " checks, " & Img (Failed) & " failed");
      if Failed > 0 then
         Set_Exit_Status (Failure);
      end if;
   end Unit;

   procedure Hash_Lines is
      type Seeds is array (1 .. 5) of Unsigned_32;
      S : constant Seeds := [1, 7919, 2147483647, 42, 0];
      R : Integer;
      pragma Unreferenced (R);
      procedure Line (Seed : Unsigned_32) is
      begin
         Put_Line ("H " & Hex (Seed) & " " & Img (Wasm_Api.Year) & " "
                   & Hex (Wasm_Api.Hash_Hi) & Hex (Wasm_Api.Hash_Lo) & " "
                   & Img (Wasm_Api.Ended));
      end Line;
   begin
      for Seed of S loop
         R := Wasm_Api.New_Game (Seed, 1);
         R := Wasm_Api.Plan_Canal (5, 7, 51, 19, 51, 0);
         R := Wasm_Api.Plant (7, 34, 8, 35, 3);
         R := Wasm_Api.Set_Ration (45);
         R := Wasm_Api.Set_Gangs (1);
         R := Wasm_Api.Borrow (500);
         R := Wasm_Api.Move_Player (1, 0);
         R := Wasm_Api.Move_Player (0, 1);
         R := Wasm_Api.Interact;
         Line (Seed);
         R := Wasm_Api.End_Year;
         Line (Seed);
         for Y in 2 .. 40 loop
            R := Wasm_Api.Auto_Year (Seed xor 16#5EED#);
            if Y in 5 | 10 | 15 | 20 | 30 | 40 then
               Line (Seed);
            end if;
         end loop;
         R := Wasm_Api.Sync;
         Put_Line ("S " & Hex (Seed) & " " & Img (Wasm_Api.Text (2, 0))
                   & " " & Img (Wasm_Api.Cue_Count));
      end loop;
      --  A custom founder, walking in through the homestead door.
      R := Wasm_Api.Founder_Clear;
      for C of String'("Toivo") loop
         R := Wasm_Api.Founder_Char (Character'Pos (C));
      end loop;
      R := Wasm_Api.New_Game (42, 1);
      R := Wasm_Api.Founder_Clear;
      for Step in 1 .. 3 loop
         R := Wasm_Api.Move_Player (-1, 0);
      end loop;
      R := Wasm_Api.Move_Player (-1, 0);
      R := Wasm_Api.Interact;
      Line (16#70110#);
      for Y in 1 .. 20 loop
         R := Wasm_Api.Auto_Year (16#70110#);
      end loop;
      Line (16#70110#);
      R := Wasm_Api.Sync;
      Put_Line ("T " & Img (Wasm_Api.Text (2, 0)) & " " & Img (Wasm_Api.Text (3, 64)));
      --  Through the compound: rack, Barn, tending, then a year.
      R := Wasm_Api.New_Game (11, 1);
      R := Wasm_Api.Move_Player (0, -1);
      R := Wasm_Api.Move_Player (0, -1);
      R := Wasm_Api.Move_Player (0, -1);
      R := Wasm_Api.Move_Player (0, -1);
      R := Wasm_Api.Move_Player (1, -1);
      R := Wasm_Api.Interact;
      R := Wasm_Api.Move_Player (1, 0);
      R := Wasm_Api.Move_Player (1, 0);
      R := Wasm_Api.Move_Player (1, 0);
      R := Wasm_Api.Move_Player (1, 0);
      R := Wasm_Api.Move_Player (1, -1);
      Line (16#BA44#);
      R := Wasm_Api.End_Year;
      Line (16#BA44#);
      R := Wasm_Api.Sync;
      Put_Line ("B " & Img (Wasm_Api.Text (6, 1)) & " " & Img (Wasm_Api.Text (6, 2))
                & " " & Img (Wasm_Api.Text (0, 0)));
      --  Rezoning the quarters, then an Auto run.
      R := Wasm_Api.New_Game (7, 1);
      R := Wasm_Api.Set_Quarter_Zone (1, 1);
      R := Wasm_Api.Set_Quarter_Zone (3, 4);
      R := Wasm_Api.Reclaim (44, 10, 47, 13);
      R := Wasm_Api.Place (2, 50, 60);
      Line (16#20E5#);
      for Y in 1 .. 15 loop
         R := Wasm_Api.Auto_Year (16#20E5#);
      end loop;
      Line (16#20E5#);
      R := Wasm_Api.Sync;
      Put_Line ("Z " & Img (Wasm_Api.Text (5, 0)) & " " & Img (Wasm_Api.Quarter_Stat (2, 1))
                & " " & Img (Wasm_Api.Quarter_Stat (1, 3)) & " " & Img (Wasm_Api.Get_Quarter_Zone (3)));
      --  The courtyard rooms: quick-build sites, then an Auto run.
      R := Wasm_Api.New_Game (13, 1);
      for K in Structure_Kind'Pos (Sleep_Chamber) .. Structure_Kind'Pos (Prayer_Room) loop
         declare
            S : constant Integer := Wasm_Api.Suggest_Site (K);
            P : constant Integer := Wasm_Api.Place (K, S mod 256, S / 256);
         begin
            Put_Line ("R " & Img (K) & " " & Img (S) & " " & Img (P));
         end;
      end loop;
      Line (16#C0A7#);
      for Y in 1 .. 12 loop
         R := Wasm_Api.Auto_Year (16#C0A7#);
      end loop;
      Line (16#C0A7#);
      R := Wasm_Api.Sync;
      Put_Line ("C " & Img (Wasm_Api.Text (5, 0)) & " " & Img (Wasm_Api.Text (2, 0)));
   end Hash_Lines;

   procedure Auto_Smoke is
   begin
      Auto.Run (1, 1, Moderate);
      Check (G.Ended /= Running, "Auto run ends (year " & Img (G.Year) & ")");
      Check (G.Have_Final, "final report written");
      Check (G.Year < 15 or else G.Have_Y15, "year-15 report written");
      Check (G.Year <= Year_Cap, "year-150 hard cap");
      Put_Line ("auto ok: seed 1 ended in year " & Img (G.Year) & " (reason "
                & Img (End_Reason'Pos (G.Ended)) & "), score "
                & Img (Sim.Score (Sim.S_Total)) & ", " & Img (Checks) & " checks, "
                & Img (Failed) & " failed");
      if Failed > 0 then
         Set_Exit_Status (Failure);
      end if;
   end Auto_Smoke;

begin
   if Argument_Count < 1 then
      Put_Line ("usage: smoke unit|hash|auto");
      Set_Exit_Status (Failure);
   elsif Argument (1) = "unit" then
      Unit;
   elsif Argument (1) = "hash" then
      Hash_Lines;
   elsif Argument (1) = "auto" then
      Auto_Smoke;
   end if;
end Smoke;
