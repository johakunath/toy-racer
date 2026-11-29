# Plush toy 3D handoff

## Goal

Create seven recognizable 3D toy drivers for Toy Racer from the finished turnaround
drawings, then fit them into the game's existing karts. This packet is for the next
local modeling session in `C:\Users\Johannes\AI projects Local\Toy Racer`.

## Current state

The owner approved the drawings and requested a longer, rounder snail snout. That
correction is saved in the four snail files. The current delivery is 28 transparent
1024 x 1024 PNGs with matching heights, margins and ground lines.

Read `CLAUDE.md`, `docs/MODELS_3D.md` and this file first. Inspect the current Git
status before continuing. The artwork was initially committed as `188f14c`.
The source photos are local, untracked files in `photos/toys/`.

## Approved inputs

Every id below has `art/toys/turnaround/<id>-front.png`, `-left.png`, `-back.png`
and `-right.png`. Left profiles face left and right profiles face right.

| Id | Menu name | Pose and distinguishing features |
| --- | --- | --- |
| `schnecke` | Schnecke | Low crescent body, ribbed green shell, olive cap, elongated round taupe snout |
| `maehnenloewe` | Mähnenlöwe | Round crouching lion, shaggy brown mane, tiny eyes, trailing thin tail |
| `robbe` | Robbe | Long low ivory seal, small bead eyes, short front flippers, split rear flippers |
| `dino` | Dino | Upright green plush T. rex, open red mouth, lime belly and toes, long tail |
| `elch` | Elch | Long low brown moose, drooping muzzle, short dark soft antlers |
| `hase` | Hase | Crouching brown rabbit, long upright ears, cream eye rims and fluffy tail |
| `loewenjunges` | Löwenjunges | Prone golden cub, long floppy legs, white paws and bib, rounded ears |

The overview is `docs/img/plush-turnarounds-2026-11-29.jpg`. Photo mapping is in
`photos/toys/INVENTORY-2026-11-29.md`. Generation and correction prompts are in
`art/toys/turnaround/plush-2026-11-29-prompts.json`.

## Decisions and constraints

Use the finished drawings as the inputs to local Pixal3D. The owner's priorities
are likeness to the real toys, slender proportions and a comfortable fit inside
the karts. Preserve the poses and facial features in the drawings. The earlier
procedural Blender approximations were rejected for likeness and bulk.

ComfyUI is installed at `C:\Users\Johannes\AI projects Local\ComfyUI` with Pixal3D
multiview weights. Blender 5.3 is installed under `C:\Program Files\Blender Foundation`.
Run GPU jobs sequentially. A sandboxed session may need permission to access its
local ComfyUI service through loopback. In this session, starting and accessing
the service outside the sandbox resolved the connection timeouts.

## Modeling and integration steps

1. Generate a staged model using the documented pipeline, for example

   ```powershell
   tools\.venv\Scripts\python.exe tools\make_3d_toy.py --id schnecke --views art/toys/turnaround --resolution 1024 --length 0.76 --model-out art/models/schnecke_review.glb
   ```

2. Review lit front, side and back renders against the drawings. An earlier trial
   using raw photos showed texture tearing after aggressive mesh reduction.
   Compare the dense model with the reduced one if facets appear, and preserve
   the UV mapping or rebake the colors onto a new UV atlas as needed. Verify the
   result in a lit render. The previous experiments are archived under the ignored
   `art/models/new-drivers/` folder.
3. Fit each toy with its original proportions inside a real game kart. Useful
   starting sizes are 0.7 to 0.8 m long for low toys and about 0.6 m tall for the
   rabbit and dino. Check the kart's `seat_scale`, which enlarges a driver in game.
4. Install accepted models in `assets/models/toys/`. Create one `DriverDef` resource
   per toy in `data/drivers/` with the corresponding `paper_<id>` identifier and
   sort orders 22 through 28 in the table's order. Create matching menu portraits.
   These seven driver resources currently need to be created. The pipeline's
   `--apply` option expects the driver's `.tres` file to exist already.
5. Check selection previews, chase-camera views and a race with every new driver.
   Run the project checks and export the finished game as documented in `CLAUDE.md`.
   Update `docs/HANDOVER.md` with the verified result.

## Suggested restart prompt

Read `CLAUDE.md` and `docs/PLUSH_3D_HANDOFF.md`, then create and integrate the seven
3D toy drivers from the finished four-view drawings using local Pixal3D. Preserve
their likeness and proportions, fit them into the karts, add menu portraits, and
verify the game views and project checks.
