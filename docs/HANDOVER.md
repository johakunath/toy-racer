# Handover

Updated 30 Dec 2026. What is current comes first; the rounds up to 26 Dec are in [HANDOVER_HISTORY.md](HANDOVER_HISTORY.md).

## Start here

The Kart and the town houses from the PC and everything the cloud sessions built between 23 and 26 Dec 2026 are one version
since 28 Dec. Still open, in this order:

1. **Listen:** sirens, animal voices, piano, the tunes of the new maps. None of them has ever been heard.
2. **Couch tests:** one short one stands in each entry below and in the history.
3. **Frame rates:** `tools/frame_rates.py` with nothing else open (20 minutes). Measured on 28 Dec with two players at 1920x1080 (average / slowest 1 %):
   Stadtrennen 116 / 71 fps, Spielzeugstadt 164 / 116, at night 152 / 102. Sofasprung, Weihnachtsrunde and the rest are not measured.
   If the rate drops, the game turns effects down by itself (`SmoothPlay`).
A failed check that prints a seed can be replayed with `--seed=N`.

## 30 Dec 2026: code review and clean-up

Nothing new to play. Two bugs in the Baustelle are gone, saving is safer, and the next change is easier.

- **Bug:** in "Freies Baggern" a scoop was lost, with script errors, when somebody changed the vehicle while the earth was in the air.
  `SiteGame.later()` and `throw()` now take the vehicle they need and what happens when it is gone.
- **Saving:** `SafeFile` keeps last evening's copy (`.backup`) and moves an unreadable file aside (`.damaged-<time>`) instead of writing over
  it. `FamilySave` (`Game.family`: options, stickers, album, times, drawings) and `SiteSave` (`Game.site`) use it. The Baustelle remembers project
  and phase by name (`SitePlan.names_of`, `place_of`), so the plan may grow. `tools/save_check.gd` damages and restores both files.
- **Checks:** `tools/check.ps1` and the cloud run the same `tools/check.py`: several runs at a time, 600 s at most for each. The list is
  `tools/scenarios.json`. A lambda that outlives its node counts as a failure now.
- **Modes:** `scripts/core/modes.gd` is the one table for the menu's cards, titles, hints, options, scenes and `--mode=`.
- **One drive loop** for all open-world modes: `Explore._drive_one()`.
- **Smaller files:** `KartParts` (flames, sparks, shield) out of `kart.gd`, `MenuSmoke` (pictures of the menu) out of `menu.gd`.
- **How it was tested:** same seeds before and after gave the same numbers in all modes. The whole list on 30 Dec: 198 of 199. The one
  failure was a second bug: a kart that drove into its own tipped load was buried and needed the helicopter (2 of 18 runs of free digging).
  `Earth.carry()` puts it back on top at once now: 36 of 36 runs clean, and all Baustelle checks again.

## 30 Dec 2026: new mode "Baustelle" (Große Baustelle)

![](img/baustelle-2026-12-30.jpg)

- **What it is:** a card of its own in the menu. A muddy field (96 x 96 m) in the toy town becomes a district in seven projects with 25
  phases: Straße, Haus, Turm, See, Sprungschanze, Brücke, Spielplatz. Bulldozer, roller, digger, tipper, mixer, crane and fire engine;
  the game puts everybody into the right vehicle. The earth from the pits becomes the hill they jump from. At the end 8 animals are fetched
  to the playground, then "Freies Baggern": six plates change the vehicle, dig anywhere.
- **How long:** two perfect bots need about 13 minutes for everything, one alone longer; two kids who only mash keys 5 to 8 minutes per project.
- **It goes on another evening:** `user://site.dat` (ground, project, phase, crane pieces), written at every phase and on leaving.
  "Neu anfangen" keeps the old district as `site.dat.old`.
- **No task does itself:** machines aim by themselves, but nothing moves without a key (`--lazy=1`). One held key is enough to get
  through (the way takes over after some seconds of circling), and for a kid a tap on left or right counts as a scoop.
- **Earth** (`Earth`): 129 x 129 heights, drawn by one shader, physics follows. Split screen at 1920x1080: 210 fps on average, slowest 1 % 104.
- **A new project** is one entry in `SitePlan.PROJECTS` plus its zones; a new kind of work is one file in `scripts/site/works/`.
  Its sticker: `Album.SITES` and `tools/album_art.gd`.
