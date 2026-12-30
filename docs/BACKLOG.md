# Backlog

The ordered plan is [ROADMAP.md](ROADMAP.md) (from the research in RESEARCH.md); this page keeps the loose items.

Milestone 1 passed on your test drive (21 Nov 2026); the couch test with him waits until he is
ready (PLAN.md, milestone 5). Pick by what you want to play.

## Playtest with him, 23 Nov 2026 (10 minutes, build before f45d859)

He had fun and likes it. Being fixed now unless marked "waits".

| Area | Item | Status |
| --- | --- | --- |
| Boost | Driving over a boost pad gives no boost | Fixing |
| Jumps | Jump ramps barely lift the kart: jump much higher, with a fun trick animation | Fixing |
| Balance | The front one or two karts take all item boxes (pick-up range too big); 3rd and 4th get nothing and fall further behind | Fixing |
| Items | A boost you collect and fire whenever you want | Fixing |
| Vehicles | Remove pickups, trucks, buses, jeeps: keep only our own toys and open karts/cabrios/race cars a toy can sit in (changes the karts decision) | Done: pickup, truck, bus and jeep removed; go-karts, racing car, oldtimer and motorcycle stay |
| Police car | Too short and a bit small; looks like it floats (shadow/ground contact) | Size and ground: done (1.15 times bigger, 1.25 times longer, wheels stay on the road, contact shadow; also motorbike and planes; `docs/img/police-car-2026-11-23.png`). Lettering and length: done (Codex views + Pixal3D, 3D "POLIZEI" letters, `docs/img/toy-models-2026-11-24b.png`) |
| Koba | Face looks bulky and odd: new Codex views, then rebuild the 3D model locally | Done: Codex views + Pixal3D, warm orange (`docs/img/toy-models-2026-11-24b.png`) |
| Menu | Two players: the panels swap sides when clicking. Both on keyboard: grown-up left with WASD, kid right with arrow keys; easy to switch | Done: auto-swap removed, W A S D left / arrows right, swap button + Tab |
| Menu | Pictures of the real keys and pad buttons instead of written key names; less text overall | Done: `tools/make_key_icons.py`, `KeyHints` |
| Track | New photos: blue police station and the Duplo shop become props beside the track, not vehicles | Done: photo cards beside the start straight (`scripts/track/roadside.gd`, `tools/make_props.py`, `docs/img/roadside-2026-11-23.png`). Then 3D models built in Blender (`tools/blender/build_duplo_buildings.py`); the tower card was the station's end view and is gone; trees in front are cleared |
| Track | Toys that are not racing stand at the roadside and watch | Done: two rows beside the start grid, no colliders; they sway, hop when a human kart passes and cheer at a human finish |

## Kiez-Einsatz: later missions (owner, 24 Dec 2026)

Twenty-four missions are built (24 Dec 2026): bakery fire, swing accident, runaway baby dinosaur, cat in the tree, ducks on the street, T-Rex with toothache; and with the yard's vehicles a nest under rocks (digger), the bus in the mud (tractor), the container with the hiccups (bin lorry). Then the moon rocket, the brachiosaurus with a cold and the lost teddy; and the flag thief (rescue helicopter), the mad traffic light and the foam in the car wash; and the big building site (pit, concrete, house on the hook); and the dinosaurs' evening (wobbly egg, flowers for the triceratops on the rails, the brachiosaurus as a slide); and the flooded tunnel, the ice-cream van without wheels and the sleepy tree. From here on, each mission is one data file with a caller, a place, a vehicle and a job type:

| Who | Missions |
| --- | --- |
| Personal | Our own toys as callers, places that feel like our neighbourhood (public repo: no real names, address or photos) |
| For dad | **Built 25 Dec 2026, out of the menu since 29 Dec 2026**: the "Leitstelle" (Einsatz, "Spiel"): six calls an evening, he sends the vehicles, the kid moves the job on the screen |

## New tracks, 1 Dec 2026 (Johannes; mock-ups in `docs/mockups/tracks-2026-12-01.html`)

Johannes wants height on every new map: ups and downs, big jumps, loopings that ride by
themselves (nobody can fall out). Build order (owner, 1 Dec 2026): Gartenrunde, Weihnachtsrunde,
Spielzeugstadt.

