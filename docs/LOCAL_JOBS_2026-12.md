# Local asset jobs for the three new maps (1 Dec 2026)

Gartenrunde, Weihnachtsrunde and Spielzeugstadt are playable with props built from simple toy
shapes in code (ToyParts: balls, cylinders, boxes). These jobs make them look better. All run
on Johannes' PC, nothing is uploaded, nothing costs. Claude runs every command; Johannes only
says "go" and picks from contact sheets. Routes follow the `local-game-assets` skill.

Run one GPU job at a time (FLUX and Pixal3D do not fit together in 12 GB). Blender jobs need no GPU.

## How a finished model gets in

Each prop has one spot in a builder. Replace the ToyParts code there with the `.glb`
(instantiate, place, scale) and rebuild the map. The current shapes show size and place, so a
model only has to match them. Screenshots of today's shapes: `docs/img/shots-2026-12-01/`.

| Map | Builder | Where each prop is made |
| --- | --- | --- |
| Gartenrunde | `tools/track_garden.gd` | `_watering_can`, `_hose`, `_molehill`, `_tulips`, `_gnome`, `_sprinkler_base`, `_backrest`, `_terrace`, `_hedge` |
| Gartenrunde | `tools/build_round_track.gd` | the bench deck and legs: `_add_decks`, `_leg` (wood colours in the "bank" style) |
| Weihnachtsrunde | `tools/track_xmas.gd` | `_tree`, `_present`, `_sofa_back`, `_crossing`, `_cookies`, `_cat` |
| Weihnachtsrunde | `scripts/track/level_crossing.gd` | the barrier arms (`_make_arm`); the train is `ToyTrain`'s |
| Spielzeugstadt | `tools/build_town.gd` | `_fire_station`, `_shop`, `_car_wash`, `_car_park`, `_house`, `_bridge`, `_roundabout`, `_trees` |

## 1. Blender Python (blocky things; no AI, no GPU; Claude builds and shows a sheet)

| # | Prop | Size in game | Notes |
| --- | --- | --- | --- |
| B1 | Garden bench | deck 7.6 m wide, ~100 m long over the 8 | Slats along the road, cast-iron side frames instead of the brown legs, backrest boards. Built as repeating segments the builder places along the deck |
| B2 | Watering can | 2.6 m radius, 4.2 m high | Blue tin can, handle arch, long spout with a rose over the ramp |
| B3 | Lawn sprinkler | 1.4 m | Green base, yellow turning arm (the arm turns in `GardenLife`, keep it a separate node) |
| B4 | Present boxes | 3 to 5.5 m cubes | 6 boxes with ribbon and bow, so stacks vary; the paper comes from texture T2 |
| B5 | Sofa | back 7 m high, seat = the red road | Back and arms with rounded cushions, a knitted blanket over the seat edge |
| B6 | Level crossing | posts 3.2 m, arms ~4.4 m | Posts with lamps and a bell; arms as separate nodes, hinge at the origin |
| B7 (done 22 Dec) | Fire station | hall 16 x 20 m, 9 m high | Roll-up doors open at both ends, hose tower, the fire engine as its own model |
| B8 (done 22 Dec) | Duplo shop | 20 x 18 m, 9 m high | Built from giant Duplo bricks (stud = 1 unit), shelves with bricks inside, sign over the door |
| B9 (done 22 Dec) | Car wash | 12 x 16 m, 7 m high | Frame and roof; the three brushes stay in `TownLife` (they spin) |
| B10 (done 22 Dec) | Car park | 22 x 22 m block, 5 m roof, 36 m ramp | Pillars, open floors (looks only: the floor map has one level), stripes on the roof |
| B11 | Bridges | 42 x 8.4 m | Wooden: planks, posts, railings. Stone: arch, cobbles, two pillars. The deck shape is fixed by the builder (arch 2 m); the model is the dress |
| B12 (done 22 Dec) | Town houses | 10 to 26 m | Bakery, police, paint shop, station, 6 houses: one kit of walls, windows, doors, roofs |

## 2. FLUX views + Pixal3D (round and soft things)

| # | Prop | Route | Notes |
| --- | --- | --- | --- |
| P1 | Garden gnome | FLUX four views from one front drawing, or Codex views if FLUX turns the sides | Red hat, white beard, blue or green coat; 3.4 m in game |
| P2 | Mole | one FLUX side view on black (round object) | Peeks out of a molehill; only the top half shows |
| P3 | Tulip | one FLUX side view (round), then stretch the stem in Blender | Red, yellow, pink; the arch shape stays in code |
| P4 | Sleeping cat | Codex four views (a face) | Curled up, orange, eyes shut; about 10 m long |
| P5 | Christmas tree | Blender cones with a FLUX needle texture (T5) | Baubles and lights stay in code (they glow) |
| P6 | Cookie plate | Blender plate; cookies from one FLUX top view each | Star and round cookies, glass of milk |

## 3. Textures (FLUX, seamless, 1024 px; check a 2x2 tile)

| # | Texture | Used on |
| --- | --- | --- |
| T1 | Wood planks, warm light brown | bench deck, wooden bridge, terrace |
| T2 | Wrapping paper, 6 kinds (stars, stripes, dots, trees, snowflakes, hearts) | presents, level-crossing tunnels |
| T3 | Cobblestones, light grey | stone bridge, roundabout ring |
| T4 | Lawn, short garden grass | Gartenrunde and Spielzeugstadt ground |
| T5 | Fir needles, dark and light green | Christmas tree tiers, garland road edge |
| T6 | Garden soil | molehills, flower beds |
| T7 | Sofa fabric, dark grey | sofa back and sides |

Prompt pattern (from the skill): "Seamless tileable game texture, seen straight from above, flat
even lighting: <material>, bold strong saturated toy colours. Orthographic, no perspective, no
shadows, fills the whole frame."

## Order (most visible first)

1. B1 bench and B11 bridges (seen in every lap or on every trip).
2. P5 tree and B4 presents (Weihnachtsrunde before ~20 Dec).
3. B5 sofa, B6 crossing.
4. ~~B7 to B10 drive-in buildings, B12 houses.~~ Done 22 Dec 2026 (`tools/blender/build_town_buildings.py`).
5. P1 gnome, P4 cat, the rest.