- **New vehicles:** Kipper, Raupe, Walze (`tools/blender/build_site_vehicles.py`), only driven here.
- **Not heard yet:** the sounds are borrowed from other modes; the music is the one of Spielzeugstadt.
- **Checks:** the whole list once, 196 of 198. The input check had a loading error (`game.gd` named `SiteSmoke`, fixed, passes). Verstecken in the
  toy town with left held ran out of its 420 s (it needs 326 to 439 s since the open maps are slower); its limit is 560 s now and the same seed passes.
  The whole list was not run again after that; the input, menu, resume and hide-and-seek checks were, and the exported game plays the Baustelle.
- **Couch test:** does he understand that the lorry must stand near the digger? Which project does he want again? Is any phase too long?

## 29 Dec 2026: after playing with his son: the car accident, real work in every Einsatz, slower open maps

![](img/unfall-2026-12-29.jpg)

- **New mission "Der Zusammenstoß"** (`data/missions/unfall.tres`, `CrashJob`): police put up cones, the fire engine sprays the flames,
  the cars are tugged apart, the ambulance brings plasters. `premiere = true`: the next evening begins with it until it has been done once.
- **No job does itself any more.** It was never the "Kind" setting: every job had timers that pressed for him and hands that pulled to
  the goal. Now water, brush, crane and so on work only with his keys. After 4 s without a key the stage shows which keys to press; the
  longer a job takes, the more easily it settles on the target after he lets go. The garage waits for his pick, too.
  If one of two players puts the pad down, the other one's keys move both things after 6 s.
- **`JobBot`** is the checks' pair of hands (only in smoke runs). `--lazy=1`: nobody touches a key for 45 s at each job; fails if it got done.
- **Text for the grown-up:** a line per mode in the menu, the mission's name on the phone, one line per job step (`JobText`; the checks
  fail when a step waits without one), "Folgt den Pfeilen" at the start of a drive.
- **Leitstelle:** deleted on 30 Dec at Johannes' request (confusing, no driving): code, scene, pictures, checks.
- **Open maps** (Entdecken, Einsatz, Verstecken, Fangen, Sandkasten): a third slower at every Tempo (`Game.OPEN_SPEED`), the kid's kart
  eases off while he steers, left and right held together steer to the side pressed last. Circle with a key held: 10.1 -> 6.8 m wide at Kid
  speed. Races and Malen are unchanged. The gentle pull along the arrows in the Einsatz is still there.
- "Stuck" (`OpenAssist`) is measured against the kart's own speed now: the helicopter fetched tired, slow karts in Fangen that were fine.
  Runners in Fangen tire sooner, so no chase takes over 90 s at the lower speed.
- **Checks:** the whole list once (190 of 195), then every open-world, Einsatz, Leitstelle and menu check again after the fixes: all pass.
  Three runs of the house mission had passed but hung on quitting (killed after 600 s); it did not happen again in 13 more runs. Watch for it.
- **30 Dec, after deleting the Leitstelle:** the whole list again (186 of 187). The failure led to painting in Malen, which had become slower by
  mistake; it has its old speed back (`DrawGame._find_the_way`), and every open-map, Malen, Einsatz and menu check passes with that.
- **Couch test:** does he find his way with one key? Is any job too long now? (Mashing alone, the boulders take nearly 4 minutes.)

## 28 Dec 2026: PC and cloud versions joined (Kart, town houses, bakery mission)

Pictures: [img/shots-2026-12-22/](img/shots-2026-12-22/) (Kart, houses). The bakery mission now: ![](img/baeckerei-2026-12-28.jpg)

- **The Kart is the one from the PC** (`tools/blender/build_kart.py` -> `assets/models/karts/kart.glb`): hot-rod body that takes the
  player's colour nearly everywhere, two exhaust pipes, a steering wheel that turns. Boost flames and the new jets come out of the
  pipes (`exhaust-*` markers), stickers sit on `sticker-*` markers; karts without markers work as before. The cloud's flat go-kart
  of 23 Dec is not used: Koba sat on top of it, Schnecki and the T-Rex poked through the seat. `build_open_karts.py --only gokart` builds it.
- **Every toy fits:** `driver_fit` in a kart's `.tres` moves, sizes and tips single toys. Koba has a seated model for vehicles
  (`loewe_fahrer.glb`, `tools/blender/seat_koba.py`); looked at in all ten vehicles a toy can sit in. The standing one stays in the living room.
