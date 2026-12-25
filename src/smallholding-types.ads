--  Shared ranged types, enumerations, constants and the game record.
--  Fixed-size arrays only: no heap, no access types, no tasking.
with Interfaces; use Interfaces;

package Smallholding.Types is
   pragma Pure;

   Size : constant := 84;                    --  84 x 84 tiles of 10 m x 10 m
   subtype Coord is Integer range 0 .. Size - 1;
   subtype Percent is Integer range 0 .. 100;

   Max_Amount : constant := 1_000_000_000;
   subtype Amount is Integer range 0 .. Max_Amount;

   function Sat_Add (A, B : Amount) return Amount is
     (if A > Max_Amount - B then Max_Amount else A + B);
   function Sat_Sub (A, B : Amount) return Amount is
     (if B >= A then 0 else A - B);
   --  A * Num / Den, computed in 64 bits and capped at Max_Amount.
   function Scale (A : Amount; Num : Natural; Den : Positive) return Amount is
     (Amount (Long_Long_Integer'Min
        (Long_Long_Integer (Max_Amount),
         Long_Long_Integer (A) * Long_Long_Integer (Num)
           / Long_Long_Integer (Den))));
   function Clamp (V, Lo, Hi : Integer) return Integer is
     (if V < Lo then Lo elsif V > Hi then Hi else V);

   Max_Segs    : constant := 160;
   Max_Structs : constant := 80;
   Max_People : constant := 400;
   Max_Houses : constant := 160;
   Max_Works   : constant := 120;
   Max_Chron : constant := 1500;
   Max_Cues    : constant := 64;
   Max_Gangs   : constant := 12;
   Gang_Size   : constant := 10;
   Year_Cap    : constant := 150;
   First_Report_Year : constant := 15;

   subtype Seg_Ref is Integer range 0 .. Max_Segs;
   subtype Seg_Id is Seg_Ref range 1 .. Max_Segs;
   subtype Struct_Ref is Integer range 0 .. Max_Structs;
   subtype Struct_Id is Struct_Ref range 1 .. Max_Structs;
   subtype Person_Ref is Integer range 0 .. Max_People;
   subtype Person_Id is Person_Ref range 1 .. Max_People;
   subtype House_Ref is Integer range 0 .. Max_Houses;
   subtype House_Id is House_Ref range 1 .. Max_Houses;
   subtype Work_Ref is Integer range 0 .. Max_Works;
   subtype Work_Id is Work_Ref range 1 .. Max_Works;
   subtype Name_Ref is Integer range 0 .. 64;
   subtype Ration_L is Integer range 20 .. 60;   --  litres of barley a month
   subtype Gang_Count is Integer range 0 .. Max_Gangs;
   subtype Elev_Band is Integer range 0 .. 3;

   type Terrain is (River, Levee, Alluvium, Marsh, Salt_Flat, Steppe);
   type Tier is (No_Canal, Primary, Secondary, Tertiary, Field_Canal, Drain);
   type Crop is (No_Crop, Barley, Emmer, Millet, Sesame, Date_Palm);
   type Gate_Setting is (Shut, Part, Open);
   type Regulator_Mode is (Pass, Raise_Head, Deflect, Drain_Canal);
   type Distributor_Kind is (Proportional, Gated);
   type Structure_Kind is
     (No_Structure, Well, Shaduf, Homestead, Granary, Brewery, Sheepfold,
      Tablet_House, Foremans_Yard, Canal_Gatehouse, Council_Hall,
      Food_Dispenser, Waste_Disposal, Equipment_Room, Barn,
      Sleep_Chamber, Dining_Hall, Washroom, Prayer_Room);
   --  The residential courtyard rooms (closed hulls, south door).
   subtype Courtyard_Room is Structure_Kind range Sleep_Chamber .. Prayer_Room;
   type River_Class is (Drought, Low, Normal, High, Destructive);
   type Band is (Soft, Moderate, Harsh);
   type Good is
     (Barley_Grain, Emmer_Grain, Millet_Grain, Sesame_Seed, Sesame_Oil,
      Wool, Beer, Dates, Garden_Produce, Silver, Milk, Eggs);
   --  Milk in litres, eggs counted; both feed the household (section 9).
   type Person_Status is (Unused, Living, Married_Out, Dead);
   type Death_Cause is
     (No_Cause, Old_Age, Illness, Earthworks_Injury, Childbirth, Hunger);
   type Relation is
     (Founder, Parent_Of_Founder, Spouse_In, Child, Grandchild, Descendant);
   type Office_Kind is
     (No_Office, Head_Of_Household, Canal_Overseer, Gang_Foreman,
      Granary_Steward, Scribe, City_Steward);
   subtype Real_Office is Office_Kind range Head_Of_Household .. City_Steward;
   type Holder_Kind is (Vacant, Family_Member, Hired);
   type Work_Kind is
     (Dig_Segment, Build_Structure, Fit_Inlet_Gate, Fit_Gated_Distributor,
      Fit_Regulator, Desilt, Repair_Embankment, Reclaim_Land);
   type End_Reason is
     (Running, No_Successor, Starvation, Debt_Bondage, Year_Cap_Reached,
      Retired_As_Hub);
   type Event_Kind is
     (Flood_Breach, Drought_Year, Silt_Choke, Locusts, Upstream_Dispute,
      Creditor_Call, Raid, Epidemic);
   --  Sound cues the page may play (sound is off by default).
   type Cue is
     (Cue_Gate, Cue_Water, Cue_Dig, Cue_Harvest, Cue_Year, Cue_Alert,
      Cue_Birth, Cue_Death, Cue_Build, Cue_Step, Cue_Dispense, Cue_Compost);
   type Chron_Kind is
     (Ch_Birth, Ch_Marriage_In, Ch_Marriage_Out, Ch_Death, Ch_Succession,
      Ch_Office, Ch_Event, Ch_Hub, Ch_Unlock, Ch_End, Ch_Left_Office,
      Ch_Founding, Ch_Barn);
   --  Rank on the Family Ledger: Head of Household, officeholder, the
   --  Head's spouse, or heir / child / kin.
   type Rank_Kind is (Rank_Head, Rank_Officer, Rank_Spouse, Rank_Kin);
   --  Gear on the Equipment Room tool rack.
   type Gear_Kind is (Hands_Free, Bronze_Spade, Milk_Pail, Sickle);

   --  Annual report lines (section 12); every event loss has its own line.
   type Line is
     (L_River_Class, L_Intake, L_Delivered, L_Seepage, L_Spill, L_Returned,
      L_Well_Water, L_Works_Done, L_Blocked_Planning, L_Blocked_Wages,
      L_Gangs_Hired, L_Gangs_Paid, L_Wage_Barley, L_Wage_Beer, L_Wage_Oil,
      L_Wage_Wool, L_Office_Wages, L_Harvest_Barley, L_Harvest_Emmer,
      L_Harvest_Millet, L_Harvest_Sesame, L_Harvest_Dates, L_Harvest_Garden,
      L_Seed, L_Family_Food, L_Family_Short, L_Brewed, L_Oil_Pressed,
      L_Wool_Shorn, L_Storage_Loss, L_Spoil_Cap, L_Credit_Taken, L_Interest,
      L_Repaid, L_Tribute, L_Marriage_Payments, L_Loss_Flood_Breach,
      L_Loss_Drought, L_Loss_Silt, L_Loss_Locusts, L_Loss_Dispute,
      L_Loss_Creditor, L_Loss_Raid, L_Loss_Epidemic, L_Loss_Skim,
      L_Waste_Added, L_Waste_Cleared, L_Waste_Overflow, L_Births,
      L_Marriages, L_Deaths, L_Offices_Unlocked, L_Offices_Empty,
      L_Irrigated_Tiles, L_Planted_Tiles, L_Avg_Salinity, L_Grain_End,
      L_Beer_End, L_Debt_End, L_Family_Living, L_Workers,
      L_Milk, L_Eggs, L_Dairy_Food);
   type Report_Array is array (Line) of Integer;

   --  Action error codes (negative results of the public API).
   E_Bounds   : constant := -1;
   E_Shape    : constant := -2;
   E_Occupied : constant := -3;
   E_River    : constant := -4;
   E_Parent   : constant := -5;
   E_Head     : constant := -6;
   E_Full     : constant := -7;
   E_Unknown  : constant := -8;
   E_Locked   : constant := -9;
   E_Person   : constant := -10;
   E_Ended    : constant := -11;
   E_Funds    : constant := -12;
   E_Credit   : constant := -13;
   E_Not_Done : constant := -14;
   E_Adjacent : constant := -15;
   E_Tier     : constant := -16;
   E_Fitted   : constant := -17;
   E_Wall     : constant := -18;   --  a mudbrick wall blocks the way
   E_Zone     : constant := -19;   --  the quarter's zone does not allow it

   --  The tract is zoned in four exact 42 x 42 quarters.
   Half : constant := 42;
   type Quarter is (Q_NW, Q_NE, Q_SW, Q_SE);
   type Zone_Kind is
     (Residential_Zone, Irrigation_Zone, Pasture_Zone, Reclamation_Zone,
      Reserve_Zone);
   type Zone_Array is array (Quarter) of Zone_Kind;
   Default_Zones : constant Zone_Array :=
     [Q_NW => Residential_Zone, Q_NE => Reclamation_Zone,
      Q_SW => Irrigation_Zone, Q_SE => Pasture_Zone];

   type Tile is record
      Terr          : Terrain := Steppe;
      Elev          : Elev_Band := 1;
      Canal         : Tier := No_Canal;
      Seg           : Seg_Ref := 0;
      Struct        : Struct_Ref := 0;
      Plot          : Boolean := False;
      Crop_Now      : Crop := No_Crop;
      Sown          : Boolean := False;
      Palm_Age      : Natural range 0 .. 999 := 0;
      Fallow        : Natural range 0 .. 999 := 0;
      Water         : Natural range 0 .. Max_Amount := 0;
      Salinity      : Percent := 0;
      Reclaim       : Boolean := False;
      Drained_Years : Natural range 0 .. 999 := 0;
      Command       : Seg_Ref := 0;
      Lifted        : Boolean := False;
      Near_Drain    : Boolean := False;
      Waterlogged   : Boolean := False;
      Overdrawn     : Boolean := False;
      Flood_Hit     : Boolean := False;
      Compost_Bonus : Boolean := False;
      Crew          : Boolean := False;
      Yield         : Natural range 0 .. Max_Amount := 0;
      Door_Open     : Boolean := False;   --  a compound door (+ shut, / open)
      Track         : Boolean := False;   --  packed-earth track
   end record;
   type Tile_Grid is array (Coord, Coord) of Tile;   --  (X, Y)

   type Segment is record
      Used        : Boolean := False;
      T           : Tier := No_Canal;
      X0, Y0      : Coord := 0;
      X1, Y1      : Coord := 0;
      Parent      : Seg_Ref := 0;
      Done        : Boolean := False;
      Inlet_Gated : Boolean := False;
      Inlet       : Gate_Setting := Open;
      Dist        : Distributor_Kind := Proportional;
      Share       : Percent := 50;
      Has_Reg     : Boolean := False;
      Reg         : Regulator_Mode := Pass;
      Outlets     : Gate_Setting := Open;
      Silt        : Percent := 0;
      Embank      : Percent := 0;
      Flow_In     : Amount := 0;
      Delivered   : Amount := 0;
      Passed      : Amount := 0;
      Lost        : Amount := 0;
      Head        : Elev_Band := 0;
      Standing    : Boolean := False;
      Claimed     : Boolean := False;
   end record;
   type Seg_Array is array (Seg_Id) of Segment;

   type Structure is record
      Used      : Boolean := False;
      Kind      : Structure_Kind := No_Structure;
      X, Y      : Coord := 0;
      Done      : Boolean := False;
      Condition : Percent := 100;
      Fill      : Percent := 0;      --  waste pit fill level
      Composted : Natural := 0;      --  years of compost spread nearby
   end record;

   --  The walk-in Wohnstallhaus compound: the 5 x 5 homestead (3 x 3
   --  floor), the Equipment Room (3 x 3 floor with the tool rack) sharing
   --  its east wall, and the Barn (5 x 3 floor) sharing the Equipment
   --  Room's east wall. Doors are + shut or / open.
   type Home_Part is
     (Not_Home, Wall, Door, Floor, Equip_Floor, Barn_Floor, Rack, Room_Floor);
   type Struct_Array is array (Struct_Id) of Structure;

   type Person is record
      St           : Person_Status := Unused;
      Name         : Name_Ref := 0;
      Female       : Boolean := False;
      Born         : Integer := 0;
      Died         : Integer := 0;
      Cause        : Death_Cause := No_Cause;
      Rel          : Relation := Child;
      Blood        : Boolean := False;
      Gen          : Natural := 0;
      House        : House_Ref := 0;   --  house of birth
      Out_House    : House_Ref := 0;   --  house married into (married out)
      Spouse       : Person_Ref := 0;
      Out_Spouse   : Name_Ref := 0;    --  spouse name when married out
      Married_Year : Integer := 0;
      Father       : Person_Ref := 0;
      Mother       : Person_Ref := 0;
      Health       : Percent := 90;
      Literate     : Boolean := False;
      Office       : Office_Kind := No_Office;
      Earned_Yr    : Amount := 0;
      Earned_Life  : Amount := 0;
      Spent_Yr     : Amount := 0;
      Spent_Life   : Amount := 0;
      Pos_X, Pos_Y : Natural := 0;     --  where they stand on the map (0 = away)
      Chamber      : Natural := 0;     --  Sleep Chamber structure they sleep in (0 = none)
   end record;
   type People_Array is array (Person_Id) of Person;

   type House is record
      Used    : Boolean := False;
      Name    : Name_Ref := 0;
      Emblem  : Natural range 0 .. 999 := 0;  --  0 = black dot, white banner
      Founded : Integer := 0;
   end record;
   type House_Array is array (House_Id) of House;

   type Office is record
      Unlocked     : Boolean := False;
      Holder       : Holder_Kind := Vacant;
      Who          : Person_Ref := 0;
      Hired_Name   : Name_Ref := 0;
      Hired_Female : Boolean := False;
      Skill        : Percent := 0;
      Loyalty      : Percent := 0;
      Years        : Natural := 0;
   end record;
   type Office_Array is array (Real_Office) of Office;

   type Work is record
      Used      : Boolean := False;
      Kind      : Work_Kind := Dig_Segment;
      Ref       : Natural := 0;
      X0, Y0    : Coord := 0;
      X1, Y1    : Coord := 0;
      Remaining : Natural := 0;
      Total     : Natural := 0;
      Plan_Cost : Natural := 0;
      Approved  : Boolean := False;
   end record;
   type Work_Array is array (Work_Id) of Work;

   type Chron_Entry is record
      Year : Integer := 0;
      Kind : Chron_Kind := Ch_Event;
      A, B : Integer := 0;
      Who  : Integer := 0;            --  the person the entry is about
      Rank : Rank_Kind := Rank_Kin;   --  their rank when it was written
   end record;
   type Chron_Array is array (1 .. Max_Chron) of Chron_Entry;
   type Cue_Array is array (1 .. Max_Cues) of Cue;
   type Store_Array is array (Good) of Amount;

   type Summary is record
      Year, Living, Irrigated, Planted, Grain, Debt, Offices_Filled,
      Gangs, Canal_Segments, Avg_Salinity, Score, Hub_Year,
      Generations, Deaths : Integer := 0;
   end record;

   type Game is record
      Seed         : Unsigned_32 := 1;
      Rng          : Unsigned_32 := 1;
      Diff         : Band := Moderate;
      Year         : Integer := 1;
      Ended        : End_Reason := Running;
      Hub_Year     : Integer := 0;
      Map          : Tile_Grid;
      Segs         : Seg_Array;
      Seg_Count    : Seg_Ref := 0;
      Structs      : Struct_Array;
      People       : People_Array;
      Houses       : House_Array;
      Offices      : Office_Array;
      Works        : Work_Array;
      Stores       : Store_Array := [others => 0];
      Debt         : Amount := 0;
      Ever_Debt    : Boolean := False;
      Ever_Gangs   : Boolean := False;
      Ever_Tribute : Boolean := False;
      Debt_Strikes : Natural := 0;
      Seed_Kept    : Amount := 0;   --  seed corn set aside at harvest
      Sheep        : Natural := 0;
      Oxen         : Natural := 0;
      River        : River_Class := Normal;
      Dispute_Pct  : Percent := 0;
      Head         : Person_Ref := 0;
      Ration       : Ration_L := 40;
      Gangs_Wanted : Gang_Count := 0;
      Gangs_Paid   : Gang_Count := 0;
      Work_Share   : Percent := 30;
      Report       : Report_Array := [others => 0];
      Starve_Years : Natural := 0;
      Peak_Grain   : Amount := 0;
      Born_Count   : Natural := 0;
      Married_Count : Natural := 0;
      Death_Count  : Natural := 0;
      Max_Gen      : Natural := 0;
      Y15          : Summary;
      Final        : Summary;
      Have_Y15     : Boolean := False;
      Have_Final   : Boolean := False;
      Chron        : Chron_Array;
      Chron_Count  : Natural := 0;
      Cues         : Cue_Array := [others => Cue_Year];
      Cue_Count    : Natural := 0;
      Action_Count : Natural := 0;
      Action_Hash  : Unsigned_64 := 0;
      Planning_Cap  : Natural := 0;
      Planning_Used : Natural := 0;
      Family_Units : Natural := 0;
      Gang_Units   : Natural := 0;
      Works_Units  : Natural := 0;
      Field_Units  : Natural := 0;
      Planted      : Natural := 0;
      Irrigated    : Natural := 0;
      Admitted     : Amount := 0;
      Delivered    : Amount := 0;
      Seeped       : Amount := 0;
      Spilled      : Amount := 0;
      Returned     : Amount := 0;
      Tail         : Amount := 0;
      Shaduf_Ops   : Natural := 0;
      Short_Pct    : Percent := 0;
      Epidemic_Now : Boolean := False;
      Oil_Short    : Boolean := False;
      --  Free-roaming player avatar on the 84 x 84 grid (roguelike view).
      Player_X     : Coord := 8;
      Player_Y     : Coord := 40;
      Last_Act     : Integer := 0;   --  last interact result code
      Last_Amount  : Integer := 0;   --  litres or fill points it moved
      Face_X       : Integer range -1 .. 1 := 1;
      Face_Y       : Integer range -1 .. 1 := 0;
      Dispensed_Year : Integer := 0;
      Founder      : String (1 .. 24) := [others => ' '];   --  custom founder name
      Founder_Len  : Natural := 0;                           --  0 = the Sumerian default
      Goats        : Natural := 0;           --  milk goats in the Barn
      Poultry      : Natural := 0;           --  laying ducks and hens in the Barn
      Gear         : Gear_Kind := Hands_Free; --  what the @ carries
      Tend_Bonus   : Natural := 0;           --  barn tended this year (per cent)
      Morale       : Natural range 0 .. 100 := 70;   --  household and worker morale
      Zones        : Zone_Array := Default_Zones;            --  zone of each quarter
   end record;

end Smallholding.Types;
