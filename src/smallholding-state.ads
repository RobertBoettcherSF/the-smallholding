--  The one game state, the seeded PRNG, cues, chronicle and state hash.
with Interfaces; use Interfaces;
with Smallholding.Types; use Smallholding.Types;

package Smallholding.State is

   G : Game;

   --  Clears every component explicitly (the wasm build runs no
   --  elaboration code, so nothing may rely on default initialisation).
   procedure Reset (Seed : Unsigned_32; Diff : Band);

   --  Deterministic xorshift32; 0 .. N - 1.
   function Random (N : Positive) return Natural
     with Post => Random'Result < N;
   function Chance (Pct : Natural) return Boolean;          --  per cent
   function Chance_Mille (Per_Mille : Natural) return Boolean;

   procedure Push_Cue (C : Cue);
   procedure Chronicle (K : Chron_Kind; A, B : Integer);
   procedure Add_Line (L : Line; V : Integer);

   procedure Fold (H : in out Unsigned_64; V : Integer);
   function Hash return Unsigned_64;

   function Age (P : Person_Id) return Integer is (G.Year - G.People (P).Born);
   function Grain return Amount is
     (Sat_Add (Sat_Add (G.Stores (Barley_Grain), G.Stores (Emmer_Grain)),
               G.Stores (Millet_Grain)));
   function Footprint (K : Structure_Kind) return Positive is
     (case K is
         when Homestead => 5,
         when Dining_Hall => 4,
         when Sleep_Chamber | Washroom | Prayer_Room => 3,
         when Equipment_Room => 4,
         when Barn => 6,
         when Council_Hall => 3,
         when Granary | Brewery | Sheepfold | Tablet_House | Foremans_Yard
            | Canal_Gatehouse => 2,
         when others => 1);
   --  Footprints are Footprint (width) x Footprint_H (depth) tiles.
   function Footprint_H (K : Structure_Kind) return Positive is
     (if K in Equipment_Room | Barn then 5 else Footprint (K));
   function Count_Built (K : Structure_Kind) return Natural;
   --  Built Sleep Chamber number (1, 2, ..) of a structure, in ledger order.
   function Chamber_No (S : Struct_Ref) return Natural;
   --  Which part of a finished homestead a tile is (Not_Home elsewhere).
   function Home_Part_At (X, Y : Integer) return Home_Part;
   --  The finished homestead (0 if none) and its door tile.
   function Home_Struct return Struct_Ref;
   function Built_Struct (K : Structure_Kind) return Struct_Ref;
   --  Animals standing in the Barn: 0 none, 1 milk goat, 2 poultry. Up to
   --  four goats stand on the north row and four poultry groups (one per
   --  three birds) on the south row; the middle row stays a walkway.
   function Animal_At (X, Y : Integer) return Natural;
   --  Rank on the Family Ledger (head, officeholder, spouse, kin).
   function Rank_Of (P : Person_Ref) return Rank_Kind;
   function Door_X (S : Struct_Id) return Integer is (G.Structs (S).X + 4);
   function Door_Y (S : Struct_Id) return Integer is (G.Structs (S).Y + 2);
   --  The household member standing on a tile (0 if none).
   function Person_At (X, Y : Integer) return Person_Ref;
   function Filled (O : Real_Office) return Boolean is
     (G.Offices (O).Holder /= Vacant);

end Smallholding.State;
