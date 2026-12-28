# Graphics

How the picture is made since the graphics round (Dec 2026). Scenes keep plain, light materials; the
rich look is put on when a world loads, so the track and town builders stay simple and headless
checks never pay for it.

| Piece | File | What |
| --- | --- | --- |
| `SurfaceLook.dress(world)` | `scripts/track/surface_look.gd` | Runs at load (not headless): swaps plain materials for the shaders below, plants leaves, puts up the `StartGate`, calls `TownLook` for Spielzeugstadt |
| `Surf.of(color, Surf.KIND)` | `scripts/track/surf.gd` | Says what a toy colour is made of (wood, linen, plush, street ...). The kind travels in the colour's alpha; `assets/shaders/toy.gdshader` draws all kinds. New material = one enum entry + one branch in the shader |
| Road | `assets/shaders/road.gdshader` | Asphalt, kerbs, plastic and wooden barriers, trodden earth, ramps, start line |
| Lawn, turf | `lawn.gdshader`, `TurfField`, `turf.gdshader` | The lawn's ground, and tufts that always stand round each camera. A small map (`*_turf.res`) from the track builder says where grass grows |
| Trees, hedges, bushes | `Foliage`, `foliage.gdshader` | Leaf cards on real branches; palettes summer, autumn, beach, house |
| Far view | `Horizon`, `hills.gdshader`, `sky.gdshader` | Woods, meadows, snowy mountains, clouds |
| Rounded boxes | `BevelBox` | Every built box catches light on its edges |
| Waldkurs road | `tools/tile_road.gd` | Earth track along the old tile line. The Kenney tiles stay in the scene, invisible, for collision only, so driving is unchanged |
| Playground | `tools/track_play.gd`, `PlayLife` | Net, tower, slides, seesaw, bridge; what swings and bounces |
| Sea and beach | `BeachLife`, `sea.gdshader`, `beach.gdshader`, `Shore` | Waves that run up the sand and wet it, dunes, palms, dune grass, flags. `Shore` (GDScript) and `shore.gdshaderinc` hold the same coast line |
| Volcano and jungle | `DinoLife`, `lava.gdshader`, `jungle.gdshader` | Lava lake and streams, smoke, dinosaurs that move |
| Toy space | `SpaceLife`, `space.gdshader`, `saturn_ring.gdshader` | Night sky, planets, glowing road (`MAT_RAINBOW`, `MAT_NEON` in `road.gdshader`) |
| Fairground, Christmas room | `FairLife`, `XmasLife` | Rides, sleigh, flames (`flame.gdshader`); figures from `tools/make_fair_toys.py`, `make_xmas_toys.py` |
| Rain and night | `Atmosphere.weather`, `WeatherFall`, `RaceWeather` (races), `OpenWeather` (open worlds) | Light and sky: `RAINY`, `NIGHTLY` in `atmosphere.gd`, laid over each track's look. Road, lawn and toys read the global uniform `wetness`; barrier, hills and sea read `night`. `sky.gdshader` must not use `TIME`: the sky lights the scene and would be worked out again every frame |
| Paper world (Malen) | `paper.gdshader`, `paper_sky.gdshader`, `pop_up.gdshader`, `crayon_line.gdshader`, `crayon*.gdshaderinc` | Everything looks painted with wax crayons: grain, strokes that go to and fro, folded pop-up pictures (`tools/make_crayon_art.py`). `road.gdshader` has crayon barriers (`MAT_CRAYONS`) and the instance uniform `unrolled` for the show |
| Kart effects | `KartFx`, `jet.gdshader`, `bubble.gdshader` | Boost jets, tyre smoke and dust, skid lines, shield bubble |
| Frame rate | `SmoothPlay` | Under about 55 fps it removes one extra after the other: 1 soft bounce light, 2 reflections and 40 % of the turf, 3 less edge smoothing, 4 more turf, 5 and 6 lower resolution. Stays there until the game is closed |

## Looking at it
- `tools/look_shot.tscn`: pictures of any place without driving, also on a PC without a graphics card
  (usage at the top of `look_shot.gd`; `--fx=1` shows boost, drift and shield).
  `--load=1` also prints the heaviest view (triangles and draw calls, shadows apart). On 25 Dec 2026 every
  map measured so far was under 2 M triangles and 950 draw calls per view.
  26 Dec 2026, `--load=10`: Stadtrennen 2.1 M in 1168 (shadows 2.5 M in 1064), Sofasprung 0.8 M in 594 (shadows
  2.5 M in 1745). The heaviest so far: measure these two first on the real PC.
- On the real PC: `--smoke --perf=1` prints `PERF ... quality_step=N`; 0 means everything is on.
- `python3 tools/check_linux.py [--quick] [--only TEXT] [--jobs N]`: the scenarios of `check.ps1` on Linux.

## Textures
`make_surface_textures.py` (ambientCG, CC0), `make_foliage_textures.py`, `make_clouds.py` (Blender),
`make_puffs.py`. They carry no colour of their own; the game's toy colours tint them.

## Good to know
- `Surf.GLOW` makes a colour shine (lamps, neon). `ToyParts.thrifty = true` in a track builder gives small balls fewer
  corners and big ones more; it halved the triangles of the biggest scenery meshes.
- In shaders never use `pow()` on something that can be negative (vertex colours at edges too): the PC draws
  black dots with a white haze round them. Clamp with `max(x, 0.0)` or multiply.
- `Game.quit_clean()` ends the process directly on a PC with a screen: Godot 4.7 can hang at exit while
  it still compiles shaders in the background.
- The houses in Spielzeugstadt and the racing car were left alone in this round.
