"""Build what the Kiez-Einsatz missions need: the bakery's front (with a wall to rebuild), the big
phone, flames and steam clouds with faces, a garage bay per vehicle, the water cannon, the baker's
hat and what he bakes, the hospital with its bed and plasters, the dinosaur museum and the swing.

    blender -b --python tools/blender/build_rescue_toys.py -- --out assets/models/rescue [--only flame]

Game coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the front.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import add, args, ball, box, cyl, heart, join, lathe, loops, text, tube, turn  # noqa: E402
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "wall": ("f6c98a", 0.6, 0.0), "wall2": ("eeb56c", 0.6, 0.0), "plinth": ("b5653a", 0.6, 0.0), "trim": ("fff6e2", 0.45, 0.0),
    "brick": ("d9643a", 0.6, 0.0), "door": ("2f9a78", 0.3, 0.0), "wood": ("a8652f", 0.6, 0.0), "dough": ("e09a45", 0.5, 0.0),
    "crust": ("b4641e", 0.45, 0.0), "salt": ("fffdf5", 0.6, 0.0), "pane": ("8fd4ff", 0.08, 0.0), "warm": ("ffe08a", 0.4, 0.0),
    "fire": ("ff6a10", 0.4, 0.0), "fire2": ("ffd21f", 0.4, 0.0), "ink": ("23263a", 0.35, 0.0), "cheek": ("ff8f7a", 0.6, 0.0),
    "steam": ("ffffff", 0.75, 0.0), "phone": ("e3241b", 0.16, 0.0), "phone2": ("b31812", 0.16, 0.0), "floor": ("8b93a6", 0.7, 0.0),
    "slat": ("dfe4ee", 0.3, 0.1), "pink": ("ff86b0", 0.4, 0.0), "hat": ("ffffff", 0.7, 0.0), "purple": ("9b4de0", 0.3, 0.0),
    "inside": ("5c3a26", 0.9, 0.0), "bay_red": ("e3241b", 0.3, 0.0), "bay_blue": ("2f7fe8", 0.3, 0.0), "bay_white": ("f7f8fb", 0.3, 0.0),
    "berry": ("d8304f", 0.3, 0.0), "clinic": ("fbfcff", 0.4, 0.0), "clinic2": ("bfe6f2", 0.45, 0.0), "sand": ("f0d9a0", 0.7, 0.0),
    "sand2": ("dcbc78", 0.7, 0.0), "roof": ("4fae8c", 0.5, 0.0), "beam": ("d98a3d", 0.5, 0.0), "rope": ("f3e3b4", 0.8, 0.0),
    "skin": ("f7c08d", 0.7, 0.0), "pad": ("fff4dc", 0.85, 0.0), "sheet": ("ffffff", 0.85, 0.0), "cover": ("6cc7f2", 0.8, 0.0),
    "asphalt": ("5b6277", 0.8, 0.0), "balloon": ("ffffff", 0.12, 0.0), "bay_yellow": ("ffb400", 0.3, 0.0), "bay_green": ("35a853", 0.3, 0.0),
    "bay_orange": ("ff7a14", 0.3, 0.0), "bay_teal": ("14a9bd", 0.3, 0.0), "bay_lime": ("6cc227", 0.3, 0.0), "bay_violet": ("8a4be8", 0.3, 0.0),
})
F = (0, 0, 1)
UP = (0, 1, 0)
R = (1, 0, 0)


def face(at, s, smile=1.0):
    """Two eyes, a smile and red cheeks, looking to +z."""
    x, y, z = at
    for side in (-1, 1):
        ball((x + side * 0.24 * s, y, z), (0.085 * s, 0.12 * s, 0.05 * s), "ink", 16)
        ball((x + side * 0.215 * s, y + 0.045 * s, z + 0.042 * s), 0.028 * s, "white", 10)
        ball((x + side * 0.42 * s, y - 0.17 * s, z - 0.05 * s), (0.09 * s, 0.055 * s, 0.04 * s), "cheek", 14)
    mouth = [(math.sin(a) * 0.16 * s, (1 - math.cos(a)) * 0.13 * s * smile) for a in (math.radians(-80 + 20 * q) for q in range(9))]
    tube([(x + mx, y - 0.24 * s + my, z + (0.045 - 0.2 * (mx / s) ** 2 * 5) * s) for mx, my in mouth], 0.026 * s, "ink", 8, 2)


# --- Baked things ------------------------------------------------------------------------------

def pretzel_at(at, s, colour="crust"):
    x, y, z = at
    pts = []
    for (px, py, pz) in [(-0.30, -0.62, 0.10), (-0.12, -0.28, 0.12), (0.14, 0.02, 0.10), (0.62, 0.30, 0.0), (0.88, 0.02, 0), (0.66, -0.46, 0), (0.0, -0.74, -0.05),
                         (-0.66, -0.46, 0), (-0.88, 0.02, 0), (-0.62, 0.30, 0.0), (-0.14, 0.02, -0.06), (0.12, -0.28, -0.06), (0.30, -0.62, 0.10)]:
        pts.append((x + px * s, y + py * s, z + pz * s))
    tube(pts, 0.135 * s, colour, 16, 8)
    for j, (sx, sy) in enumerate([(0.78, -0.18), (0.62, -0.32), (0.80, 0.18), (-0.78, -0.18), (-0.62, -0.32), (-0.80, 0.18), (0.38, -0.60), (-0.38, -0.60), (0, -0.72), (0.2, -0.70)]):
        box((x + sx * s, y + sy * s, z + 0.13 * s), (0.07 * s, 0.07 * s, 0.05 * s), "salt", 0.01 * s, turn(rz=j * 37))


def pretzel():
    pretzel_at((0, 0, 0), 0.6)
    join("pretzel")


def croissant():
    n = 7
    for j in range(n):
        a = math.radians(-78 + 156 * j / (n - 1))
        r = 0.16 + 0.15 * math.cos(a * 0.95)
        at = (math.sin(a) * 0.62, 0.0, math.cos(a) * 0.42 - 0.25)
        ball(at, (r * 0.86, r * 0.9, r), "dough" if j % 2 else "crust", 20)
    join("croissant")


def roll():
    ball((0, 0, 0), (0.5, 0.32, 0.36), "dough", 28)
    for j in (-1, 0, 1):
        box((j * 0.2, 0.27, 0), (0.07, 0.07, 0.42), "trim", 0.025, turn(ry=24))
    join("roll")


def cupcake():
    lathe((0, -0.35, 0), UP, [(0, 0.26), (0.4, 0.4), (0.42, 0.3)], "pink", 28)
    for j, (r, y) in enumerate([(0.42, 0.1), (0.33, 0.28), (0.2, 0.44)]):
        ball((0, y, 0), (r, 0.14, r), "trim", 24)
    ball((0, 0.62, 0), 0.12, "berry", 18)
    join("cupcake")


# --- Fire, steam, phone ------------------------------------------------------------------------

def flame():
    def tongue(at, h, r, colour, lean=0.0, deep=0.8):
        rings = []
        rows = 18
        for j in range(rows + 1):
            t = j / rows
            rad = r * (math.sin(math.pi * min(1.0, 0.16 + t * 0.84) ** 0.78) ** 0.9) * (1.0 if t < 0.4 else (1.0 - (t - 0.4) / 0.6) ** 0.35)
            c = (at[0] + lean * t * t * h + math.sin(t * 4.2) * 0.05 * h * t, at[1] + t * h, at[2])
            rings.append([Vector((c[0] + math.cos(2 * math.pi * q / 28) * max(rad, 0.002), c[1], c[2] + math.sin(2 * math.pi * q / 28) * max(rad, 0.002) * deep)) for q in range(28)])
        loops(rings, colour, angle=80)
    tongue((0, 0, 0), 2.0, 0.66, "fire", 0.06)
    tongue((-0.42, 0.05, -0.05), 1.25, 0.38, "fire", -0.22)
    tongue((0.44, 0.05, -0.05), 1.4, 0.36, "fire", 0.24)
    tongue((0, 0.04, 0.24), 1.25, 0.47, "fire2", 0.02, 0.75)
    face((0, 0.55, 0.60), 0.95)
    join("flame")


def steam():
    for at, r in (((0, 0.1, 0), 0.62), ((-0.62, 0.0, -0.05), 0.42), ((0.64, 0.02, -0.05), 0.44), ((-0.32, 0.46, -0.05), 0.42), ((0.34, 0.5, -0.05), 0.46),
                  ((0, -0.2, 0.05), 0.5), ((-0.95, -0.08, -0.05), 0.24), ((0.98, -0.06, -0.05), 0.25)):
        ball(at, (r, r * 0.92, r * 0.8), "steam", 24)
    face((0, 0.14, 0.52), 1.0, 1.25)
    join("steam")


def phone():
    """The big red phone; the handset jumps, the dial turns."""
    rings = []
    for y, hw, hd, power in ((0.0, 1.25, 0.95, 4), (0.12, 1.28, 0.98, 4), (0.45, 1.12, 0.88, 3.5), (0.95, 0.80, 0.68, 3), (1.35, 0.62, 0.5, 3), (1.5, 0.56, 0.42, 3)):
        rings.append([Vector((math.copysign(abs(math.cos(a)) ** (2 / power), math.cos(a)) * hw, y,
                              math.copysign(abs(math.sin(a)) ** (2 / power), math.sin(a)) * hd)) for a in (2 * math.pi * q / 56 for q in range(56))])
    loops(rings, "phone", bevel=0.05, angle=50)
    for side in (-1, 1):   # the forks the handset lies on
        box((side * 0.62, 1.62, 0), (0.2, 0.36, 0.5), "phone2", 0.07)
        cyl((side * 0.82, 0.02, 0.55), (side * 0.82, -0.08, 0.55), 0.14, "ink")
        cyl((side * 0.82, 0.02, -0.55), (side * 0.82, -0.08, -0.55), 0.14, "ink")
    out = Vector((0, 0.42, 1)).normalized()
    at = Vector((0, 0.74, 0.80))
    lathe(at - out * 0.12, out, [(0, 0.74), (0.12, 0.74), (0.16, 0.7), (0.17, 0.0)], "trim", 56)
    join("phone")
    c = at + out * 0.05
    side = Vector((1, 0, 0))
    up = out.cross(side)
    lathe(c, out, [(0, 0.60), (0.06, 0.60), (0.08, 0.57), (0.08, 0.0)], "slat", 56)
    for q in range(10):
        a = math.radians(60 + q * 30)
        p = c + side * math.cos(a) * 0.43 + up * math.sin(a) * 0.43
        lathe(p + out * 0.075, out, [(0, 0.1), (0.012, 0.09), (0.012, 0)], "ink", 20)
    lathe(c + out * 0.07, out, [(0, 0.24), (0.03, 0.23), (0.035, 0)], "phone", 36)
    heart(c + out * 0.12, out, up, 0.13, "white")
    join("dial", tuple(c))
    y = 1.95
    tube([(-0.95, y - 0.04, 0), (-0.55, y + 0.2, 0), (0, y + 0.27, 0), (0.55, y + 0.2, 0), (0.95, y - 0.04, 0)], 0.17, "phone2", 20)
    for s in (-1, 1):
        lathe((s * 0.98, y + 0.08, 0), (0, -1, 0), [(0, 0.26), (0.12, 0.38), (0.34, 0.42), (0.38, 0.36), (0.38, 0.0)], "phone2", 36)
        ball((s * 0.98, y + 0.06, 0), (0.27, 0.14, 0.27), "phone2", 24)
    join("handset", (0, y, 0))


def hat():
    """The baker's hat: 1 m across the band."""
    lathe((0, 0, 0), UP, [(0, 0.5), (0.42, 0.52), (0.44, 0.46)], "hat", 40)
    for q in range(8):
        a = 2 * math.pi * q / 8
        ball((math.cos(a) * 0.36, 0.62, math.sin(a) * 0.36), 0.33, "hat", 20)
    ball((0, 0.82, 0), (0.48, 0.36, 0.48), "hat", 24)
    lathe((0, 0.06, 0), UP, [(0, 0.525), (0.1, 0.528)], "red", 40, caps=False)
    join("hat")


