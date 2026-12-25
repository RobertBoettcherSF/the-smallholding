--  Auto mode: a seeded player that uses only the public game API (Sim)
--  and what a human can see. It can take every player action: canals,
--  gates, regulators, rations, crews, crops, orchards, wells, buildings,
--  offices, credit, waste pits, the Food Dispenser and the @ avatar.
with Interfaces; use Interfaces;
with Smallholding.Types; use Smallholding.Types;

package Smallholding.Auto is

   --  Takes this year's decisions, then ends the year.
   procedure Play_Year (Behaviour : Unsigned_32);

   --  A whole seeded run to the end of the game or Max_Years.
   procedure Run (Seed, Behaviour : Unsigned_32; Diff : Band;
                  Max_Years : Positive := Year_Cap);

end Smallholding.Auto;
