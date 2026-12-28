"""Build what the fifth Einsatz evening needs: the rescue helicopter (a vehicle: assets/models/karts),
the castle's flag pole, the traffic light with its plug, the policeman's drum, and the soap
of the car wash full of foam.

    blender -b --python tools/blender/build_fifth_toys.py -- --out assets/models/rescue [--only lights]

Game coordinates as in build_open_karts.py, whose helpers it uses: x to the side, y up, z to the
front, metres.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_open_karts as k  # noqa: E402
from build_open_karts import (apply, args, ball, box, cut, cyl, headlight, heart, join, lathe, loft, loops, seat, text, tube, turn)  # noqa: E402
from mathutils import Vector  # noqa: E402

k.COLOURS.update({
    "sun": ("ffc40f", 0.24, 0.0), "steel": ("b4becd", 0.35, 0.3), "blade": ("3a3f4d", 0.45, 0.0), "tip": ("ff5a2e", 0.35, 0.0),
    "case": ("2c3140", 0.35, 0.0), "case2": ("ffc81e", 0.35, 0.0), "off_red": ("7a2622", 0.25, 0.0), "off_yellow": ("7d6420", 0.25, 0.0),
    "off_green": ("1f5c35", 0.25, 0.0), "ink": ("1d2030", 0.3, 0.0), "cheek": ("ff8f7a", 0.6, 0.0), "wood": ("b5793f", 0.65, 0.0),
    "drum": ("e8372a", 0.35, 0.0), "drum2": ("fbfbf7", 0.35, 0.0), "wire": ("3d4252", 0.5, 0.0), "pole": ("d8dee8", 0.3, 0.3),
    "cloth": ("6cc7f2", 0.85, 0.0), "cloth2": ("ffffff", 0.85, 0.0), "cloth3": ("ffd34d", 0.85, 0.0),
})
UP = (0, 1, 0)
F = (0, 0, 1)
R = (1, 0, 0)


def heli():
    """The rescue helicopter, open on top like all our vehicles: a yellow egg with a red band, skids, a
    long tail. "rotor" and "tailrotor" turn. The tail fin takes the player's colour."""
    egg = loft([(-0.66, 0.60, 0.13, 0.13), (-0.52, 0.56, 0.23, 0.23), (-0.25, 0.51, 0.335, 0.32), (0.10, 0.48, 0.375, 0.345), (0.42, 0.45, 0.35, 0.315),
                (0.66, 0.42, 0.26, 0.24), (0.80, 0.40, 0.13, 0.12)], "sun", 2.35, 56, 6)
    apply(egg)
    # The cockpit: open at the top.
    cut(egg, loft([(-0.24, 0.92, 0.215, 0.44), (-0.14, 0.92, 0.265, 0.48), (0.22, 0.92, 0.265, 0.48), (0.34, 0.92, 0.215, 0.42)], "black", 3.6))
    rim = []
    for q in range(30):
        a = 2 * math.pi * q / 30
        c, s = math.cos(a), math.sin(a)
        x, z = 0.27 * math.copysign(abs(c) ** 0.6, c), 0.05 + 0.285 * math.copysign(abs(s) ** 0.6, s)
        rim.append((x, 0.795 - 0.75 * x * x - 0.42 * max(z - 0.05, 0.0) ** 2 - 0.35 * max(-z, 0.0), z))
    tube(rim, 0.024, "black", 12, 2, True)
    seat((0, 0.36, -0.03), 0.36, 0.30, "black")
    # The band, hearts and numbers.
    band = loft([(-0.665, 0.560, 0.10, 0.060), (-0.52, 0.50, 0.212, 0.090), (-0.25, 0.43, 0.340, 0.105), (0.10, 0.395, 0.384, 0.110), (0.42, 0.375, 0.357, 0.105),
                 (0.66, 0.36, 0.262, 0.085), (0.815, 0.36, 0.115, 0.060)], "red", 2.35, 56, 6)
    apply(band)
    for s in (-1, 1):
        out = (s, 0.32, 0)
        lathe((s * 0.327, 0.622, 0.02), out, [(0, 0.098), (0.02, 0.098), (0.026, 0.088), (0.026, 0)], "white", 36)
        heart(Vector((s * 0.352, 0.63, 0.02)), out, UP, 0.066, "red")
        text("112", (s * 0.026, 0.995, -1.565), (0, 0, -s), (0, 1, 0), 0.115, "white", 0.008)
        headlight((s * 0.13, 0.305, 0.705), 0.040)
        # The skids.
        tube([(s * 0.34, 0.145, 0.62), (s * 0.34, 0.055, 0.50), (s * 0.34, 0.045, 0.2), (s * 0.34, 0.045, -0.35), (s * 0.34, 0.055, -0.45)], 0.028, "steel", 14)
        for z in (0.30, -0.20):
            tube([(s * 0.20, 0.24, z), (s * 0.30, 0.16, z), (s * 0.34, 0.05, z)], 0.021, "steel", 12)
        ball((s * 0.34, 0.15, 0.625), 0.034, "red", 16)
        # The arch over the driver that carries the rotor.
        tube([(s * 0.23, 0.70, -0.30), (s * 0.245, 1.05, -0.36), (s * 0.20, 1.42, -0.30), (s * 0.085, 1.60, -0.14)], 0.032, "red", 16)
    # A smile.
    for s in (-1, 1):
        ball((s * 0.108, 0.560, 0.690), (0.074, 0.092, 0.050), "white", 24)
        ball((s * 0.098, 0.565, 0.722), (0.043, 0.058, 0.034), "ink", 20)
        ball((s * 0.083, 0.590, 0.750), 0.016, "white", 12)
        ball((s * 0.185, 0.455, 0.690), (0.040, 0.027, 0.02), "cheek", 14)
    tube([(-0.062, 0.487, 0.786), (0, 0.464, 0.800), (0.062, 0.487, 0.786)], 0.0095, "ink", 10)
    # Windscreen.
    loops([[Vector((x, y0 + dy, z0 + dz - 0.55 * x * x)) for x in (-0.25, -0.15, -0.05, 0.05, 0.15, 0.25)] +
           [Vector((x, y0 + dy, z0 + dz - 0.014 - 0.55 * x * x)) for x in (0.25, 0.15, 0.05, -0.05, -0.15, -0.25)]
           for y0, z0, dy, dz in ((0.735, 0.375, 0, 0), (0.86, 0.335, 0, 0), (0.975, 0.265, 0, 0))], "clear")
    tube([(-0.25, 0.735, 0.335), (-0.25, 0.86, 0.295), (-0.25, 0.98, 0.228), (-0.12, 0.985, 0.255), (0.12, 0.985, 0.255), (0.25, 0.98, 0.228), (0.25, 0.86, 0.295), (0.25, 0.735, 0.335)], 0.014, "white", 10)
    # Engine and mast on the arch.
    box((0, 1.62, -0.14), (0.28, 0.15, 0.42), "sun", 0.06)
    for q in range(4):
        box((0, 1.62, -0.352), (0.18, 0.014, 0.02), "dark", 0.004, None) if q == 0 else box((0, 1.575 + q * 0.03, -0.352), (0.18, 0.014, 0.02), "dark", 0.004)
    lathe((0, 1.69, -0.10), UP, [(0, 0.075), (0.03, 0.06), (0.11, 0.03), (0.14, 0.03)], "steel", 28)
    # Blue light on the engine's nose.
    lathe((0, 1.685, 0.03), UP, [(0, 0.045), (0.05, 0.043), (0.072, 0.028), (0.08, 0)], "blue", 24, 60)
    # The tail.
    boom = loft([(-1.52, 0.80, 0.045, 0.055), (-1.1, 0.74, 0.062, 0.072), (-0.60, 0.635, 0.12, 0.125)], "sun", 2.2, 32, 6)
    apply(boom)
    for z, y, r in ((-1.18, 0.752, 0.072), (-0.86, 0.692, 0.098)):
        lathe((0, y, z - 0.03), (0, 0.13, -1), [(0, r), (0, r * 1.16), (0.07, r * 1.08), (0.07, r)], "white", 32)
    outline = [(-1.32, 0.80), (-1.44, 1.16), (-1.72, 1.20), (-1.70, 0.86), (-1.62, 0.62), (-1.52, 0.60), (-1.48, 0.76)]
    k.extrude(outline, -0.024, 0.024, "paint", 0.016)
    box((0, 0.80, -1.30), (0.46, 0.026, 0.15), "red", 0.012)
    for s in (-1, 1):
        box((s * 0.235, 0.84, -1.30), (0.022, 0.15, 0.17), "white", 0.01)
    # The winch: an arm on the right with a wheel.
    tube([(0.20, 0.92, -0.33), (0.36, 0.98, -0.30), (0.50, 0.95, -0.26)], 0.02, "red", 12)
    lathe((0.50, 0.95, -0.285), F, [(0, 0.045), (0.014, 0.045), (0.02, 0.03), (0.03, 0.03), (0.036, 0.045), (0.05, 0.045)], "steel", 28)
    join("body")
    for q in range(4):
        a = q * 90
        t = turn(ry=a)
        box(t @ Vector((0, 1.835, 0.40)), (0.095, 0.018, 0.78), "blade", 0.008, t @ turn(rz=7))
        box(t @ Vector((0, 1.835, 0.84)), (0.097, 0.020, 0.13), "tip", 0.008, t @ turn(rz=7))
    lathe((0, 1.80, 0), UP, [(0, 0.06), (0.05, 0.06), (0.075, 0.04), (0.085, 0)], "red", 28)
    o = join("rotor", (0, 1.83, 0))
    o.location = k.G((0, 1.83, -0.10))
    for q in range(3):
        t = turn(rx=q * 120)
        box(Vector((0.05, 0.84, -1.62)) + t @ Vector((0, 0.085, 0)), (0.012, 0.16, 0.036), "blade", 0.005, t)
    lathe((0.02, 0.84, -1.62), R, [(0, 0.028), (0.04, 0.028), (0.05, 0.015), (0.052, 0)], "red", 20)
    join("tailrotor", (0.05, 0.84, -1.62))


