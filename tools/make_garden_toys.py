"""The garden gnomes of the Gartenrunde, built like the dinosaurs (soft shapes that melt together):
see make_dinos.py.

    tools\\.venv\\Scripts\\python.exe tools\\make_garden_toys.py [--only gnome_flower]

Writes assets/models/garden/<name>.glb. Metres, about 5 m tall, on y = 0, looking along +Z. The node
"head" turns at the neck: GardenLife lets it follow the karts.
"""
import argparse
import os

import numpy as np

import make_dinos as soft
from make_dinos import Part, rgb, smile, spots

OUT = os.path.join(soft.ROOT, "assets", "models", "garden")
SKIN, BEARD, BOOT, HAT = "f6b78f", "fbf7ee", "6a3a1d", "e3261c"


def gnome(coat, trousers, hat=HAT, left="hang", right="hang", lean=1):
    body = Part("body", res=120, tris=8000)
    for s in (1, -1):
        body.ball((s * 0.52, 0.24, 0.26), (0.44, 0.3, 0.68), BOOT, 0.08)
        body.tube([(s * 0.5, 0.35, 0.0), (s * 0.46, 1.0, 0.0)], [0.36, 0.5], trousers, 0.12)
    body.ball((0, 1.55, 0.02), (1.12, 0.98, 0.98), coat, 0.18).ball((0, 2.2, 0), (0.86, 0.72, 0.76), coat, 0.35)

    def belt(p, n, cols):
        cloth = np.abs(cols - rgb(coat)).sum(1) < 0.25      # not on hands, flower or can
        cols[cloth & (np.abs(p[:, 1] - 1.42) < 0.15) & (np.abs(p[:, 0]) < 1.14)] = rgb("3a2416")
        x, y = np.abs(p[:, 0]), np.abs(p[:, 1] - 1.42)
        front = (p[:, 2] > 0.5) & (p[:, 2] < 1.06)
        cols[front & (np.maximum(x, y) < 0.27)] = rgb("ffc62e")
        cols[front & (np.maximum(x, y) < 0.14)] = rgb("3a2416")
        for k in range(2):
            cols[front & (np.hypot(p[:, 0], p[:, 1] - 1.95 - 0.36 * k) < 0.085)] = rgb("ffc62e")
        return cols
    body.paint.append(belt)
    for s, pose in ((1, left), (-1, right)):
        shoulder = np.array([s * 0.78, 2.35, 0.05])
        if pose == "wave":
            way = [shoulder, (s * 1.35, 2.5, 0.2), (s * 1.62, 3.15, 0.3)]
        elif pose == "hold":
            way = [shoulder, (s * 1.3, 1.95, 0.35), (s * 1.12, 1.95, 1.05)]
        else:
            way = [shoulder, (s * 1.28, 1.95, 0.1), (s * 1.16, 1.35, 0.42)]
        way = [np.array(p, float) for p in way]
        body.tube(way, [0.36, 0.33, 0.3], coat, 0.14)
        tip = way[-1] + (way[-1] - way[-2]) * 0.38
        body.ball(tip, 0.29, SKIN, 0.04)
        side = np.array([-s * 0.24, 0.1, 0.08])
        body.ball(tip + side, 0.12, SKIN, 0.08)
        if pose == "hold" and left == "hold":     # a big daisy
            body.tube([tip + (0, -0.75, 0.1), tip + (0, 0.5, 0.12), tip + (s * 0.12, 1.35, 0.15)], [0.075] * 3, "4aa83c", 0.02)
            c = tip + np.array([s * 0.14, 1.62, 0.22])
            for k in range(9):
                a = 2 * np.pi * k / 9
                body.ball(c + np.array([np.cos(a) * 0.4, np.sin(a) * 0.4, 0]), (0.23, 0.23, 0.09), "ffffff", 0.03)
            body.ball(c + (0, 0, 0.06), (0.25, 0.25, 0.17), "ffc62e", 0.02)
        elif pose == "hold":                       # a watering can
            c = tip + np.array([s * 0.05, -0.62, 0.2])
            body.tube([c + (0, -0.32, 0), c + (0, 0.3, 0)], [0.46, 0.4], "2f8fe8", 0.02)
            body.tube([c + (0, -0.15, 0.3), c + (0, 0.35, 0.95)], [0.13, 0.09], "2f8fe8", 0.05)
            body.ball(c + (0, 0.42, 1.0), (0.24, 0.13, 0.2), "ffc62e", 0.03)
            body.tube([c + (0, 0.25, -0.33), c + (0, 0.68, -0.1), c + (0, 0.68, 0.12), c + (0, 0.3, 0.33)], [0.07] * 4, "2f8fe8", 0.03)

    head = Part("head", (0, 2.75, 0), res=130, tris=9000)
    head.ball((0, 3.4, 0), (0.88, 0.88, 0.78), SKIN, 0.1)
    for s in (1, -1):
        head.ball((s * 0.86, 3.28, -0.02), (0.16, 0.24, 0.16), SKIN, 0.08)
        head.eye((s * 0.3, 3.47, 0.66), 0.21, (s * 0.06, -0.02, 1), None)
    # The beard: thick locks from ear to ear, long in the middle.
    for k in range(-4, 5):
        a = k * 0.36
        out = np.array([np.sin(a), 0, np.cos(a)])
        long = 1.55 - 0.085 * k * k
        head.tube([out * 0.7 + (0, 3.12, 0), out * 0.86 + (0, 3.12 - long * 0.5, 0.06), out * np.array([0.62, 0, 0.98]) + (0, 3.12 - long, 0.08)],
                  [0.24, 0.27, 0.1], BEARD, 0.08)
    for s in (1, -1):                              # moustache
        head.tube([(s * 0.05, 3.12, 0.86), (s * 0.36, 3.03, 0.86), (s * 0.66, 3.17, 0.66)], [0.17, 0.17, 0.07], BEARD, 0.05)
        head.tube([(s * 0.16, 3.82, 0.72), (s * 0.45, 3.84, 0.62)], [0.075, 0.06], BEARD, 0.03)
    head.ball((0, 3.27, 0.9), (0.23, 0.2, 0.22), "ff8f78", 0.02)
    # The hat, bent over at the tip.
    head.tube([(0, 4.42, -0.1), (0, 4.75, -0.14), (lean * 0.14, 5.25, -0.24), (lean * 0.55, 5.6, -0.34), (lean * 0.9, 5.45, -0.34)],
              [0.8, 0.62, 0.42, 0.24, 0.13], hat, 0.1)
    head.ball((0, 4.08, -0.08), (1.0, 0.24, 0.92), hat, 0.08)
    head.ball((lean * 0.97, 5.35, -0.34), 0.21, "ffffff", 0.02)
    head.paint = [spots("ff9a86", [(0.55, 3.24, 0.6), (-0.55, 3.24, 0.6)], [0.17, 0.17])]
    return [body, head]


def gnome_wave():
    return gnome("2f7fe8", "3b4a78", left="wave")


def gnome_flower():
    return gnome("3fa845", "7a4a26", left="hold", lean=-1)


def gnome_can():
    return gnome("f0a21c", "4a6a34", right="hold")


ALL = {f.__name__: f for f in (gnome_wave, gnome_flower, gnome_can)}

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    a = ap.parse_args()
    for name, make in ALL.items():
        if not a.only or name in a.only.split(","):
            soft.write(name, make(), OUT)
