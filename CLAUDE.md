# Toy Racer

Mario Kart-style racing for Johannes and his 4-year-old son. Windows PC, played on a 1080p projector.
The owner is not a programmer: never ask him to use a terminal. Do installs, git, config, builds and
checks yourself. Give him steps only in the Godot editor or on websites.

## Stack
- Godot 4.7.2 stable, standard build, GDScript 2.0, no C#. Forward+, Jolt physics, physics interpolation on.
- Godot exe: `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe` (export templates installed).
- Base: Kenney Starter Kit Racing (MIT code, CC0 assets). Also CC0 from Kenney:
  Toy Car Kit (trees, gate). Licences in `licenses/`.
- Repo: github.com/johakunath/toy-racer (public). No GitHub Actions; all checks run locally.
- `tools/.venv` (Python 3.12: rembg, Pillow) only for photo cut-outs and sound generation.
- Godot MCP server (Coding-Solo/godot-mcp) is configured in `.mcp.json`.

## Folder map
| Path | What |
| --- | --- |
| `scripts/core/` | `game.gd` (autoload `Game`: mode, speed, track, players, catalog, cups), `Modes` (table of everything there is to play), `FamilySave` (`Game.family`: options, stickers, album, times, drawings), `SiteSave` (`Game.site`), `SafeFile` (backup, damaged files), `music.gd` (autoload `Music`), `LoopSound` (sounds that go on; never loop a loaded one), `DriverDef`, `KartDef`, `TrackDef`, `WorldDef` (Entdecken worlds), `Cups` (which races a Pokal has) |
| `scripts/input/` | `Intent`, `InputSource` (keyboard, pad, AI, test, `ExploreBot`), `Assist` (kid/full), `OpenAssist` (no racing line), `LineFollow` |
| `scripts/kart/` | `Kart` (rolling-ball arcade physics, items, tricks), `KartVisual`, `DriverRig` (3D model or paper card), `Items` (item set and odds), `Giant` (item "Riese"), `ToyLook` (rim light, clear coat), `KartPaint` (Kart body in the player's colour), `LoopRide` (auto looping), `TubeRide` (tube slide), `KartParts` (flames, sparks, shield), `KartFx` (boost jets, smoke, skid lines), `Headlights` |
| `scripts/track/` | `Track` (racing line lookups), `RoadBuilder` + `TrackKit` (road mesh, stars, pads; used by the builders and by Malen), `TrackProgress` (laps, or A to B with `finish_s`), `BoostStar`, `BoostPad` (turbo arrows), `Brick` (toy bricks, placed by the race), `Atmosphere` (light, sky, rain and night) + `WeatherFall`, `SurfaceLook` + `Surf` (materials put on at load), `Foliage`, `TurfField`, `Horizon`, `StartGate`, `Scatter` (trees), `GrassField`, `Pond`, `ToyMotion` (background life), `Roadside` (props, watching toys), moments (`ToyTrain`, `Tunnel`, `PillowFort`, `ForestFriends`, `GardenLife`, `PlayLife`, `BeachLife` + `Shore`, `RoomLife`, `DinoLife`, `SpaceLife`, `BathLife`, `FairLife`, `FarmLife`, `AlpineLife`, `ForestLife`, `ParkLife`, `RideLife`, `CoveLife`, `XmasLife`, `LevelCrossing`), `WorldTrack` + `StreetCrowd` (Stadtrennen: a race through an open world) |
| `scripts/explore/` | `explore.gd` (mode Entdecken: open living room, 8 lost things, friends, bedtime), `ExploreSmoke` (its checks), `Explorer`, `LostThing`, `ToyFriend`, `OpenMap` (floor grid with ground heights, ways round furniture), `OpenWeather` (rain and night), `PictureDoor` + `DoorWipe` (from one world into another), `TownLife` (fountain, car wash, paint shop), `TownTrain`, `TownLandmarks` (hospital, museum, swing), `TownQuartersLife` (zoo, airfield, rubber lamps), `TownLook` (town's and garden's lawn, trees, streets at load), `GardenWorld` (what lives in the garden), `KidsRoomLife` + `FloorPlay` (Kinderzimmer: lamp switch, piano, dominoes, paint), `RoomEvening` (dusk outside the living room). `scripts/arena/`: Sandkasten (`BrickArena` extends `Explore`, `BrickJar`, `BrickFigure`, `ArenaMole`, `SandLife`, `ArenaSmoke`). `scripts/hide/`: Verstecken in the Entdecken worlds (`HideGame` extends `Explore`, `HidePlace`, `HideHud`, `HideSmoke`). `scripts/tag/`: Fangen (`TagGame` extends `Explore`, `LiveField`, `FoamHand`, `BubbleTrail`, `TagHud`, `TagSmoke`) |
| `scripts/rescue/` | `rescue.gd` (mode Einsatz: call, garage, drive, job, home), `RescueJob` + `HoseJob`, `PlasterJob`, `FollowJob`, `LadderJob`, `DucksJob`, `BrushJob`, `DigJob`, `PullJob`, `CatchJob`, `RocketJob`, `ScarfJob`, `SearchJob`, `HeliJob`, `LightsJob`, `FoamJob`, `PitJob` + `MixerJob` + `CraneJob` (share `BuildingSite`), `EggJob`, `FlowerJob`, `NeckJob`, `PumpJob`, `TowJob`, `TreeJob` (`CraneRig`), `CrashJob`, `JobText` (line per step), `JobBot` (plays in checks), `RescueStage` (one camera for both), `WayTrail`, `RescueSmoke`. |
| `scripts/site/`, `scripts/draw/` | mode Baustelle: `SiteGame` (extends `Explore`), `SitePlan` (what gets built, where, in which phases), `Earth` + `SiteZone` (ground that changes shape, with a planned height), `SiteWorld`, `SiteBuild` (crane pieces), `SiteRig` (a vehicle's tools), `works/` (one file per kind of work), `SiteBot`, `SiteSmoke`. Mode Malen: `DrawGame` (extends `Explore`: the sheet, the crayon, the show), `CrayonStroke`, `Drawing` (line and pictures, kept in the settings), `PaintedLine` (scribble to racing line, bridges), `DrawnTrack` (builds the track at runtime), `PaperWorld` + `PaperLife`, `PaintedMap`, `DrawHud`, `DrawSmoke` |
| `scripts/race/` | `race.gd` (builds the race at runtime), `RaceSmoke` (its headless checks), `SplitScreen` (player halves, shared with Entdecken), `Racer`, `ChaseCamera`, `RaceWeather` (lanterns, rain sound), `SmoothPlay` (quality steps when the frame rate drops), `CoopHelp` + `MagicRope` (rope and gifts from dad), `Podium` + `Trophy` (after the race), `Ghost` + `GhostRun` (time trial: the best drive comes along), `RainbowRoad` (item "Regenbogen") |
| `scripts/ui/` | `menu.gd`, `MenuSmoke` (its pictures), `MenuStyle` (console look), `MenuBackdrop` (track flyover), `KeyHints` (key pictures), `PlayerSlot`, `PlayerHud`, `FinishScreen`, `PauseMenu`, `KartPreview`, `UiKit`, `AlbumBook` + `StickerView` + `StickerPop` (sticker album; what is in it: `scripts/core/album.gd`, pictures: `tools/album_art.tscn`) |
| `scenes/` | `menu.tscn` (main), `race.tscn`, `kart.tscn`, `boost_star.tscn`, `tracks/kurvenkurs.tscn`, `tracks/waldkurs.tscn`, `tracks/riesenrunde.tscn`, `tracks/wohnzimmer.tscn`, `tracks/gartenrunde.tscn`, `tracks/weihnachtsrunde.tscn`, `tracks/spielplatz.tscn`, `tracks/sandburg_strand.tscn`, `tracks/dino_vulkan.tscn`, `tracks/sternenbahn.tscn`, `tracks/piratenbad.tscn`, `tracks/bergab.tscn`, `tracks/stadtrennen.tscn`, `tracks/sofasprung.tscn`, `explore.tscn` + `worlds/wohnzimmer_offen.tscn`, `worlds/spielzeugstadt.tscn`, `worlds/garten.tscn`, `worlds/kinderzimmer.tscn`, `arena.tscn` + `worlds/sandkasten.tscn`, `draw.tscn` (Malen), `site.tscn` (Baustelle) |
| `data/drivers/`, `data/karts/`, `data/tracks/`, `data/worlds/`, `data/missions/` | one `.tres` per driver / kart / track / Entdecken world / rescue mission; the game lists these folders at start |
| `assets/` | `ui/` (logo, splash, icon), `props/`, `models/toys/`, `models/karts/` (built by `tools/blender/build_open_karts.py`), `models/dinos/` + `models/space/` (`tools/make_dinos.py`, `make_space_toys.py`), `models/bath/` (`make_bath_toys.py`), `models/farm/` (`make_farm_toys.py`), `models/forest/` + `models/zoo/` (`make_forest_toys.py`, `make_zoo_toys.py`), `models/kids/` (`make_kids_toys.py`), `models/rescue/` (`tools/blender/build_rescue_toys.py`, `build_yard_toys.py`, `build_mission_toys.py`), `kenney_racing/`, `kenney_toy_car_kit/`, `paper/` (toy cut-outs), `sfx/`, `fx/`, `icons/`, `surfaces/` + `shaders/` |
| `photos/toys/`, `art/toys/` | toy photos + `pairs.json` (front/back); drawn pictures (Codex) win over them, brief `docs/ART_BRIEF.md`. Not imported |
| `tools/` | check (`check.ps1` starts `check.py`; the cloud runs it directly; the runs: `scenarios.json`), `save_check.gd` (damages and restores the save files), export (`export_check_linux.py` plays everything in the exported game, in the cloud), `look_shot.tscn` (pictures without driving), `lane_check.gd` (scenery on the road), `drawn_track_check.gd` (scribbled lines become roads), `requirements.txt` (venv), track builders (+ `living_room.gd`, `track_nature.gd`, `track_forest.gd` (Waldkurs), `track_moments.gd`, `track_garden.gd`, `track_play.gd` + `track_park.gd`, `track_beach.gd` + `track_cove.gd`, `track_dino.gd`, `track_space.gd`, `track_bath.gd`, `track_fair.gd` + `track_rides.gd`, `track_farm.gd`, `track_alpine.gd`, `track_room.gd` (Wohnzimmer), `track_xmas.gd`, `track_xmas_room.gd`, `tile_road.gd`, `track_overview.gd` top view), `world_race.gd` + `build_world_race.gd` (Stadtrennen: a race through an open world), `build_town.gd` + `town_quarters.gd` (Spielzeugstadt; its houses: `blender/build_town_buildings.py`, run that first), `blender/build_kart.py` (the Kart; the other vehicles: `build_open_karts.py`), `build_garden.gd` (Garten), `build_kids_room.gd` + `kids_room.gd` (Kinderzimmer), `build_sandbox.gd` (Sandkasten), `vehicle_sheet.tscn`, cut-out and sound generators |
| `docs/`, `builds/` | PLAN, DECISIONS, BACKLOG, HANDOVER; `mockups/` (sketches) / exported game (not in git) |

## The one architecture rule
Devices never talk to karts. `InputSource` (device or AI) -> `Intent` (steer, accelerate, brake,
drift, use, horn) -> `Assist` (per player: kid or full) -> `Kart`. New controllers, AI and assists
plug into that chain. The racing line (`Path3D` "RacingLine" in the track scene) drives smart
steering, AI, laps, places, reset and the start grid.

## Checks (run before every handover)
```
powershell -ExecutionPolicy Bypass -File tools\check.ps1        # names, parse, pads, menu, saving, headless runs of everything; 9 at a time, about 40 min: run it in the background
powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Quick # parse + one race; -Only "Baustelle|Malen": the runs with these words
powershell -ExecutionPolicy Bypass -File tools\export.ps1       # builds\ToyRacer.exe + start tests
```
- Headless race by hand: `godot --headless --path . --fixed-fps 60 res://scenes/race.tscn -- --smoke`
  Options after `--smoke`: `--players=1|2 --control=kid|full|mixed --input=none|left|right|random|gas|skilled
  --mode=race|free|trial|explore|hide|tag|rescue|draw|site --speed=0|1|2 --weather=0|1|2 (sun, rain, night) --ai=0..3 --track=<id in data/tracks> --seconds=N --trace=T --driver=N --laps=N (default: the track's, at most 3)
  --team=1 --cup=1|<id in Cups> --coop=1 (dad tows and gifts) --finish=1 (Entdecken to the end) --world=<id in data/worlds> --mission=<id in data/missions> --wish=<id> (evening that begins with it) --lazy=1 (no job may do itself) --drawing=0..3 (race on a painted track) --from=<project>[.phase] --upto=<project> --free=1 --resume=1 (Baustelle) --looks=1 (build the decoration too, so its script errors show) --item=giant|rainbow|... (every star gives it) --seed=N`.
  Prints `SMOKE seed=N` (same seed = same run, to replay a failure) and `SMOKE RESULT: PASS|FAIL`.
- Look at the game: same command without `--headless`, plus `--windowed --shot=<png> --shot_at=<s|finish>`
  (race) or `res://scenes/menu.tscn -- --windowed --shot=<png> --page=mode|options|players` (menu).
  Read only the saved PNG, never asset files.
- Frame rate: windowed with `--disable-vsync` and `-- --smoke --perf=1 --seconds=25` prints a `PERF` line. All maps, slowest first: `tools\.venv\Scripts\python.exe tools\frame_rates.py` (PC, 20 min).
- Test and screenshot runs never write `user://settings.cfg` (`Game.save_enabled`).
- Tool scripts run with `--script` are compiled before autoloads exist: do the work in `_process`,
  and do not name classes that use `Game` (see `tools/menu_check.gd`).

## Rules
1. Godot 4.7 APIs only. No Godot 3 names (`KinematicBody`, `yield`, `export var`, `.instance()` ...);
   `tools/check.py` scans for them. Typed GDScript.
2. Every change passes the headless script parse and a headless run of the race scene before
   handover. A change is not done until `tools\check.ps1` prints ALL CHECKS PASSED.
3. Never read asset files into context (`assets/`, `photos/`, `*.glb`, `*.png`, `mesh-library.tres`,
   `scenes/tracks/*`: generated, large).
   Use the tools and look at screenshots or contact sheets instead.
4. Ask the owner before deleting files, using paid tools, or changing a decision in `docs/DECISIONS.md`.
5. Kid mode promise: he never loses control, never gets stuck, never has to wait. Any change to
   steering, physics or the track must keep the kid races in `check.ps1` at zero resets.
6. UI: icons plus short German labels; playable without reading, one short line for the adult where a picture does not explain itself. Code, comments and docs in English.
7. Commit after each working step, push to `origin main`. Update `docs/HANDOVER.md` at session end.
8. New driver = one `.tres` in `data/drivers/`; new kart = one `.tres` in `data/karts/`. No code change. New mode = one entry in `scripts/core/modes.gd`, its scene, icon and sticker; open-world modes drive their players with `Explore._drive_one`.
9. Tracks are generated, never hand-edited: `tools/build_round_track.gd` (points on a smooth line,
   road mesh built from it) and `tools/build_track.gd` (Kenney tiles). Edit, run, check, commit.
10. Keep this file under 100 lines; details go in `docs/`.

## Common jobs
- New toy photos: put `<name>-front.jpg` / `<name>-back.jpg` in `photos/toys/` (or add to `pairs.json`),
  run `tools\.venv\Scripts\python.exe tools\make_paper_drivers.py`, then import and check.
  3D model and menu portrait: docs/MODELS_3D.md and the global skill `local-game-assets`.
- Rebuild a track: `godot --headless --path . --script res://tools/build_round_track.gd` (all round tracks,
  or `-- --track=<id>`), or `build_track.gd` (Waldkurs). After adding a `class_name`, run `godot --headless --import` once.
- Open living room (Entdecken): `godot --headless --path . --script res://tools/build_open_room.gd` (layout in
  `tools/open_room.gd`, what stands on it in `open_room_decor.gd`, hiding spots and friends at the top of the builder). Smoke: `--mode=explore`.
  Its 8 lost things: `blender -b --python tools/blender/build_lost_things.py -- --out assets/models/finds`.
- Graphics (materials, grass, trees, effects): docs/GRAPHICS.md. Light, sky, weather per track: `scripts/track/atmosphere.gd`.
- Regenerate sounds / music: `tools\.venv\Scripts\python.exe tools\make_sfx.py` / `make_music.py`.
  Audio buses (Music, Effects, Engines) in `default_bus_layout.tres`; split screen adds Player1/Player2 at runtime.
- Horn tricks per vehicle: `horn_trick` in the driver or kart `.tres` (`scripts/kart/horn_trick.gd`).
- Tuning knobs: speeds in `game.gd` (`SPEED_FACTOR`), kart feel in `kart.gd` (constants at the top),
  kid assist in `assist.gd`, AI and catch-up in `race.gd` (`_update_pacing`), cameras in `chase_camera.gd`.

## Docs
- [docs/PLAN.md](docs/PLAN.md): the plan and milestones (source of truth for scope).
- [docs/DECISIONS.md](docs/DECISIONS.md): decisions; change only with the owner's OK.
- [docs/BACKLOG.md](docs/BACKLOG.md): everything that waits.
- [docs/HANDOVER.md](docs/HANDOVER.md): what works, what is next, the couch test.
- [docs/RESEARCH.md](docs/RESEARCH.md): ranked research on reaching Mario Kart quality (notes in `docs/research/`).