| Track | Kind | Idea | Status |
| --- | --- | --- | --- |
| Gartenrunde | Lap course, outside | A figure 8 in our garden: up onto the garden bench and over it, next lap under it. Watering-can jump, hose and molehill bumps, tulip tunnel, puddle splash, sprinkler over the road, garden gnomes watching | **Built 1 Dec 2026** (340 m, 3 laps). Props are code shapes; nicer models: `docs/LOCAL_JOBS_2026-12.md` |
| Spielplatz-Runde | Lap course, outside | Up the climbing net to a 5 m tower; at the top a choice: open slide (fast) or tube slide with an auto looping. Seesaw jump, swings above the road, wobbly rope bridge, hairpin round a tree | **Built 23 Dec 2026** (738 m, 5 laps); the road also runs back under the tower |
| Weihnachtsrunde | Lap course, indoor | Road spirals 1¼ times up the Christmas tree like a garland, jump from the branches onto the sofa, canyon of presents, candy-cane looping, toy train with a level crossing, cookie plate and cat watching | **Built 1 Dec 2026** (422 m, 2 laps, evening light) with the candy-cane looping; props: `docs/LOCAL_JOBS_2026-12.md` |
| Sandburg-Strand | Lap course, outside | Dunes, up onto the sandcastle wall and along its top, jump over the moat, back in through the gate under the wall road, waves along the start straight, a crab | **Built 23 Dec 2026** (697 m, 5 laps), with a pier round a lighthouse and a loop round a giant umbrella |
| Spielzeugstadt | Free roaming | The "kids' GTA" town, not a square grid: curvy streets, a river with a wooden and a stone bridge, roundabout with fountain, castle hill with hairpins and a tunnel. Drive into buildings: car-park spiral to the roof, fire station hall, Duplo shop, car wash. Paint shop, picture jobs, toy train. First version: river, bridges, 4 drive-in buildings | **First version built 1 Dec 2026**: river, wooden and stone bridge, roundabout with fountain, fire station, Duplo shop, car wash, car park, 8 finds, 3 friends; picked on the Entdecken options page ("Welt"). Since then: castle hill with tunnel, paint shop, town train, the car park with a spiral tower. Later: picture jobs |
| Garten entdecken | Free roaming | Entdecken in the garden (8 lost things, hedgehog, snail, sunset); reuses the Gartenrunde props. Two layouts sketched 23 Dec 2026: tree house in the middle, or four garden rooms | **Built 24 Dec 2026**: the tree house in the middle (owner's choice) |
| Dino-Vulkan | Lap course, outside | Round and up a volcano, jump over your own road, through a giant skeleton, under a brachiosaurus | **Built 23 Dec 2026** (776 m, 4 laps) |
| Sternenbahn | Lap course, toy space | Rainbow road like a cloverleaf round planets, two long jumps, a rocket that starts and lands | **Built 23 Dec 2026** (738 m, 5 laps) |
| Piratenbad | Lap course | A bathroom: over the bathtub's rim, across a pirate ship, through a washing machine | **Built 24 Dec 2026** (716 m, 4 laps) |
| Bergab-Abenteuer | A to B | From a snowy summit down to the lake (sketch B): ice cave, spiral on a viaduct, waterfall, meadow, splash. A cable car carries everybody back up | **Built 24 Dec 2026** (1.96 km down, about 3.5 minutes at Kid speed) |
| Stadtrennen | Lap course in an open world | Through the streets of Spielzeugstadt: car wash, train tunnel, car park, slide from its roof | **Built 26 Dec 2026** (810 m, 4 laps); `tools/world_race.gd` can lead a race through the other open worlds too |
| Sofasprung | Lap course in an open world | Through the open living room, up the board, over the sofa and off it with a somersault | **Built 26 Dec 2026** (440 m, 6 laps) |
| Sandkasten-Arena | Arena | Round sandbox, bricks pop out of the sand, everyone fills the family jar in 90 s | **Built 24 Dec 2026**: the bricks build a figure at the end |

Building blocks these need (build once, reuse):

| Block | For | Notes |
| --- | --- | --- |
| Roads that cross themselves | Garten 8, Weihnacht spiral, Strand gate | **Done 1 Dec 2026**: `Track.HEIGHT_WEIGHT`, bridges and decks in `build_round_track.gd` (`BRIDGE_CLEARANCE`, `point_heights`, plateau hills), camera ducks under decks, level check in every race smoke |
| Auto looping | Spielplatz, Weihnacht | **Done 1 Dec 2026** (`LoopRide`, `Track.loops`, builder key "looping"). A ride: the kart locks onto a rail, loops by itself, drops off with a boost. Like the scripted jump flight. Weihnachtsrunde: on the start straight before the present canyon, or after the sofa |
| Steeper slopes | Spielplatz slide, Weihnacht spiral | Roads stay under ~10 % today; a "slide" piece may be steeper. Kid races must stay at zero resets. Spielplatz: 6 m down in 48 m, and `TubeRide` for the tube slide |
| Bigger jumps, more jump styles | All four lap courses | Jump exists (stripes, cushion); add watering can, seesaw, branch, castle wall |
| Open world with height | Spielzeugstadt | **Done 1 Dec 2026**: `OpenMap` keeps a ground height per cell (bodies in group `drive`, water in `no_drive`), and floors one above the other under bodies in group `deck` (the car-park spiral); worlds in `data/worlds/` |

Local jobs on Johannes' PC (Blender, ComfyUI; Claude prepares scripts and lists). The list for the
three new maps, with where each model plugs in: [LOCAL_JOBS_2026-12.md](LOCAL_JOBS_2026-12.md).
- 3D props per track: garden (bench, watering can, hose, flowers, gnomes, sprinkler), playground
  (tower, slides, tube, swings, seesaw, rope bridge), Christmas (tree, presents, candy cane, sofa
  details, cookie plate), beach (sandcastle, umbrella, crab, shells), town (buildings, bridges, castle).
- Textures: grass, sand, wood floor, wrapping paper, cobblestones.
- Sand buggies as new karts (big soft tyres, roll cage), for the beach and beyond.
- Check whether Kenney's free Nature, Holiday and City kits fit our look before modelling by hand.

Vehicles and drivers (owner, 1 Dec 2026; picture sheet `docs/mockups/kenney-vehicles.png`):
- The 8 Kenney drivers are removed.
- **Done 1 Dec 2026:** one Kart in the player's colour, the Rennwagen without helmet, no Kenney figure in any vehicle.
- **One "Kart" in the player's colour** instead of Kart Lila/Rosa/Gelb/Grün/Sand: keep one `.tres`
  (display name "Kart"), delete the other four (owner OK). Its body takes the player's colour in
  the selection screen and in the race; AI karts get their own colours. The Kenney karts paint all
  parts from one colormap texture, so tint only the body colour (a shader that swaps the body
  hue, or a separate body material made in Blender), never wheels and exhausts.
- **Rennwagen: remove the built-in helmet.** A red-white helmet is part of its body mesh (no node
  to hide), so the toy driver clips into it. Cut it out in Blender (local). The 5 karts already
  hide their Kenney figure ("character" node, `hide_nodes`); check in the menu preview that no
  built-in figure shows in any vehicle.
- Keep Kart, Rennwagen, Oldtimer, Motorrad; later make them look better: textures (paint, decals,
  rubber, metal), maybe nicer 3D models. Local job (Blender, ComfyUI).
- Ours stay: Krankenwagen, Zug, and the toy vehicles that are drivers (Polizei, Motorrad, Flieger,
  Duplo-Flieger, Traktor, Jumbo).

## Ideas, 23 Nov 2026 (Johannes, not refined)

| Idea | Notes |
| --- | --- |
| Our living room as a free-drive world | Rebuild the real living room at toy scale: drive under the sofa and the bed, around the room; a race track through it too. Builds on the Wohnzimmer track. Also a gameplay-design playground for Johannes |
| Little toy city, "kids' GTA" | A small town to drive around freely: little missions, a paint shop for new kart colours, collectibles. Gentle, nothing violent. Now "Spielzeugstadt" above (1 Dec 2026) |

## From the new maps, 1 Dec 2026

- **Spielzeugstadt, rare stuck spots:** fixed 23 Dec 2026. In a tight corner the ball touched two walls and the floor; its grip held it
  until the helicopter came. `OpenAssist` now glides out toward a spot with a clear way, and the ball is slippery meanwhile (`Kart.set_slippery`).

| Area | Item | When |
| --- | --- | --- |
| Weihnachtsrunde | A hands-off kid touches the spiral's soft wall up to 3 times a race (radius 14 m, the race checks allow it); a wider spiral would need a bigger room | If it bothers him |
| Weihnachtsrunde | The train crosses only when no kart is within 70 m before the crossing; in a full race that can be rare. Watch whether he ever sees it | Next play |
| Spielzeugstadt | Picture jobs: built as the mode Einsatz, 24 Dec 2026 (more missions: see Kiez-Einsatz above). Done 1 Dec 2026: paint shop, castle hill with winding road, tunnel, town train with level crossings | Version 2 |
| Spielzeugstadt | The hill over the tunnel is not in the floor map (its roof is not "drive"; it could be a `deck` now) | If the guide ever needs it |
| Spielzeugstadt | The toy shop's south-west corner stands 1.0 m on the west street (`SHOP` in `tools/build_town.gd`, since 1 Dec 2026): move it about 4 m north-east together with the remote inside (`FINDS`) | Small |
| Tools | `track_overview.gd --tilt` fails (camera not in the tree yet); the straight top view works | Small |

## From the audit, 1 Dec 2026

Done the same day: checks, seeds, dead code, silent seats, rescue ends a boost, test code out of
`race.gd` / `explore.gd`, `SplitScreen`, track row for five tracks, magic rope, repeatable track
builds. What is left:

| Area | Item | When |
| --- | --- | --- |
| Code | Test helpers still inside `coop_help.gd` (about 75 lines, tied to the rope) and `menu.gd` (`_dev_shot`, `_dev_perf`, about 70 lines) | When they are touched |
| Code | `kart.gd` (970 lines): effect builders and engine sound are the cleanest parts to move out | When it is touched |
| Checks | `menu_check.gd` does not reach the finish screen, Entdecken's Gute Nacht, going back from the players page, or the 8 s silent seat | Next menu change |
| Builders | `living_room.gd` and `open_room.gd`: every furniture position sits inside functions, floor and walls are near copies; furniture on the road only warns | With the next indoor world |
| Speed | Some effects build their materials at first use (tickle bubble, present, rings): a hitch is possible, not measured | If a stutter shows |
| Tidy | Music as WAV (25 MB) could be OGG | Small |
| Playtest | The silent seat (8 s, then a 5 s fade; `SILENT_SEAT` in `menu.gd`): too short for him while he looks at the toys, or fine? Only the automatic checks have tried it | Next play |
| Playtest | A rescue now ends a running boost: does the kart feel stuck for a moment after the helicopter sets it down? | Next play |
| Checks | The co-op rope check allows the kid to be up to 10 % slower on the rope (the measurement is that noisy). A steadier measurement (longer windows, or the same seed with and without rope) would let the limit come back to 0 | Small |
| Checks | Smoke runs use a new seed each time and print it. If a check ever fails, replay it with `--seed=N` before changing anything | Standing note |
| Tidy | Local branches `plush-drivers` and `room-photo-colours` are fully merged and can go | Johannes says yes |

## From the review, 27 Nov 2026

| Area | Item | When |
| --- | --- | --- |
| Tuning | Boost share: 25 to 45 % of a race on Kurvenkurs, Wohnzimmer and Waldkurs (target once was 5 to 15 %). Fewer arrows or shorter boosts if it feels like too much | Johannes decides |
| UI | Pause menu: a kid can pick "Neustart" for everybody. A hold-to-confirm if it happens | If it happens |
| Items | ~~A leading kid's tickle has no target~~ | Done, 26 Dec 2026: it flies back to the next one behind |
| Input | Two pads of one model start as Kind when their saved modes differ; a per-seat memory would avoid dad's two presses | If two equal pads are used |
| Checks | The menu check only walks through "Rennen"; free drive's two seats and the 4 s / 5 s waits have no check | Next menu change |

## Entdecken (open living room), 24 Nov 2026

| Area | Item | When |
| --- | --- | --- |
| World | ~~A door between the living room and the Kinderzimmer~~ | Done, 25 Dec 2026: picture doors between all four open worlds (`PictureDoor`) |
| World | A race track that runs through the open room | **Built 26 Dec 2026**: Sofasprung |
| Play | Hide-and-seek: built on 25 Dec 2026 as "Verstecken" (the players themselves hide). Dad hiding the remote control is still open | Done |
| Play | Bricks and the brick jar in Entdecken (not wired yet; the yoga mat has turbo arrows). "Catch Papa" is built: "Fangen", 25 Dec 2026 | When he wants more to do |
| Play | A way up onto the sofa: built on 25 Dec 2026 (board, live film on the wall) | Done |
| Tuning | Pull toward the next thing: 22 % now; hands off he finds about 5 of 8 in 90 s. Lower it if it feels like autopilot | After he plays it |
| World | The race track "Wohnzimmer" was rebuilt on 23 Dec 2026 (over the sofa and the coffee table) in our room's colours; its layout is made up for the race | Done |
| Tech | Once on 24 Nov windowed runs quit silently with Vulkan for a while (D3D12 worked, later Vulkan too) | If it comes back |

## Found while building milestone 1

| Area | Item | When |
| --- | --- | --- |
| Test | Play with his small pad (only your Xbox pad and simulated pads so far) | Milestone 5 |
| Tuning | Kid mode after watching him: how strongly the stick answers, edge strip, AI gaps, Kid speed | Milestone 5 |
| Art | Vehicle proportions in FLUX pictures are off (police car, motorbike); fine for portraits, not for new views | If new vehicle views are needed |
| Art | Portraits also on the HUD and the finish podium (the menu has them since round ten) | Milestone 2 |
| Sound | Listen and tune: volume of music vs. effects, rumble, turbo sound. Real recorded sounds if the generated ones feel cheap | Milestone 2 |
| Sound | Volume slider instead of only music on/off | If needed |
| UI | Mouse support on the player selection page | If needed |
| UI | ~~3D podium on the finish screen~~ | Done, 25 Dec 2026 (`scripts/race/podium.gd`) |
| Look | ~~Rain and night in Entdecken too~~ | Done, 25 Dec 2026 (`OpenWeather`); in the Kiez-Einsatz the evening comes by itself |
| Tracks | Hills and banked curves on the generated track (needs a sloped floor collider) | Later |
| Tracks | Toy train on Kurvenkurs looks small from far away (bigger train needs bigger portals) | If he does not notice it |
| Tech | Wohnzimmer draws many separate furniture pieces (~200 fps vs 300+ outdoors): merge into fewer meshes if the projector PC struggles | If needed |
| Tech | Driving on the Kenney ramp and bump tiles (the kit's tile library has no collision for them) | With new tracks |

## From PLAN.md

| Area | Item | When |
| --- | --- | --- |
| Gameplay | Aimed items and weapons | After kid mode works |
| Gameplay | Battle mode, cups of 3 races | Milestone 4 |
| Gameplay | More tracks: living-room miniature, fantasy and comic worlds | Milestone 3 onward |
| Gameplay | Loopings and wall rides (a new kart controller with gravity along the track) | Later |
| Gameplay | 3 to 4 players | When needed |
| Gameplay | Unlocks, outfits, levelling; a few per session, no streaks | Later |
| Vehicles | More vehicle types, for example a space shuttle | Later |
| Vehicles | Toys only in fitting karts, so a figure never floats above a pickup: a "fits these karts" list per driver (or per kart: which seat style). For paper cards, a Codex picture of toy + kart together is an option; 3D toys mostly solve it. Johannes' idea, 22 Nov 2026 | Solved 23 Nov 2026: the pickup, truck, bus and jeep were removed, every kart left is one a toy sits in |
| Kids | Simple track editor or track colouring for him | Done: mode "Malen" (25 Dec 2026) |
| Input | Learner mode: stick steering plus a pickup button, lighter smart steering | When kid mode gets boring |
| Input | Tilt steering with a motion-sensor pad | Later |
| Input | DIY big-button box | Optional |
| Platforms | Steam Deck via Godot's Linux export | After milestone 2 |
| Platforms | Android tablet: touch zones left and right; split screen with one player per side | Later |
| Platforms | itch.io page, installer | Before sharing |
| Art | Art pass: toon shading, outlines (strong colours done in round ten; tune with `tools/make_strong_colors.py --strength`) | Milestone 3 |
| Art | New toys: photos, Codex turnaround views, `make_3d_toy.py`, `make_portraits.py` (see `docs/MODELS_3D.md`); living-room photo textures made with FLUX | When he brings a new toy |
| Art | Blender basics for you: move, scale and recolour a model | Optional backup |
| Tech | Graphics presets for projector and 1440p 144 Hz | Milestone 2 |
| UI | The player panel is at its height limit at 1080p: a new row needs space taken elsewhere | With the next menu change |
| Tech | Save file for unlocks | With unlocks |
| Tech | Git LFS once model and texture files grow | When the repo grows |
| Legal | Replace branded toys (Lego, licensed plush, picture-book characters) before a public release | Before sharing |