def lights():
    """The traffic light, 5 m tall, with eyes, a mouth and a tie of cable. The lamps are nodes (lamp-red,
    lamp-yellow, lamp-green), dark; the game makes them shine."""
    lathe((0, 0, 0), UP, [(0, 0.85), (0.16, 0.85), (0.24, 0.72), (0.3, 0.3)], "case", 40)
    cyl((0, 0.2, 0), (0, 2.3, 0), 0.17, "case2")
    for q in range(3):
        cyl((0, 0.5 + q * 0.62, 0), (0, 0.78 + q * 0.62, 0), 0.175, "case")
    box((0, 3.75, 0), (1.45, 3.1, 0.95), "case", 0.24)
    box((0, 3.75, 0.02), (1.58, 0.14, 1.02), "case2", 0.05)
    box((0, 5.36, 0), (1.2, 0.18, 0.8), "case2", 0.07)
    for y in (4.68, 3.75, 2.82):
        lathe((0, y, 0.44), F, [(0, 0.44), (0.09, 0.44), (0.11, 0.41), (0.06, 0.38), (0.0, 0.38)], "case2", 40)
        # The hood over each lamp.
        rows = []
        for q in range(13):
            a = math.pi * (0.02 + 0.96 * q / 12)
            c, s = math.cos(a), math.sin(a)
            rows.append([Vector((c * 0.45, y + s * 0.45, 0.46)), Vector((c * 0.45, y + s * 0.45, 0.80 + s * 0.12)), Vector((c * 0.40, y + s * 0.40, 0.80 + s * 0.12)), Vector((c * 0.40, y + s * 0.40, 0.46))])
        loops(rows, "case", True)
    for s in (-1, 1):       # little arms
        tube([(s * 0.7, 3.4, 0.05), (s * 1.02, 3.25, 0.12), (s * 1.12, 3.0, 0.32)], 0.07, "case", 14)
        ball((s * 1.13, 2.95, 0.38), 0.15, "white", 20)
    join("body")
    for name, y, colour in (("lamp-red", 4.68, "off_red"), ("lamp-yellow", 3.75, "off_yellow"), ("lamp-green", 2.82, "off_green")):
        lathe((0, y, 0.44), F, [(0, 0.38), (0.05, 0.37), (0.11, 0.28), (0.14, 0.14), (0.15, 0.0)], colour, 40, 80)
        join(name, (0, y, 0.44))


