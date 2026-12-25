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
         when Homestead | Council_Hall => 3,
         when Granary | Brewery | Sheepfold | Tablet_House | Foremans_Yard
            | Canal_Gatehouse => 2,
         when others => 1);
   function Count_Built (K : Structure_Kind) return Natural;
   function Filled (O : Real_Office) return Boolean is
     (G.Offices (O).Holder /= Vacant);

end Smallholding.State;
