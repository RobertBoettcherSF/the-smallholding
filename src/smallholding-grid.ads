--  The 84 x 84 tract: terrain generation and elevation bands.
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Grid is

   function In_Map (X, Y : Integer) return Boolean is
     (X in Coord and then Y in Coord);
   function Elev_Of (T : Terrain) return Elev_Band is
     (case T is
         when River | Marsh => 0,
         when Alluvium | Salt_Flat => 1,
         when Levee | Steppe => 2);
   function Base_Salt (T : Terrain) return Percent is
     (case T is
         when River => 0, when Levee => 4, when Alluvium => 8,
         when Marsh => 22, when Salt_Flat => 72, when Steppe => 14);

   --  The starting strip beside the levee stays clean of pockets.
   function In_Start (X, Y : Integer) return Boolean is
     (X <= 21 and then Y in 32 .. 52);

   --  Deterministic terrain from the state PRNG: river on the west edge,
   --  levee, alluvium, backswamp marsh, salt flat, steppe to the east.
   procedure Generate;

   procedure Set_Terrain (X, Y : Coord; T : Terrain);

   function G_Terrain (X, Y : Coord) return Terrain;
   function Free (X, Y : Coord) return Boolean;

end Smallholding.Grid;
