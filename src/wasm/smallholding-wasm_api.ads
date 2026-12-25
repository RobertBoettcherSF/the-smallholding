--  The integer host interface (wasm exports). The page calls these and
--  reads the flat state view (sh_view_ptr) and the text buffer
--  (sh_text_ptr) out of wasm memory. Native tests call the same code.
with Interfaces; use Interfaces;

package Smallholding.Wasm_Api is

   --  The founder name: clear, then append its bytes one at a time (UTF-8
   --  bytes or ASCII, at most 24); sh_new then starts with that name.
   function Founder_Clear return Integer
     with Export, Convention => C, External_Name => "sh_founder_clear";
   function Founder_Char (C : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_founder_char";
   function New_Game (Seed : Unsigned_32; Band : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_new";
   function Year return Integer
     with Export, Convention => C, External_Name => "sh_year";
   function Ended return Integer
     with Export, Convention => C, External_Name => "sh_ended";
   function Hash_Hi return Unsigned_32
     with Export, Convention => C, External_Name => "sh_hash_hi";
   function Hash_Lo return Unsigned_32
     with Export, Convention => C, External_Name => "sh_hash_lo";

   --  Actions (0 or id, or a negative error code).
   function Plan_Canal (T, X0, Y0, X1, Y1, Parent : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_plan_canal";
   function Place (K, X, Y : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_place";
   function Fit (S, W : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_fit";
   function Set_Inlet (S, V : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_inlet";
   function Set_Share (S, P : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_share";
   function Set_Regulator (S, M : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_regulator";
   function Set_Outlets (S, V : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_outlets";
   function Desilt (S : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_desilt";
   function Repair (S : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_repair";
   function Reclaim (X0, Y0, X1, Y1 : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_reclaim";
   function Reclaim_Along (S : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_reclaim_along";
   function Plant (X0, Y0, X1, Y1, C : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_plant";
   function Set_Gangs (N : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_gangs";
   function Set_Ration (L : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_ration";
   function Set_Work_Share (P : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_set_work_share";
   function Appoint (O, P : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_appoint";
   function Dismiss (O : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_dismiss";
   function Borrow (N : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_borrow";
   function Repay (N : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_repay";
   function Cancel_Work (W : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_cancel_work";
   function Retire return Integer
     with Export, Convention => C, External_Name => "sh_retire";
   function End_Year return Integer
     with Export, Convention => C, External_Name => "sh_end_year";
   function Auto_Year (Behaviour : Unsigned_32) return Integer
     with Export, Convention => C, External_Name => "sh_auto_year";

   --  The @ avatar.
   function Move_Player (DX, DY : Integer) return Integer
     with Export, Convention => C, External_Name => "move_player";
   function Interact return Integer
     with Export, Convention => C, External_Name => "interact";
   function Dispense return Integer
     with Export, Convention => C, External_Name => "sh_dispense";

   --  Zoning: quarter 0 NW, 1 NE, 2 SW, 3 SE; zone 0 Residential,
   --  1 Irrigation, 2 Pasture, 3 Reclamation, 4 Reserve. Stat: 0 tiles,
   --  1 irrigated, 2 planted, 3 plots, 4 buildings, 5 avg salinity,
   --  6 salt flats, 7 marshes, 8 canal tiles.
   function Set_Quarter_Zone (Q, Z : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_zone_set";
   function Get_Quarter_Zone (Q : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_zone_get";
   function Quarter_Stat (Q, S : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_quarter_stat";
   function Quarter_At (X, Y : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_quarter_at";
   --  A free site for a building kind (Build tool quick-build): X + 256 * Y.
   function Suggest_Site (K : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_suggest_site";

   --  Flat state view: Sync fills it; Ptr gives its byte address and
   --  Off (section) the index of each section (see app.js).
   function Sync return Integer
     with Export, Convention => C, External_Name => "sh_sync";
   function View_Ptr return Integer
     with Export, Convention => C, External_Name => "sh_view_ptr";
   function Off (Section : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_off";

   --  Text: 0 annual, 1 summaries, 2 full report; 3 name (Arg = index),
   --  4 report line label (Arg = line), 5 quarter lines, 6 one Family
   --  Ledger entry with coat of arms and rank (Arg = entry, 1-based). Returns the length.
   function Text (Kind, Arg : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_text";
   function Text_Ptr return Integer
     with Export, Convention => C, External_Name => "sh_text_ptr";

   --  Sound cue queue: count, cue at index (1-based), clear.
   function Cue_Count return Integer
     with Export, Convention => C, External_Name => "sh_cue_count";
   function Cue_At (I : Integer) return Integer
     with Export, Convention => C, External_Name => "sh_cue";
   function Cue_Clear return Integer
     with Export, Convention => C, External_Name => "sh_cue_clear";

end Smallholding.Wasm_Api;
