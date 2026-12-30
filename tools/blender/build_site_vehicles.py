"""Build the three vehicles that only the "Große Baustelle" has: tipper lorry, bulldozer, road roller.

    blender -b --python tools/blender/build_site_vehicles.py -- --out assets/models/karts [--only raupe]

Game coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the
front, metres. Parts that move: "on-tray" (hinge at its back), "on-blade" (hinge between the tracks).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import args, ball, box, cut, cyl, extrude, headlight, join, lathe, loft, seat, tube, turn, tyre  # noqa: E402

k.COLOURS.update({
    "lorry": ("e8301f", 0.28, 0.0), "tray": ("2f7fe8", 0.3, 0.0), "dozer": ("ffb400", 0.3, 0.0), "roller": ("ff7a14", 0.3, 0.0),
    "steel": ("9aa3b2", 0.4, 0.3), "track": ("26282f", 0.8, 0.0), "ink": ("23263a", 0.35, 0.0), "cheek": ("ff8f7a", 0.6, 0.0),
    "drumsteel": ("c3cad6", 0.25, 0.45),
})
UP = (0, 1, 0)
R = (1, 0, 0)


def front_face(z, y, s):
    """Eyes, smile and cheeks on a front that looks to +z."""
    for side in (-1, 1):
        ball((side * 0.15 * s, y, z), (0.09 * s, 0.115 * s, 0.04 * s), "white", 20)
        ball((side * 0.14 * s, y - 0.005 * s, z + 0.03 * s), (0.05 * s, 0.07 * s, 0.03 * s), "ink", 16)
        ball((side * 0.125 * s, y + 0.03 * s, z + 0.052 * s), 0.018 * s, "white", 10)
        ball((side * 0.29 * s, y - 0.13 * s, z - 0.005 * s), (0.06 * s, 0.04 * s, 0.025 * s), "cheek", 14)
    tube([(math.sin(a) * 0.15 * s, y - 0.10 * s - math.cos(a) * 0.09 * s, z + 0.012 * s) for a in (math.radians(-75 + 15 * q) for q in range(11))], 0.018 * s, "ink", 8, 2)


def lamp(at):
    lathe(at, UP, [(0, 0.05), (0.012, 0.05), (0.014, 0.042), (0.055, 0.04), (0.078, 0.026), (0.085, 0.0)], "orange", 24, 60)


def stripes(z, y, wide, n):
    """Black and yellow warning blocks along x."""
    for q in range(n):
        box((-wide / 2 + wide * (q + 0.5) / n, y, z), (wide / n + 0.002, 0.05, 0.02), "ink" if q % 2 else "yellow", 0.004)


def kipper():
    front = loft([(0.12, 0.38, 0.30, 0.2), (0.4, 0.38, 0.315, 0.21), (0.66, 0.37, 0.31, 0.2), (0.79, 0.35, 0.285, 0.165), (0.83, 0.34, 0.23, 0.12)], "lorry", 6)
    cut(front, box((0, 0.66, 0.29), (0.48, 0.46, 0.42), "dark", 0.05))
    front_face(0.835, 0.42, 0.62)
    box((0, 0.19, -0.02), (0.58, 0.08, 1.5), "dark", 0.02)
    box((0, 0.21, 0.855), (0.66, 0.085, 0.07), "chrome", 0.03)
    for s in (-1, 1):
        headlight((s * 0.265, 0.30, 0.80), 0.042)
        box((s * 0.33, 0.19, 0.24), (0.08, 0.03, 0.32), "chrome", 0.01)
        box((s * 0.318, 0.36, 0.40), (0.012, 0.05, 0.50), "white", 0.004)
        box((s * 0.24, 0.27, -0.79), (0.08, 0.09, 0.03), "tail", 0.01)
        cyl((s * 0.30, 0.30, 0.09), (s * 0.30, 0.80, 0.07), 0.026, "chrome")
        cyl((s * 0.30, 0.80, 0.07), (s * 0.30, 0.83, 0.05), 0.032, "dark")
    tube([(0, 0.24, -0.28), (0, 0.36, -0.12)], 0.05, "steel", 14, smooth=False)
    tube([(-0.21, 0.52, 0.10), (-0.18, 0.86, 0.10), (0, 0.91, 0.10), (0.18, 0.86, 0.10), (0.21, 0.52, 0.10)], 0.022, "chrome", 10)
    lamp((0, 0.92, 0.10))
    seat((0, 0.32, 0.20), 0.36, 0.3, "black")
    join("body")
    # The tray: floor, ribbed sides, a high front wall.
    w, h, z0, z1, y = 0.68, 0.30, -0.86, 0.06, 0.345
    mid, long = (z0 + z1) / 2, z1 - z0
    box((0, y, mid), (w, 0.05, long), "tray", 0.014)
    for s in (-1, 1):
        box((s * (w / 2 - 0.02), y + h / 2, mid), (0.045, h, long), "tray", 0.014)
        box((s * (w / 2 - 0.006), y + h, mid), (0.075, 0.04, long + 0.02), "white", 0.014)
        for q in range(4):
            box((s * (w / 2 + 0.01), y + h / 2, z0 + 0.12 + q * 0.225), (0.03, h - 0.02, 0.045), "tray", 0.008)
    box((0, y + h * 0.62, z1 - 0.02), (w, h * 1.24, 0.045), "tray", 0.014)
    box((0, y + h * 0.42, z0 + 0.02), (w - 0.04, h * 0.76, 0.04), "tray", 0.014)
    join("on-tray", (0, 0.30, -0.80))
    w = dict(r=0.17, w=0.14, hub="white", rim=0.6, spokes=0, cap="yellow")
    k.wheels(dict(at=(0.31, 0.17, 0.52), **w), dict(at=(0.31, 0.17, -0.48), **w))


def belts(colour, x, half, r):
    """Two crawler belts with cleats."""
    outline = []
    for q in range(13):
        a = math.radians(-90 + 15 * q)
        outline.append((half + math.cos(a) * r, r + math.sin(a) * r))
    for q in range(13):
        a = math.radians(90 + 15 * q)
        outline.append((-half + math.cos(a) * r, r + math.sin(a) * r))
    for s in (-1, 1):
        extrude(outline, s * x - 0.10, s * x + 0.10, "track", 0.012)
        n = int(half * 2 / 0.12) + 1
        for q in range(n):
            z = -half + 0.02 + q * (half * 2 - 0.04) / (n - 1)
            for y in (0.004, 2 * r - 0.004):
                box((s * x, y, z), (0.206, 0.024, 0.045), "track", 0.006)
        box((s * (x + 0.102), r, 0), (0.012, 0.075, half * 1.2), colour, 0.004)
        for z in (-half * 0.4, 0.0, half * 0.4):
            cyl((s * (x + 0.09), r * 0.68, z), (s * (x + 0.115), r * 0.68, z), 0.045, "steel")


def raupe():
    belts("dozer", 0.33, 0.44, 0.18)
    box((0, 0.30, -0.02), (0.50, 0.16, 0.86), "dark", 0.03)
    # The long bonnet with its grille and face, the cab floor behind it.
    loft([(0.02, 0.50, 0.20, 0.14), (0.10, 0.51, 0.225, 0.17), (0.36, 0.50, 0.225, 0.17), (0.50, 0.48, 0.21, 0.15), (0.54, 0.47, 0.17, 0.11)], "dozer", 6)
    front_face(0.545, 0.52, 0.5)
    for q in range(4):
        for s in (-1, 1):
            box((s * 0.224, 0.45 + q * 0.035, 0.26), (0.014, 0.018, 0.2), "dark", 0.004)
    box((0, 0.42, -0.26), (0.62, 0.10, 0.50), "dozer", 0.03)
    for s in (-1, 1):
        box((s * 0.29, 0.52, -0.26), (0.05, 0.16, 0.46), "dozer", 0.02)
        tube([(s * 0.29, 0.58, -0.46), (s * 0.29, 1.08, -0.47), (s * 0.24, 1.15, -0.44)], 0.024, "dark", 10)
        tube([(s * 0.29, 0.58, -0.06), (s * 0.29, 1.08, -0.10), (s * 0.24, 1.15, -0.14)], 0.024, "dark", 10)
        box((s * 0.22, 0.42, -0.53), (0.08, 0.06, 0.02), "tail", 0.008)
        tube([(s * 0.15, 0.46, 0.0), (s * 0.15, 0.62, 0.03)], 0.012, "chrome", 8, smooth=False)
        ball((s * 0.15, 0.635, 0.032), 0.028, "red", 16)
    box((0, 1.16, -0.29), (0.66, 0.05, 0.52), "dozer", 0.022)
    lamp((0, 1.185, -0.29))
    cyl((-0.12, 0.64, 0.38), (-0.12, 0.88, 0.38), 0.03, "chrome")
    cyl((-0.12, 0.88, 0.38), (-0.12, 0.91, 0.355), 0.036, "dark")
    seat((0, 0.47, -0.20), 0.34, 0.26, "black")
    join("body")
    # The blade on its two arms, curved like a wave.
    prof = [(0.80, 0.02), (0.745, 0.10), (0.72, 0.20), (0.73, 0.31), (0.78, 0.42), (0.82, 0.41), (0.775, 0.31), (0.765, 0.20), (0.785, 0.11), (0.84, 0.03)]
    extrude(prof, -0.58, 0.58, "dozer", 0.01)
    box((0, 0.035, 0.815), (1.18, 0.05, 0.05), "steel", 0.01)
    stripes(0.795, 0.405, 1.10, 10)
    for s in (-1, 1):
        extrude([(0.68, 0.02), (0.85, 0.02), (0.83, 0.44), (0.72, 0.44)], s * 0.585 - 0.015, s * 0.585 + 0.015, "dozer", 0.008)
        tube([(s * 0.46, 0.19, 0.0), (s * 0.47, 0.17, 0.40), (s * 0.44, 0.17, 0.74)], 0.035, "dozer", 12)
        tube([(s * 0.13, 0.44, 0.50), (s * 0.16, 0.34, 0.74)], 0.022, "chrome", 12, smooth=False)
    join("on-blade", (0, 0.19, 0.0))
    for z, name in ((0.44, "mid"), (-0.44, "back")):
        for side, label in ((1, "left"), (-1, "right")):
            tyre((side * 0.33, 0.18, z), 0.135, 0.222, side, "track", "dozer", 0.86, 0, 6, "steel")
            join("wheel-%s-%s" % (name, label), (side * 0.33, 0.18, z))


def walze():
    # Back half: engine, open cab with a sun roof on four posts.
    loft([(-0.74, 0.46, 0.22, 0.14), (-0.68, 0.47, 0.27, 0.18), (-0.44, 0.48, 0.28, 0.19), (-0.30, 0.47, 0.27, 0.17)], "roller", 6)
    box((0, 0.33, -0.12), (0.52, 0.12, 0.66), "roller", 0.035)
    for q in range(4):
        for s in (-1, 1):
            box((s * 0.279, 0.42 + q * 0.035, -0.52), (0.014, 0.018, 0.18), "dark", 0.004)
    for s in (-1, 1):
        box((s * 0.25, 0.47, -0.10), (0.05, 0.18, 0.40), "roller", 0.02)
        for z in (-0.30, 0.10):
            tube([(s * 0.25, 0.50, z), (s * 0.25, 1.10, z)], 0.02, "white", 10, smooth=False)
        box((s * 0.18, 0.44, -0.755), (0.08, 0.06, 0.02), "tail", 0.008)
        # The fork that holds the drum, and the lamps on it.
        extrude([(0.10, 0.28), (0.10, 0.44), (0.42, 0.62), (0.62, 0.58), (0.62, 0.20), (0.50, 0.20), (0.46, 0.44), (0.30, 0.38)], s * 0.40 - 0.03, s * 0.40 + 0.03, "roller", 0.014)
        headlight((s * 0.24, 0.62, 0.62), 0.05)
    box((0, 0.36, 0.17), (0.80, 0.14, 0.12), "roller", 0.03)
    loft([(0.34, 0.60, 0.36, 0.05), (0.42, 0.62, 0.41, 0.075), (0.60, 0.62, 0.41, 0.075), (0.66, 0.60, 0.36, 0.05)], "roller", 6)
    front_face(0.665, 0.625, 0.42)
    box((0, 1.12, -0.10), (0.66, 0.05, 0.62), "white", 0.022)
    for q in range(4):
        box((-0.2475 + q * 0.165, 1.121, -0.10), (0.082, 0.052, 0.622), "roller", 0.02)
    lamp((0, 1.145, -0.10))
    tube([(0, 0.40, 0.16), (0, 0.62, 0.10)], 0.018, "dark", 10, smooth=False)
    seat((0, 0.42, -0.14), 0.34, 0.26, "black")
    join("body")
    # The big steel drum in front, two fat tyres at the back.
    cyl((-0.36, 0.265, 0.56), (0.36, 0.265, 0.56), 0.265, "drumsteel", n=56, bevel=0.02)
    for s in (-1, 1):
        lathe((s * 0.355, 0.265, 0.56), (s, 0, 0), [(0, 0.22), (0.008, 0.22), (0.010, 0.17), (0.004, 0.16), (0.004, 0.06), (0.03, 0.055), (0.034, 0.0)], "roller", 40)
        for q in range(6):
            a = math.tau * q / 6
            ball((s * 0.362, 0.265 + math.sin(a) * 0.115, 0.56 + math.cos(a) * 0.115), 0.022, "dark", 12)
    join("wheel-drum", (0, 0.265, 0.56))
    for side, label in ((1, "left"), (-1, "right")):
        tyre((side * 0.33, 0.235, -0.46), 0.235, 0.17, side, "track", "white", 0.6, 14, 0, "orange")
        join("wheel-back-" + label, (side * 0.33, 0.235, -0.46))


k.build_all({"kipper": kipper, "raupe": raupe, "walze": walze}, args.only, args.out)
