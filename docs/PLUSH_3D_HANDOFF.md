# Plush toy 3D handoff

**Done 29 Nov 2026:** all seven toys are 3D drivers in the game (see `docs/HANDOVER.md`,
twenty-fifth round). This file stays as the record of how they were made.

## Goal

Create seven recognizable 3D toy drivers for Toy Racer from the finished turnaround
drawings, then fit them into the game's existing karts. This packet is for the next
local modeling session in `C:\Users\Johannes\AI projects Local\Toy Racer`.

## Current state

The latest owner request adapts the toys into upright driving poses. The lion,
seal, moose, rabbit and cub sit on their hindquarters with forepaws or flippers
raised toward steering height. The snail has a raised head and an elongated,
rounded muzzle pointing forward, following the owner's marked reference.
The dino already has an upright pose. The delivery is 28 transparent 1024 x 1024
PNGs with matching heights, margins and ground lines within each set.

Read `CLAUDE.md`, `docs/MODELS_3D.md` and this file first. Inspect the current Git
status before continuing. The artwork was initially committed as `188f14c`.
The source photos are local, untracked files in `photos/toys/`.
GitHub publication is awaiting explicit owner approval after automatic approval
review rejected publishing the artwork to public `johakunath/toy-racer` on `main`.

## Model inputs

Every id below has `art/toys/turnaround/<id>-front.png`, `-left.png`, `-back.png`
and `-right.png`. Left profiles face left and right profiles face right.

| Id | Menu name | Pose and distinguishing features |
| --- | --- | --- |
| `schnecke` | Schnecke | Crescent body, raised head, forward oval muzzle, ribbed green shell and olive cap |
| `maehnenloewe` | Mähnenlöwe | Seated round lion, shaggy mane, tiny eyes, short raised forepaws, curled tail |
| `robbe` | Robbe | Upright curved ivory body, raised front flippers, tucked rear body and flippers |
| `dino` | Dino | Upright green plush T. rex, open red mouth, lime belly and toes, long tail |
| `elch` | Elch | Seated brown moose, large oval muzzle, short dark antlers and raised forepaws |
| `hase` | Hase | Seated rabbit, long upright ears, cream eye rims, raised paws and fluffy tail |
| `loewenjunges` | Löwenjunges | Seated golden cub, bent forelegs, raised white paws, ivory bib and rounded ears |

The overview is `docs/img/plush-turnarounds-2026-11-29.jpg`. Photo mapping is in
`photos/toys/INVENTORY-2026-11-29.md`. Generation and correction prompts are in
`art/toys/turnaround/plush-2026-11-29-prompts.json`.

## Decisions and constraints

Use the finished drawings as the inputs to local Pixal3D. The owner's priorities
are likeness to the real toys, slender proportions and a comfortable fit inside
the karts. Preserve the latest seated poses, lifted heads and facial features in
the drawings. Keep the front paws at steering height and rear feet near the seat
base. These poses are drawn references, with final 3D seating fit still to verify.
The earlier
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
   starting sizes are 0.7 to 0.8 m long for the snail and about 0.6 m tall for the
   seated animals and dino. Check the kart's `seat_scale`, which enlarges a driver
   in game. Place each seated toy's origin under its rump, allowing the rear feet
   and forepaws to project forward. The pipeline's `--seat-back` option can help.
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
3D toy drivers from the latest driving-pose drawings using local Pixal3D. Preserve
their likeness and proportions, fit them into the karts, add menu portraits, and
verify the game views and project checks.
