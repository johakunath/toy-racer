# Plush drivers photographed on 29 November 2026

The 44 new photos are seven toys. Their neutral selection names are Schnecke,
Mähnenlöwe, Robbe, Dino, Elch, Hase and Löwenjunges. Both lions are separate from Koba.
The drawings are saved as four transparent 1024px PNGs per toy in
`art/toys/turnaround/<id>-front|left|back|right.png`. Built-in image generation used
the actual photos for identity and the existing Koba drawings for rendering style.
The toy identities follow the photos. The current drawings adapt the low-lying
animals into seated driving poses, with matched height and baseline in each set.
Generation prompts are in `art/toys/turnaround/plush-2026-11-29-prompts.json`.
Preview sheet is `docs/img/plush-turnarounds-2026-11-29.jpg`.

All photo file names below start with `179595964` and end in `.jpg`.
Left and right indicate the direction the nose points in each profile.

| Toy id | Front | Left | Back | Right | Additional reference |
| --- | --- | --- | --- | --- | --- |
| `schnecke` | `3307` | `3299` | `3290` | `3259` | `3193` |
| `maehnenloewe` | `3350` | `3342` | `3335` | `3327` | `3320` |
| `robbe` | `3395` | `3387` | `3379` | `3403` | `3357` |
| `dino` | `3445` | `3438` | `3431` | `3451` | `3424` |
| `elch` | `3497` | `3489` | `3482` | `3503` | `3474` |
| `hase` | `3533` | `3525` | `3519` | `3540` | `3510` |
| `loewenjunges` | `3599` | `3576` | `3566` | `3606` | `3590` |

The seven sets passed checks for PNG format, real alpha, canvas size, margins,
matching toy heights and baselines. The lion's back-view tail was corrected to
rest at paw level. Built-in output sheets were split into separate views, cleaned
of almost transparent extraction specks and aligned to the common square canvas.

The latest owner request raises the lion, seal, moose, rabbit and cub into seated
poses with forepaws or flippers lifted toward steering height. The snail carries
its head higher and its rounded muzzle projects forward with a level underside,
following the owner's marked reference. The dino already has an upright pose.
Modeling handoff is `docs/PLUSH_3D_HANDOFF.md`. The prompt record's
`driving_pose_revision` contains the six current edit prompts.
