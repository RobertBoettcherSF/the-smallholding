with Smallholding.State; use Smallholding.State;

package body Smallholding.Zones is

   function Get_Quarter_Zone (Q : Quarter) return Zone_Kind is (G.Zones (Q));

   procedure Set_Quarter_Zone (Q : Quarter; Z : Zone_Kind) is
   begin
      G.Zones (Q) := Z;
   end Set_Quarter_Zone;

   function Zone_At (X, Y : Coord) return Zone_Kind is
     (G.Zones (Quarter_Of (X, Y)));

   procedure Survey (Q : Quarter; S : out Stat_Array) is
      X0 : constant Natural := (if Q in Q_NE | Q_SE then Half else 0);
      Y0 : constant Natural := (if Q in Q_SW | Q_SE then Half else 0);
      Land, Salt : Natural := 0;
   begin
      S := [others => 0];
      for X in X0 .. X0 + Half - 1 loop
         for Y in Y0 .. Y0 + Half - 1 loop
            declare
               M : Tile renames G.Map (X, Y);
            begin
               S (St_Tiles) := S (St_Tiles) + 1;
               if M.Terr /= River then
                  Land := Land + 1;
                  Salt := Salt + M.Salinity;
               end if;
               if M.Plot then
                  S (St_Plots) := S (St_Plots) + 1;
                  if M.Crop_Now /= No_Crop then
                     S (St_Planted) := S (St_Planted) + 1;
                     if M.Water > 0 then
                        S (St_Irrigated) := S (St_Irrigated) + 1;
                     end if;
                  end if;
               end if;
               if M.Terr = Salt_Flat then
                  S (St_Salt_Flats) := S (St_Salt_Flats) + 1;
               elsif M.Terr = Marsh then
                  S (St_Marshes) := S (St_Marshes) + 1;
               end if;
               if M.Canal /= No_Canal then
                  S (St_Canal_Tiles) := S (St_Canal_Tiles) + 1;
               end if;
            end;
         end loop;
      end loop;
      S (St_Avg_Salt) := (if Land = 0 then 0 else Salt / Land);
      for R of G.Structs loop
         if R.Used and then Quarter_Of (R.X, R.Y) = Q then
            S (St_Buildings) := S (St_Buildings) + 1;
         end if;
      end loop;
   end Survey;

   function Stat (Q : Quarter; S : Quarter_Stat) return Natural is
      A : Stat_Array;
   begin
      Survey (Q, A);
      return A (S);
   end Stat;

end Smallholding.Zones;
