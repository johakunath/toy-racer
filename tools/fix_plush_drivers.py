"""Face and colour fixes for the seven plush drivers of 29 Nov 2026 (owner's notes after the first look).

    tools\\.venv\\Scripts\\python.exe tools\\fix_plush_drivers.py [--ids robbe,elch]

Pixal3D painted some faces twice (the nose from the front drawing and again from the side drawing):
Robbie and the elk had two noses, Schnecki eyes on its muzzle tip, the T-Rex teeth under its chin.
Each step below is one tools/blender/reproject_views.py run. They start from the model as
make_3d_toy.py made it, art/models/<id>_prepared.glb, and write assets/models/toys/<id>.glb, so
running this again gives the same result. The steps are not idempotent (a head shrinks again, the
texture is lifted again), so they never start from the installed model: a missing baseline is
rebuilt from the raw Pixal3D model art/models/<id>_pixal3d.glb (make_3d_toy.py --skip-generate,
same size), or the run stops. art/models/ is not in git: on a new checkout, run make_3d_toy.py first.
Box shares: x right->left of the toy, y nose->back, z bottom->top (see reproject_views.py).
"""
import argparse
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
SCRIPT = os.path.join(ROOT, "tools", "blender", "reproject_views.py")

# Lighter textures: Pixal3D's come out darker than the drawings (owner: "all too dark").
LIFT = ["--lift", "0.72", "--sat", "1.12"]

STEPS = {
    "robbe": [
        # Nose and mouth from the front drawing; then the raised second nose between the eyes goes.
        ["--use", "front", "--box", "0.38,0.62,0,0.5,0.64,0.81", "--feather", "0.25", "--keep-tone"],
        ["--mode", "erase-dark", "--dark", "0.85", "--smooth", "4", "--box", "0.40,0.60,0,0.5,0.815,0.89",
         "--feather", "0.12"],
    ],
    "elch": [
        # The second nose between the eyes (raised), the marks under both eyes, the side-view eyes.
        ["--mode", "erase-dark", "--dark", "0.85", "--smooth", "4", "--box", "0.40,0.60,0,0.7,0.632,0.715",
         "--feather", "0.12"],
        ["--mode", "erase-dark", "--dark", "0.8", "--box", "0.30,0.39,0,0.7,0.63,0.664", "--feather", "0.1"],
        ["--mode", "erase-dark", "--dark", "0.8", "--box", "0.575,0.655,0,0.7,0.63,0.664", "--feather", "0.1"],
        ["--mode", "erase-dark", "--dark", "0.93", "--box", "0.31,0.375,0,0.7,0.64,0.668", "--feather", "0.15"],
        ["--mode", "erase-dark", "--dark", "0.93", "--box", "0.585,0.645,0,0.7,0.625,0.662", "--feather", "0.15"],
        ["--mode", "erase-dark", "--dark", "0.85", "--smooth", "3", "--box", "0,1,0.20,0.318,0.645,0.695",
         "--feather", "0.1"],
        # Second look: the old nose still showed as a ridge with two faint nostrils on top of the muzzle.
        ["--mode", "erase-dark", "--dark", "0.9", "--smooth", "10", "--box", "0.38,0.62,0,0.5,0.62,0.73",
         "--feather", "0.2"],
    ],
    "schnecke": [
        # The front drawing's eyes landed on the muzzle tip: wipe them, flatten their bumps,
        # then a smaller head (owner: "a little bit smaller").
        ["--mode", "erase-dark", "--smooth", "12", "--box", "0,1,0,0.11,0.2,1", "--feather", "0.1"],
        ["--mode", "shrink", "--scale", "0.85", "--box", "0,1,0,0.30,0.38,1", "--feather", "0.3"],
        # Shell, cap and knob from all four drawings: Pixal3D made the knitted green shell grey.
        ["--use", "left,right,back", "--box", "0,1,0.38,0.9,0.22,1", "--feather", "0.06"],
        # Second look: a single horn in the middle of the forehead (the shell's knob, seen from the
        # front, grown onto the head). Sink it into the head, smooth, paint it body colour.
        ["--mode", "shrink", "--pivot", "bottom", "--scale", "0", "--box", "0.42,0.60,0.07,0.22,0.81,0.98",
         "--feather", "0.05"],
        ["--mode", "erase-hue", "--hue", "40,120", "--smooth", "14", "--box", "0.40,0.62,0.05,0.24,0.74,0.98",
         "--feather", "0.15"],
    ],
    "dino": [
        # Head from the front and side drawings: teeth along the jaws, none under the chin.
        ["--use", "front,left,right", "--box", "0,1,0,0.5,0.62,1", "--feather", "0.1", "--keep-tone"],
        # Second look: a red mouth with teeth on the throat under the jaw. The belly's lime goes up
        # to the jaw in the drawing: fill red, white and dark specks there with it.
        ["--mode", "erase-hue", "--hue", "330,25", "--usual-hue", "50,90", "--box", "0.25,0.75,0.13,0.34,0.57,0.70",
         "--feather", "0.08"],
        ["--mode", "erase-light", "--light", "0.08", "--usual-hue", "50,90", "--box",
         "0.25,0.75,0.13,0.34,0.57,0.70", "--feather", "0.08"],
        ["--mode", "erase-dark", "--dark", "0.75", "--usual-hue", "50,90", "--box", "0.33,0.67,0.13,0.34,0.57,0.69",
         "--feather", "0.08"],
    ],
    "loewenjunges": [
        # Simba's nose dark brown instead of pink.
        ["--mode", "recolor", "--hue", "340,28", "--color", "4a2c1c", "--box", "0.38,0.62,0,0.5,0.66,0.84",
         "--feather", "0.1"],
    ],
    "maehnenloewe": [],
    "hase": [],
}
LIFTS = {"dino": ["--lift", "0.9", "--sat", "1.05"]}   # already lifted a lot by the colour match