- **Spielzeugstadt:** nine houses, fire station, toy shop, car wash, paint shop and car park are Blender models
  (`tools/blender/build_town_buildings.py`, `town_halls.py`, shared parts in `town_parts.py` and `toy_kit.py`). `build_town.gd` places
  them (`HOUSES`) and keeps the solid walls; in front of each house 1.9 m are solid. The ice cream shop stands 7 m further west.
  The four trees that hid the plain station are gone. At night the windows are lit (`TownQuartersLife.evening_falls`).
- **Bakery mission:** the flat front that stood before the bakery in every mode is gone. The flames sit in the real windows, and the
  wall to rebuild belongs to a baking oven beside the house (`oven` in `build_rescue_toys.py`). `front.glb` is not used any more
  (kept; deleting needs the owner's OK).
- **Bin mission:** its camera stood inside the toy shop. `RescueSmoke` now fails when a mission's camera looks at a wall.
- **Stuck karts in the living room:** the grippy ball jammed between a sofa leg and the wall. The cloud's fix (`Kart.set_slippery`,
  `open_spot(pos, clear_way)`) does the same as the one begun on the PC, so that one was dropped. 40 runs with two
  kids mashing buttons (30 there, 10 in town, the four seeds that had failed among them): no rescue at all.
- **After moving a house:** `build_town.gd`, then `build_world_race.gd`, then all missions. The 16 things "in the way" that the
  Stadtrennen build lists now are kerbs, the railway and the car park, the same as before the new houses.
- Blender 5.3 on the PC: `build_open_karts.py` and what borrows its helpers run there again (`sharp()`).
- Godot left vertex colours off on some imported materials, so `toy_kit.py` paints with one small palette texture per model. A part
  that brings its own UV map turns the whole model white (3D text did).
- **Checks:** all of `check.ps1`, split over ten processes. Every race, world and mission run passed (183 of them). The parse check failed:
  `build_garden.gd` borrowed `_along` and `C_BLACK` from `build_town.gd`, which had dropped them. Both are in the garden builder now,
  garden and sandpit build the same as before, and `check.ps1 -Quick` passes.

## How you start it

| You want to | Do this |
| --- | --- |
| Play | Double-click **Toy Racer spielen** on the desktop |
| Open the project in Godot | Double-click **Toy Racer in Godot** on the desktop, then press F5 to play |
| Leave a race | Start button on a pad, or Esc: Pause, then **Menü** |
| Leave the game | **Ende** on the first menu page |
| Window instead of full screen | F11 |
| Game opened on the monitor, not the projector | Win + Shift + arrow key moves it to the other screen |

## Controls

| | Kind (kid mode) | Profi (full mode) |
| --- | --- | --- |
| Steer | Either stick, D-pad, or LB / RB | Left stick or D-pad |
| Gas | Cruises by itself; A or RT = full speed | RT or A |
| Brake, reverse | Not needed | LT or B |
| Drift | No | Hold RB in a curve; after 1 s you get a small boost when you let go |
| Star (boost) | Fires by itself | X or LB |
| Horn | B, X or Y | Y |
| Keyboard 1 | A / D steer, W full speed, other keys honk | W gas, S brake, A / D steer, Space drift, E star, Q horn |
| Keyboard 2 | Left / right steer, up full speed | Arrows, `.` drift, Enter star, `,` horn |

In kid mode he steers himself. A helper catches the kart near the edge and steers it back, the
edge strip slows it a little, and it cannot hit the walls hard or turn around.

## What works

- **Racing:** 14 tracks (indoor, garden, farm, forest, fairground, beach, dinosaurs, space, bathroom, snow, city), 1 or 2 players in
  split screen, 0 to 3 other drivers, Tempo Kind / Normal / Schnell, sun, rain or night, five cups, time trial with a ghost,
  free drive, a podium after every race.
- **Open worlds (Entdecken):** living room, Spielzeugstadt, garden, Kinderzimmer, joined by picture doors. In them also Verstecken
  and Fangen. Sandkasten: everybody fills one jar.
- **Einsatz:** 25 rescue missions in evenings of three.
- **Malen:** he scribbles a line and drives on it.
- **Sticker album** for everything he has seen and done.
- **Kid mode:** cruises by itself, steers with him, soft walls, no clock, no losing, help when he is behind or stuck.

## Checked automatically

