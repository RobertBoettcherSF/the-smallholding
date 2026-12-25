with Smallholding.State; use Smallholding.State;
with Smallholding.Hydraulics;
with Smallholding.Economy;
with Smallholding.Family;
with Smallholding.Grid;

package body Smallholding.Events is

   procedure Note (E : Event_Kind; V : Integer) is
   begin
      Chronicle (Ch_Event, Event_Kind'Pos (E), V);
      Push_Cue (Cue_Alert);
   end Note;

   procedure Draw_River is
      R : constant Natural := Random (100);
      T : array (River_Class) of Natural;
      Acc : Natural := 0;
   begin
      case G.Diff is
         when Soft => T := [3, 12, 65, 17, 3];
         when Moderate => T := [6, 18, 52, 18, 6];
         when Harsh => T := [12, 22, 36, 18, 12];
      end case;
      G.River := Normal;
      for C in River_Class loop
         Acc := Acc + T (C);
         if R < Acc then
            G.River := C;
            exit;
         end if;
      end loop;
      G.Dispute_Pct := 0;
      if Chance (Base_Chance (Upstream_Dispute, G.Diff)) then
         G.Dispute_Pct := Protect
           (30, (if Filled (City_Steward) then 50 else 0)
                + (if Filled (Scribe) then 15 else 0));
      end if;
   end Draw_River;

   procedure Flood_Breach_Check is
      Base : constant Natural :=
        (case G.River is when High => 30, when Destructive => 70, when others => 0);
      Gate_Pct : Natural := 0;
      Roots : Natural := 0;
      Emb_Sum, Emb_N : Natural := 0;
      P : Natural;
      X, Y : Coord;
   begin
      if Base = 0 then
         return;
      end if;
      for S of G.Segs loop
         if S.Used and then S.Done and then S.T = Primary and then S.Parent = 0 then
            Roots := Roots + 1;
            Gate_Pct := Gate_Pct
              + (case S.Inlet is when Shut => 25, when Part => 50, when Open => 100);
         end if;
         if S.Used and then S.Done and then S.T in Primary | Secondary then
            Emb_Sum := Emb_Sum + S.Embank;
            Emb_N := Emb_N + 1;
            S.Embank := Integer'Max (0, S.Embank - 10);
         end if;
      end loop;
      if Roots = 0 then
         return;
      end if;
      P := Base * (Gate_Pct / Roots) / 100;
      P := Protect (P, (if Emb_N = 0 then 0 else (Emb_Sum / Emb_N) / 2));
      P := Integer'Max (P, Base * (100 - Max_Protection) / 100 * (Gate_Pct / Roots) / 100);
      if not Chance (P) then
         return;
      end if;
      --  Breach: stores, embankments, buildings and nearby crops suffer.
      declare
         Pct : constant Natural := (if Count_Built (Granary) > 0 then 8 else 15);
         Lost : constant Amount := Economy.Take_Grain (Scale (Grain, Pct, 100));
      begin
         Add_Line (L_Loss_Flood_Breach, Lost);
         Note (Flood_Breach, Lost);
      end;
      for S of G.Structs loop
         if S.Used and then S.Done then
            S.Condition := Integer'Max (0, S.Condition - 25);
         end if;
      end loop;
      for S in 1 .. G.Seg_Count loop
         if G.Segs (S).Used and then G.Segs (S).Done
           and then G.Segs (S).T in Primary | Secondary
         then
            G.Segs (S).Embank := Integer'Max (0, G.Segs (S).Embank - 40);
            for K in 0 .. Hydraulics.Tile_Count (S) - 1 loop
               Hydraulics.Seg_Tile (S, K, X, Y);
               for NX in Integer'Max (0, X - 3) .. Integer'Min (Size - 1, X + 3) loop
                  for NY in Integer'Max (0, Y - 3) .. Integer'Min (Size - 1, Y + 3) loop
                     if Grid.In_Map (NX, NY) and then G.Map (NX, NY).Plot then
                        G.Map (NX, NY).Flood_Hit := True;
                     end if;
                  end loop;
               end loop;
            end loop;
         end if;
      end loop;
   end Flood_Breach_Check;

   procedure Silt_Choke_Roll is
      Pick, N : Natural := 0;
   begin
      if not Chance (Base_Chance (Silt_Choke, G.Diff)) then
         return;
      end if;
      for S of G.Segs loop
         if S.Used and then S.Done and then S.T /= Drain then
            N := N + 1;
         end if;
      end loop;
      if N = 0 then
         return;
      end if;
      Pick := Random (N) + 1;
      N := 0;
      for S of G.Segs loop
         if S.Used and then S.Done and then S.T /= Drain then
            N := N + 1;
            if N = Pick then
               declare
                  Add : constant Natural := (if S.Silt < 15 then 20 else 35);
                  Before : constant Natural := S.Silt;
               begin
                  S.Silt := Integer'Min (100, S.Silt + Add);
                  Add_Line (L_Loss_Silt,
                            Hydraulics.Capacity (S.T) * (S.Silt - Before) / 100);
                  Note (Silt_Choke, S.Silt - Before);
               end;
            end if;
         end if;
      end loop;
   end Silt_Choke_Roll;

   function Locust_Roll (Labour_F : Percent) return Percent is
   begin
      if Chance (Base_Chance (Locusts, G.Diff)) then
         Note (Locusts, 0);
         return (if Labour_F = 100 then 15 else 25);
      end if;
      return 0;
   end Locust_Roll;

   procedure Post_Harvest (Waste_Overflow : Natural) is
   begin
      --  Creditor call.
      if G.Debt > 0
        and then Chance (Protect (Base_Chance (Creditor_Call, G.Diff),
                                  (if Filled (Scribe) then 50 else 0)))
      then
         declare
            Demand : constant Amount := G.Debt / 2;
            Paid   : constant Amount := Economy.Take_Grain (Demand);
         begin
            G.Debt := G.Debt - Paid;
            Add_Line (L_Repaid, Paid);
            if Paid < Demand then
               declare
                  Sheep_Lost : constant Natural := G.Sheep * 30 / 100;
               begin
                  G.Sheep := G.Sheep - Sheep_Lost;
                  if G.Oxen > 0 then
                     G.Oxen := G.Oxen - 1;
                  end if;
                  G.Debt_Strikes := G.Debt_Strikes + 1;
                  Add_Line (L_Loss_Creditor, Paid + Sheep_Lost * 20 + 200);
               end;
               if G.Debt_Strikes >= 3 and then G.Debt > Economy.Credit_Limit then
                  G.Ended := Debt_Bondage;
                  Chronicle (Ch_End, End_Reason'Pos (Debt_Bondage), 0);
               end if;
            else
               Add_Line (L_Loss_Creditor, Paid);
            end if;
            Note (Creditor_Call, Demand);
         end;
      end if;
      --  Raid.
      if Chance (Base_Chance (Raid, G.Diff)) then
         declare
            Prot : constant Natural :=
              (if Filled (City_Steward) then 40 else 0)
              + (if G.Gangs_Paid >= 2 then 20 else 0)
              + (if Count_Built (Council_Hall) > 0 then 15 else 0);
            Taken : constant Amount :=
              Economy.Take_Grain (Scale (Grain, Protect (15, Prot), 100));
            Sheep_Lost : constant Natural := G.Sheep * Protect (20, Prot) / 100;
         begin
            G.Sheep := G.Sheep - Sheep_Lost;
            Add_Line (L_Loss_Raid, Taken + Sheep_Lost * 20);
            Note (Raid, Taken);
         end;
      end if;
      --  Epidemic: kept waste pits lower the chance, overflow raises it.
      G.Epidemic_Now := False;
      declare
         Pits_Kept : Boolean := False;
         C : Integer := Base_Chance (Epidemic, G.Diff) + Waste_Overflow / 10;
      begin
         for S of G.Structs loop
            if S.Used and then S.Done and then S.Kind = Waste_Disposal
              and then S.Fill < 50
            then
               Pits_Kept := True;
            end if;
         end loop;
         if Pits_Kept then
            C := C - 2;
         end if;
         if Chance (Integer'Max (1, C)) then
            G.Epidemic_Now := True;
            declare
               Lost : constant Natural := G.Sheep / 4;
            begin
               G.Sheep := G.Sheep - Lost;
               Add_Line (L_Loss_Epidemic, Lost);
               Note (Epidemic, Lost);
            end;
         end if;
      end;
      if Waste_Overflow > 0 then
         for P in Person_Id loop
            if Family.At_Home (P) then
               G.People (P).Health :=
                 Clamp (G.People (P).Health - Integer'Min (10, Waste_Overflow / 4), 0, 100);
            end if;
         end loop;
      end if;
   end Post_Harvest;

end Smallholding.Events;