def run(src, dst, toy, step):
    cmd = [BLENDER, "-b", "--python", SCRIPT, "--", "--in", src, "--out", dst, "--id", toy,
           "--views", os.path.join(ROOT, "art", "toys", "turnaround")] + step
    res = subprocess.run(cmd, capture_output=True, text=True)
    lines = [l for l in res.stdout.splitlines() if l.startswith("REPROJECT")]
    if not any(l.startswith("REPROJECT OK") for l in lines):
        print("FIX PLUSH: FAIL %s\n%s" % (toy, (res.stdout + res.stderr)[-1500:]))
        sys.exit(1)
    for l in lines:
        if not l.startswith("REPROJECT OK"):
            print("  " + l)


# The size make_3d_toy.py gave each toy (the baseline must match the one the steps were made on).
SIZES = {"schnecke": ["--length", "0.76"]}


def make_baseline(toy, prepared):
    """Rebuild the unmodified game model from the raw Pixal3D model; never use the fixed one."""
    raw = os.path.join(ROOT, "art", "models", "%s_pixal3d.glb" % toy)
    if not os.path.exists(raw):
        print("FIX PLUSH: FAIL %s has no unmodified baseline (%s) and no raw model (%s). Run "
              "tools\\make_3d_toy.py --id %s first." % (toy, os.path.relpath(prepared, ROOT),
                                                       os.path.relpath(raw, ROOT), toy))
        sys.exit(1)
    cmd = [sys.executable, os.path.join(ROOT, "tools", "make_3d_toy.py"), "--id", toy, "--skip-generate",
           "--model-out", prepared] + SIZES.get(toy, ["--height", "0.62"])
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0 or not os.path.exists(prepared):
        print("FIX PLUSH: FAIL rebuilding the baseline of %s\n%s" % (toy, (res.stdout + res.stderr)[-800:]))
        sys.exit(1)
    print("  baseline rebuilt from %s" % os.path.relpath(raw, ROOT))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ids", default=",".join(STEPS))
    args = ap.parse_args()
    for toy in args.ids.split(","):
        prepared = os.path.join(ROOT, "art", "models", "%s_prepared.glb" % toy)
        out = os.path.join(ROOT, "assets", "models", "toys", "%s.glb" % toy)
        if not os.path.exists(prepared):
            make_baseline(toy, prepared)
        src = prepared
        for step in STEPS[toy]:
            run(src, out, toy, step)
            src = out
        lift = LIFTS.get(toy, LIFT)
        run(src, out, toy, lift)
        print("FIXED", toy)
    print("FIX PLUSH: OK")


if __name__ == "__main__":
    main()