`tools\check.ps1` (on the PC) and `tools/check.py` (cloud) are the same list: names, every script and scene loads, pad mapping,
menu walk, save files, and races, worlds and missions with kids who press nothing, hold one key or mash all of them. At Kid speed no
kart may need a rescue. `tools\export.ps1` builds the exe and starts it; `tools/export_check_linux.py` plays every track, world and
mission in the packed game (cloud).

## Not verified, or known weak spots

- **Sounds and voices** of everything built since 23 Dec 2026 have never been listened to.
- **Frame rates** are measured on the PC only for Stadtrennen, Spielzeugstadt and the Baustelle (numbers in the entries above and in
  docs/GRAPHICS.md). Sofasprung and Weihnachtsrunde are the next heaviest.
- How the cloud-built tracks and worlds feel in motion: only the couch can tell.
- Real controllers in the new modes; two players on one keyboard are tested with simulated keys only.

## The 5-minute couch test

Plug in both controllers first. Sit so that he is on the left.

1. **Minute 1, free drive, him alone.** Freie Fahrt, Weiter. He presses any button on his pad,
   leave "Kind", press A. Say nothing and watch: does he use the stick or the buttons? Does he find
   the horn? Does he drive into a star?
2. **Minute 2 to 4, one race.** Pause (Start), Menü, Rennen, Tempo "Kind", Gegner 3, Weiter. Both
   press a button. You switch your panel to "Profi", both press A.
   Watch: does he look at his own half? What does he do when a kart passes him? Does he notice
   that he cannot crash?
3. **Minute 5, the finish.** Let him press the button on the finish screen himself.
   Does he pick Nochmal?

Write down, right after:

| Question | Answer |
| --- | --- |
| Stick or buttons? | |
| Did he look at his half? | |
| Did he ask for another race? | |
| What made him laugh? | |
| Where did he give up or get bored? | |
| What felt wrong for you in Profi mode? | |
| Too loud, too quiet, annoying sounds? | |

Tell Claude the answers by voice; they become the tuning list.

## What is next

The list at the top of this file, then what the couch tests show. More maps can wait: BACKLOG.md has the ideas.

## Notes for the next Claude session

- Read CLAUDE.md first. The Godot MCP server is configured in `.mcp.json` (its file was broken
  until 30 Dec 2026, so it has never been used); the Godot command line works without it.
- Tuning knobs are listed in CLAUDE.md under "Common jobs".
- Screenshots need a visible window: a covered or minimised window returns a stale picture.
- Leak notices when Godot quits (`resources still in use at exit`) come from sounds still
  playing; they are not script errors and the checks ignore them.
- `tools/.venv` and `tools/.cache` (1.1 GB of cut-out models) are not in git. Recreate with
  `python -m uv venv tools/.venv --python 3.12` and `uv pip install --python tools/.venv/Scripts/python.exe -r tools/requirements.txt`.

### Lessons from the art rounds (6 to 10)

- The asset lessons are also in the global skill `local-game-assets` (`~/.claude/skills/`, outside
  the repo, with copies of the reusable scripts) so other games benefit. Add new lessons there too.
- Pick the tool by the job: Codex for four matching views; Pixal3D (local ComfyUI) for round,
  soft toys; Blender from simple shapes for blocky Duplo toys; FLUX.2 klein (local) for
  portraits, textures and small edits of one view. FLUX turnaround sheets fail.
- FLUX follows the reference picture closely. A wrong-looking result usually means the
  reference looks like that (the "fox" is a brown plush). Add a word hint only where the name
  matters (`HINTS` in `make_portraits.py`). Put transparent references on white first.
- ComfyUI scripts use a server that is already running. If Johannes has ComfyUI open and closes
  it, the run dies halfway: rerun only the missing ids.
- FLUX takes about 40 s per 768 px picture on the RTX 4070 (it swaps the text encoder);
  Pixal3D 5 to 10 minutes per model. Run them one after another, never two GPU jobs at once.
- Pixal3D textures come out dark: the colour match only brightens. Vehicles are sized by length.
- Godot: vertex colours need `vertex_color_is_srgb = true`, or they look washed out. AgX at its
  default contrast makes everything pastel. Kenney kits colour everything through one
  `Textures/colormap.png` per kit.
- Never read photos directly: contact sheets are enough to see what is in them. The 37 photos
  in `photos/toys/` show 8 toys; the unlisted ones are side and top views (good references).
