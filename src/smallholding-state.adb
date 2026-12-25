package body Smallholding.State is

   procedure Reset (Seed : Unsigned_32; Diff : Band) is
   begin
      G.Seed := Seed;
      G.Rng := Seed xor 16#9E37_79B9#;
      if G.Rng = 0 then
         G.Rng := 16#2545_F491#;
      end if;
      G.Diff := Diff;
      G.Year := 1;
      G.Ended := Running;
      G.Hub_Year := 0;
      for X in Coord loop
         for Y in Coord loop
            G.Map (X, Y) := (others => <>);
         end loop;
      end loop;
      for S in Seg_Id loop
         G.Segs (S) := (others => <>);
      end loop;
      G.Seg_Count := 0;
      for S in Struct_Id loop
         G.Structs (S) := (others => <>);
      end loop;
      for P in Person_Id loop
         G.People (P) := (others => <>);
      end loop;
      for H in House_Id loop
         G.Houses (H) := (others => <>);
      end loop;
      for O in Real_Office loop
         G.Offices (O) := (others => <>);
      end loop;
      for W in Work_Id loop
         G.Works (W) := (others => <>);
      end loop;
      for K in Good loop
         G.Stores (K) := 0;
      end loop;
      G.Debt := 0;
      G.Ever_Debt := False;
      G.Ever_Gangs := False;
      G.Ever_Tribute := False;
      G.Debt_Strikes := 0;
      G.Seed_Kept := 0;
      G.Sheep := 0;
      G.Oxen := 0;
      G.River := Normal;
      G.Dispute_Pct := 0;
      G.Head := 0;
      G.Ration := 40;
      G.Gangs_Wanted := 0;
      G.Gangs_Paid := 0;
      G.Work_Share := 30;
      for L in Line loop
         G.Report (L) := 0;
      end loop;
      G.Starve_Years := 0;
      G.Peak_Grain := 0;
      G.Born_Count := 0;
      G.Married_Count := 0;
      G.Death_Count := 0;
      G.Max_Gen := 0;
      G.Y15 := (others => 0);
      G.Final := (others => 0);
      G.Have_Y15 := False;
      G.Have_Final := False;
      for C in 1 .. Max_Chron loop
         G.Chron (C) := (others => <>);
      end loop;
      G.Chron_Count := 0;
      G.Cue_Count := 0;
      G.Action_Count := 0;
      G.Action_Hash := 0;
      G.Planning_Cap := 0;
      G.Planning_Used := 0;
      G.Family_Units := 0;
      G.Gang_Units := 0;
      G.Works_Units := 0;
      G.Field_Units := 0;
      G.Planted := 0;
      G.Irrigated := 0;
      G.Admitted := 0;
      G.Delivered := 0;
      G.Seeped := 0;
      G.Spilled := 0;
      G.Returned := 0;
      G.Tail := 0;
      G.Shaduf_Ops := 0;
      G.Short_Pct := 0;
      G.Epidemic_Now := False;
      G.Oil_Short := False;
      G.Player_X := 8;
      G.Player_Y := 40;
      G.Last_Act := 0;
      G.Last_Amount := 0;
      G.Face_X := 1;
      G.Face_Y := 0;
      G.Dispensed_Year := 0;
      for K in 1 .. 4 loop
         G.Rng := G.Rng xor Shift_Left (G.Rng, 13);
         G.Rng := G.Rng xor Shift_Right (G.Rng, 17);
         G.Rng := G.Rng xor Shift_Left (G.Rng, 5);
      end loop;
   end Reset;

   function Random (N : Positive) return Natural is
      X : Unsigned_32 := G.Rng;
   begin
      X := X xor Shift_Left (X, 13);
      X := X xor Shift_Right (X, 17);
      X := X xor Shift_Left (X, 5);
      G.Rng := X;
      return Natural (X mod Unsigned_32 (N));
   end Random;

   function Chance (Pct : Natural) return Boolean is
     (Random (100) < Pct);

   function Chance_Mille (Per_Mille : Natural) return Boolean is
     (Random (1000) < Per_Mille);

   procedure Push_Cue (C : Cue) is
   begin
      if G.Cue_Count < Max_Cues then
         G.Cue_Count := G.Cue_Count + 1;
         G.Cues (G.Cue_Count) := C;
      end if;
   end Push_Cue;

   procedure Chronicle (K : Chron_Kind; A, B : Integer) is
   begin
      if G.Chron_Count < Max_Chron then
         G.Chron_Count := G.Chron_Count + 1;
         G.Chron (G.Chron_Count) := (Year => G.Year, Kind => K, A => A, B => B);
      end if;
   end Chronicle;

   procedure Add_Line (L : Line; V : Integer) is
   begin
      if V > 0 and then G.Report (L) > Integer'Last - V then
         G.Report (L) := Integer'Last;
      else
         G.Report (L) := G.Report (L) + V;
      end if;
   end Add_Line;

   procedure Fold (H : in out Unsigned_64; V : Integer) is
   begin
      H := (H xor Unsigned_64 (Unsigned_32'Mod (V))) * 1_099_511_628_211;
   end Fold;

   function Count_Built (K : Structure_Kind) return Natural is
      N : Natural := 0;
   begin
      for S of G.Structs loop
         if S.Used and then S.Done and then S.Kind = K then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count_Built;

   function Hash return Unsigned_64 is
      H : Unsigned_64 := 14_695_981_039_346_656_037;
   begin
      Fold (H, G.Year);
      Fold (H, End_Reason'Pos (G.Ended));
      Fold (H, Integer (G.Rng mod 2 ** 30));
      Fold (H, River_Class'Pos (G.River));
      Fold (H, G.Seed_Kept);
      for X in Coord loop
         for Y in Coord loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               Fold (H, Terrain'Pos (M.Terr) + 8 * M.Elev
                     + 32 * Tier'Pos (M.Canal) + 256 * Crop'Pos (M.Crop_Now)
                     + 2048 * Boolean'Pos (M.Plot)
                     + 4096 * Boolean'Pos (M.Reclaim));
               Fold (H, M.Seg + 256 * M.Struct);
               Fold (H, M.Water);
               Fold (H, M.Salinity + 128 * M.Palm_Age);
               Fold (H, M.Yield);
            end;
         end loop;
      end loop;
      for S of G.Segs loop
         if S.Used then
            Fold (H, Tier'Pos (S.T) + 8 * S.X0 + 1024 * S.Y0);
            Fold (H, S.X1 + 128 * S.Y1 + 16384 * S.Parent);
            Fold (H, Boolean'Pos (S.Done) + 2 * Gate_Setting'Pos (S.Inlet)
                  + 8 * Regulator_Mode'Pos (S.Reg)
                  + 32 * Boolean'Pos (S.Has_Reg)
                  + 64 * Distributor_Kind'Pos (S.Dist));
            Fold (H, S.Silt + 128 * S.Embank + 16384 * S.Share);
            Fold (H, S.Flow_In);
            Fold (H, S.Delivered);
         end if;
      end loop;
      for S of G.Structs loop
         if S.Used then
            Fold (H, Structure_Kind'Pos (S.Kind) + 16 * S.X + 2048 * S.Y);
            Fold (H, Boolean'Pos (S.Done) + 2 * S.Condition + 256 * S.Fill
                  + 32768 * S.Composted);
         end if;
      end loop;
      for P of G.People loop
         if P.St /= Unused then
            Fold (H, Person_Status'Pos (P.St) + 4 * P.Name + 512 * P.Health);
            Fold (H, P.Born);
            Fold (H, P.Died + 4096 * Death_Cause'Pos (P.Cause));
            Fold (H, P.Spouse + 128 * Office_Kind'Pos (P.Office));
            Fold (H, P.Earned_Life);
            Fold (H, P.Spent_Life);
         end if;
      end loop;
      for O of G.Offices loop
         Fold (H, Boolean'Pos (O.Unlocked) + 2 * Holder_Kind'Pos (O.Holder)
               + 8 * O.Who + 1024 * O.Skill);
      end loop;
      for W of G.Works loop
         if W.Used then
            Fold (H, Work_Kind'Pos (W.Kind) + 16 * W.Ref);
            Fold (H, W.Remaining);
         end if;
      end loop;
      for K in Good loop
         Fold (H, G.Stores (K));
      end loop;
      Fold (H, G.Debt);
      Fold (H, G.Player_X + 128 * G.Player_Y);
      Fold (H, G.Sheep + 65536 * G.Oxen);
      Fold (H, G.Head + 256 * G.Ration + 65536 * G.Gangs_Wanted);
      for L in Line loop
         Fold (H, G.Report (L));
      end loop;
      Fold (H, Integer (G.Action_Hash mod 2 ** 30));
      return H;
   end Hash;

end Smallholding.State;
