with Smallholding.State; use Smallholding.State;
with Smallholding.Grid;
with Smallholding.Crops;
with Smallholding.Zones;

package body Smallholding.Hydraulics is

   function Seg_T (S : Seg_Id) return Tier is (G.Segs (S).T);

   function Sign (V : Integer) return Integer is
     (if V > 0 then 1 elsif V < 0 then -1 else 0);

   function Seg_Len (S : Seg_Id) return Positive is
      R : Segment renames G.Segs (S);
   begin
      return Integer'Max (abs (R.X1 - R.X0), abs (R.Y1 - R.Y0)) + 1;
   end Seg_Len;

   procedure Seg_Tile (S : Seg_Id; K : Natural; X, Y : out Coord) is
      R    : Segment renames G.Segs (S);
      Len  : constant Positive := Seg_Len (S);
      Step : constant Natural := K mod Len;
      Lane : constant Natural := K / Len;
      DX   : constant Integer := Sign (R.X1 - R.X0);
      DY   : constant Integer := Sign (R.Y1 - R.Y0);
   begin
      if DY = 0 then
         X := R.X0 + DX * Step;
         Y := R.Y0 + Lane;
      else
         X := R.X0 + Lane;
         Y := R.Y0 + DY * Step;
      end if;
   end Seg_Tile;

   function Adjacent_To_River (X, Y : Coord) return Boolean is
   begin
      for D in 0 .. 3 loop
         declare
            NX : constant Integer := X + (case D is when 0 => -1, when 1 => 1, when others => 0);
            NY : constant Integer := Y + (case D is when 2 => -1, when 3 => 1, when others => 0);
         begin
            if Grid.In_Map (NX, NY) and then G.Map (NX, NY).Terr = River then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Adjacent_To_River;

   function Root_Primaries return Natural is
      N : Natural := 0;
   begin
      for S of G.Segs loop
         if S.Used and then S.T = Primary and then S.Parent = 0 then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Root_Primaries;

   function Check_Segment
     (T : Tier; X0, Y0, X1, Y1 : Integer; Parent : Integer) return Integer
   is
      Len  : Integer;
      W    : Positive;
      Near : Boolean := False;
      Zone_Bad : Boolean := False;
   begin
      if T = No_Canal then
         return E_Tier;
      end if;
      if not (Grid.In_Map (X0, Y0) and then Grid.In_Map (X1, Y1)) then
         return E_Bounds;
      end if;
      if X0 /= X1 and then Y0 /= Y1 then
         return E_Shape;
      end if;
      Len := Integer'Max (abs (X1 - X0), abs (Y1 - Y0)) + 1;
      if Len < 2 or else Len > 40 then
         return E_Shape;
      end if;
      if G.Seg_Count = Max_Segs then
         return E_Full;
      end if;
      W := Width (T);
      for K in 0 .. Len * W - 1 loop
         declare
            Step : constant Natural := K mod Len;
            Lane : constant Natural := K / Len;
            X : constant Integer :=
              (if Y0 = Y1 and then X0 /= X1 then X0 + Sign (X1 - X0) * Step
               else X0 + Lane);
            Y : constant Integer :=
              (if Y0 = Y1 and then X0 /= X1 then Y0 + Lane
               else Y0 + Sign (Y1 - Y0) * Step);
         begin
            if not Grid.In_Map (X, Y) then
               return E_Bounds;
            end if;
            if G.Map (X, Y).Terr = River then
               return E_River;
            end if;
            if G.Map (X, Y).Canal /= No_Canal or else G.Map (X, Y).Struct /= 0
            then
               return E_Occupied;
            end if;
            if not Zones.Allows_Canal (T, Zones.Zone_At (X, Y)) then
               Zone_Bad := True;
            end if;
         end;
      end loop;
      if Zone_Bad then
         return E_Zone;
      end if;
      if T = Drain then
         return (if Parent = 0 then 0 else E_Parent);
      end if;
      if Parent = 0 then
         if T /= Primary then
            return E_Parent;
         end if;
         if not Adjacent_To_River (X0, Y0) then
            return E_Head;
         end if;
         if Root_Primaries >= 3 then
            return E_Full;
         end if;
         return 0;
      end if;
      if Parent not in Seg_Id or else not G.Segs (Parent).Used
        or else G.Segs (Parent).T = Drain
      then
         return E_Parent;
      end if;
      if Tier'Pos (T) < Tier'Pos (G.Segs (Parent).T) then
         return E_Tier;
      end if;
      for K in 0 .. Tile_Count (Parent) - 1 loop
         declare
            PX, PY : Coord;
         begin
            Seg_Tile (Parent, K, PX, PY);
            if abs (PX - X0) + abs (PY - Y0) = 1 then
               Near := True;
            end if;
         end;
      end loop;
      return (if Near then 0 else E_Adjacent);
   end Check_Segment;

   procedure Add_Segment
     (T : Tier; X0, Y0, X1, Y1 : Coord; Parent : Seg_Ref; Id : out Seg_Ref)
   is
      X, Y : Coord;
   begin
      G.Seg_Count := G.Seg_Count + 1;
      Id := G.Seg_Count;
      G.Segs (Id) := (others => <>);
      G.Segs (Id).Used := True;
      G.Segs (Id).T := T;
      G.Segs (Id).X0 := X0;
      G.Segs (Id).Y0 := Y0;
      G.Segs (Id).X1 := X1;
      G.Segs (Id).Y1 := Y1;
      G.Segs (Id).Parent := Parent;
      --  A root primary starts at the river with its Head-Gate.
      G.Segs (Id).Inlet_Gated := T = Primary and then Parent = 0;
      for K in 0 .. Tile_Count (Id) - 1 loop
         Seg_Tile (Id, K, X, Y);
         G.Map (X, Y).Canal := T;
         G.Map (X, Y).Seg := Id;
         G.Map (X, Y).Plot := False;
         G.Map (X, Y).Crop_Now := No_Crop;
         G.Map (X, Y).Reclaim := False;
      end loop;
   end Add_Segment;

   procedure Complete_Segment (S : Seg_Id) is
   begin
      G.Segs (S).Done := True;
      G.Segs (S).Embank := (if G.Segs (S).T in Primary | Secondary then 100 else 60);
      Push_Cue (Cue_Dig);
   end Complete_Segment;

   function Check_Structure (K : Structure_Kind; X, Y : Integer) return Integer is
      F : constant Positive := Footprint (K);
      FH : constant Positive := Footprint_H (K);
      Beside_Canal : Boolean := False;
      Count : Natural := 0;
   begin
      if K = No_Structure then
         return E_Unknown;
      end if;
      if not (Grid.In_Map (X, Y) and then Grid.In_Map (X + F - 1, Y + FH - 1)) then
         return E_Bounds;
      end if;
      for S of G.Structs loop
         if S.Used and then S.Kind = K then
            Count := Count + 1;
         end if;
      end loop;
      if (K = Homestead and then Count >= 1)
        or else (K in Well | Shaduf | Waste_Disposal | Food_Dispenser
                 and then Count >= 8)
        or else (K in Council_Hall | Equipment_Room | Barn | Dining_Hall
                 | Prayer_Room and then Count >= 1)
        or else (K = Washroom and then Count >= 2)
        or else (K = Sleep_Chamber and then Count >= 8)
        or else (K in Granary | Brewery | Sheepfold and then Count >= 4)
        or else (K in Tablet_House | Foremans_Yard | Canal_Gatehouse
                 and then Count >= 1)
      then
         return E_Full;
      end if;
      for DX in 0 .. F - 1 loop
         for DY in 0 .. FH - 1 loop
            if G.Map (X + DX, Y + DY).Terr = River then
               return E_River;
            end if;
            if not Grid.Free (X + DX, Y + DY) then
               return E_Occupied;
            end if;
            if not Zones.Allows_Structure (K, Zones.Zone_At (X + DX, Y + DY)) then
               return E_Zone;
            end if;
         end loop;
      end loop;
      if K = Shaduf then
         for D in 0 .. 3 loop
            declare
               NX : constant Integer := X + (case D is when 0 => -1, when 1 => 1, when others => 0);
               NY : constant Integer := Y + (case D is when 2 => -1, when 3 => 1, when others => 0);
            begin
               if Grid.In_Map (NX, NY) and then G.Map (NX, NY).Seg /= 0
                 and then G.Map (NX, NY).Canal /= Drain
                 and then G.Segs (G.Map (NX, NY).Seg).Done
               then
                  Beside_Canal := True;
               end if;
            end;
         end loop;
         if not Beside_Canal then
            return E_Adjacent;
         end if;
      end if;
      for S in Struct_Id loop
         if not G.Structs (S).Used then
            return 0;
         end if;
      end loop;
      return E_Full;
   end Check_Structure;

   procedure Add_Structure
     (K : Structure_Kind; X, Y : Coord; Id : out Struct_Ref)
   is
      F : constant Positive := Footprint (K);
   begin
      Id := 0;
      for S in Struct_Id loop
         if not G.Structs (S).Used then
            Id := S;
            exit;
         end if;
      end loop;
      if Id = 0 then
         return;
      end if;
      G.Structs (Id) := (Used => True, Kind => K, X => X, Y => Y,
                         Done => False, Condition => 100, Fill => 0,
                         Composted => 0);
      for DX in 0 .. F - 1 loop
         for DY in 0 .. Footprint_H (K) - 1 loop
            declare
               M : Tile renames G.Map (X + DX, Y + DY);
            begin
               M.Struct := Id;
               M.Plot := False;
               M.Crop_Now := No_Crop;
               M.Reclaim := False;
            end;
         end loop;
      end loop;
   end Add_Structure;

   procedure Complete_Structure (S : Struct_Id) is
   begin
      G.Structs (S).Done := True;
      G.Structs (S).Condition := 100;
      Push_Cue (Cue_Build);
   end Complete_Structure;

   function Done_Drains return Boolean is
   begin
      for S of G.Segs loop
         if S.Used and then S.Done and then S.T = Drain then
            return True;
         end if;
      end loop;
      return False;
   end Done_Drains;

   procedure Mark_Near_Drain is
      X, Y : Coord;
   begin
      for TX in Coord loop
         for TY in Coord loop
            G.Map (TX, TY).Near_Drain := False;
         end loop;
      end loop;
      for S in 1 .. G.Seg_Count loop
         if G.Segs (S).Used and then G.Segs (S).Done
           and then G.Segs (S).T = Drain
         then
            for K in 0 .. Tile_Count (S) - 1 loop
               Seg_Tile (S, K, X, Y);
               for NX in Integer'Max (0, X - 4) .. Integer'Min (Size - 1, X + 4) loop
                  for NY in Integer'Max (0, Y - 4) .. Integer'Min (Size - 1, Y + 4) loop
                     G.Map (NX, NY).Near_Drain := True;
                  end loop;
               end loop;
            end loop;
         end if;
      end loop;
   end Mark_Near_Drain;

   procedure Recompute_Command is
      Best, S : Seg_Ref;
      Best_D, D, Best_T : Integer;
   begin
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               M.Command := 0;
               M.Lifted := False;
               if (M.Plot or else M.Reclaim) and then M.Canal = No_Canal
                 and then M.Struct = 0
               then
                  Best := 0;
                  Best_D := 99;
                  Best_T := 0;
                  for NX in Integer'Max (0, X - 3) .. Integer'Min (Size - 1, X + 3) loop
                     for NY in Integer'Max (0, Y - 3) .. Integer'Min (Size - 1, Y + 3) loop
                        S := G.Map (NX, NY).Seg;
                        if S /= 0 and then G.Segs (S).Done
                          and then G.Segs (S).T /= Drain
                        then
                           D := Integer'Max (abs (NX - X), abs (NY - Y));
                           if D <= Reach (G.Segs (S).T)
                             and then (D < Best_D
                                       or else (D = Best_D
                                                and then Tier'Pos (G.Segs (S).T) > Best_T))
                           then
                              Best := S;
                              Best_D := D;
                              Best_T := Tier'Pos (G.Segs (S).T);
                           end if;
                        end if;
                     end loop;
                  end loop;
                  M.Command := Best;
               end if;
            end;
         end loop;
      end loop;
      --  Operated shaduf lifts let water climb one band onto nearby plots.
      if G.Shaduf_Ops > 0 then
         declare
            Left : Natural := G.Shaduf_Ops;
         begin
            for St of G.Structs loop
               if St.Used and then St.Done and then St.Kind = Shaduf
                 and then Left > 0
               then
                  Left := Left - 1;
                  for NX in Integer'Max (0, St.X - Shaduf_Radius) .. Integer'Min (Size - 1, St.X + Shaduf_Radius) loop
                     for NY in Integer'Max (0, St.Y - Shaduf_Radius) .. Integer'Min (Size - 1, St.Y + Shaduf_Radius) loop
                        G.Map (NX, NY).Lifted := True;
                     end loop;
                  end loop;
               end if;
            end loop;
         end;
      end if;
   end Recompute_Command;

   function Tile_Need (M : Tile) return Natural is
     (if M.Plot and then M.Sown then Crops.Need (M.Crop_Now)
      elsif M.Reclaim and then M.Terr = Salt_Flat then 4
      else 0);

   function Eligible (M : Tile; H : Elev_Band) return Boolean is
     (M.Elev <= H or else (M.Lifted and then M.Elev <= H + 1));

   function Outlet_Pct (S : Gate_Setting) return Natural is
     (case S is when Open => 100, when Part => 50, when Shut => 0);

   procedure Solve_Flow (Cap : Amount) is
      Stage  : constant Elev_Band := Stage_Of (G.River);
      Roots  : Natural := 0;
      Demand : array (Seg_Id) of Amount := [others => 0];
      Given  : array (Seg_Id) of Amount := [others => 0];
      Lift   : array (Seg_Id) of Elev_Band := [others => 0];
      Per    : Amount;
   begin
      G.Admitted := 0;
      G.Delivered := 0;
      G.Seeped := 0;
      G.Spilled := 0;
      G.Returned := 0;
      G.Tail := 0;
      for X in Coord loop
         for Y in Coord loop
            G.Map (X, Y).Water := 0;
            G.Map (X, Y).Waterlogged := False;
            G.Map (X, Y).Overdrawn := False;
         end loop;
      end loop;
      for S in Seg_Id loop
         G.Segs (S).Flow_In := 0;
         G.Segs (S).Delivered := 0;
         G.Segs (S).Passed := 0;
         G.Segs (S).Lost := 0;
         G.Segs (S).Head := 0;
         G.Segs (S).Standing := False;
         if G.Segs (S).Used and then G.Segs (S).Done
           and then G.Segs (S).T = Primary and then G.Segs (S).Parent = 0
         then
            Roots := Roots + 1;
         end if;
      end loop;
      --  Pass 1: heads (water level band) down the tree.
      for S in 1 .. G.Seg_Count loop
         declare
            R : Segment renames G.Segs (S);
         begin
            if R.Used and then R.Done and then R.T /= Drain then
               if R.Parent = 0 then
                  R.Head := Stage;
               elsif G.Segs (R.Parent).Done then
                  R.Head := Lift (R.Parent);
               end if;
               Lift (S) := Integer'Min
                 (3, R.Head + (if R.Has_Reg and then R.Reg = Raise_Head then 1 else 0));
            end if;
         end;
      end loop;
      --  Pass 2: demand of each segment's commanded tiles.
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
               S : constant Seg_Ref := M.Command;
            begin
               if S /= 0 and then Eligible (M, Lift (S)) then
                  Demand (S) := Demand (S)
                    + Tile_Need (M) * Outlet_Pct (G.Segs (S).Outlets) / 100;
               end if;
            end;
         end loop;
      end loop;
      --  Pass 3: flow in index order.
      Per := (if Roots = 0 then 0 else Cap / Roots);
      for S in 1 .. G.Seg_Count loop
         declare
            R : Segment renames G.Segs (S);
            F, C, Seep, Del, Hold : Amount;
            W_Total : Natural := 0;
            Out_Sum : Amount := 0;
         begin
            if R.Used and then R.Done and then R.T /= Drain then
               if R.Parent = 0 then
                  R.Flow_In := (case R.Inlet is
                                   when Open => Per, when Part => Per / 2,
                                   when Shut => 0);
                  G.Admitted := G.Admitted + R.Flow_In;
               end if;
               F := R.Flow_In;
               if R.Has_Reg and then R.Reg = Drain_Canal then
                  G.Returned := G.Returned + F;
               else
                  C := Capacity (R.T) * (100 - R.Silt) / 100;
                  if F > C then
                     G.Spilled := G.Spilled + (F - C);
                     F := C;
                  end if;
                  Seep := Integer'Min (F, Seep_Rate (R.T) * Seg_Len (S));
                  F := F - Seep;
                  R.Lost := Seep;
                  G.Seeped := G.Seeped + Seep;
                  if not (R.Has_Reg and then R.Reg = Deflect) then
                     Del := Integer'Min (F, Demand (S));
                     F := F - Del;
                     R.Delivered := Del;
                  end if;
                  if R.Has_Reg and then R.Reg = Raise_Head then
                     Hold := F / 4;
                     G.Returned := G.Returned + Hold;
                     F := F - Hold;
                  end if;
                  for K in S + 1 .. G.Seg_Count loop
                     if G.Segs (K).Used and then G.Segs (K).Done
                       and then G.Segs (K).Parent = S
                     then
                        W_Total := W_Total
                          + (if R.Dist = Gated then G.Segs (K).Share
                             else Weight (G.Segs (K).T));
                     end if;
                  end loop;
                  if W_Total > 0 then
                     for K in S + 1 .. G.Seg_Count loop
                        if G.Segs (K).Used and then G.Segs (K).Done
                          and then G.Segs (K).Parent = S
                        then
                           declare
                              Wt : constant Natural :=
                                (if R.Dist = Gated then G.Segs (K).Share
                                 else Weight (G.Segs (K).T));
                              Alloc : constant Amount := Scale (F, Wt, W_Total);
                              In_K  : constant Amount :=
                                (if G.Segs (K).Inlet_Gated
                                 then Alloc * Outlet_Pct (G.Segs (K).Inlet) / 100
                                 else Alloc);
                           begin
                              G.Segs (K).Flow_In := In_K;
                              G.Returned := G.Returned + (Alloc - In_K);
                              Out_Sum := Out_Sum + Alloc;
                           end;
                        end if;
                     end loop;
                  end if;
                  R.Passed := Out_Sum;
                  G.Tail := G.Tail + (F - Out_Sum);
                  R.Standing := F - Out_Sum > 0 and then not Done_Drains;
               end if;
            end if;
         end;
      end loop;
      --  Pass 4: field outlets share each segment's delivery by need.
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
               S : constant Seg_Ref := M.Command;
               Want : Natural;
            begin
               if S /= 0 and then Demand (S) > 0 and then Eligible (M, Lift (S)) then
                  Want := Tile_Need (M) * Outlet_Pct (G.Segs (S).Outlets) / 100;
                  M.Water := Scale (G.Segs (S).Delivered, Want, Demand (S));
                  Given (S) := Given (S) + M.Water;
                  if G.Segs (S).Standing then
                     M.Waterlogged := True;
                  end if;
               end if;
            end;
         end loop;
      end loop;
      for S in 1 .. G.Seg_Count loop
         --  Rounding leftovers of the outlet split end at the canal tail.
         G.Tail := G.Tail + (G.Segs (S).Delivered - Given (S));
         G.Segs (S).Delivered := Given (S);
         G.Delivered := G.Delivered + Given (S);
      end loop;
      Add_Line (L_Intake, G.Admitted);
      Add_Line (L_Delivered, G.Delivered);
      Add_Line (L_Seepage, G.Seeped);
      Add_Line (L_Spill, G.Spilled);
      Add_Line (L_Returned, G.Returned + G.Tail);
      if G.Admitted > 0 then
         Push_Cue (Cue_Water);
      end if;
   end Solve_Flow;

   procedure Wells is
      Total : Natural := 0;
   begin
      for St of G.Structs loop
         if St.Used and then St.Done and then St.Kind = Well then
            declare
               Left : Natural := Well_Yield;
               Short : Natural := 0;
            begin
               for NX in Integer'Max (0, St.X - Well_Radius) .. Integer'Min (Size - 1, St.X + Well_Radius) loop
                  for NY in Integer'Max (0, St.Y - Well_Radius) .. Integer'Min (Size - 1, St.Y + Well_Radius) loop
                     declare
                        M : Tile renames G.Map (NX, NY);
                        N : constant Natural := Tile_Need (M);
                        Get : Natural;
                     begin
                        if N > M.Water then
                           Get := Integer'Min (Left, N - M.Water);
                           M.Water := M.Water + Get;
                           Left := Left - Get;
                           Total := Total + Get;
                           Short := Short + (N - M.Water);
                        end if;
                     end;
                  end loop;
               end loop;
               --  Overdrawn: demand beyond the well's yield slowly salts it.
               if Short > 0 then
                  for NX in Integer'Max (0, St.X - Well_Radius) .. Integer'Min (Size - 1, St.X + Well_Radius) loop
                     for NY in Integer'Max (0, St.Y - Well_Radius) .. Integer'Min (Size - 1, St.Y + Well_Radius) loop
                        if G.Map (NX, NY).Plot then
                           G.Map (NX, NY).Overdrawn := True;
                        end if;
                     end loop;
                  end loop;
               end if;
            end;
         end if;
      end loop;
      Add_Line (L_Well_Water, Total);
   end Wells;

   procedure Silt_Year is
      Extra : constant Natural := (if G.River in High | Destructive then 6 else 0);
   begin
      for S of G.Segs loop
         if S.Used and then S.Done and then S.T /= Drain
           and then not (S.Has_Reg and then S.Reg = Drain_Canal)
         then
            S.Silt := Integer'Min (100, S.Silt + Silt_Rate (S.T) + Extra);
         end if;
         if S.Used and then S.Done then
            S.Embank := Integer'Max (0, S.Embank - 3);
         end if;
      end loop;
   end Silt_Year;

end Smallholding.Hydraulics;
