# Plush drivers photographed on 29 November 2026

The 44 new photos are seven toys. Their neutral selection names are Schnecke,
Mähnenlöwe, Robbe, Dino, Elch, Hase and Löwenjunges. Both lions are separate from Koba.
The drawings are saved as four transparent 1024px PNGs per toy in
`art/toys/turnaround/<id>-front|left|back|right.png`. Built-in image generation used
the actual photos for identity and the existing Koba drawings for rendering style.
The same photographed pose is kept across each set, with matched height and baseline.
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

Owner review approved the seven designs, with a longer, rounder snail snout
requested and then corrected in the front and both profile views. The four
snail files were aligned again after the correction. Modeling handoff is
`docs/PLUSH_3D_HANDOFF.md`.