def plug():
    """The plug that fell out: 0.9 m, prongs toward +z; and its socket."""
    lathe((0, 0, -0.5), F, [(0, 0.1), (0.16, 0.12), (0.3, 0.3), (0.62, 0.34), (0.68, 0.32), (0.68, 0.0)], "case2", 32)
    for s in (-1, 1):
        cyl((s * 0.14, 0, 0.16), (s * 0.14, 0, 0.5), 0.05, "steel")
        ball((s * 0.11, 0.335, 0.0), (0.045, 0.02, 0.06), "ink", 14)
    join("plug")
    box((0, 0, 0.62), (1.0, 1.0, 0.22), "white", 0.09)
    lathe((0, 0, 0.50), F, [(0, 0.36), (0.02, 0.36), (0.06, 0.33), (0.06, 0)], "case", 36)
    join("socket", (0, 0, 0.62))


def podium():
    """The policeman's drum, red and white, 1.5 m high."""
    for q in range(5):
        cyl((0, 0.06 + q * 0.28, 0), (0, 0.34 + q * 0.28, 0), 1.35 - 0.03 * q, "drum" if q % 2 == 0 else "drum2", 1.32 - 0.03 * q, 48, 0.02)
    lathe((0, 1.46, 0), UP, [(0, 1.3), (0.07, 1.3), (0.1, 1.22), (0.1, 0)], "case", 48)
    join("podium")


