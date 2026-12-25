with Smallholding.State; use Smallholding.State;

package body Smallholding.Grid is

   function G_Terrain (X, Y : Coord) return Terrain is (G.Map (X, Y).Terr);

   function Free (X, Y : Coord) return Boolean is
     (G.Map (X, Y).Terr /= River and then G.Map (X, Y).Canal = No_Canal
      and then G.Map (X, Y).Struct = 0);

   procedure Set_Terrain (X, Y : Coord; T : Terrain) is
      M : Tile renames G.Map (X, Y);
      R : constant Natural := Random (10);
   begin
      M.Terr := T;
      M.Elev := Elev_Of (T);
      M.Salinity := (if T = River then 0 else Base_Salt (T) + R);
   end Set_Terrain;

   procedure Pocket (CX, CY, R : Integer; T : Terrain) is
   begin
      for X in CX - R .. CX + R loop
         for Y in CY - R .. CY + R loop
            if In_Map (X, Y) and then G.Map (X, Y).Terr /= River
              and then not In_Start (X, Y)
              and then (X - CX) ** 2 + (Y - CY) ** 2 <= R * R + 1
            then
               Set_Terrain (X, Y, T);
            end if;
         end loop;
      end loop;
   end Pocket;

   procedure Generate is
      Lev : Integer := 6;
      Alu : Integer := 33;
      Mar : Integer := 52;
      Sal : Integer := 70;
      T   : Terrain;
      CX, CY, R : Integer;
   begin
      for Y in Coord loop
         Lev := Clamp (Lev + Random (3) - 1, 5, 7);
         Alu := Clamp (Alu + Random (5) - 2, 28, 38);
         Mar := Clamp (Mar + Random (5) - 2, 46, 58);
         Sal := Clamp (Sal + Random (5) - 2, 64, 76);
         for X in Coord loop
            T := (if X <= 2 then River
                  elsif X <= Lev then Levee
                  elsif X <= Alu then Alluvium
                  elsif X <= Mar then Marsh
                  elsif X <= Sal then Salt_Flat
                  else Steppe);
            if X >= 3 and then In_Start (X, Y) then
               T := (if X <= 6 then Levee else Alluvium);
            end if;
            G.Map (X, Y) := (others => <>);
            Set_Terrain (X, Y, T);
         end loop;
      end loop;
      for K in 1 .. 12 loop
         CX := 22 + Random (14);
         CY := Random (Size);
         R := 1 + Random (3);
         Pocket (CX, CY, R, Marsh);
      end loop;
      for K in 1 .. 10 loop
         CX := 24 + Random (40);
         CY := Random (Size);
         R := 1 + Random (3);
         Pocket (CX, CY, R, Salt_Flat);
      end loop;
      for K in 1 .. 8 loop
         CX := 36 + Random (20);
         CY := Random (Size);
         R := 1 + Random (2);
         Pocket (CX, CY, R, Alluvium);
      end loop;
   end Generate;

end Smallholding.Grid;