def cannon():
    """The water cannon on the fire engine's roof: the pipe turns and nods round its own origin."""
    lathe((0, 0, 0), UP, [(0, 0.2), (0.05, 0.2), (0.07, 0.13), (0.15, 0.11), (0.16, 0)], "gold", 28)
    join("base")
    o = Vector((0, 0.22, 0))
    ball(o, 0.13, "red", 24)
    lathe(o, F, [(0, 0.075), (0.42, 0.06), (0.43, 0.09), (0.5, 0.09), (0.51, 0.065), (0.6, 0.055), (0.6, 0.035), (0.5, 0.03)], "gold", 28)
    for side in (-1, 1):
        tube([(side * 0.09, 0.22, -0.02), (side * 0.2, 0.28, -0.14), (side * 0.2, 0.42, -0.2)], 0.02, "ink", 10)
        ball((side * 0.2, 0.43, -0.2), 0.036, "red", 14)
    join("pipe", tuple(o))


# --- The garage bays --------------------------------------------------------------------------

def bay(colour, number, ink, sign):
    """One garage: 3.6 wide, 3.4 deep (behind z = 0), open to the front; the roller door is its own object."""
    w, h, d = 3.6, 3.3, 3.6
    box((0, 0.02, -d / 2), (w, 0.06, d), "floor", 0.01)
    for q in range(4):
        box((0, 0.056, -0.4 - q * 0.8), (w - 1.6, 0.012, 0.12), "yellow", 0.004)
    box((0, h / 2, -d), (w, h, 0.14), "wall2" if colour != "bay_white" else "wall", 0.02)
    for s in (-1, 1):
        box((s * (w / 2 - 0.09), h / 2, -d / 2), (0.18, h, d), colour, 0.03)
        cyl((s * (w / 2 - 0.09), 0.0, 0.1), (s * (w / 2 - 0.09), h, 0.1), 0.17, colour, bevel=0.03)
        for q in range(5):    # warning stripes on the posts
            cyl((s * (w / 2 - 0.09), 0.14 + q * 0.26, 0.1), (s * (w / 2 - 0.09), 0.27 + q * 0.26, 0.1), 0.176, "white" if colour != "bay_white" else "red", bevel=0.0)
    box((0, h + 0.05, -d / 2 + 0.05), (w + 0.24, 0.2, d + 0.35), colour, 0.05)
    box((0, h - 0.3, 0.08), (w - 0.2, 0.66, 0.24), colour, 0.05)
    box((0, h - 0.28, 0.22), (1.55, 0.6, 0.06), "white", 0.06)
    if number:
        text(number, (0, h - 0.30, 0.25), R, UP, 0.56, ink, 0.02)
    else:    # no emergency number here: the yard's cones
        for q in (-1, 0, 1):
            lathe((q * 0.45, h - 0.52, 0.27), UP, [(0, 0.17), (0.05, 0.17), (0.055, 0.12), (0.2, 0.08)], "orange", 24)
            lathe((q * 0.45, h - 0.32, 0.27), UP, [(0, 0.08), (0.09, 0.055)], "white", 24, 40, False)
            lathe((q * 0.45, h - 0.23, 0.27), UP, [(0, 0.055), (0.12, 0.02), (0.13, 0)], "orange", 24)
    # A gable with the sign of who lives here.
    add([Vector(p) for p in ((-1.5, h + 0.14, 0.12), (1.5, h + 0.14, 0.12), (0, h + 1.15, 0.12), (-1.5, h + 0.14, -0.12), (1.5, h + 0.14, -0.12), (0, h + 1.15, -0.12))],
        [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], colour, 0.04)
    lathe((0, h + 0.5, 0.1), F, [(0, 0.3), (0.05, 0.3), (0.07, 0.27), (0.07, 0)], "white", 36)
    if sign == "heart":
        heart((0, h + 0.5, 0.19), F, UP, 0.19, "red")
    elif sign == "star":
        pts = []
        for q in range(10):
            a = math.pi / 2 + q * math.pi / 5
            r = 0.22 if q % 2 == 0 else 0.1
            pts.append(Vector((math.cos(a) * r, h + 0.5 + math.sin(a) * r, 0.17)))
        add(pts + [p + Vector((0, 0, 0.03)) for p in pts], [tuple(range(10)), tuple(range(10, 20))] + [(q, (q + 1) % 10, 10 + (q + 1) % 10, 10 + q) for q in range(10)], "blue", 0.004)
    elif sign == "helmet":
        ball((0, h + 0.47, 0.17), (0.21, 0.2, 0.09), "yellow", 28)
        box((0, h + 0.41, 0.2), (0.56, 0.06, 0.12), "yellow", 0.025)
        box((0, h + 0.56, 0.2), (0.07, 0.24, 0.13), "yellow", 0.03)
    elif sign == "wheel":
        lathe((0, h + 0.5, 0.17), F, [(0, 0.24), (0.05, 0.24), (0.06, 0.15), (0.03, 0.14)], "ink", 32)
        lathe((0, h + 0.5, 0.17), F, [(0, 0.14), (0.05, 0.14), (0.06, 0.05), (0.07, 0)], "yellow", 24)
        for q in range(12):
            a = math.pi * q / 6
            box((math.cos(a) * 0.25, h + 0.5 + math.sin(a) * 0.25, 0.195), (0.05, 0.05, 0.05), "ink", 0.01, turn(rz=30 * q))
    elif sign == "drum":    # the concrete mixer's drum with its swirl
        ball((0, h + 0.5, 0.2), (0.24, 0.17, 0.07), "white", 28)
        for q in (-1, 0, 1):
            tube([(q * 0.13 - 0.05, h + 0.36 + abs(q) * 0.03, 0.25), (q * 0.13, h + 0.5, 0.285), (q * 0.13 + 0.05, h + 0.64 - abs(q) * 0.03, 0.25)], 0.022, "orange", 10)
    elif sign == "hook":
        box((0, h + 0.68, 0.2), (0.2, 0.08, 0.1), "red", 0.025)
        tube([(0, h + 0.66, 0.2), (0, h + 0.55, 0.2), (0.11, h + 0.46, 0.2), (0.08, h + 0.32, 0.2), (-0.05, h + 0.29, 0.2), (-0.13, h + 0.38, 0.2)], 0.035, "ink", 12)
    elif sign == "bin":
        add([Vector(p) for p in ((-0.14, h + 0.3, 0.17), (0.14, h + 0.3, 0.17), (0.18, h + 0.62, 0.17), (-0.18, h + 0.62, 0.17), (-0.14, h + 0.3, 0.25), (0.14, h + 0.3, 0.25), (0.18, h + 0.62, 0.25), (-0.18, h + 0.62, 0.25))],
            [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "green", 0.02)
        box((0, h + 0.67, 0.21), (0.42, 0.06, 0.12), "green", 0.02)
        box((0, h + 0.72, 0.21), (0.12, 0.05, 0.05), "green", 0.015)
    else:
        lathe((0, h + 0.33, 0.18), F, [(0, 0.0), (0.02, 0.0)], "red", 8)
        rings = []
        for j in range(13):
            t = j / 12
            rad = 0.16 * math.sin(math.pi * min(1, 0.14 + 0.86 * t)) ** 0.8 * (1 if t < 0.4 else (1 - (t - 0.4) / 0.6) ** 0.3)
            rings.append([Vector((math.cos(2 * math.pi * q / 20) * max(rad, 0.001), h + 0.3 + t * 0.42, 0.18 + math.sin(2 * math.pi * q / 20) * max(rad, 0.001) * 0.35)) for q in range(20)])
        loops(rings, "fire", angle=80)
    # Shelf, helmets, tools, a lamp.
    box((0.0, 2.0, -d + 0.25), (2.6, 0.08, 0.4), "wood", 0.02)
    hats = {"bay_red": "red", "bay_blue": "navy", "bay_white": "white", "bay_orange": "orange"}.get(colour, "yellow")
    for q in range(3):
        x = -0.85 + q * 0.85
        lathe((x, 2.05, -d + 0.27), UP, [(0, 0.24), (0.03, 0.24), (0.04, 0.18), (0.14, 0.165), (0.22, 0.1), (0.24, 0)], hats, 28)
    for q, c in enumerate(("red", "yellow", "blue")):
        x = -1.2 + q * 0.42
        cyl((x, 0.06, -d + 0.35), (x, 0.62, -d + 0.35), 0.14, c, bevel=0.03)
        cyl((x, 0.62, -d + 0.35), (x, 0.74, -d + 0.35), 0.06, "ink")
    tube([(1.1 + 0.3 * math.cos(a), 1.2 + 0.3 * math.sin(a), -d + 0.14 + 0.02 * a) for a in (q * 0.7 for q in range(28))], 0.045, "yellow" if colour != "bay_red" else "trim", 10, 4)
    lathe((0, h - 0.1, -d * 0.55), (0, -1, 0), [(0, 0.08), (0.1, 0.12), (0.2, 0.34), (0.22, 0.3), (0.2, 0)], "warm", 32)
    join("bay")
    n = 13
    for q in range(n):
        y = 0.1 + (h - 0.62) * (q + 0.5) / n
        box((0, y, -0.08), (w - 0.36, (h - 0.62) / n - 0.02, 0.07), "slat" if q not in (4, 5) else colour if colour != "bay_white" else "red", 0.02)
    box((0, 0.1, -0.05), (0.5, 0.07, 0.1), "ink", 0.02)
    join("door", (0, h - 0.5, -0.08))


# --- The bakery's front ------------------------------------------------------------------------

HOLE = (3.1, 0.55, 3.6, 3.6)     # middle x, bottom y, width, height of the wall that breaks
BRICKS = ["red", "yellow", "blue", "green", "orange", "purple"]


def front():
    """16 m wide, 18 m high: a stepped gable that hides the plain house behind it (its back is z = 0)."""
    t = 0.7
    steps = [(8.1, 9.8), (6.7, 11.5), (5.2, 13.1), (3.6, 14.8), (2.0, 17.0)]
    # The wall in pieces round the hole, so nothing has to be cut out of it.
    hx, hy, hw, hh = HOLE
    left, right = hx - hw / 2, hx + hw / 2
    box(((-8.1 + left) / 2, 4.9, t / 2), (left + 8.1, 9.8, t), "wall", 0.05)
    box(((8.1 + right) / 2, 4.9, t / 2), (8.1 - right, 9.8, t), "wall", 0.05)
    box((hx, (hy + hh + 9.8) / 2, t / 2), (hw, 9.8 - hy - hh, t), "wall", 0.012)
    box((hx, hy / 2, t / 2), (hw, hy, t), "wall", 0.012)
    box((hx, hy + hh / 2, 0.06), (hw, hh, 0.12), "inside", 0.012)
    low = 9.8
    for w, top in steps[1:]:
        box((0, (low + top) / 2 - 0.1, t / 2), (2 * w, top - low + 0.2, t), "wall", 0.05)
        low = top
    low = 9.8
    for (w0, top0), (w1, _) in zip(steps, steps[1:] + [(0, 0)]):    # white caps on the steps
        for s in (-1, 1):
            a, b = (w1 if w1 else 0) * s, w0 * s
            box(((a + b) / 2, top0 + 0.12, t / 2), (abs(b - a) + 0.35, 0.34, t + 0.4), "trim", 0.09)
    box(((-8.1 + left) / 2, 0.45, t / 2 + 0.06), (left + 8.1, 0.9, t + 0.12), "plinth", 0.06)
    box(((8.1 + right) / 2, 0.45, t / 2 + 0.06), (8.1 - right, 0.9, t + 0.12), "plinth", 0.06)
    box((hx, hy / 2, t / 2 + 0.06), (hw, hy, t + 0.12), "plinth", 0.012)
    box((0, 6.35, t + 0.05), (16.3, 0.3, 0.3), "trim", 0.08)
    # Corner stones and some bare bricks.
    for s in (-1, 1):
        for q in range(8):
            box((s * (7.75 if q % 2 else 7.55), 1.5 + q * 1.08, t + 0.02), (0.75 if q % 2 else 1.1, 0.8, 0.16), "trim", 0.06)
    for x, y in ((-6.2, 9.0), (-5.6, 8.6), (5.9, 9.0), (6.4, 8.55), (-0.35, 12.5), (0.45, 12.1), (-3.5, 12.4), (3.7, 12.2), (6.35, 7.2), (-6.4, 7.1)):
        box((x, y, t + 0.01), (0.85, 0.36, 0.1), "brick", 0.05)
    # Shop window with what he bakes.
    wx, wy, ww, wh = -4.6, 2.75, 4.6, 2.9
    box((wx, wy, t + 0.0), (ww + 0.5, wh + 0.5, 0.34), "door", 0.08)
    box((wx, wy, t + 0.12), (ww, wh, 0.16), "warm", 0.02)
    box((wx, wy, t + 0.24), (0.13, wh, 0.12), "door", 0.03)
    for q in range(2):
        y = wy - wh / 2 + 0.22 + q * 1.3
        box((wx, y, t + 0.32), (ww - 0.1, 0.1, 0.42), "wood", 0.02)
        for j in range(5):
            x = wx - ww / 2 + 0.55 + j * 0.87
            if (j + q) % 3 == 0:
                pretzel_at((x, y + 0.5, t + 0.36), 0.4)
            elif (j + q) % 3 == 1:
                ball((x, y + 0.26, t + 0.36), (0.38, 0.24, 0.2), "dough", 20)
                for c in (-1, 0, 1):
                    box((x + c * 0.16, y + 0.47, t + 0.38), (0.05, 0.06, 0.28), "trim", 0.02, turn(ry=20))
            else:
                lathe((x, y + 0.05, t + 0.36), UP, [(0, 0.16), (0.24, 0.22), (0.26, 0.18)], "pink", 20)
                ball((x, y + 0.36, t + 0.36), (0.23, 0.15, 0.2), "trim", 18)
                ball((x, y + 0.54, t + 0.36), 0.08, "berry", 14)
    # The door.
    dx = -0.55
    box((dx, 2.1, t + 0.02), (2.35, 4.2, 0.34), "trim", 0.1)
    box((dx, 1.98, t + 0.16), (1.85, 3.9, 0.16), "door", 0.06)
    box((dx, 2.75, t + 0.24), (1.25, 1.7, 0.1), "pane", 0.08)
    ball((dx + 0.68, 1.75, t + 0.34), 0.12, "gold", 18)
    box((dx, 0.14, t + 0.6), (2.6, 0.28, 1.1), "trim", 0.06)
    heart((dx, 2.75, t + 0.31), F, UP, 0.36, "red")
    # Awnings: striped, with a scalloped edge.
    for ax, aw in ((-4.6, 5.6), (dx, 2.8), (3.1, 4.4)):
        n = int(round(aw / 0.55)) | 1
        sw = aw / n
        for q in range(n):
            x = ax - aw / 2 + (q + 0.5) * sw
            c = "red" if q % 2 == 0 else "white"
            a, b = Vector((x, 5.75, t)), Vector((x, 4.95, t + 1.55))
            d = (b - a)
            box((a + b) / 2, (sw + 0.004, 0.08, d.length), c, 0.0, turn(rx=math.degrees(math.atan2(-d.y, d.z))))
            lathe((x, 4.96, t + 1.52), F, [(0, sw / 2), (0.08, sw / 2)], c, 20)
            box((x, 5.0, t + 1.56), (sw + 0.004, 0.14, 0.08), c, 0.0)
    # Name board.
    box((0, 7.35, t + 0.1), (9.4, 1.45, 0.3), "plinth", 0.14)
    box((0, 7.35, t + 0.2), (9.0, 1.1, 0.2), "cream", 0.1)
    text("BÄCKEREI", (0, 7.30, t + 0.31), R, UP, 1.35, "red", 0.05)
    # Upper windows with flower boxes, a round one in the gable.
    for x in (-4.2, 0, 4.2):
        if x == 0:
            continue
        box((x, 9.9 if abs(x) < 5 else 9.0, t + 0.02), (1.9, 2.4, 0.3), "trim", 0.1)
        box((x, 9.9, t + 0.14), (1.5, 2.0, 0.16), "pane", 0.05)
        box((x, 9.9, t + 0.24), (0.1, 2.0, 0.08), "trim", 0.02)
        box((x, 9.9, t + 0.24), (1.5, 0.1, 0.08), "trim", 0.02)
        box((x, 8.68, t + 0.36), (2.1, 0.36, 0.5), "wood", 0.06)
        for q in range(7):
            ball((x - 0.9 + q * 0.3, 8.98 + 0.06 * (q % 2), t + 0.4), 0.2, "green", 12)
            ball((x - 0.9 + q * 0.3, 9.14 + 0.08 * (q % 2), t + 0.52), 0.12, ("red", "yellow", "pink")[q % 3], 12)
    box((0, 9.75, t + 0.02), (2.3, 2.6, 0.3), "trim", 0.1)
    box((0, 9.75, t + 0.14), (1.9, 2.2, 0.16), "pane", 0.05)
    box((0, 9.75, t + 0.24), (0.1, 2.2, 0.08), "trim", 0.02)
    box((0, 9.75, t + 0.24), (1.9, 0.1, 0.08), "trim", 0.02)
    # The big pretzel in the gable.
    lathe((0, 13.6, t - 0.05), F, [(0, 1.55), (0.16, 1.55), (0.22, 1.45), (0.22, 0.0)], "trim", 56)
    pretzel_at((0, 13.62, t + 0.32), 1.35)
    # Lamps beside the door.
    for x in (dx - 1.5, dx + 1.5):
        cyl((x, 4.3, t), (x, 4.3, t + 0.3), 0.06, "ink")
        ball((x, 4.1, t + 0.34), 0.2, "warm", 18)
    join("front")
    brick_wall(hx, hy, hw, hh, t)


def brick_wall(hx, hy, hw, hh, t):
    """The wall he rebuilds: 4 by 4 toy bricks, each its own object in its place."""
    cols, rows = 4, 4
    bw, bh = hw / cols, hh / rows
    for r in range(rows):
        for c in range(cols):
            at = (hx - hw / 2 + (c + 0.5) * bw, hy + (r + 0.5) * bh, t / 2 + 0.1)
            col = BRICKS[(r * 3 + c * 2 + r // 2) % 6]
            box(at, (bw - 0.03, bh - 0.03, t + 0.1), col, 0.05)
            for s in (-1, 1):     # studs on the front, so it reads as a toy brick from the street
                lathe((at[0] + s * bw * 0.24, at[1], at[2] + t / 2 + 0.05), F, [(0, 0.16), (0.1, 0.16), (0.12, 0.14), (0.12, 0)], col, 20)
            join("brick-%02d" % (r * cols + c + 1), at)


OVEN_X = 10.1                    # beside the bakery (its walls end at x = 7.25)


def oven():
    """The bakery's baking oven, a little brick house: fire and bread in its mouth, over it the wall
    he rebuilds. Stands beside the town's bakery, whose front is z = 0."""
    x0, t, w, deep = OVEN_X, 0.6, 5.0, 3.6
    hx, hy, hw, hh = x0, 2.75, 3.6, 2.8
    back = -deep + t
    mid = (back + t) / 2
    top = hy + hh + 0.45
    box((x0, 0.25, mid + 0.05), (w + 0.5, 0.5, deep + 0.6), "trim", 0.12)
    for s in (-1, 1):                                                     # side walls with corner stones
        box((x0 + s * (w / 2 - 0.35), top / 2, mid), (0.7, top, deep), "wall", 0.07)
        for q in range(6):
            box((x0 + s * (w / 2 - (0.22 if q % 2 else 0.32)), 0.95 + q * 0.92, t + 0.02), (0.5 if q % 2 else 0.72, 0.66, 0.16), "trim", 0.06)
    box((x0, top / 2, back + 0.15), (w - 0.2, top, 0.3), "wall", 0.05)
    box((x0, (hy + hh + top) / 2, t / 2), (hw + 0.1, top - hy - hh, t), "wall", 0.02)
    box((x0, hy + hh / 2, 0.02), (hw + 0.1, hh, 0.12), "inside", 0.012)
    # The mouth: an arch of stones, embers, two loaves.
    box((x0, 1.4, 0.0), (3.7, 2.7, 0.1), "inside", 0.012)
    box((x0, 0.62, t / 2), (3.7, 0.36, t), "wall", 0.02)
    box((x0, hy - 0.1, t / 2), (3.7, 0.22, t), "wood", 0.03)
    for s in (-1, 1):
        box((x0 + s * 1.62, 1.6, t / 2), (0.42, 2.2, t), "wall", 0.02)
    for q in range(9):
        a = math.radians(180 - q * 22.5)
        box((x0 + math.cos(a) * 1.36, 1.28 + math.sin(a) * 1.2, t + 0.03), (0.42, 0.5, 0.22), ("brick", "trim")[q % 2], 0.06, turn(rz=math.degrees(a) - 90))
    for q in range(7):
        ball((x0 - 1.05 + q * 0.35, 0.92, 0.2 + 0.08 * (q % 2)), (0.24, 0.2 + 0.05 * (q % 3), 0.2), ("fire", "fire2")[q % 2], 14)
    for s in (-1, 1):
        ball((x0 + s * 0.52, 1.42, 0.3), (0.46, 0.27, 0.26), "dough", 20)
        for c in (-1, 0, 1):
            box((x0 + s * 0.52 + c * 0.2, 1.67, 0.34), (0.06, 0.06, 0.32), "trim", 0.02, turn(ry=20))
    box((x0, 1.08, 0.3), (2.3, 0.08, 0.5), "ink", 0.02)
    box((x0, 0.86, t + 0.35), (3.0, 0.16, 0.8), "wood", 0.05)            # the shelf in front
    # A round tiled roof and the chimney.
    half, rise = w / 2 + 0.35, 1.55
    n = 9
    for q in range(n):
        a = math.radians(180 - (q + 0.5) * 180 / n)
        c = "brick" if q % 2 else "red"
        at = (x0 + math.cos(a) * half * 0.98, top + math.sin(a) * rise, mid + 0.05)
        way = math.degrees(math.atan2(math.cos(a) * rise, -math.sin(a) * half))
        box(at, (math.pi * half / n * 0.98, 0.26, deep + 0.7), c, 0.1, turn(rz=way + 180))
    arc = [math.radians(q * 180 / 24) for q in range(25)]                 # under the roof, front to back
    loops([[Vector((x0 + math.cos(a) * half * 0.93, top - 0.08 + math.sin(a) * rise * 0.93, z)) for a in arc] for z in (back, t - 0.05)], "cream")
    pretzel_at((x0, top + 0.78, t + 0.2), 0.62)
    cyl((x0 + 1.35, top + 0.5, back + 0.9), (x0 + 1.35, top + 3.2, back + 0.9), 0.42, "brick", bevel=0.05)
    cyl((x0 + 1.35, top + 3.1, back + 0.9), (x0 + 1.35, top + 3.45, back + 0.9), 0.56, "trim", bevel=0.08)
    # The baker's long shovel leans on the wall.
    cyl((x0 + w / 2 + 0.55, 0.05, 0.9), (x0 + w / 2 + 0.2, 3.5, 0.3), 0.07, "wood", bevel=0.02)
    box((x0 + w / 2 + 0.16, 3.85, 0.24), (0.7, 0.9, 0.09), "wood", 0.04, turn(rz=6))
    join("oven")
    brick_wall(hx, hy, hw, hh, t)


# --- Buildings of the town: hospital, museum, swing (front wall at z = 0, the house behind it) ------

def window(x, y, w, h, z=0.0, frame="trim", glass="pane"):
    box((x, y, z + 0.05), (w + 0.36, h + 0.36, 0.26), frame, 0.08)
    box((x, y, z + 0.16), (w, h, 0.14), glass, 0.05)
    box((x, y, z + 0.25), (0.09, h, 0.07), frame, 0.02)
    box((x, y + h * 0.1, z + 0.25), (w, 0.09, 0.07), frame, 0.02)


def hospital():
    """22 m wide, 14 m deep: a white house with a red band, a big heart, a canopy and a helicopter pad."""
    box((0, 5.4, -7), (22, 10.8, 14), "clinic", 0.25)
    box((0, 0.5, -7), (22.3, 1.0, 14.3), "clinic2", 0.12)
    box((0, 4.75, -7), (22.24, 0.7, 14.24), "red", 0.08)
    box((0, 10.95, -7), (22.7, 0.6, 14.7), "clinic2", 0.15)
    # The middle stands out and is higher.
    box((0, 6.9, -3.2), (8.4, 13.8, 8.0), "clinic", 0.25)
    box((0, 13.95, -3.2), (9.0, 0.55, 8.6), "red", 0.15)
    heart((0, 11.35, 0.86), F, UP, 1.35, "red")
    box((0, 8.55, 0.92), (8.0, 1.25, 0.24), "white", 0.12)
    text("KRANKENHAUS", (0, 8.5, 1.05), R, UP, 0.98, "red", 0.05)
    for side in (-1, 1):
        for q in range(2):
            for row, y in enumerate((2.6, 7.7)):
                window(side * (6.0 + q * 3.2), y, 1.9, 2.1, 0.0)
                if row == 0:
                    box((side * (6.0 + q * 3.2), 1.16, 0.36), (2.3, 0.34, 0.5), "wood", 0.06)
                    for j in range(6):
                        ball((side * (6.0 + q * 3.2) - 0.85 + j * 0.34, 1.46, 0.42), 0.2, "green", 12)
                        ball((side * (6.0 + q * 3.2) - 0.85 + j * 0.34, 1.64, 0.52), 0.12, ("red", "yellow", "pink")[j % 3], 12)
        for y in (2.6, 7.7):     # the sides
            for q in range(3):
                box((side * 11.02, y, -3.0 - q * 4.0), (0.16, 2.1, 2.0), "pane", 0.06)
    # The door: glass, warm light, a canopy on two posts.
    box((0, 1.95, 0.82), (4.6, 3.9, 0.2), "trim", 0.08)
    for side in (-1, 1):
        box((side * 1.02, 1.85, 0.92), (1.9, 3.5, 0.14), "pane", 0.05)
        cyl((side * 0.2, 1.2, 1.04), (side * 0.2, 2.4, 1.04), 0.05, "chrome")
        heart((side * 1.05, 2.4, 1.02), F, UP, 0.34, "red")
        cyl((side * 2.7, 0, 2.7), (side * 2.7, 4.2, 2.7), 0.16, "red", bevel=0.03)
    box((0, 4.35, 1.8), (6.4, 0.34, 2.6), "red", 0.12)
    text("112", (0, 4.36, 3.11), R, UP, 0.42, "white", 0.03)
    box((0, 0.07, 1.8), (6.2, 0.14, 2.6), "slat", 0.05)
    # The roof: a pad with a ring and an H for the helicopter, a tank, a mast with a flag.
    lathe((-6.4, 11.25, -8.0), UP, [(0, 3.6), (0.18, 3.6), (0.22, 3.5), (0.22, 0)], "asphalt", 56)
    lathe((-6.4, 11.46, -8.0), UP, [(0, 3.1), (0.03, 3.1), (0.03, 2.75), (0, 2.75)], "yellow", 56)
    for bx, bz, bw, bd in ((-7.2, -8.0, 0.5, 2.6), (-5.6, -8.0, 0.5, 2.6), (-6.4, -8.0, 1.3, 0.5)):
        box((bx, 11.5, bz), (bw, 0.05, bd), "white", 0.01)
    for q in range(8):
        a = 2 * math.pi * q / 8
        ball((-6.4 + math.cos(a) * 3.45, 11.5, -8.0 + math.sin(a) * 3.45), 0.13, "red", 12)
    cyl((7.0, 11.2, -8.5), (7.0, 13.0, -8.5), 1.5, "clinic2", bevel=0.1)
    join("hospital")


def museum():
    """24 m wide, 15 m deep: sand-coloured, six columns, broad steps, a gable with room for the skull."""
    box((0, 5.0, -7.5), (24, 10.0, 15), "sand", 0.2)
    box((0, 10.2, -7.5), (24.8, 0.7, 15.8), "sand2", 0.15)
    box((0, 11.2, -7.5), (22, 1.6, 13), "roof", 0.25)
    # Steps and the porch in front.
    for q in range(4):
        box((0, 0.16 + q * 0.3, 2.9 - q * 0.45), (17.5 - q * 0.6, 0.32, 5.4 - q * 0.5), "sand2" if q % 2 else "trim", 0.05)
    box((0, 1.35, 0.9), (16.0, 0.3, 3.6), "sand2", 0.05)
    for q in range(6):
        x = -7.0 + q * 2.8
        if abs(x) < 2.0:
            continue
        lathe((x, 1.5, 2.0), UP, [(0, 0.62), (0.25, 0.62), (0.3, 0.46), (6.0, 0.4), (6.1, 0.55), (6.4, 0.66), (6.6, 0.66)], "trim", 28)
    for x in (-2.75, 2.75):
        lathe((x, 1.5, 2.0), UP, [(0, 0.62), (0.25, 0.62), (0.3, 0.46), (6.0, 0.4), (6.1, 0.55), (6.4, 0.66), (6.6, 0.66)], "trim", 28)
    box((0, 8.55, 1.1), (17.2, 1.05, 3.4), "sand", 0.1)
    box((0, 8.55, 2.84), (12.4, 0.95, 0.14), "white", 0.08)
    text("DINO-MUSEUM", (0, 8.52, 2.92), R, UP, 0.86, "green", 0.05)
    # The gable.
    a = [Vector(p) for p in ((-9.0, 9.1, 2.9), (9.0, 9.1, 2.9), (0, 13.9, 2.9), (-9.0, 9.1, -1.0), (9.0, 9.1, -1.0), (0, 13.9, -1.0))]
    add(a, [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "sand", 0.1)
    for side in (-1, 1):
        p, q = Vector((side * 9.35, 9.05, 1.05)), Vector((0, 14.15, 1.05))
        d = q - p
        box((p + q) / 2, (d.length, 0.42, 4.5), "roof", 0.1, turn(rz=math.degrees(math.atan2(d.y, d.x))))
    # A big footprint in the gable, prints up the steps.
    def print_at(x, y, z, s, out, up, colour):
        side = up.cross(out)
        def disc(px, py, r, k2=1.0):
            lathe(Vector((x, y, z)) + side * px * s + up * py * s, out, [(0, r * s), (0.06, r * s), (0.08, r * s * 0.85), (0.08, 0)], colour, 24)
        disc(0, -0.25, 0.42)
        for px, py in ((-0.5, 0.35), (0, 0.6), (0.5, 0.35)):
            disc(px * 0.86, py, 0.2)
            disc(px * 1.02, py * 1.28, 0.12)
    print_at(0, 10.9, 2.9, 1.5, Vector(F), Vector(UP), "green")
    # The door, banners with eggs, windows.
    box((0, 4.1, 0.05), (4.2, 5.2, 0.3), "wood", 0.1)
    box((0, 3.9, 0.16), (3.4, 4.7, 0.2), "door", 0.06)
    box((0, 3.9, 0.28), (0.1, 4.7, 0.08), "wood", 0.02)
    for side in (-1, 1):
        ball((side * 0.35, 3.7, 0.34), 0.14, "gold", 16)
        for j, y in enumerate((5.5, 4.2, 2.6)):
            box((side * 0.92, y, 0.28), (1.0, 0.9 if j else 0.8, 0.08), "roof", 0.05)
        window(side * 5.0, 4.6, 2.0, 3.2, 0.0, "sand2")
        window(side * 10.2, 5.0, 1.8, 2.6, 0.0, "sand2")
        # Banners hang from the cornice.
        box((side * 10.2, 7.9, 0.5), (2.5, 0.16, 0.16), "wood", 0.04)
    for q in range(3):
        for side in (-1, 1):
            box((side * 12.02, 5.0, -3.0 - q * 4.4), (0.16, 2.8, 2.0), "pane", 0.06)
    join("museum")


def swing():
    """A swing for toys of about 4 m: 11 m wide, 8.5 m high; the seat with its ropes hangs from the beam."""
    for side in (-1, 1):
        for front in (-1, 1):
            cyl((side * 5.0, 8.2, 0), (side * 5.5, 0, front * 3.0), 0.26, "beam", bevel=0.05)
        cyl((side * 5.3, 3.2, -1.85), (side * 5.3, 3.2, 1.85), 0.17, "beam", bevel=0.03)
        ball((side * 5.0, 8.3, 0), 0.42, "red", 20)
    cyl((-5.6, 8.2, 0), (5.6, 8.2, 0), 0.3, "beam", bevel=0.06)
    for q in range(9):
        cyl((-4.6 + q * 1.15 - 0.16, 8.2, 0), (-4.6 + q * 1.15 + 0.16, 8.2, 0), 0.315, ("red", "yellow", "blue")[q % 3])
    join("frame")
    for name, x, colour in (("seat-a", -2.4, "red"), ("seat-b", 2.4, "blue")):
        for side in (-1, 1):
            cyl((x + side * 1.15, 8.2, 0), (x + side * 1.15, 1.75, 0), 0.075, "rope")
            for q in range(7):
                ball((x + side * 1.15, 2.2 + q * 0.9, 0), 0.11, "rope", 10)
        box((x, 1.65, 0), (2.9, 0.24, 1.25), colour, 0.1)
        join(name, (x, 8.2, 0))


def plaster():
    """The big plaster: 2 m long, hearts on it, a soft pad in the middle. Looks to +z."""
    rings = []
    n = 40
    for z in (0.0, 0.05, 0.075):
        shrink = 0.0 if z < 0.06 else 0.03
        pts = []
        for q in range(n):
            a = 2 * math.pi * q / n
            c, s = math.cos(a), math.sin(a)
            pts.append(Vector((math.copysign(0.66, c) + c * (0.34 - shrink), s * (0.34 - shrink), z)))
        rings.append(pts)
    loops(rings, "skin", angle=50)
    box((0, 0, 0.085), (0.72, 0.6, 0.05), "pad", 0.05)
    heart((0, 0.0, 0.13), F, UP, 0.2, "red")
    for side in (-1, 1):
        heart((side * 0.72, 0.0, 0.09), F, UP, 0.11, "pink")
        for sy in (-1, 1):
            for q in range(2):
                ball((side * (0.5 + q * 0.38), sy * 0.2, 0.075), (0.03, 0.03, 0.012), "crust", 10)
    join("plaster")


def bed():
    """A bed as bouncy as a trampoline, 6 m wide, seen from its long side."""
    for side in (-1, 1):
        for front in (-1, 1):
            cyl((side * 2.8, 0, front * 1.6), (side * 2.8, 1.0, front * 1.6), 0.13, "slat")
            ball((side * 2.8, 0.18, front * 1.6), 0.24, "ink", 16)
        tube([(side * 3.05, 0.8, -1.7), (side * 3.05, 2.6 if side < 0 else 1.9, -1.5), (side * 3.05, 2.6 if side < 0 else 1.9, 1.5), (side * 3.05, 0.8, 1.7)], 0.12, "red", 14)
    box((0, 0.95, 0), (6.0, 0.24, 3.5), "slat", 0.08)
    join("frame")
    box((0, 1.4, 0), (5.8, 0.7, 3.4), "sheet", 0.26)
    box((0.9, 1.52, 0), (3.9, 0.62, 3.56), "cover", 0.24)
    box((-2.1, 1.92, 0), (1.3, 0.5, 2.6), "sheet", 0.22)
    for q in range(4):
        heart((-0.4 + q * 0.95, 1.55, 1.79), F, UP, 0.2, "white")
    join("mattress", (0, 1.0, 0))


def balloon():
    """White: the game colours it. The string hangs down."""
    rings = []
    for j in range(17):
        a = math.pi * j / 16
        y = -math.cos(a)
        r = math.sin(a) ** 0.92 * 0.62 * (1.0 if y > 0 else 1.0 - 0.18 * (-y) ** 1.5)
        rings.append([Vector((math.cos(2 * math.pi * q / 28) * max(r, 0.002), y * 0.78, math.sin(2 * math.pi * q / 28) * max(r, 0.002))) for q in range(28)])
    loops(rings, "balloon", angle=80)
    cyl((0, -0.76, 0), (0, -0.88, 0), 0.03, "balloon", r2=0.09)
    join("balloon")


# --- The ladder, the jump sheet, the police paddle, the toothbrush --------------------------------

LADDER = 4.4       # length of one ladder part


def ladder():
    """A turntable ladder, looking along +z: the turntable, and three parts that slide out of each other
    (each starts at z = 0 of its own node; the game moves them)."""
    lathe((0, 0, 0), UP, [(0, 0.95), (0.16, 0.95), (0.2, 0.9), (0.24, 0.72), (0.34, 0.7)], "slat", 48)
    for q in range(12):
        a = math.radians(30 * q)
        ball((math.cos(a) * 0.83, 0.21, math.sin(a) * 0.83), 0.045, "ink", 10)
    for side in (-1, 1):
        box((side * 0.52, 0.62, -0.05), (0.14, 0.66, 0.8), "red", 0.05)
        cyl((side * 0.44, 0.78, 0), (side * 0.62, 0.78, 0), 0.17, "yellow", bevel=0.03)
    box((0.98, 0.5, -0.3), (0.62, 0.34, 0.6), "red", 0.07)
    box((0.98, 0.86, -0.52), (0.6, 0.5, 0.14), "ink", 0.06)
    ball((0.98, 0.76, -0.1), 0.09, "yellow", 14)
    cyl((0.98, 0.6, -0.1), (0.98, 0.76, -0.1), 0.035, "slat")
    join("table")
    for part, (half, colour, step) in enumerate(((0.44, "red", 0.0), (0.36, "white", 0.03), (0.28, "red", 0.06))):
        rail = 0.075
        for side in (-1, 1):
            box((side * half, step, LADDER * 0.5), (rail, 0.15, LADDER), colour, 0.02)
            box((side * half, 0.36 + step * 0.5, LADDER * 0.5), (rail * 0.8, 0.07, LADDER), colour, 0.02)
            n = 8
            for q in range(n):
                z0, z1 = LADDER * q / n + 0.06, LADDER * (q + 1) / n - 0.06
                a, b = ((step, 0.36) if q % 2 == 0 else (0.36, step))
                cyl((side * half, a, z0), (side * half, b, z1), 0.025, "slat", n=10)
        for q in range(11):
            z = LADDER * (q + 0.5) / 11
            cyl((-half, step + 0.02, z), (half, step + 0.02, z), 0.042, "slat", n=14)
        if part == 2:
            box((0, 0.02, LADDER + 0.34), (0.98, 0.09, 0.78), "yellow", 0.03)
            tube([(-0.46, 0.06, LADDER - 0.02), (-0.46, 0.62, LADDER), (-0.46, 0.62, LADDER + 0.7), (0.46, 0.62, LADDER + 0.7), (0.46, 0.62, LADDER), (0.46, 0.06, LADDER - 0.02)], 0.045, "yellow", 10, 4)
            for side in (-1, 1):
                cyl((side * 0.44, 0.05, LADDER + 0.68), (side * 0.44, 0.62, LADDER + 0.68), 0.04, "yellow", n=10)
            ball((0, 0.7, LADDER + 0.72), 0.1, "fire2", 14)
        join(("arm-a", "arm-b", "arm-c")[part])


def jumpsheet():
    """The firemen's jump sheet, 6 m wide: a red rim with handles, a white cloth with a red star."""
    r = 3.0
    pts = [(math.cos(2 * math.pi * q / 24) * r, 0, math.sin(2 * math.pi * q / 24) * r) for q in range(24)]
    tube(pts, 0.17, "red", 14, 3, True)
    for q in range(16):
        a = 2 * math.pi * q / 16
        c, s = math.cos(a), math.sin(a)
        cyl((c * (r - 0.02) - s * 0.2, 0, s * (r - 0.02) + c * 0.2), (c * (r - 0.02) + s * 0.2, 0, s * (r - 0.02) - c * 0.2), 0.185, "white", n=16)
    for q in range(8):
        a = 2 * math.pi * (q + 0.5) / 8
        c, s = math.cos(a), math.sin(a)
        tube([(c * r - s * 0.3, 0, s * r + c * 0.3), (c * (r + 0.36) - s * 0.2, 0.02, s * (r + 0.36) + c * 0.2), (c * (r + 0.36) + s * 0.2, 0.02, s * (r + 0.36) - c * 0.2), (c * r + s * 0.3, 0, s * r - c * 0.3)], 0.055, "yellow", 10, 5)
    join("rim")
    rings = [[Vector((math.cos(2 * math.pi * q / 48) * d, -0.42 * (1 - (d / 2.9) ** 2), math.sin(2 * math.pi * q / 48) * d)) for q in range(48)] for d in (2.9, 2.5, 2.0, 1.5, 1.0, 0.5, 0.01)]
    loops(rings, "sheet", caps=False, angle=80)
    low = [[p - Vector((0, 0.06, 0)) for p in ring_] for ring_ in rings]
    loops(low[::-1], "sheet", caps=False, angle=80)
    star = []
    for q in range(10):
        a = math.pi * 0.5 + math.pi * q / 5
        d = 1.75 if q % 2 == 0 else 0.78
        star.append((math.cos(a) * d, math.sin(a) * d))
    tri = [Vector((0, -0.38, 0))]
    faces = []
    for q in range(10):
        (x0, z0), (x1, z1) = star[q], star[(q + 1) % 10]
        m = 6
        base = len(tri)
        for j in range(1, m + 1):
            for x, z in ((x0 * j / m, z0 * j / m), (x1 * j / m, z1 * j / m)):
                tri.append(Vector((x, -0.42 * (1 - (x * x + z * z) / 2.9 ** 2) + 0.04, z)))
        faces.append((0, base, base + 1))
        for j in range(m - 1):
            o = base + j * 2
            faces.append((o, o + 2, o + 3, o + 1))
    add(tri, faces, "red", 0.0, angle=80)
    join("cloth")


def paddle():
    """The police's stop paddle, 3 m tall: white with a red ring and a red middle, on a handle. Origin at its foot."""
    cyl((0, 0, 0), (0, 1.75, 0), 0.085, "ink", bevel=0.02)
    cyl((0, 0.05, 0), (0, 0.75, 0), 0.12, "blue", bevel=0.03)
    for q in range(4):
        cyl((0, 0.14 + q * 0.16, 0), (0, 0.19 + q * 0.16, 0), 0.128, "ink")
    c = Vector((0, 2.35, 0))
    lathe(c - Vector((0, 0, 0.09)), F, [(0, 0.0), (0.0, 0.74), (0.03, 0.8), (0.15, 0.8), (0.18, 0.74), (0.18, 0.0)], "white", 56)
    for way in (1, -1):
        out = Vector((0, 0, way))
        lathe(c + out * 0.08, out, [(0, 0.7), (0.03, 0.69), (0.03, 0.52), (0.0, 0.51)], "red", 56, caps=False)
        lathe(c + out * 0.08, out, [(0, 0.33), (0.05, 0.32), (0.06, 0.26), (0.06, 0.0)], "red", 48)
    join("paddle")


def toothbrush():
    """A toothbrush as long as a car: the head at the origin, the bristles toward -z, the handle along +x."""
    loft_pts = [(-0.95, 0.26), (-0.8, 0.38), (0.0, 0.42), (0.7, 0.38), (1.0, 0.24), (1.7, 0.15), (2.6, 0.17), (3.6, 0.26), (4.8, 0.3), (5.8, 0.26), (6.1, 0.14)]
    rings = []
    path = k.smooth_path([(x, h, 0) for x, h in loft_pts], 5)
    for p in path:
        lift = 0.0 if p.x < 1.0 else 0.22 * math.sin(min(1.0, (p.x - 1.0) / 2.6) * math.pi * 0.5)
        rings.append([Vector((p.x, math.cos(2 * math.pi * q / 24) * p.y, 0.16 + lift + math.sin(2 * math.pi * q / 24) * min(0.17, p.y))) for q in range(24)])
    loops(rings, "phone", angle=70)
    for q in range(5):
        x = 3.7 + q * 0.42
        ball((x, 0.0, 0.52), (0.12, 0.2, 0.06), "white", 16)
    for ix in range(7):
        for iy in range(3):
            x, y = -0.72 + ix * 0.24, (iy - 1) * 0.24
            colour = "bay_blue" if ix in (0, 6) else ("white" if (ix + iy) % 2 else "clinic2")
            long = 0.62 if ix in (0, 6) else 0.52
            cyl((x, y, 0.05), (x * 1.04, y * 1.1, -long), 0.085, colour, r2=0.115, n=14, bevel=0.02)
    join("toothbrush")


def paste():
    """A tube of toothpaste standing on its cap, 3.4 m tall."""
    cyl((0, 0, 0), (0, 0.55, 0), 0.42, "red", bevel=0.05)
    for q in range(18):
        a = 2 * math.pi * q / 18
        box((math.cos(a) * 0.42, 0.28, math.sin(a) * 0.42), (0.06, 0.4, 0.06), "red", 0.02, turn(ry=-math.degrees(a)))
    rings = []
    for j in range(15):
        t = j / 14
        w, d = 0.42 + 0.42 * min(1.0, t * 3.0) + 0.06 * t, max(0.05, (0.42 + 0.34 * min(1.0, t * 3.0)) * (1 - t ** 1.7) + 0.05)
        rings.append([Vector((math.cos(2 * math.pi * q / 40) * w, 0.55 + t * 2.7, math.sin(2 * math.pi * q / 40) * d)) for q in range(40)])
    loops(rings, "sheet", angle=60)
    box((0, 3.32, 0), (1.86, 0.3, 0.14), "slat", 0.03)
    text("MINZE", (0, 2.2, 0.68), R, (0, 1, -0.24), 0.5, "blue", 0.05)
    tooth_at((0, 1.42, 0.9), 0.5)
    join("paste")


def tooth_at(at, s):
    x, y, z = at
    ball((x, y + 0.2 * s, z), (0.62 * s, 0.5 * s, 0.22 * s), "white", 24)
    for side in (-1, 1):
        ball((x + side * 0.3 * s, y - 0.3 * s, z), (0.24 * s, 0.46 * s, 0.17 * s), "white", 18)
    face((x, y + 0.24 * s, z + 0.2 * s), 0.95 * s)


def crumb():
    """What sticks on the T-Rex's teeth: a chocolate crumb with a cheeky face."""
    for at, r in (((0, 0, 0), 0.42), ((-0.26, 0.14, -0.05), 0.26), ((0.28, 0.1, -0.05), 0.27), ((0.06, 0.3, -0.05), 0.24), ((-0.12, -0.24, -0.02), 0.25), ((0.2, -0.22, -0.02), 0.22)):
        ball(at, (r, r * 0.92, r * 0.75), "crust" if r < 0.3 else "inside", 20)
    for x, y, c in ((-0.34, 0.26, "pink"), (0.36, 0.2, "yellow"), (0.1, 0.46, "blue"), (0.34, -0.2, "red"), (-0.26, -0.3, "trim")):
        ball((x, y, 0.13), (0.06, 0.06, 0.05), c, 12)
    for side in (-1, 1):
        ball((side * 0.15, 0.08, 0.31), (0.105, 0.12, 0.06), "white", 16)
        ball((side * 0.13, 0.06, 0.365), (0.05, 0.06, 0.03), "ink", 12)
    tube([(-0.14, -0.13, 0.31), (-0.03, -0.19, 0.335), (0.1, -0.15, 0.325), (0.16, -0.08, 0.3)], 0.024, "white", 8, 4)
    join("crumb")


def lolly():
    """A lollipop as big as a road sign, 3.6 m tall."""
    cyl((0, 0, 0), (0, 2.4, 0), 0.075, "white", bevel=0.02)
    c = Vector((0, 2.7, 0))
    lathe(c - Vector((0, 0, 0.17)), F, [(0, 0.0), (0, 0.7), (0.08, 0.86), (0.17, 0.92), (0.26, 0.86), (0.34, 0.7), (0.34, 0.0)], "pink", 48)
    for way in (1, -1):
        pts = [(math.cos(a) * (0.06 + a * 0.052), 2.7 + math.sin(a) * (0.06 + a * 0.052), way * 0.17) for a in (q * 0.35 for q in range(44))]
        tube(pts, 0.05, "white", 8, 1)
    join("lolly")


TOYS = {"ladder": ladder, "jumpsheet": jumpsheet, "paddle": paddle, "toothbrush": toothbrush, "paste": paste, "crumb": crumb, "lolly": lolly,
        "front": front, "oven": oven, "phone": phone, "flame": flame, "steam": steam, "hat": hat, "cannon": cannon, "pretzel": pretzel, "croissant": croissant,
        "roll": roll, "cupcake": cupcake, "hospital": hospital, "museum": museum, "swing": swing, "plaster": plaster, "bed": bed, "balloon": balloon,
        "bay_fire": lambda: bay("bay_red", "112", "red", "fire"), "bay_police": lambda: bay("bay_blue", "110", "blue", "star"),
        "bay_ambulance": lambda: bay("bay_white", "112", "red", "heart"), "bay_digger": lambda: bay("bay_yellow", "", "ink", "helmet"),
        "bay_mixer": lambda: bay("bay_teal", "", "ink", "drum"), "bay_crane": lambda: bay("bay_lime", "", "ink", "hook"),
        "bay_tow": lambda: bay("bay_violet", "", "ink", "hook"),
        "bay_tractor": lambda: bay("bay_green", "", "ink", "wheel"), "bay_bins": lambda: bay("bay_orange", "", "ink", "bin")}
os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(TOYS, args.only, args.out)
