# The Smallholding

A turn-based family smallholding on the southern Mesopotamian alluvium, played in the browser. You run an 84 × 84 holding beside the river: dig canals, set Head-Gates and regulators, reclaim marsh and salt flat, feed the family and the work gangs, and keep the six offices filled across generations.

**Play:** https://robertboettchersf.github.io/the-smallholding/

## How to play

- **Map:** the Roguelike Terminal View is the default; **V** switches to the isometric view. **M** switches between the holding map and the canal works map.
- **The `@`:** walk with WASD, the arrow keys, hjkl (yubn diagonals) or the on-screen D-pad. **E** or **Space** uses what is underfoot or ahead: the Food Dispenser `F`, a Waste Disposal pit `X`, a Head-Gate `H`, a well `O`.
- **Clay-Tablet Desk:** **O** or **Tab** opens all six offices in one place (Head of Household, Canal Overseer, Gang Foreman, Granary Steward, Scribe, City Steward); **1–6** picks one, **7** or **L** opens the Family Ledger, **Esc** closes it.
- **Zoning:** the 84 × 84 holding is four 42 × 42 quarters: NW Residential (the house, Food Dispenser, Waste Disposal and every other building), NE Reclamation (salt flats and outer flats), SW Irrigation (the primary canal and the irrigated fields) and SE Pasture (outer marsh, drainage and grazing). New buildings, canals and reclaimed plots must suit the quarter's zone (primary canals and drains may cross any quarter). The Office Desk (Head of Household) shows the four quarters in a 2 × 2 grid with their live statistics and lets you change any quarter's zone (Residential, Irrigation, Pasture, Reclamation or Reserve). **Z** or the Zones button shows or hides the quarter lines and labels; Underfoot, Ahead, Inspect and F9 name the quarter.
- **The compound (Wohnstallhaus):** the homestead, the Equipment Room and the Barn share mudbrick walls in the NW quarter. You start on the packed-earth track `:` at the Equipment Room's south door; F and X stand either side of it. Doors `+`/`/` open when bumped or with E and close with E when clear. In the Equipment Room the tool rack `&` hands you the next gear (Hands free, Bronze Spade, Milk Pail, Sickle). In the Barn, milk goats `g` and laying ducks and hens `d` give milk and eggs each year; bump them or press E beside them to tend them (+10 %, +20 % for the goats with the Milk Pail). Milk and eggs feed the household in place of grain and show in the top bar, the Food Dispenser, the Office Desk and F9.
- **Residential courtyard rooms (v0.1.3.1):** four closed-hull rooms you may build only in a Residential quarter, each with its own south door (`+`/`/`, bump or E to open, E to close when clear): the **Sleep Chamber** (3 × 3, bed `=`, two grown members each; the Family Ledger's "Living where" shows "Sleep Chamber #N" and the sleeper rests on the bed on the map; when every grown member has a bed, births and health rise and the homestead is less crowded), the **Shared Dining Hall** (4 × 4, table `π`; the household needs 10 % less food, morale +5), the **Shared Toilets / Washroom** (3 × 3, basin `o`; illness deaths fall to 70 %, 50 % while a Waste Disposal pit is clean) and the **Shared Prayer Room** (3 × 3, shrine `*`; droughts, destructive floods and mourning cut household morale half as much). Morale (top bar) below 40 % slows the crews and lowers births. Build them with the Build tool on a Residential tile or with the quick-build buttons on the Office Desk (Head of Household), which also shows the active bonuses; costs 150–300 L of grain. Underfoot, Ahead and Inspect name each interior; E inside rests, shares a meal, washes up or prays. F9 has a Residential Rooms summary. Auto builds a Washroom, a Dining Hall, Sleep Chambers and a Prayer Room from a clear grain surplus.
- **Family Ledger ranks:** every person carries a rank (♛ Head of Household, ◆ officeholder, ♥ spouse, • heir, child or kin), and every ledger entry is stamped with the House coat of arms and the rank of the person it is about.
- **The homestead:** a walk-in 5 × 5 mudbrick house. Walls `#` block the `@`; bump the door `+` (or press E beside it) to open it `/`, E again closes it. Inside, the wife `w` and the children `c` (gold daughters, cyan sons; other kin `k`) live on the floor `.`. Bump them, face them and press E, or click them with Inspect to see their name, relationship and age.
- **New game:** type a **Founder** name (for example Toivo) beside Seed and Band and press Enter or New holding. Blank keeps the Sumerian founder.
- **Tools:** plan canals, build, reclaim and plant from the side panel by clicking the map.
- **Year:** **Shift+Y** ends the year and shows the annual report. **Shift+A** lets the Auto steward play: it stops for the year-15 report and ends with the final report (year 150 at most).
- **Sound** is off until you press **Shift+S**. **F9** shows diagnostics.

Glyphs: `~` river, `=` primary canal, `-` and `|` smaller canals, `_` drain, `H` Head-Gate, `R` regulator, `G` gate, `O` well, `L` shaduf, `F` Food Dispenser, `X` Waste Disposal, `#` homestead wall, `+`/`/` its door, `w` wife, `c` child, `k` other kin (other buildings by letter), `"` grain, `%` sesame, `T` date palm, `,` marsh, `:` salt flat, `.` steppe, `^` levee.

Areas use Sumerian measures: 1 tile = 100 m², 36 tiles = 1 iku, 18 iku = 1 bur.

## Build and test

All game logic is Plain Ada (Ada 2022) compiled to WebAssembly with AdaWebPack; `docs/app.js` only draws and calls integer exports.

- `./build.sh` builds `docs/smallholding.wasm` and stamps `docs/version.txt`.
- `GNATMAKE=/path/to/gnatmake ./run-tests.sh` builds natively with `-gnat2022 -gnata -gnatwa -gnatwe`, runs the unit and Auto smoke tests, checks that the native and wasm state hashes match line for line, runs a headless page check and the clean-repo check.
- `./run-batch.sh [seeds] [band]` runs multi-seed Auto playtests with year-15 and final reports.

The design is in [DESIGN.md](DESIGN.md). Licence: MIT.