def flagpole():
    """The castle's flag pole, 6 m, on a round foot, with a golden ball and a cleat."""
    lathe((0, 0, 0), UP, [(0, 0.6), (0.2, 0.55), (0.34, 0.3), (0.5, 0.16)], "steel", 36)
    cyl((0, 0.3, 0), (0, 6.0, 0), 0.1, "pole", 0.075)
    ball((0, 6.1, 0), 0.2, "gold", 24)
    tube([(0.12, 5.85, 0), (0.17, 3.0, 0), (0.12, 0.8, 0)], 0.018, "white", 8)
    join("flagpole")


def blanket():
    """A small quilt lying over somebody: a dome with a hem, 2 m wide, patches in three colours."""
    n = 7
    for i in range(n):
        for j in range(n):
            def at(u, v):
                x, z = (u / n - 0.5) * 2.2, (v / n - 0.5) * 2.0
                r = min(1.0, math.hypot(x / 1.12, z / 1.02))
                return Vector((x, 0.62 * (1 - r ** 2.4) + 0.05 * math.sin(x * 7) * r + 0.1, z))
            p = [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)]
            mid = [at(i + a, j + b) + Vector((0, 0.05, 0)) for a, b in ((0.18, 0.18), (0.82, 0.18), (0.82, 0.82), (0.18, 0.82))]
            low = [q - Vector((0, 0.06, 0)) for q in p]
            loops([low, p, mid], ("cloth", "cloth2", "cloth3")[(i + j) % 3], True, angle=70)
    join("blanket")


def soap():
    """The bottle of car soap with a smile, 2.3 m."""
    lathe((0, 0, 0), UP, [(0, 0.55), (0.1, 0.62), (1.3, 0.62), (1.55, 0.45), (1.7, 0.2), (1.95, 0.2)], "cloth", 40)
    cyl((0, 1.92, 0), (0, 2.12, 0), 0.26, "white")
    tube([(0, 2.1, 0), (0, 2.32, 0), (0, 2.36, 0.2), (0, 2.26, 0.42)], 0.07, "white", 14)
    box((0, 0.78, 0.56), (0.8, 0.8, 0.16), "white", 0.07)
    for s in (-1, 1):
        ball((s * 0.17, 0.92, 0.66), (0.06, 0.085, 0.035), "ink", 16)
        ball((s * 0.28, 0.76, 0.645), (0.06, 0.04, 0.02), "cheek", 14)
    tube([(-0.13, 0.72, 0.655), (0, 0.64, 0.665), (0.13, 0.72, 0.655)], 0.022, "ink", 10)
    join("soap")


TOYS = {"lights": lights, "plug": plug, "podium": podium, "flagpole": flagpole, "blanket": blanket, "soap": soap}
os.makedirs(os.path.abspath(args.out), exist_ok=True)
k.build_all(TOYS, args.only, args.out)
k.build_all({"heli": heli}, args.only, os.path.join(args.out, "..", "karts"))
