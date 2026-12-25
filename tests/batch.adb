--  Multi-seed Auto playtests: run-batch.sh [seeds] [band]. For each seed
--  the Auto steward plays to the end (at most year 150); prints the
--  year-15 first report and the final report, then a short tally.
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Command_Line; use Ada.Command_Line;
with Interfaces; use Interfaces;
with Smallholding.Types; use Smallholding.Types;
with Smallholding.State; use Smallholding.State;
with Smallholding.Auto;

procedure Batch is
   use Smallholding;
   N    : Positive := 10;
   Diff : Band := Moderate;
   Past_15, At_Cap, Hubs : Natural := 0;
   Years : array (1 .. 1000) of Natural := [others => 0];

   function Img (V : Integer) return String is
      S : constant String := Integer'Image (V);
   begin
      return (if V < 0 then S else S (S'First + 1 .. S'Last));
   end Img;

   procedure Show (Label : String; S : Summary) is
   begin
      Put_Line ("  " & Label & ": year " & Img (S.Year) & ", household "
                & Img (S.Living) & ", irrigated " & Img (S.Irrigated)
                & " tiles, grain " & Img (S.Grain) & " L, debt " & Img (S.Debt)
                & " L, offices " & Img (S.Offices_Filled) & "/6, canals "
                & Img (S.Canal_Segments) & ", generations " & Img (S.Generations)
                & ", deaths " & Img (S.Deaths) & ", score " & Img (S.Score));
   end Show;

   function Reason_Text (R : End_Reason) return String is
     (case R is
         when Running => "still running", when No_Successor => "no successor",
         when Starvation => "starvation", when Debt_Bondage => "debt bondage",
         when Year_Cap_Reached => "year-150 cap",
         when Retired_As_Hub => "retired as a hub");
begin
   if Argument_Count >= 1 then
      N := Positive'Min (1000, Positive'Value (Argument (1)));
   end if;
   if Argument_Count >= 2 then
      Diff := Band'Val (Integer'Value (Argument (2)));
   end if;
   Put_Line ("Auto playtests: " & Img (N) & " seeds, band " & Band'Image (Diff));
   for Seed in 1 .. N loop
      Auto.Run (Unsigned_32 (Seed), Unsigned_32 (Seed) xor 16#5EED#, Diff);
      Put_Line ("seed " & Img (Seed) & ": ended in year " & Img (G.Final.Year)
                & " (" & Reason_Text (G.Ended) & ")");
      if G.Have_Y15 then
         Show ("year 15", G.Y15);
         Past_15 := Past_15 + 1;
      else
         Put_Line ("  year 15: not reached");
      end if;
      Show ("final  ", G.Final);
      Put_Line ("  rooms: sleep " & Img (Count_Built (Sleep_Chamber)) & ", dining "
                & Img (Count_Built (Dining_Hall)) & ", washroom " & Img (Count_Built (Washroom))
                & ", prayer " & Img (Count_Built (Prayer_Room)) & "; morale " & Img (G.Morale));
      if G.Ended = Year_Cap_Reached then
         At_Cap := At_Cap + 1;
      end if;
      if G.Hub_Year > 0 then
         Hubs := Hubs + 1;
      end if;
      Years (Seed) := G.Final.Year;
   end loop;
   --  Median end year (insertion sort of the first N).
   for I in 2 .. N loop
      declare
         K : constant Natural := Years (I);
         J : Natural := I - 1;
      begin
         while J >= 1 and then Years (J) > K loop
            Years (J + 1) := Years (J);
            J := J - 1;
         end loop;
         Years (J + 1) := K;
      end;
   end loop;
   Put_Line ("tally: " & Img (Past_15) & "/" & Img (N) & " reached the year-15 report, "
             & Img (At_Cap) & "/" & Img (N) & " reached the year-150 cap, "
             & Img (Hubs) & " became a hub; end years min " & Img (Years (1))
             & ", median " & Img (Years ((N + 1) / 2)) & ", max " & Img (Years (N)));
end Batch;
