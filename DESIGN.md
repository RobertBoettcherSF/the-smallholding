# The Smallholding

Design document for a turn-based family smallholding simulation in the browser.

**Edition:** Sumerian Socio-Hydraulic Irrigation Edition  
**Status:** v0.1 built (Robert said Go on the 10-step build plan on 2026-12-25). See [section 18](#18-v01-implementation-notes) for what v0.1 decided.  
**Title:** The Smallholding  
**Intended public repo slug:** `the-smallholding`  
**Licence:** MIT  
**Core:** Plain Ada, compiled to WebAssembly; JavaScript only draws the page, wires input, and writes reports.

**Pivot (Robert, 2026-12-25):** The Smallholding moves from its earlier rural setting to a Sumerian irrigation smallholding on the southern Mesopotamian alluvium. The earlier design documents are kept privately and are not part of this repository. The technical baseline (Plain Ada to WASM, GitHub Pages, githack testing, MIT, SPARK-ready contracts, F9, Auto mode, legible end screen) carries over unchanged.

**Locked by Robert on 2026-12-25:**

1. The whole smallholding is an **84 × 84 isometric tile grid**.
2. The canal network and fields are an **isometric tile grid** with a river edge, dug canals, gates and regulators, and reclaimable marshes and salt flats.
3. A **named founding family** (aging, succession) hires labour gangs, foremen and scribes as the canal network grows.
4. **"New screen, new person who holds that office":** every unlocked management screen has an office, held by a core family member or by a hired specialist.
5. **Below the officeholders sit the work crews**, and canal work has its **own separate map screen**.

## How values are marked

Every figure in this document carries one of these marks:

- **[S#]** — a historical or published figure from the private source ledger, entry S#. It seeds balance; it is not automatically the game value.
- **balanced** — a number chosen for this design so the game plays well. It can change after Auto runs.
- **TBD** — not yet set. Listed together in [section 17](#17-balancing-and-open-values). Do not invent a number to fill a TBD.
- **Specified** — a structural rule of this design (a screen, an order of steps, a formula shape) rather than a number.

# 1. What the game is

The Smallholding is a serious, turn-based simulation of one family's irrigated holding on the flat alluvial plain of ancient Sumer. Each turn is one agricultural year. The player runs a named household, digs and maintains a branching canal network from the river, decides where the spring flood goes, plants open grain fields and shaded date-palm gardens, pays hired crews in barley, beer, oil and wool, borrows when the stores run dry, and keeps the soil from turning to salt.

The holding starts as a small irrigated strip beside the river levee and grows, over generations, across marsh and salt flat toward the far edge of an 84 × 84 tract. As it grows it needs more organisation than one household can give: offices appear, each with its own screen and its own officeholder, and work crews work under them. The long arc runs from an isolated family plot toward a small administrative hub.

The game is meant to be thought-provoking about water, labour, debt and the cost of organisation. Drought, flood, silt, salt, locusts, disputes over upstream water, creditors and raids are part of the year.

All art, on-screen wording and the product name are our own. Art direction: an **original isometric painted** alluvial landscape — a brown-green river and its reed-lined levee, pale dusty salt flats, dark marsh, mud-brick homestead, date palms and barley strips, reed boats on the canals — painted for this game, not copied or traced from anyone else's assets.

# 2. Player-facing principles

- **Tooltips** on every crop, structure, office, action, gate setting and annual-report line, so costs, requirements and effects are visible without a manual.
- **No advertisements.**
- **Transparent accounting:** every gain and every loss has its own named line in the annual report. Event losses are never hidden inside living costs or wages.
- **Partial protection:** walls, embankments, guards and offices reduce a loss; nothing cancels an event completely.
- **Auto mode:** a seeded AI that plays whole games and doubles as a balancing and testing tool ([section 15](#15-auto-mode)).
- **F9 diagnostic report**, a version stamp on the page, and the usual language and sound defaults for our browser apps.
- **Legible end screen:** an itemised score, the explicit reason the run ended, and a downloadable report.

# 3. Setting and scale: the 84 × 84 grid

## 3.1 Tile scale

| Quantity | Value | Mark |
|---|---|---|
| Grid size | 84 × 84 tiles = 7,056 tiles | Specified (Robert, 2026-12-25) |
| Tile size | 10 m × 10 m = 100 m² = 0.01 ha | balanced |
| Whole tract | 840 m × 840 m = 70.56 ha | balanced (follows from tile size) |
| Sumerian land unit *iku* | 3,600 m² = 0.36 ha = 36 tiles | [S14] |
| Sumerian land unit *bur* | 6.48 ha = 648 tiles; the tract is about 10.9 *bur* | [S14] |
| Starting holding | about 1–2 ha irrigated strip beside the river levee = 100–200 tiles | balanced |
| Starting family fields | about 1.0 ha under crop in year 1 | balanced |

The tile size is a design choice that makes the tract a believable slice of plain from river levee to backswamp and salt flat, while one tile stays a visible, clickable unit. The *iku* and *bur* are shown in tooltips so the player can read areas in the units the scribes used.

## 3.2 Terrain types

| Terrain | Role in play | Can be changed by |
|---|---|---|
| River channel | Source of water; edge of the map; boats travel on it | Nothing (fixed) |
| River levee | High, well-drained ground beside the river; best soil; site of the homestead and the Head-Gate | Building |
| Fertile alluvial soil | Main farmland once watered | Cultivation, salination |
| Reclaimable marsh / swamp | Wet backswamp; needs drainage and embankments before it can be farmed | Drainage, reclamation |
| Dusty salt flat | Dry, salt-crusted ground; needs leaching with fresh water and drainage | Leaching, drainage |
| Barren steppe | Dry margin away from water; farmable only if a canal reaches it | Canal extension |
| Dug canal (tiers I–IV) | Carries water; tiers I and II also carry boats | Digging, silting, desilting |
| Embankment / dam | Holds or raises water; protects against flood breach | Building, flood damage |
| Drainage ditch | Carries away excess water and flushed salts | Digging, silting |
| Settlement / homestead | Houses, granary, brewery, stores, animal pens | Building |

## 3.3 Map layout (proposed)

- The **river** runs along one edge (west, proposed), with the **levee** beside it.
- **Fertile alluvium** lies on and just behind the levee; the starting strip is here.
- Moving away from the river, the land falls toward **marsh** and then **salt flat**, with **steppe** at the far edge.
- Elevation is stored per tile as a small integer band (river level, levee, alluvium, backswamp), because regulators exist to raise low water to higher inlets [S8]. Number of bands: TBD.

## 3.4 Art direction

Original isometric painted tiles at a fixed diamond size, with separate overlays for water level in canals, gate state (open, part, shut), silt, salt crust, crop stage and crew markers. Officeholders and crews are small painted figures. No copied assets, no traced maps; the canal schematic in the sources informs the *logic* of the network, not its look.

## 3.5 Wells, water-lifts and building footprints

Every structure anchors at a top-left tile `(X, Y)` on the 84 × 84 grid with a fixed collision footprint so buildings never overlap and canals route cleanly around them (balanced / Specified 2026-12-25):

| Structure | Footprint | Role in play | Trade-off / upkeep |
|---|---|---|---|
| **Brick-lined well** | 1 × 1 | Taps groundwater directly, independent of river flow; keeps the household and a small radius (2–3 tiles, balanced) of adjacent garden/orchard tiles alive in a low-river drought | Slowly raises local salinity if overdrawn without drainage |
| **Shaduf water-lift** | 1 × 1 (beside a canal) | Uses household or crew labour to lift water from a low-level canal onto higher levee tiles before a downstream regulator is built | Consumes 1 worker's labour per lift |
| **Courtyard Homestead** | 3 × 3 | Houses the founding family; anchors the Head of Household office | Mudbrick repair after heavy floods |
| **Vaulted Granary** | 2 × 2 | Sets hard grain storage cap and cuts spoilage/theft; contributes to unlocking Granary Steward | Mudbrick repair; flood breach spoils stored grain |
| **Brewery Yard** | 2 × 2 | Sets seasonal beer-brewing throughput for worker wages | Needs barley/wheat and water |
| **Sheepfold & Ox Byre** | 2 × 2 | Caps herd size for wool (2 kg/yr worker rations) and oxen (ploughing & heavy earthworks) | Needs fodder in bad years |
| **Office Buildings** (Scribe's Tablet House, Foreman's Yard, Canal Gatehouse, Council Hall) | 2 × 2 (3 × 3 for Council/Temple Hall) | Physically unlock their management screen and officeholder slot on the map; can house their assigned officeholder | Mudbrick maintenance after heavy floods |

# 4. The hydraulic network

The network follows the structure of a traditional canal-irrigation system as described from ethnographic and engineering sources [S5][S6][S7][S8].

## 4.1 Structures and their terms

| Structure | Where it sits | What it does in the sources | Game behaviour |
|---|---|---|---|
| **Head-Gate** (intake and barrage) | On the river edge, at the head of the primary canal | Water is distributed beyond the head-gate by canals of differing size [S5] | Sets how much river water enters the holding; can be shut against a destructive flood or opened wide in a low year |
| **Primary Canal (I)** | From the Head-Gate into the tract | Largest canal; feeds the secondary canals [S5] | Highest capacity; boat corridor |
| **Secondary Canal (II)** | Branches from the primary | Feeds tertiary canals [S5] | Medium capacity; boat corridor |
| **Tertiary Canal (III)** | Branches from a secondary | Feeds field canals [S5] | Smaller capacity; no boats |
| **Quaternary / Field Canal (IV)** | Branches from a tertiary, runs along the plots | Delivers water to the fields through outlets [S5][S6] | Smallest capacity; feeds Field Outlets |
| **Inlet** | At the head of a canal, large or small | May be fitted with flexible gates to control how much water flows into different subsections [S6] | Ungated inlet passes what arrives; gated inlet can be set open, part or shut |
| **Proportional Distributor** | Where a canal splits into two or more lower-order canals | Divides water proportionally; usually not gated [S7] | Fixed split by the built widths; cheap; cannot favour one branch |
| **Gated Distributor** | Same places | Allows systematic conveyance of water into different parts of the system; gated [S7] | Player sets the split each season; costs more to build and needs a gate operator |
| **Regulator** | Slightly downstream from canal inlets; usually as many regulators as there are canals | Blocks flow to dam up low water so it reaches a higher inlet, deflects water for a period, or drains a canal for major maintenance [S8] | Three uses: raise head, deflect, drain for desilting |
| **Field Outlet** | From a field canal into an irrigated plot | Discharges water directly into the fields; usually gated [S6] | Opens to water a plot; shut to keep water out |
| **Drainage ditch** | Beside or below plots, leading to marsh or river | Carries off excess water (design addition for salt control) | Removes standing water; lowers plot salinity each year it works |
| **Embankment / dam** | Along canals and around basins | Holds water; protects land | Condition falls with floods; breach floods land |
| **Reservoir / basin** (optional) | Off a primary or secondary canal | Stores flood water | Stores water for low periods; capacity TBD |

## 4.2 Tier table

Canal width and length vary with the size of the command area, the water demand of the crops and the form of irrigation (basin, furrow, border-strip) [S5]. Game tiers:

| Tier | Width (tiles) | Flow capacity (water units/season) | Silt build-up per year | Digging labour (crew-days per tile) | Boats | Mark |
|---|---|---|---|---|---|---|
| I Primary | 2 | TBD | TBD | TBD | Yes | balanced widths; others TBD |
| II Secondary | 1 | TBD | TBD | TBD | Yes | balanced width |
| III Tertiary | 1 | TBD | TBD | TBD | No | balanced width |
| IV Field canal | 1 | TBD | TBD | TBD | No | balanced width |
| Drainage ditch | 1 | TBD | TBD | TBD | No | balanced width |

Silt lowers capacity in proportion to how full the canal is; a silted canal delivers less water and floods more easily. Desilting is a crew job, done on a drained canal (regulator use) [S8].

## 4.3 Flow rules (Specified shape)

1. The year's river discharge is drawn at step 1 of the loop ([section 5](#5-the-core-six-step-seasonal-loop)).
2. The Head-Gate admits a share of it into the Primary Canal.
3. At each split, a Proportional Distributor divides flow by built branch widths; a Gated Distributor divides it by the player's setting.
4. A Regulator that is raised holds water back, lifting the level upstream so a higher inlet can draw; water it deflects goes down the canal it faces; opened fully with the inlet shut, it drains the canal for maintenance.
5. Field Outlets pass water from Field Canals onto plots. A plot's water received is compared with its crop's water need.
6. Water that is not used drains through drainage ditches if they exist; otherwise it stands and adds salt when it evaporates.
7. All flow is computed in integer water units, in a fixed order from the Head-Gate downstream, so the result is deterministic.

Exact capacities, losses per canal tile and water needs per crop: TBD.

## 4.4 Boat logistics

Primary and Secondary canals double as transport corridors [S1, 36:59]. Goods moved by boat between stores, fields and the landing cost fewer crew-days than carrying them. Boat capacity in litres per trip and crew-days saved per tile of distance: TBD. A silted or drained canal cannot carry boats.

# 5. The core six-step seasonal loop

Each turn is one year and runs through six steps, following the chain of cause and effect described for the first cities: water management needs planning, labour paid in food and beer, and overseers, and the land it waters feeds the next round of works [S1].

| Step | Name | Player does | Consumes | Produces |
|---|---|---|---|---|
| 1 | **Read Environmental Pressure** | Reads the river forecast, flood risk, salt and silt state, stores and debts | Nothing | The difficulty of the year |
| 2 | **Plan & Calculate Waterworks** | Lays out new canals, repairs, regulators, gates, reservoirs, drainage, desilting | Planning capacity of officeholders | An approved works list |
| 3 | **Organize Work Teams & Overseers** | Assigns labour gangs and family labour to each job; appoints foremen | Crews, foremen | Assigned jobs |
| 4 | **Pay Wages in Food & Beer** | Pays every assigned crew and hired officeholder from stores | Barley, beer, oil, wool | Permission for the work to run (hard gate) |
| 5 | **Regulate Floods & Reclaim Land** | Sets Head-Gate, inlets, distributors, regulators and outlets for the spring flood; moves goods by boat | Gate settings, crews | Water on plots; reclaimed land; works completed |
| 6 | **Harvest, Brew & Scale Bureaucracy** | Harvests, feeds the family first, brews beer, stores surplus, pays credit and tribute, unlocks offices | Labour | Stores, report, new offices and screens |

## 5.1 Step 1 — Read Environmental Pressure

The year opens with a forecast panel: expected river discharge and spring flood (low, normal, high, destructive), with a confidence band; canal silt; plot salinity; stores; debts due.

Difficulty is chosen at the start as a band, after the idea that a challenge works best in the middle: hard enough to force cooperation and technical improvement [S1, 39:13], not so easy that organisation is ignored [S1, 39:23], and not so extreme that survival collapses [S1, 39:40].

| Band | River volatility | Flood and drought frequency | Mark |
|---|---|---|---|
| Soft | Low | Rare | TBD |
| Moderate | Medium | Occasional | TBD (default) |
| Harsh | High | Frequent | TBD |

## 5.2 Step 2 — Plan & Calculate Waterworks

Building canals, reservoirs, dams and lock gates takes planning [S1, 37:24], and building and keeping up the network needs planning, engineering skill and calculation rather than blind digging [S1, 37:54].

- Each planned work has a **planning cost** (planning points).
- **Planning capacity** comes from officeholders: the Head of Household gives a base amount; the Canal Overseer and later the Scribe add more; skill and literacy raise it.
- Works beyond planning capacity cannot be started that year, or start with a fault chance (TBD which).
- Planning costs per work type: TBD.

## 5.3 Step 3 — Organize Work Teams & Overseers

Labour gangs dig channels, reinforce dams and operate gates, under foremen and overseers [S1, 38:07]. Larger networks cannot run on one household's effort and need higher social organisation [S1, 37:47].

- Family members work unless they hold an office or are too young, old or ill.
- **Labour gangs** are hired by the season; gang size: TBD.
- Each gang needs a **foreman** (*ugula*); one foreman can lead a limited number of gangs (TBD).
- Jobs: dig canal (by tier), desilt, dig drainage, build or repair embankment, build gate/regulator/distributor, reclaim marsh, leach salt flat, operate gates, field work, harvest.

## 5.4 Step 4 — Pay Wages in Food & Beer

Wages are a hard gate: work that is not paid for does not run.

| Ration | Amount | Mark |
|---|---|---|
| Unskilled worker, barley (player slider) | 20–60 litres per month; default **40 L/month** | Specified (2026-12-25); bounds from [S1, 52:28] and [S15] |
| — Lower limit (20 L/month) | Bare subsistence (~1,400 kcal/day): slower work, health decay, desertion risk if held | Specified / balanced |
| — Ideal baseline (40 L/month, default) | Full normal output (~2,800 kcal/day) and stable morale | Specified / balanced |
| — Upper limit (60 L/month) | Full Ur III *guruš* ration (~4,200 kcal/day): boosts work speed, loyalty, and recruitment | Specified / [S15] |
| Unskilled worker, oil | 2 litres per year [S1, 52:28] | [S1] |
| Unskilled worker, wool | 2 kg per year [S1, 52:28] | [S1] |
| Supervisor / foreman | About twice the worker's ration [S1, 52:37] | [S1] |
| Season length a hired gang is paid for | TBD months | TBD |
| Beer share of the barley wage | TBD | TBD |

Beer is brewed from the holding's own barley and wheat [S1, 58:47] and counts toward the wage. Oil comes from pressed sesame; wool from sheep. If oil or wool is short, it can be replaced by barley at a rate of TBD, or the crew works less well (TBD which).

## 5.5 Step 5 — Regulate Floods & Reclaim Land

Dams and lock gates are opened and closed so that unpredictable spring floods arrive in a controlled way [S1, 37:08]. Over repeated cycles, dusty salt flats and marshy swamps become a patchwork of farmland [S1, 37:35], and the canals let boats carry goods across the holding [S1, 36:59].

- The player sets gates before the flood resolves.
- A well-managed flood waters plots and deposits fertile silt; too much water breaches embankments and waterlogs land; too little leaves plots dry.
- **Reclamation:** marsh becomes farmland after drainage for TBD years; salt flat becomes farmland after leaching and drainage for TBD years.
- Boats move goods along tiers I and II.

## 5.6 Step 6 — Harvest, Brew & Scale Bureaucracy

- Harvest depends on crop, water received, salinity, fallow history, labour and events.
- **The founding family eats first** from the grain store.
- Barley and wheat are brewed into beer for next year's wages [S1, 58:47].
- Surplus is stored; storage loss per year: TBD.
- Credit and tribute are paid.
- As plots and teams multiply, bookkeeping and oversight grow into an early bureaucracy [S1, 38:16]; passing thresholds unlocks new offices and screens ([section 7](#7-screens-and-officeholders)).
- The annual report is shown ([section 12](#12-annual-report)).

# 6. The founding family

## 6.1 Household

- A **named founding family** with aging, health, marriage, births and succession.
- Starting household: TBD (proposed: a couple, their children, and one elder; balanced proposal of six people).
- Each person has: name, sex, age, health, role, office (if any), literacy, marital status, parents.

## 6.2 Aging, death and succession

- People age one year per turn.
- **Causes of death are real and named:** illness, injury at earthworks, childbirth, hunger, old age. A death is never labelled as disease when the person was healthy; old age is shown as old age.
- An **aging warning** appears in the family screen and report when a member reaches an age where death by old age becomes likely (age TBD).
- **Succession by seniority:** when the Head of Household dies, the eldest eligible adult of the family takes the office; if none exists, the run ends unless a rule for a hired head is adopted (TBD).
- The run ends when no one who can hold the Head of Household remains, or when the household starves for TBD consecutive years, or at the year-150 cap in Auto mode.

## 6.3 Name pool

Curated from attested Sumerian naming patterns: men's names often begin with *ur-* ("man of") or *lugal-* ("king"); women's names often begin with *geme-* ("female servant") or *nin-* ("lady") [S20].

**Men:** Ur-Nanshe, Ur-Bau, Ur-Ningirsu, Ur-Enlil, Arad-Nanna, Lugal-ezem, Lugal-hegal, Lugal-engar-zi, Engar-zi, Lu-duga, Shesh-kalla, Zi-kalla, Nanna-saga, Utu-ursag, Akurgal, Dada.

**Women:** Geme-Bau, Geme-Ningal, Geme-Dumuzi, Geme-lugal, Nin-kalla, Nin-shaglatuku, Nin-entargu, Ama-kalla, Nin-danumea, Inanna-dingirgu, Munus-iggal.

Names of famous rulers are left out of the random pool so ordinary families do not carry royal names. Hired specialists draw from the same pools.

## 6.4 Family Ledger and House Coat of Arms

The Homestead screen includes a full **Family Ledger** (Specified 2026-12-25) recording every living member, married-out kin, and deceased ancestor:

- **Coat of Arms (House Seal):** Every house carries a banner emblem shown on the ledger header and beside married-in or married-out houses. The founding house's **default Coat of Arms is a black dot on a white banner** (Specified 2026-12-25). Other houses met through marriage carry distinct geometric/seal emblems generated from their house seed.
- **Columns tracked per person:**
  1. **House Seal** (coat of arms badge)
  2. **Name, Relation & Succession Order** (bloodline heir rank `#1, #2, …`; married-in spouses marked ineligible)
  3. **Age & Health** (including aging warning)
  4. **Office / Role** (links directly to any unlocked office held)
  5. **Married To** (spouse name, spouse's house and seal, marriage year, married in or out)
  6. **Living Where Now** (`Homestead`, a specific office building on the 84 × 84 map such as `Scribe's Tablet House` or `Canal Gatehouse`, `Married out (House of …)`, or `Ancestors (†Year, Cause)`)
  7. **Earned (Yearly / Lifetime)** — attributed share of harvest, brewing/oil value, office bonus, or marriage payments received
  8. **Spent (Yearly / Lifetime)** — barley/beer/oil/wool upkeep, schooling/scribe fees, marriage payments paid, and medical care

# 7. Screens and officeholders

## 7.1 Rule: new screen, new person who holds that office

Every management screen that unlocks has an **Office**. The office is held by one named person, who is either:

| Holder | Strengths | Costs and risks |
|---|---|---|
| **Core family member** | Loyal; no extra ration wage | Taken off field labour; if they die, the office is empty until a successor is trained (succession risk) |
| **Hired specialist** | Replaceable; can be skilled or literate from the start | Paid supervisor/scribe rations (about twice a worker's ration [S1, 52:37]); adds institutional overhead; loyalty can fall and corruption can skim stores (rates TBD) |

An empty office means its screen still opens, but its actions are limited to what the Head of Household can do alone (limits TBD).

## 7.2 Screen-to-office table

| # | Screen | Office | Sumerian term | Unlocks when | Main actions |
|---|---|---|---|---|---|
| 1 | **Homestead & Fields** (family and crops view) | Head of Household | — | Start | Family actions, planting, harvest, marriages |
| 2 | **Canal & Waterworks Map** (separate 84 × 84 map) | Canal Overseer | *gugallu* (canal inspector) [S19] | First Secondary Canal or first hired gang (TBD) | Plan works, place structures, set gates, direct crews |
| 3 | **Labour & Crews** | Gang Foreman | *ugula* (foreman) [S19] | First hired labour gang | Hire gangs, appoint foremen, assign jobs |
| 4 | **Granary & Brewery** | Granary Steward | — | Granary above TBD litres or first brewery | Store, brew, press oil, set rations |
| 5 | **Ledger & Credit** | Scribe | *dub-sar* (scribe) [S19] | First loan, tribute or trade | Loans, repayment, trade, records |
| 6 | **Council & Temple** | City Steward | — | Holding reaches hub thresholds (TBD) | Tribute, disputes, community works, hub status |

Screen order and unlock thresholds are balanced proposals; thresholds TBD.

## 7.3 Separate Canal & Waterworks Map screen

- Below the officeholders sit the **work crews**. Canal work and crews have their **own dedicated 84 × 84 map screen**, separate from the Homestead & Fields view and from the office screens.
- It shows the river, every canal tier, gates, distributors, regulators, outlets, drainage, silt, water levels, planned works and crew positions.
- The player plans and directs here; crews carry out the work in step 5.
- The Homestead & Fields view shows the same 84 × 84 grid with crops, orchards, salinity, buildings and animals, without the planning tools.

# 8. Fields, crops and orchards

## 8.1 Open fields

| Crop | Use | Salt tolerance | Yield | Mark |
|---|---|---|---|---|
| Barley | Food, wages, beer | High; withstands salt better than wheat [S1, 01:51:55] | about 2,179 L/ha (Lagash, late Early Dynastic); about 1,193 L/ha (Ur III) | [S16] |
| Emmer wheat | Food, beer | Lower than barley | TBD | [S1, 17:37] for the crop list |
| Millet | Food | TBD | TBD | [S1, 17:37] |
| Sesame | Pressed for oil (2 L/yr worker ration) | TBD | TBD | [S1, 17:37] |

Barley is irrigated three or four times during growth in ordinary years [S16].

## 8.2 Date-palm shade orchards

Date palms are planted alongside open fields [S1, 16:43]. Palms shade garden crops: pomegranates, grapes, figs, chickpeas, lentils, leeks, garlic, cucumbers and watercress [S1, 17:47]. The date palm is the upper storey of a layered garden that shelters lower crops [S18].

- Orchards take longer to set up than grain strips.
- A palm gives no fruit for its first TBD years.
- Shade reduces water loss of the understory (balanced effect, size TBD).
- Orchard crops feed the family and can replace part of rations (TBD).

# 9. Soil salination and fallow

- Evaporating irrigation water steadily deposits salt and lowers harvests [S1, 01:50:50].
- Responses: rest fields between seasons, dig drainage, shift the crop mix [S1, 01:52:55]; barley tolerates salt better than wheat [S1, 01:51:55].
- Salinity is stored per plot as an integer 0–100 (balanced scale).
- Each irrigated season without working drainage adds salt (TBD); fallow, drainage and leaching remove salt (TBD).
- Yield falls with salinity by crop-specific curves (TBD).
- Salt is one of the brakes on the late-game surplus: more irrigated land means more salt to manage.

# 10. Livestock and non-grain rations

| Animal / product | Role | Figure | Mark |
|---|---|---|---|
| Sheep / goats | Wool for the 2 kg/yr worker ration; milk, meat | Wool per animal per year TBD | [S1, 52:28] for the ration |
| Oxen | Ploughing and heavy earthworks | Crew-days saved TBD | TBD |
| Sesame oil | 2 L/yr worker ration | Oil per litre of sesame TBD | [S1, 52:28] |

Flocks graze marsh and steppe edges; fodder need TBD.

# 11. Stores, credit and trade

- Stores: barley, wheat, millet, sesame, oil, wool, beer, dates and garden produce, silver.
- **Emergency credit:** when rations run dry before harvest, the family can borrow grain or silver to keep crews paid.
- Lenders charge interest reaching **30%** [S1, 52:47]. For comparison, the usual Mesopotamian rates were about one third on barley loans and one fifth on silver loans [S17].
- Interest accrues yearly; unpaid debt grows and can lead to a creditor call, loss of stores, land pledged, or family members bound to service the debt (rules TBD).
- Debt is the main anti-snowball: surplus spent on expansion is exposed when a bad flood year forces borrowing.
- Trade: surplus exchanged for silver, oil, wool or timber at rates TBD.

# 12. Annual report

Shown after step 6, every line named and explained by tooltip:

1. River and flood of the year.
2. Water delivered per field group.
3. Works completed, and works blocked for lack of planning or wages.
4. Wages paid (barley, beer, oil, wool), family and hired officeholders separately.
5. Harvest per crop.
6. Family food.
7. Brewing and pressing.
8. Storage losses.
9. Credit taken, interest, repayments.
10. Tribute.
11. **Event losses, each on its own line.**
12. Births, marriages, deaths with cause.
13. Offices unlocked or left empty.
14. Stores at year's end.

# 13. Events

| Event | Effect | Partial protection |
|---|---|---|
| Spring flood breach | Embankment breaks; land flooded; stores lost | Embankments in good condition, Head-Gate shut in time |
| Low river / drought | Less water; dry plots | Reservoir, regulators raising head, drought-tolerant crops |
| Silt choke | Canal capacity falls | Desilting crews |
| Locusts | Share of crop lost | TBD |
| Upstream water dispute | Neighbours or a city take part of the flow | Council & Temple office, gifts |
| Creditor call | Debt demanded early | Repayment, scribe negotiation |
| Raid / tribute | Stores or animals taken | Guards, walls, tribute paid; never fully cancelled |
| Disease (people or animals) | Health or flock loss | Food, care |

Event chances per difficulty band: TBD. Every event loss is shown on its own report line.

# 14. End of run and score

The end screen shows, in readable type:

- The **reason** the run ended (no successor, starvation, debt bondage, year-150 cap, or hub goal reached if a goal is adopted).
- An **itemised score**: years survived, generations, hectares irrigated, canals by tier, offices established, people born and married, peak stores, debts outstanding, and a total.
- A **downloadable report** with stamp, seeds, action log, state hash, score and summary.

Score weights: TBD.

# 15. Auto mode

- **Auto** starts a seeded run that plays whole games; it becomes **Stop** while running.
- Uses only the public game API and information a human can see.
- Must be able to take every player action: plan works, hire and assign crews, appoint officeholders (family or hired), set gates, plant, borrow, repay, end the year.
- Deterministic: the same game seed and behaviour seed give the same run.
- Writes a **first performance report at year 15** and continues to a **hard cap at year 150**, where it writes a **final report**.
- On Stop or end, downloads the standard report. F9 writes the same kind of report and pauses a human game.
- Batch runs over many seed pairs measure survival, irrigated area, debt and stuck states, and are used to balance TBD values.

# 16. Technical architecture

Standing baseline: Plain Ada core compiled to WebAssembly, no JavaScript or C simulation logic; one self-contained page on GitHub Pages from `main` `/docs`; commit-pinned githack testing link; MIT licence; SPARK-ready contracts written as code lands, proofs only after features are frozen.

Web-safe core: no tasking, no heap or unbounded containers, no exception handlers except a last-chance handler, no `Text_IO`, fixed-size arrays and records, no access types, ranged subtypes and contracts, no wall-clock in the rules. The 84 × 84 grid is a fixed array of 7,056 tile records.

| Package | Role |
|---|---|
| `Smallholding.Types` | Shared ranged types, enumerations, constants, seeds |
| `Smallholding.Grid` | 84 × 84 tiles, terrain, elevation bands, ownership, salinity |
| `Smallholding.Hydraulics` | Canal tiers, Head-Gate, inlets, distributors, regulators, outlets, drainage, flow solver, silt, boats |
| `Smallholding.Crops` | Open fields, orchards, water need, salt tolerance, yields, fallow |
| `Smallholding.Family` | Founding family, aging, health, marriage, births, succession, deaths |
| `Smallholding.Offices` | Screens, offices, holders, planning capacity, loyalty |
| `Smallholding.Economy` | Stores, rations and wages, brewing, credit, trade, tribute |
| `Smallholding.Events` | Yearly events as data, seeded choice |
| `Smallholding.Auto` | Auto policy using the public API only |
| `Smallholding.Wasm_Api` | Integer exports the page calls; state hash; report text |
| `src/last_chance_handler.*` | File and line to the host if a check fails |
| `tests/smoke.adb`, `tests/batch.adb` | Native `-gnata` smokes; Auto batches |
| `web/template.html` | HTML5 Canvas isometric renderer, thin JS bridge, screens, tooltips, F9 |

Determinism: a small integer PRNG with explicit seeds; same seeds and action log give the same state hash, native and wasm.

Toolchain: AdaWebPack 24 at `~/toolchains/adawebpack-24` (stop if missing). Native smokes keep contracts on (`-gnata`).

# 17. Balancing and open values

All TBD values are collected here as they are set: flow capacities, silt rates, planning costs, gang sizes, season length paid, beer share, reclamation years, salinity rates, yields other than barley, prices, event chances, unlock thresholds, score weights, starting household.

Resolved (2026-12-25): worker barley ration is a tunable 20–60 L/month slider in the Labour & Crews screen with 40 L/month as the ideal default baseline (bridging [S1, 52:28] and [S15]).

# 18. v0.1 build plan (numbered, waiting for Go)

1. **Repository skeleton** — public `the-smallholding`, MIT, README, this design (not the private sources), empty packages from [section 16](#16-technical-architecture), `build.sh`, `run-tests.sh`, last-chance handler, stamp and `version.txt`.
2. **Grid and types** — 84 × 84 fixed grid, terrain generation (river edge, levee, alluvium, marsh, salt flat, steppe), elevation bands, seeds, state hash, integer ABI.
3. **Hydraulics** — canal tiers I–IV, Head-Gate, inlets, proportional and gated distributors, regulators, field outlets, drainage, deterministic flow solver, silt.
4. **Crops and soil** — barley, emmer, millet, sesame, palm orchards, water need, salinity and fallow, harvest.
5. **Family and offices** — named family, aging, real causes of death, succession; offices and holders (family or hired); planning capacity.
6. **Economy and the six-step year** — stores, rations and wages as a hard gate, brewing, credit at up to 30%, the yearly pass and the annual report with separate event lines.
7. **Events and end of run** — event table with partial protection, end reasons, itemised score.
8. **Auto player** — seeded policy taking every action; year-15 report; year-150 cap and final report; native batch.
9. **Browser page** — Canvas isometric renderer of both map views, screen tabs per office, tooltips, annual report, end screen, F9, en-GB with room for de/es/fr, sound off.
10. **Smoke tests, publish and Auto playtests** — native `-gnata` smokes, determinism native versus wasm, Pages deploy from `docs/`, curl-verify, commit-pinned githack link, Auto playtest reports.

# 19. Testing

- Native `./run-tests.sh`: `-gnat2022 -gnata -gnatwa -gnatwe`, statically linked. Flow solver, gate behaviour, wage gate, report arithmetic, succession, determinism, fixed-seed Auto smoke.
- `./run-batch.sh`: many seed pairs for Auto and balance.
- After publish: curl-verify the live page and raw `version.txt`; share only a commit-pinned githack URL.
- A bug fix starts with a failing test, then the fix, then a passing test.


## 18. v0.1 implementation notes

Decided while building v0.1 (balanced values; all simulation is Plain Ada, the page is a thin bridge):

- **Labour:** one worker-year (100 labour points) tends 200 tiles (2 ha). Hired gangs are paid for a 4-month digging season; family and hired hands share one labour pool split by the work share.
- **Canals:** capacity 6000 / 2000 / 800 / 400 water units for primary / secondary / tertiary / field canals; seepage 3 / 2 / 1 / 1 per tile; silt 1 / 2 / 3 / 3 points a year (drains 2).
- **River:** a drought or low river reaches band 1 (the levee crest and alluvium); intake caps 1200 / 2600 / 5000 / 7000 / 9000 from drought to destructive flood. Wells yield 60 units within 3 tiles.
- **Seed corn** is set aside at harvest before anyone eats; no creditor or raid takes it.
- **Interest** (20%, 30% above the safe line, 5 points less with a Scribe) stops once a debt reaches twice the credit line.
- **Births:** 15% a year for each married woman aged 17–40 living at home with her husband.
- **Roguelike Terminal View** (default) and an isometric Canvas view, one key (V) apart; a free-roaming `@` (WASD, arrow keys, hjkl, D-pad) with E or Space to interact.
- **Food Dispenser** (1 × 1, `F`): check and dispense rations (5 L per person once a year) and set the 20–60 L/month ration slider (ideal 40).
- **Waste Disposal** (1 × 1, `X`): fills each season from household, crews and livestock; the `@` or crews clear or compost it. A kept pit lowers disease risk, a composted one lifts nearby plot yields by 10%, an overflowing one raises disease risk.
- **Clay-Tablet Desk:** all six offices live in one overlay (O or Tab, Esc closes, 1–6 picks an office, 7 the Family Ledger) while the `@` walks the map behind it.
- **v0.1.3 compound, milk and eggs, ranks:** the Wohnstallhaus compound (homestead 5 × 5 at (3, 34), Equipment Room 4 × 5 at (8, 34) and Barn 6 × 5 at (12, 34)) shares walls; each room's west wall is its neighbour's east wall. Interior doors at (7, 36) and (11, 36), the exterior door at (9, 38) onto a packed-earth track (9, 39 .. 41) with the Food Dispenser and Waste Disposal beside it, all in NW with Y <= 40. Door state is kept per tile. The tool rack cycles the @'s gear. The Barn holds milk goats (150 L each a year) and laying birds (80 eggs each), scaled by the Barn's condition and by tending (+10 %, +20 % for goats with the milk pail); the flock grows in fed years and shrinks in hungry ones (caps 8 goats, 20 birds). The household eats milk and eggs after garden produce and dates and before grain (3 L milk or 30 eggs stand in for 1 L grain); a quarter of the milk keeps, half the eggs. Every Family Ledger entry records the person it is about and their rank (Head, officeholder, spouse, kin) and is printed with the coat of arms and the rank symbol; the founding and a barn ledger (year 1 and every fifth year) are new entries.
- **v0.1.3.1 residential courtyard rooms:** four new structure kinds, allowed only in a Residential quarter (the zone table refuses them in Irrigation, Pasture, Reclamation and Reserve with E_Zone): Sleep Chamber 3 × 3 (limit 8; 150 L grain, 60 days), Shared Dining Hall 4 × 4 (limit 1; 300 L, 120 days), Shared Toilets / Washroom 3 × 3 (limit 2; 150 L, 60 days) and Shared Prayer Room 3 × 3 (limit 1; 150 L, 80 days). Each is a closed hull of mudbrick wall with one door in the south wall at (1, F − 1) and a floor inside (1 × 1, or 2 × 2 for the hall); door state is per tile as in the compound. Grown members (16 and over) other than the Head, the Head's spouse and officeholders housed at an office building get a bed, couples together, two to a chamber (ledger location code 4, reference = the chamber). Effects: everyone bedded → +3 health a year and birth chance 15 → 18 %; more than 12 sleeping in the homestead → −3 health a year for them; Dining Hall → yearly food need × 0.9 and morale +5; Washroom → illness and epidemic death chances × 0.7 (× 0.5 while a Waste Disposal pit has fill < 60 and condition ≥ 50; old age unchanged); household morale (0–100, start 70) recovers 5 a year towards 70 and drops 15 in a drought or destructive flood, 8 per death (up to 3) and 10 in a hungry year, the drop halved by a Prayer Room; morale below 40 → gang units × 0.85 and birth chance −3. Sites for quick-build and Auto come from one search (Residential quarter outward from the compound, keeping the compound, canal rows and the ground in front of every door clear). Auto builds one room a year from year 3 when grain exceeds twice the yearly need plus 1500 L: Washroom, Dining Hall (8+ at home), Sleep Chambers (up to 4, enough for the grown members), then a Prayer Room from year 8. 40-seed Auto batches (mean end year, old → new): soft 119 → 112, moderate 103 → 108, harsh 85 → 85.
- **v0.1.2 four quarters:** the tract is zoned in four exact 42 × 42 quarters (split between 41 and 42 on both axes), each holding one zone kind in the Ada state (default NW Residential, NE Reclamation, SW Irrigation, SE Pasture; Reserve takes nothing new). The checks for canals, buildings and reclamation enforce the zones: primary canals and drains are trunk lines that may cross any quarter; secondary, tertiary and field canals and new plots need Irrigation or Reclamation; Residential takes every building, Irrigation only wells, the shaduf and the Canal Gatehouse, Pasture sheepfolds and wells, Reclamation wells and the shaduf. The starting house stays in NW; the starting fields, the primary (along Y 50) and the field canals lie wholly in SW. The Auto steward's canal template follows the zones (SW first, later a northern trunk to open NE). Per-quarter statistics (irrigated, planted, plots, buildings, canal tiles, average salinity, salt flats, marshes) are computed in Ada for the desk, the report and F9.
- **v0.1.1 walk-in homestead:** a 5 × 5 closed mudbrick hull (walls block the `@`), one door on the east wall that opens when bumped or with E and closes with E when the doorway is clear, and a 3 × 3 floor where the Head's spouse, children and other kin living at home stand (the tile inside the door stays free; a large family stands around the walls). The Food Dispenser and Waste Disposal flank the path outside the door. Kinship to the Head (spouse, child, parent, grandchild, sibling, child's spouse) comes from the Ada core.
- **Founder name:** a New Game may name the founder (up to 24 bytes, passed byte by byte into Ada); blank keeps Ur-Bau. The name heads the Family Ledger and the House.
- **Sound** is off by default: procedural Web Audio cues from the Ada cue queue (gate and water, digging, harvest, year, alerts); no audio files.
