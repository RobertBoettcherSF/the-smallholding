with System.Storage_Elements; use System.Storage_Elements;
with Smallholding.Types; use Smallholding.Types;
with Smallholding.State; use Smallholding.State;
with Smallholding.Sim;
with Smallholding.Auto;
with Smallholding.Family;
with Smallholding.Offices;
with Smallholding.Economy;
with Smallholding.Crops;
with Smallholding.Hydraulics;
with Smallholding.Report;
with Smallholding.Names;
with Smallholding.Zones;

package body Smallholding.Wasm_Api is

   --  View layout (ints):
   Hdr_Len   : constant := 64;
   Tile_W    : constant := 4;
   Seg_W     : constant := 20;
   Str_W     : constant := 10;
   Per_W     : constant := 30;
   House_W   : constant := 4;
   Off_W     : constant := 10;
   Work_W    : constant := 10;
   Chron_W   : constant := 6;
   N_Goods   : constant := Good'Pos (Good'Last) + 1;
   N_Lines   : constant := Line'Pos (Line'Last) + 1;

   O_Hdr    : constant := 0;
   O_Tiles  : constant := O_Hdr + Hdr_Len;
   O_Segs   : constant := O_Tiles + Size * Size * Tile_W;
   O_Strs   : constant := O_Segs + Max_Segs * Seg_W;
   O_People : constant := O_Strs + Max_Structs * Str_W;
   O_Houses : constant := O_People + Max_People * Per_W;
   O_Offs   : constant := O_Houses + Max_Houses * House_W;
   O_Report : constant := O_Offs + 6 * Off_W;
   O_Stores : constant := O_Report + N_Lines;
   O_Works  : constant := O_Stores + N_Goods;
   O_Chron  : constant := O_Works + Max_Works * Work_W;
   O_Score  : constant := O_Chron + Max_Chron * Chron_W;
   Quart_W  : constant := 10;
   O_Quart  : constant := O_Score + 16;
   View_Len : constant := O_Quart + 4 * Quart_W;

   type View_Array is array (0 .. View_Len - 1) of Integer;
   View : View_Array;

   function To_Int (A : System.Address) return Integer is
     (Integer (To_Integer (A) mod 2 ** 31));

   Pend     : String (1 .. 24);
   Pend_Len : Natural := 0;

   function Founder_Clear return Integer is
   begin
      Pend_Len := 0;
      return 0;
   end Founder_Clear;

   function Founder_Char (C : Integer) return Integer is
   begin
      if C in 32 .. 255 and then C /= 127 and then Pend_Len < Pend'Last then
         Pend_Len := Pend_Len + 1;
         Pend (Pend_Len) := Character'Val (C);
      end if;
      return Pend_Len;
   end Founder_Char;

   function New_Game (Seed : Unsigned_32; Band : Integer) return Integer is
   begin
      Sim.New_Game (Seed, (if Band in 0 .. 2 then Types.Band'Val (Band)
                           else Moderate), Pend (1 .. Pend_Len));
      return 0;
   end New_Game;

   function Year return Integer is (G.Year);
   function Ended return Integer is (End_Reason'Pos (G.Ended));
   function Hash_Hi return Unsigned_32 is
     (Unsigned_32 (Shift_Right (State.Hash, 32)));
   function Hash_Lo return Unsigned_32 is
     (Unsigned_32 (State.Hash and 16#FFFF_FFFF#));

   function Tier_Of (T : Integer) return Tier is
     (if T in 1 .. 5 then Tier'Val (T) else No_Canal);

   function Plan_Canal (T, X0, Y0, X1, Y1, Parent : Integer) return Integer is
     (Sim.Plan_Canal (Tier_Of (T), X0, Y0, X1, Y1, Parent));
   function Place (K, X, Y : Integer) return Integer is
     (if K in 1 .. Structure_Kind'Pos (Structure_Kind'Last)
      then Sim.Place (Structure_Kind'Val (K), X, Y) else E_Unknown);
   function Fit (S, W : Integer) return Integer is
     (if W in Work_Kind'Pos (Fit_Inlet_Gate) .. Work_Kind'Pos (Fit_Regulator)
      then Sim.Fit (S, Work_Kind'Val (W)) else E_Unknown);
   function Set_Inlet (S, V : Integer) return Integer is
     (if V in 0 .. 2 then Sim.Set_Inlet (S, Gate_Setting'Val (V)) else E_Unknown);
   function Set_Share (S, P : Integer) return Integer is (Sim.Set_Share (S, P));
   function Set_Regulator (S, M : Integer) return Integer is
     (if M in 0 .. 3 then Sim.Set_Regulator (S, Regulator_Mode'Val (M))
      else E_Unknown);
   function Set_Outlets (S, V : Integer) return Integer is
     (if V in 0 .. 2 then Sim.Set_Outlets (S, Gate_Setting'Val (V)) else E_Unknown);
   function Desilt (S : Integer) return Integer is (Sim.Desilt (S));
   function Repair (S : Integer) return Integer is (Sim.Repair (S));
   function Reclaim (X0, Y0, X1, Y1 : Integer) return Integer is
     (Sim.Reclaim (X0, Y0, X1, Y1));
   function Reclaim_Along (S : Integer) return Integer is (Sim.Reclaim_Along (S));
   function Plant (X0, Y0, X1, Y1, C : Integer) return Integer is
     (if C in 0 .. 5 then Sim.Plant (X0, Y0, X1, Y1, Crop'Val (C)) else E_Unknown);
   function Set_Gangs (N : Integer) return Integer is (Sim.Set_Gangs (N));
   function Set_Ration (L : Integer) return Integer is (Sim.Set_Ration (L));
   function Set_Work_Share (P : Integer) return Integer is (Sim.Set_Work_Share (P));
   function Appoint (O, P : Integer) return Integer is
     (if O in 2 .. 6 then Sim.Appoint (Office_Kind'Val (O), P) else E_Unknown);
   function Dismiss (O : Integer) return Integer is
     (if O in 2 .. 6 then Sim.Dismiss (Office_Kind'Val (O)) else E_Unknown);
   function Borrow (N : Integer) return Integer is (Sim.Borrow (N));
   function Repay (N : Integer) return Integer is (Sim.Repay (N));
   function Cancel_Work (W : Integer) return Integer is (Sim.Cancel_Work (W));
   function Retire return Integer is (Sim.Retire);

   function End_Year return Integer is
   begin
      if G.Ended /= Running then
         return E_Ended;
      end if;
      Sim.End_Year;
      return G.Year;
   end End_Year;

   function Auto_Year (Behaviour : Unsigned_32) return Integer is
   begin
      if G.Ended /= Running then
         return E_Ended;
      end if;
      Auto.Play_Year (Behaviour);
      return G.Year;
   end Auto_Year;

   function Move_Player (DX, DY : Integer) return Integer is
     (Sim.Move_Player (DX, DY));
   function Interact return Integer is (Sim.Interact);
   function Dispense return Integer is (Sim.Dispense);

   function B (V : Boolean) return Integer is (Boolean'Pos (V));

   function Sync return Integer is
      I : Natural;
   begin
      for K in View'Range loop
         View (K) := 0;
      end loop;
      --  Header.
      View (0) := G.Year;
      View (1) := End_Reason'Pos (G.Ended);
      View (2) := G.Hub_Year;
      View (3) := G.Ration;
      View (4) := G.Gangs_Wanted;
      View (5) := G.Gangs_Paid;
      View (6) := G.Work_Share;
      View (7) := G.Debt;
      View (8) := G.Sheep;
      View (9) := G.Oxen;
      View (10) := River_Class'Pos (G.River);
      View (11) := Hydraulics.Stage_Of (G.River);
      View (12) := G.Head;
      View (13) := Offices.Planning_Capacity;
      View (14) := G.Planning_Used;
      View (15) := G.Family_Units;
      View (16) := G.Gang_Units;
      View (17) := G.Field_Units;
      View (18) := G.Irrigated;
      View (19) := G.Planted;
      View (20) := Economy.Credit_Limit;
      View (21) := Economy.Rate;
      View (22) := Family.Food_Need;
      View (23) := Sim.Score (Sim.S_Total);
      View (24) := Offices.Max_Gangs;
      View (25) := Band'Pos (G.Diff);
      View (26) := G.Player_X;
      View (27) := G.Player_Y;
      View (28) := G.Face_X;
      View (29) := G.Face_Y;
      View (30) := G.Last_Act;
      View (31) := G.Last_Amount;
      View (32) := G.Dispensed_Year;
      View (33) := Economy.Gang_Cost (1);
      View (34) := Offices.Hired_Wage;
      View (35) := G.Dispute_Pct;
      View (36) := Sim.Works_Pending;
      View (37) := Economy.Waste_Per_Year;
      View (38) := Family.Living_Count;
      View (39) := G.Seg_Count;
      View (40) := B (G.Have_Y15);
      View (41) := B (G.Have_Final);
      View (42) := G.Chron_Count;
      View (43) := Grain;
      View (44) := G.Max_Gen;
      View (45) := Integer (G.Seed mod 2 ** 31);
      View (46) := G.Action_Count;
      View (47) := Economy.Efficiency (G.Ration);
      View (48) := G.Goats;
      View (49) := G.Poultry;
      View (50) := Gear_Kind'Pos (G.Gear);
      View (51) := G.Tend_Bonus;
      View (52) := Economy.Dairy_Food;
      View (53) := N_Goods;
      View (54) := G.Morale;
      View (55) := B (Family.Rested);
      View (56) := Family.Illness_Pct;
      View (57) := Family.Morale_Drop;
      View (58) := Family.Morale_Lift;
      View (59) := Family.Homestead_Dwellers;
      View (60) := Family.Food_Need;
      --  Tiles: w0 flags, w1 water | need << 16, w2 salinity | seg << 8 |
      --  struct << 16, w3 yield | palm age << 16.
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               I := O_Tiles + (Y * Size + X) * Tile_W;
               View (I) := Terrain'Pos (M.Terr) + 8 * M.Elev
                 + 32 * Tier'Pos (M.Canal) + 256 * B (M.Plot)
                 + 512 * Crop'Pos (M.Crop_Now) + 4096 * B (M.Reclaim)
                 + 8192 * B (M.Crew) + 16384 * B (M.Near_Drain)
                 + 32768 * B (M.Lifted) + 65536 * B (M.Waterlogged)
                 + 131072 * B (M.Flood_Hit) + 262144 * B (M.Sown)
                 + 524288 * B (M.Compost_Bonus)
                 + 1048576 * B (M.Command /= 0)
                 + 2097152 * Home_Part'Pos (Home_Part_At (X, Y))
                 + 16777216 * B (M.Door_Open)
                 + 33554432 * Animal_At (X, Y)
                 + 134217728 * B (M.Track);
               View (I + 1) := Integer'Min (M.Water, 32767)
                 + 65536 * Crops.Need (M.Crop_Now);
               View (I + 2) := M.Salinity + 256 * M.Seg + 65536 * M.Struct;
               View (I + 3) := Integer'Min (M.Yield, 32767)
                 + 65536 * Integer'Min (M.Palm_Age, 255);
            end;
         end loop;
      end loop;
      for S in Seg_Id loop
         declare
            R : Segment renames G.Segs (S);
         begin
            I := O_Segs + (S - 1) * Seg_W;
            View (I) := B (R.Used);
            View (I + 1) := Tier'Pos (R.T);
            View (I + 2) := R.X0;
            View (I + 3) := R.Y0;
            View (I + 4) := R.X1;
            View (I + 5) := R.Y1;
            View (I + 6) := R.Parent;
            View (I + 7) := B (R.Done);
            View (I + 8) := B (R.Inlet_Gated);
            View (I + 9) := Gate_Setting'Pos (R.Inlet);
            View (I + 10) := Distributor_Kind'Pos (R.Dist);
            View (I + 11) := R.Share;
            View (I + 12) := B (R.Has_Reg);
            View (I + 13) := Regulator_Mode'Pos (R.Reg);
            View (I + 14) := Gate_Setting'Pos (R.Outlets);
            View (I + 15) := R.Silt;
            View (I + 16) := R.Embank;
            View (I + 17) := R.Flow_In;
            View (I + 18) := R.Delivered;
            View (I + 19) := R.Head + 4 * B (R.Standing) + 8 * B (R.Claimed);
         end;
      end loop;
      for S in Struct_Id loop
         declare
            R : Structure renames G.Structs (S);
         begin
            I := O_Strs + (S - 1) * Str_W;
            View (I) := B (R.Used);
            View (I + 1) := Structure_Kind'Pos (R.Kind);
            View (I + 2) := R.X;
            View (I + 3) := R.Y;
            View (I + 4) := (if R.Used then Footprint (R.Kind) else 0);
            View (I + 5) := B (R.Done);
            View (I + 6) := R.Condition;
            View (I + 7) := R.Fill;
            View (I + 8) := R.Composted;
            View (I + 9) := (if R.Used then Footprint_H (R.Kind) else 0);
         end;
      end loop;
      for P in Person_Id loop
         declare
            R : Person renames G.People (P);
         begin
            I := O_People + (P - 1) * Per_W;
            View (I) := Person_Status'Pos (R.St);
            if R.St /= Unused then
               View (I + 1) := R.Name;
               View (I + 2) := B (R.Female);
               View (I + 3) := (if R.St = Dead then R.Died - R.Born else Age (P));
               View (I + 4) := R.Health;
               View (I + 5) := Relation'Pos (R.Rel);
               View (I + 6) := B (R.Blood);
               View (I + 7) := R.House;
               View (I + 8) := R.Spouse;
               View (I + 9) := R.Married_Year;
               View (I + 10) := Office_Kind'Pos (R.Office);
               View (I + 11) := Family.Location_Code (P);
               View (I + 12) := Family.Location_Ref (P);
               View (I + 13) := R.Earned_Yr;
               View (I + 14) := R.Earned_Life;
               View (I + 15) := R.Spent_Yr;
               View (I + 16) := R.Spent_Life;
               View (I + 17) := (if R.St = Living then Family.Heir_Rank (P) else 0);
               View (I + 18) := Death_Cause'Pos (R.Cause);
               View (I + 19) := R.Died;
               View (I + 20) := R.Gen;
               View (I + 21) := B (R.Literate);
               View (I + 22) := R.Out_Spouse;
               View (I + 23) := R.Out_House + 65536 * B (P = G.Head);
               if R.St = Living then
                  View (I + 24) := R.Pos_X;
                  View (I + 25) := R.Pos_Y;
                  View (I + 26) := Family.Kin_Code (P);
                  View (I + 27) := R.Father + 1024 * R.Mother;
               end if;
               View (I + 28) := (if R.St = Living then Family.Rank_Code (P) else 3);
            end if;
         end;
      end loop;
      for H in House_Id loop
         I := O_Houses + (H - 1) * House_W;
         View (I) := B (G.Houses (H).Used);
         View (I + 1) := G.Houses (H).Name;
         View (I + 2) := G.Houses (H).Emblem;
         View (I + 3) := G.Houses (H).Founded;
      end loop;
      for O in Real_Office loop
         declare
            R : Office renames G.Offices (O);
         begin
            I := O_Offs + (Office_Kind'Pos (O) - 1) * Off_W;
            View (I) := B (R.Unlocked);
            View (I + 1) := Holder_Kind'Pos (R.Holder);
            View (I + 2) := R.Who;
            View (I + 3) := R.Hired_Name;
            View (I + 4) := B (R.Hired_Female);
            View (I + 5) := Offices.Skill_Of (O);
            View (I + 6) := R.Loyalty;
            View (I + 7) := Offices.Planning_Of (O);
            View (I + 8) := R.Years;
            View (I + 9) := Count_Built (Offices.Building_Of (O));
         end;
      end loop;
      for L in Line loop
         View (O_Report + Line'Pos (L)) := G.Report (L);
      end loop;
      for K in Good loop
         View (O_Stores + Good'Pos (K)) := G.Stores (K);
      end loop;
      for W in Work_Id loop
         declare
            R : Work renames G.Works (W);
         begin
            I := O_Works + (W - 1) * Work_W;
            View (I) := B (R.Used);
            View (I + 1) := Work_Kind'Pos (R.Kind);
            View (I + 2) := R.Ref;
            View (I + 3) := R.Remaining;
            View (I + 4) := R.Total;
            View (I + 5) := R.Plan_Cost;
            View (I + 6) := B (R.Approved);
            View (I + 7) := R.X0 + 256 * R.Y0;
            View (I + 8) := R.X1 + 256 * R.Y1;
         end;
      end loop;
      for C in 1 .. G.Chron_Count loop
         I := O_Chron + (C - 1) * Chron_W;
         View (I) := G.Chron (C).Year;
         View (I + 1) := Chron_Kind'Pos (G.Chron (C).Kind);
         View (I + 2) := G.Chron (C).A;
         View (I + 3) := G.Chron (C).B;
         View (I + 4) := G.Chron (C).Who;
         View (I + 5) := Rank_Kind'Pos (G.Chron (C).Rank);
      end loop;
      for K in Sim.Score_Item loop
         View (O_Score + Sim.Score_Item'Pos (K)) := Sim.Score (K);
      end loop;
      --  Quarters: zone, then the stats in Quarter_Stat order.
      for Q in Quarter loop
         declare
            S : Zones.Stat_Array;
         begin
            Zones.Survey (Q, S);
            I := O_Quart + Quarter'Pos (Q) * Quart_W;
            View (I) := Zone_Kind'Pos (G.Zones (Q));
            for K in Zones.Quarter_Stat loop
               View (I + 1 + Zones.Quarter_Stat'Pos (K)) := S (K);
            end loop;
         end;
      end loop;
      return View_Len;
   end Sync;

   function View_Ptr return Integer is (To_Int (View'Address));

   function Off (Section : Integer) return Integer is
     (case Section is
         when 0 => O_Hdr, when 1 => O_Tiles, when 2 => O_Segs,
         when 3 => O_Strs, when 4 => O_People, when 5 => O_Houses,
         when 6 => O_Offs, when 7 => O_Report, when 8 => O_Stores,
         when 9 => O_Works, when 10 => O_Chron, when 11 => O_Score,
         when 12 => View_Len, when 13 => N_Lines, when 14 => O_Quart,
         when others => -1);

   function Text (Kind, Arg : Integer) return Integer is
   begin
      case Kind is
         when 0 => Report.Build_Annual;
         when 1 => Report.Build_Summaries;
         when 2 => Report.Build_Full;
         when 3 =>
            Report.Clear;
            if Arg in Names.Name_Index or else Arg = Names.Custom then
               Report.Put_Name (Arg);
            end if;
         when 4 =>
            Report.Clear;
            Report.Put_Label (Natural'Max (0, Arg));
         when 5 => Report.Build_Quarters;
         when 6 => Report.Build_Entry (Integer'Max (1, Arg));
         when others =>
            Report.Clear;
      end case;
      return Report.Len;
   end Text;

   function Set_Quarter_Zone (Q, Z : Integer) return Integer is
     (Sim.Set_Quarter_Zone (Q, Z));
   function Get_Quarter_Zone (Q : Integer) return Integer is
     (Sim.Get_Quarter_Zone (Q));
   function Quarter_Stat (Q, S : Integer) return Integer is
     (if Q in 0 .. 3 and then S in 0 .. Zones.Quarter_Stat'Pos (Zones.Quarter_Stat'Last)
      then Zones.Stat (Quarter'Val (Q), Zones.Quarter_Stat'Val (S)) else -1);
   function Suggest_Site (K : Integer) return Integer is
     (if K in Structure_Kind'Pos (Well) .. Structure_Kind'Pos (Structure_Kind'Last)
      then Sim.Suggest_Site (Structure_Kind'Val (K)) else E_Occupied);

   function Quarter_At (X, Y : Integer) return Integer is
     (if X in Coord and then Y in Coord
      then Quarter'Pos (Zones.Quarter_Of (X, Y)) else -1);

   function Text_Ptr return Integer is (To_Int (Report.Buf'Address));

   function Cue_Count return Integer is (G.Cue_Count);
   function Cue_At (I : Integer) return Integer is
     (if I in 1 .. G.Cue_Count then Cue'Pos (G.Cues (I)) else -1);
   function Cue_Clear return Integer is
   begin
      G.Cue_Count := 0;
      return 0;
   end Cue_Clear;

end Smallholding.Wasm_Api;
