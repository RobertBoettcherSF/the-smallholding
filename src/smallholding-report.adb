with Interfaces; use Interfaces;
with Smallholding.State; use Smallholding.State;
with Smallholding.Names;
with Smallholding.Sim;
with Smallholding.Family;
with Smallholding.Offices;
with Smallholding.Zones;

package body Smallholding.Report is

   procedure Clear is
   begin
      Len := 0;
   end Clear;

   procedure Put (S : String) is
   begin
      for C of S loop
         if Len < Buffer_Size then
            Len := Len + 1;
            Buf (Len) := C;
         end if;
      end loop;
   end Put;

   procedure NL is
   begin
      Put ([1 => Character'Val (10)]);
   end NL;

   procedure Put_Int (V : Integer) is
      S : String (1 .. 12);
      P : Natural := S'Last + 1;
      N : Long_Long_Integer := abs Long_Long_Integer (V);
   begin
      loop
         P := P - 1;
         S (P) := Character'Val (Character'Pos ('0') + Integer (N mod 10));
         N := N / 10;
         exit when N = 0;
      end loop;
      if V < 0 then
         P := P - 1;
         S (P) := '-';
      end if;
      Put (S (P .. S'Last));
   end Put_Int;

   procedure Put_Name (N : Name_Ref) is
   begin
      if N = Names.Custom and then G.Founder_Len > 0 then
         Put (G.Founder (1 .. G.Founder_Len));
      elsif N in Names.Name_Index then
         Put (Names.All_Names (Names.First (N) .. Names.Last (N)));
      else
         Put ("?");
      end if;
   end Put_Name;

   procedure Kv_Value (V : Integer; Unit : String := "") is
   begin
      Put (": ");
      Put_Int (V);
      if Unit'Length > 0 then
         Put (" ");
         Put (Unit);
      end if;
      NL;
   end Kv_Value;

   procedure Kv (Label : String; V : Integer; Unit : String := "") is
   begin
      Put ("  ");
      Put (Label);
      Kv_Value (V, Unit);
   end Kv;

   procedure Put_Label (I : Natural) is
   begin
      if I > Line'Pos (Line'Last) then
         return;
      end if;
      case Line'Val (I) is
         when L_River_Class => Put ("River class (0 drought .. 4 destructive)");
         when L_Intake => Put ("Water admitted at the Head-Gates");
         when L_Delivered => Put ("Water delivered to plots");
         when L_Seepage => Put ("Seepage in canals");
         when L_Spill => Put ("Spill over canal capacity");
         when L_Returned => Put ("Water returned or left at canal tails");
         when L_Well_Water => Put ("Well water lifted");
         when L_Works_Done => Put ("Works completed");
         when L_Blocked_Planning => Put ("Works blocked for lack of planning");
         when L_Blocked_Wages => Put ("Gangs blocked for lack of wages");
         when L_Gangs_Hired => Put ("Gangs wanted");
         when L_Gangs_Paid => Put ("Gangs paid");
         when L_Wage_Barley => Put ("Wages paid in grain (L)");
         when L_Wage_Beer => Put ("Wages paid in beer (L)");
         when L_Wage_Oil => Put ("Wages paid in oil (L)");
         when L_Wage_Wool => Put ("Wages paid in wool (kg)");
         when L_Office_Wages => Put ("Hired officeholders' wages (L)");
         when L_Harvest_Barley => Put ("Harvest: barley (L)");
         when L_Harvest_Emmer => Put ("Harvest: emmer wheat (L)");
         when L_Harvest_Millet => Put ("Harvest: millet (L)");
         when L_Harvest_Sesame => Put ("Harvest: sesame (L)");
         when L_Harvest_Dates => Put ("Harvest: dates (L)");
         when L_Harvest_Garden => Put ("Harvest: shade-garden produce (L)");
         when L_Seed => Put ("Seed sown (L)");
         when L_Family_Food => Put ("Family food eaten (L)");
         when L_Family_Short => Put ("Family food short (L)");
         when L_Brewed => Put ("Beer brewed (L)");
         when L_Oil_Pressed => Put ("Sesame oil pressed (L)");
         when L_Wool_Shorn => Put ("Wool shorn (kg)");
         when L_Storage_Loss => Put ("Storage losses (L)");
         when L_Spoil_Cap => Put ("Spoiled above storage capacity (L)");
         when L_Credit_Taken => Put ("Credit taken (L)");
         when L_Interest => Put ("Interest charged (L)");
         when L_Repaid => Put ("Debt repaid (L)");
         when L_Tribute => Put ("Tribute paid (L)");
         when L_Marriage_Payments => Put ("Marriage payments (L)");
         when L_Loss_Flood_Breach => Put ("Event loss: spring flood breach (L)");
         when L_Loss_Drought => Put ("Event loss: low river or drought (L)");
         when L_Loss_Silt => Put ("Event loss: silt choke (water units)");
         when L_Loss_Locusts => Put ("Event loss: locusts (L)");
         when L_Loss_Dispute => Put ("Event loss: upstream water dispute (water units)");
         when L_Loss_Creditor => Put ("Event loss: creditor call (L)");
         when L_Loss_Raid => Put ("Event loss: raid (L)");
         when L_Loss_Epidemic => Put ("Event loss: epidemic (animals)");
         when L_Loss_Skim => Put ("Event loss: corruption skim (L)");
         when L_Waste_Added => Put ("Waste added to pits");
         when L_Waste_Cleared => Put ("Waste composted");
         when L_Waste_Overflow => Put ("Waste overflowing");
         when L_Births => Put ("Births");
         when L_Marriages => Put ("Marriages");
         when L_Deaths => Put ("Deaths");
         when L_Offices_Unlocked => Put ("Offices unlocked");
         when L_Offices_Empty => Put ("Offices left empty");
         when L_Irrigated_Tiles => Put ("Irrigated tiles (0.01 ha each)");
         when L_Planted_Tiles => Put ("Planted tiles");
         when L_Avg_Salinity => Put ("Average salinity of planted tiles");
         when L_Grain_End => Put ("Grain at year's end (L)");
         when L_Beer_End => Put ("Beer at year's end (L)");
         when L_Debt_End => Put ("Debt at year's end (L)");
         when L_Family_Living => Put ("Family living at home");
         when L_Workers => Put ("Hired workers and foremen");
         when L_Milk => Put ("Milk from the Barn goats (L)");
         when L_Eggs => Put ("Eggs from the Barn poultry");
         when L_Dairy_Food => Put ("Milk and eggs eaten (L of grain saved)");
      end case;
   end Put_Label;

   procedure Annual_Lines is
   begin
      for L in Line loop
         Put ("  ");
         Put_Label (Line'Pos (L));
         Kv_Value (G.Report (L));
      end loop;
   end Annual_Lines;

   procedure Build_Annual is
   begin
      Clear;
      Put ("Annual report, year ");
      Put_Int (if G.Ended = Running then G.Year - 1 else G.Year);
      NL;
      Annual_Lines;
   end Build_Annual;

   procedure Put_Reason (R : End_Reason) is
   begin
      case R is
         when Running => Put ("still running");
         when No_Successor => Put ("no one left who can hold the Head of Household");
         when Starvation => Put ("the household starved for three years running");
         when Debt_Bondage => Put ("debt bondage: the creditors took the holding");
         when Year_Cap_Reached => Put ("the year-150 cap was reached");
         when Retired_As_Hub => Put ("retired as a city-state hub");
      end case;
   end Put_Reason;

   procedure Summary_Block (Title : String; S : Summary) is
   begin
      Put (Title);
      NL;
      Kv ("Year", S.Year);
      Kv ("Family living at home", S.Living);
      Kv ("Irrigated tiles", S.Irrigated);
      Kv ("Planted tiles", S.Planted);
      Kv ("Grain in store", S.Grain, "L");
      Kv ("Debt", S.Debt, "L");
      Kv ("Offices filled", S.Offices_Filled);
      Kv ("Gangs paid", S.Gangs);
      Kv ("Canals and drains finished", S.Canal_Segments);
      Kv ("Average salinity", S.Avg_Salinity);
      Kv ("Generations", S.Generations);
      Kv ("Deaths so far", S.Deaths);
      Kv ("Hub reached in year (0 = not yet)", S.Hub_Year);
      Kv ("Score", S.Score);
   end Summary_Block;

   procedure Build_Summaries is
   begin
      Clear;
      if G.Have_Y15 then
         Summary_Block ("First performance report (year 15)", G.Y15);
      else
         Put ("First performance report: not reached");
         NL;
      end if;
      if G.Have_Final then
         Summary_Block ("Final report", G.Final);
         Put ("  End reason: ");
         Put_Reason (G.Ended);
         NL;
      end if;
   end Build_Summaries;

   procedure Put_Cause (C : Death_Cause) is
   begin
      case C is
         when No_Cause => Put ("-");
         when Old_Age => Put ("old age");
         when Illness => Put ("illness");
         when Earthworks_Injury => Put ("injury at earthworks");
         when Childbirth => Put ("childbirth");
         when Hunger => Put ("hunger");
      end case;
   end Put_Cause;

   procedure Put_Office (O : Office_Kind) is
   begin
      case O is
         when No_Office => Put ("-");
         when Head_Of_Household => Put ("Head of Household");
         when Canal_Overseer => Put ("Canal Overseer (gugallu)");
         when Gang_Foreman => Put ("Gang Foreman (ugula)");
         when Granary_Steward => Put ("Granary Steward");
         when Scribe => Put ("Scribe (dub-sar)");
         when City_Steward => Put ("City Steward");
      end case;
   end Put_Office;

   procedure Put_Chron (K : Chron_Kind) is
   begin
      case K is
         when Ch_Birth => Put ("birth");
         when Ch_Marriage_In => Put ("marriage (in)");
         when Ch_Marriage_Out => Put ("marriage (out)");
         when Ch_Death => Put ("death");
         when Ch_Succession => Put ("succession");
         when Ch_Office => Put ("appointment");
         when Ch_Event => Put ("event");
         when Ch_Hub => Put ("city-state hub");
         when Ch_Unlock => Put ("office unlocked");
         when Ch_End => Put ("end of run");
         when Ch_Left_Office => Put ("left office");
         when Ch_Founding => Put ("founding of the House");
         when Ch_Barn => Put ("barn ledger: milk (L), eggs");
      end case;
   end Put_Chron;

   --  UTF-8 symbols, put byte by byte (the sources stay ASCII and no
   --  String is returned: the wasm build has no secondary stack).
   procedure Put3 (A, B, C : Natural) is
      S : constant String (1 .. 3) :=
        [Character'Val (A), Character'Val (B), Character'Val (C)];
   begin
      Put (S);
   end Put3;

   procedure Put_Coat is
   begin
      Put ("[");
      Put3 (16#E2#, 16#97#, 16#8F#);   --  black dot on the white banner
      Put ("]");
   end Put_Coat;

   procedure Put_Rank (R : Rank_Kind) is
   begin
      case R is
         when Rank_Head => Put3 (16#E2#, 16#99#, 16#9B#);     --  black queen
         when Rank_Officer => Put3 (16#E2#, 16#97#, 16#86#);  --  black diamond
         when Rank_Spouse => Put3 (16#E2#, 16#99#, 16#A5#);   --  heart
         when Rank_Kin => Put3 (16#E2#, 16#80#, 16#A2#);      --  bullet
      end case;
   end Put_Rank;

   procedure Put_Ledger_Entry (C : Positive) is
      E : Chron_Entry renames G.Chron (C);
   begin
      Put_Coat;
      Put (" ");
      Put_Rank (E.Rank);
      Put (" Year ");
      Put_Int (E.Year);
      Put (": ");
      Put_Chron (E.Kind);
      if E.Who /= 0 then
         Put (", ");
         Put_Name (G.People (E.Who).Name);
      end if;
      Put (" (");
      Put_Int (E.A);
      Put (" ");
      Put_Int (E.B);
      Put (")");
   end Put_Ledger_Entry;

   procedure Put_Zone (Z : Zone_Kind) is
   begin
      Put (case Z is
              when Residential_Zone => "Residential",
              when Irrigation_Zone => "Irrigation",
              when Pasture_Zone => "Pasture",
              when Reclamation_Zone => "Reclamation",
              when Reserve_Zone => "Reserve");
   end Put_Zone;

   procedure Put_Quarters is
      S : Zones.Stat_Array;
   begin
      Put ("Quarters (four 42 x 42 zones)");
      NL;
      for Q in Quarter loop
         Zones.Survey (Q, S);
         Put ("  ");
         Put (case Q is
                 when Q_NW => "NW (x 0-41, y 0-41)",
                 when Q_NE => "NE (x 42-83, y 0-41)",
                 when Q_SW => "SW (x 0-41, y 42-83)",
                 when Q_SE => "SE (x 42-83, y 42-83)");
         Put (" ");
         Put_Zone (G.Zones (Q));
         Put (": irrigated ");
         Put_Int (S (Zones.St_Irrigated));
         Put (", planted ");
         Put_Int (S (Zones.St_Planted));
         Put (", plots ");
         Put_Int (S (Zones.St_Plots));
         Put (", buildings ");
         Put_Int (S (Zones.St_Buildings));
         Put (", canal tiles ");
         Put_Int (S (Zones.St_Canal_Tiles));
         Put (", avg salinity ");
         Put_Int (S (Zones.St_Avg_Salt));
         Put ("%, salt flats ");
         Put_Int (S (Zones.St_Salt_Flats));
         Put (", marshes ");
         Put_Int (S (Zones.St_Marshes));
         NL;
      end loop;
   end Put_Quarters;

   procedure Put_Rooms is
      Beds : Natural := 0;
   begin
      for P in Person_Id loop
         if Family.Needs_Chamber (P) then
            Beds := Beds + 1;
         end if;
      end loop;
      Put ("Residential Rooms");
      NL;
      Kv ("Sleep Chambers", Count_Built (Sleep_Chamber));
      Kv ("Beds (two to a chamber)", 2 * Count_Built (Sleep_Chamber));
      Kv ("Grown members needing a bed", Beds);
      Kv ("Everyone rested (1 yes)", (if Family.Rested then 1 else 0));
      Kv ("Sleeping in the Homestead", Family.Homestead_Dwellers);
      Kv ("Shared Dining Hall (food need -10%)", Count_Built (Dining_Hall));
      Kv ("Shared Toilets / Washroom", Count_Built (Washroom));
      Kv ("Illness deaths", Family.Illness_Pct, "%");
      Kv ("Shared Prayer Room (halves morale blows)", Count_Built (Prayer_Room));
      Kv ("Household morale", G.Morale, "%");
   end Put_Rooms;

   procedure Build_Entry (C : Positive) is
   begin
      Clear;
      if C <= G.Chron_Count then
         Put_Ledger_Entry (C);
      end if;
   end Build_Entry;

   procedure Build_Quarters is
   begin
      Clear;
      Put_Quarters;
      Put ("Barn");
      NL;
      Kv ("Milk goats", G.Goats);
      Kv ("Laying ducks and hens", G.Poultry);
      Kv ("Milk in store", G.Stores (Milk), "L");
      Kv ("Eggs in store", G.Stores (Eggs));
      Kv ("Milk last year", G.Report (L_Milk), "L");
      Kv ("Eggs last year", G.Report (L_Eggs));
      Put_Rooms;
   end Build_Quarters;

   procedure Build_Full is
   begin
      Clear;
      Put ("The Smallholding - run report");
      NL;
      Kv ("Game seed", Integer (G.Seed mod 2 ** 31));
      Kv ("Difficulty band (0 soft, 1 moderate, 2 harsh)", Band'Pos (G.Diff));
      Kv ("Year", G.Year);
      Kv ("Actions taken", G.Action_Count);
      Put ("  End reason: ");
      Put_Reason (G.Ended);
      NL;
      Put ("Score");
      NL;
      for I in Sim.Score_Item loop
         Put ("  ");
         case I is
            when Sim.S_Years => Put ("Years survived (x10)");
            when Sim.S_Generations => Put ("Generations (x50)");
            when Sim.S_Hectares => Put ("Irrigated area (20 per ha)");
            when Sim.S_Canals => Put ("Canals by tier");
            when Sim.S_Offices => Put ("Offices established (x40)");
            when Sim.S_Born => Put ("People born (x10)");
            when Sim.S_Married => Put ("Marriages (x10)");
            when Sim.S_Peak_Stores => Put ("Peak grain store (per 100 L)");
            when Sim.S_Debt => Put ("Debt outstanding (per 100 L)");
            when Sim.S_Hub => Put ("City-state hub");
            when Sim.S_Total => Put ("Total");
         end case;
         Kv_Value (Sim.Score (I));
      end loop;
      Put_Quarters;
      Put_Rooms;
      if G.Have_Y15 then
         Summary_Block ("First performance report (year 15)", G.Y15);
      end if;
      if G.Have_Final then
         Summary_Block ("Final report", G.Final);
      end if;
      Put ("Last annual report");
      NL;
      Annual_Lines;
      Put ("Offices");
      NL;
      for O in Real_Office loop
         Put ("  ");
         Put_Office (O);
         Put (": ");
         if not G.Offices (O).Unlocked then
            Put ("locked");
         elsif G.Offices (O).Holder = Vacant then
            Put ("vacant");
         elsif G.Offices (O).Holder = Hired then
            Put ("hired ");
            Put_Name (G.Offices (O).Hired_Name);
            Put (", skill ");
            Put_Int (G.Offices (O).Skill);
            Put (", loyalty ");
            Put_Int (G.Offices (O).Loyalty);
         else
            Put ("family ");
            Put_Name (G.People (G.Offices (O).Who).Name);
         end if;
         Put (", planning ");
         Put_Int (Offices.Planning_Of (O));
         NL;
      end loop;
      Put ("Family Ledger (House of ");
      Put_Name (G.Houses (1).Name);
      Put (", black dot on a white banner)");
      NL;
      for P in Person_Id loop
         declare
            R : Person renames G.People (P);
         begin
            if R.St /= Unused then
               Put ("  ");
               Put_Name (R.Name);
               if R.Female then
                  Put (" (F)");
               else
                  Put (" (M)");
               end if;
               Put (", born ");
               Put_Int (R.Born);
               case R.St is
                  when Dead =>
                     Put (", ancestor, died ");
                     Put_Int (R.Died);
                     Put (" of ");
                     Put_Cause (R.Cause);
                  when Married_Out =>
                     Put (", married out to ");
                     Put_Name (R.Out_Spouse);
                     if R.Out_House /= 0 then
                        Put (" of the House of ");
                        Put_Name (G.Houses (R.Out_House).Name);
                     end if;
                  when others =>
                     Put (", age ");
                     Put_Int (Age (P));
                     Put (", health ");
                     Put_Int (R.Health);
                     Put (", ");
                     Put_Office (R.Office);
                     if Family.Heir_Rank (P) > 0 then
                        Put (", heir #");
                        Put_Int (Family.Heir_Rank (P));
                     end if;
               end case;
               Put (", earned ");
               Put_Int (R.Earned_Life);
               Put (" L, spent ");
               Put_Int (R.Spent_Life);
               Put (" L");
               NL;
            end if;
         end;
      end loop;
      Put ("Chronicle (last entries)");
      NL;
      for C in Integer'Max (1, G.Chron_Count - 120) .. G.Chron_Count loop
         Put ("  ");
         Put_Ledger_Entry (C);
         NL;
      end loop;
   end Build_Full;

end Smallholding.Report;
