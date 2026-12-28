"""Generate the game's small sound effects and the sparkle sprite. No downloads, no licences:
everything is synthesised here. Run via tools/make_sfx.ps1 (or the venv python directly).

Writes 16-bit mono WAV files to assets/sfx/ and assets/fx/sparkle.png.
"""
import os
from pathlib import Path
import wave

import numpy as np
from PIL import Image
import push_and_go

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SFX = os.path.join(ROOT, "assets", "sfx")
FX = os.path.join(ROOT, "assets", "fx")
SR = 44100
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(SR * seconds)) / SR


def env(n, attack=0.005, release=0.05):
    e = np.ones(n)
    a = max(1, int(SR * attack))
    r = max(1, int(SR * release))
    e[:a] = np.linspace(0, 1, a)
    e[-r:] *= np.linspace(1, 0, r)
    return e


def tone(freq, seconds, shape="sine", decay=0.0, vibrato=0.0):
    x = t(seconds)
    phase = 2 * np.pi * freq * x
    if vibrato:
        phase += vibrato * np.sin(2 * np.pi * 6 * x)
    if shape == "sine":
        y = np.sin(phase)
    elif shape == "tri":
        y = 2 / np.pi * np.arcsin(np.sin(phase))
    elif shape == "soft_square":
        y = np.tanh(3.0 * np.sin(phase))
    else:
        y = np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.25 * np.sin(3 * phase)
    if decay:
        y = y * np.exp(-decay * x)
    return y * env(len(y))


def mix_at(buf, sound, at_seconds, gain=1.0):
    i = int(at_seconds * SR)
    end = min(len(buf), i + len(sound))
    buf[i:end] += sound[: end - i] * gain


def save(name, y, peak=0.85):
    y = y / max(1e-9, np.max(np.abs(y))) * peak
    data = (y * 32767).astype("<i2")
    with wave.open(os.path.join(SFX, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def horn():
    # Toy "meep meep": two reedy notes a third apart, twice.
    one = tone(392, 0.16, "soft_square") + 0.8 * tone(494, 0.16, "soft_square")
    buf = np.zeros(int(SR * 0.42))
    mix_at(buf, one, 0.0)
    mix_at(buf, one, 0.22)
    save("horn.wav", buf, 0.7)


def star():
    pickup, _ = push_and_go.gameplay_cues()
    push_and_go.save(Path(SFX) / "star.wav", pickup, -5)


def boost():
    """The shield pops with this effect at a higher pitch."""
    n = t(0.8)
    sweep = np.sin(2 * np.pi * (280 * n + 520 * n * n))
    noise = rng.standard_normal(len(n))
    # crude rising band: smooth the noise less and less
    k = 60
    noise = np.convolve(noise, np.ones(k) / k, "same") * np.linspace(0.3, 1.0, len(n)) * 3
    y = (0.6 * sweep + noise) * env(len(n), 0.03, 0.35)
    buf = np.zeros(len(n))
    mix_at(buf, y, 0)
    for i, f in enumerate([1568, 2093, 2637]):
        mix_at(buf, tone(f, 0.25, "sine", decay=10), 0.05 + i * 0.07, 0.35)
    save("boost.wav", buf, 0.7)


def beeps():
    save("beep_low.wav", tone(440, 0.2, "tri", decay=4), 0.7)
    save("beep_high.wav", tone(880, 0.55, "tri", decay=3) + 0.4 * tone(1320, 0.55, "sine", decay=4), 0.75)


def ui():
    save("click.wav", tone(900, 0.05, "sine", decay=60), 0.5)
    buf = np.zeros(int(SR * 0.22))
    mix_at(buf, tone(660, 0.1, "tri", decay=14), 0.0)
    mix_at(buf, tone(990, 0.12, "tri", decay=12), 0.08)
    save("select.wav", buf, 0.6)
    n = t(0.3)
    f = 700 * np.exp(-6 * n) + 180
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(n), 0.005, 0.1)
    save("pop.wav", y, 0.7)


def fanfare():
    buf = np.zeros(int(SR * 2.6))
    notes = [(523, 0.0, 0.16), (523, 0.18, 0.16), (523, 0.36, 0.16), (659, 0.54, 0.3),
             (784, 0.86, 0.3), (1047, 1.2, 1.2)]
    for f, at, dur in notes:
        voice = tone(f, dur, "brass", decay=1.2, vibrato=0.02) + 0.5 * tone(f * 1.5, dur, "tri", decay=1.5)
        mix_at(buf, voice, at)
        mix_at(buf, tone(f / 2, dur, "tri", decay=1.0), at, 0.5)
    save("fanfare.wav", buf, 0.75)


def applause():
    seconds = 3.2
    buf = np.zeros(int(SR * seconds))
    clap_len = int(SR * 0.03)
    for _ in range(520):
        at = rng.uniform(0, seconds - 0.05)
        clap = rng.standard_normal(clap_len) * np.exp(-np.linspace(0, 7, clap_len))
        # light band-pass by differencing, so claps sound dry not boomy
        clap = np.diff(clap, prepend=0)
        fade = min(1.0, at / 0.4) * min(1.0, (seconds - at) / 1.2)
        mix_at(buf, clap, at, rng.uniform(0.3, 1.0) * fade)
    save("applause.wav", buf, 0.55)


def rumble():
    """Kerb rumble: quick low thuds, one per kerb stripe. A seamless 0.48 s loop."""
    seconds = 0.48
    n = int(SR * seconds)
    buf = np.zeros(n)
    thud_len = int(SR * 0.05)
    x = np.arange(thud_len) / SR
    for k in range(12):
        f = 70 + 20 * (k % 2)
        thud = np.sin(2 * np.pi * f * x) * np.exp(-55 * x)
        thud += 0.25 * rng.standard_normal(thud_len) * np.exp(-90 * x)
        mix_at(buf, thud, k * seconds / 12)
    save("rumble.wav", buf, 0.8)


def engine_high():
    """High engine layer, faded in at speed on top of the recorded engine: a buzzy toy-motor
    whine. A seamless 1 s loop (whole cycles of every partial and of the flutter)."""
    x = t(1.0)
    f = 180
    y = np.tanh(2.5 * np.sin(2 * np.pi * f * x)) * 0.6
    y += 0.35 * np.sin(2 * np.pi * 2 * f * x) + 0.15 * np.sin(2 * np.pi * 3 * f * x)
    y *= 0.8 + 0.2 * np.sin(2 * np.pi * 15 * x)  # cylinder flutter
    save("engine_high.wav", y, 0.6)


def turbo():
    _, launch = push_and_go.gameplay_cues()
    push_and_go.save(Path(SFX) / "turbo.wav", launch, -5)


def train_whistle():
    """Toy steam train: "tschu-tschuuu". Three breathy pipes a little out of tune, a short toot
    and a long one, each sliding up into pitch."""
    buf = np.zeros(int(SR * 1.35))
    for start, length in ((0.0, 0.28), (0.38, 0.85)):
        x = t(length)
        bend = 1.0 - 0.06 * np.exp(-x / 0.05)
        y = np.zeros(len(x))
        for f, g in ((587, 1.0), (740, 0.8), (880, 0.6)):
            y += g * np.sin(2 * np.pi * np.cumsum(f * bend) / SR)
        y += 0.35 * rng.standard_normal(len(x)) * (0.4 + 0.6 * np.exp(-x / 0.08))
        y = y * env(len(x), 0.03, 0.12) * (1.0 + 0.08 * np.sin(2 * np.pi * 5 * x))
        mix_at(buf, y, start)
    save("train_whistle.wav", buf, 0.6)


def train_chug():
    """Toy steam train: chuff-chuff-chuff-chuff with a soft rail clack. A seamless 1.0 s loop."""
    seconds = 1.0
    n = int(SR * seconds)
    buf = np.zeros(n)
    length = int(SR * 0.16)
    x = np.arange(length) / SR
    for k in range(4):
        noise = rng.standard_normal(length)
        # Crude low-pass: smooth the noise so the chuff is breathy, not hissy.
        noise = np.convolve(noise, np.ones(18) / 18, mode="same")
        chuff = noise * np.exp(-x / 0.045) * (1.0 if k % 2 == 0 else 0.7)
        mix_at(buf, chuff, k * seconds / 4)
        clack = np.sin(2 * np.pi * 1800 * x[: int(SR * 0.02)]) * np.exp(-x[: int(SR * 0.02)] / 0.004)
        mix_at(buf, clack, k * seconds / 4 + 0.11, 0.25)
    save("train_chug.wav", buf, 0.7)


def sparkle_png():
    size = 64
    yy, xx = np.mgrid[0:size, 0:size]
    cx = cy = (size - 1) / 2
    dx = np.abs(xx - cx) / (size / 2)
    dy = np.abs(yy - cy) / (size / 2)
    # four-point star: bright along the axes, falling off fast
    star_shape = np.clip(1.0 - (dx ** 0.55 + dy ** 0.55), 0, 1) ** 1.6
    glow = np.clip(1.0 - np.sqrt(dx * dx + dy * dy), 0, 1) ** 3 * 0.5
    a = np.clip(star_shape * 2.2 + glow, 0, 1)
    img = np.zeros((size, size, 4), dtype=np.uint8)
    img[:, :, :3] = 255
    img[:, :, 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(FX, "sparkle.png"))


def dot_png():
    """Soft round glow for dust in the sunlight."""
    size = 32
    yy, xx = np.mgrid[0:size, 0:size]
    c = (size - 1) / 2
    r = np.sqrt((xx - c) ** 2 + (yy - c) ** 2) / (size / 2)
    a = np.clip(1.0 - r, 0, 1) ** 2.2
    img = np.zeros((size, size, 4), dtype=np.uint8)
    img[:, :, :3] = 255
    img[:, :, 3] = (a * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(FX, "dot.png"))


def leaf_png():
    """A simple white leaf (tinted in the game) with a darker midrib."""
    size = 64
    yy, xx = np.mgrid[0:size, 0:size]
    x = (xx - (size - 1) / 2) / (size / 2)
    y = (yy - (size - 1) / 2) / (size / 2)
    # pointed oval: two circular arcs meeting at the tips
    inside = (np.abs(x) < 0.92) & (np.abs(y) < 0.46 * (1.0 - x * x) ** 0.8)
    edge = np.clip((0.46 * (1.0 - np.clip(x * x, 0, 1)) ** 0.8 - np.abs(y)) * 14, 0, 1)
    shade = np.where(np.abs(y) < 0.035, 0.72, 1.0) * (0.86 + 0.14 * (x + 1) / 2)
    img = np.zeros((size, size, 4), dtype=np.uint8)
    img[:, :, :3] = (255 * shade)[:, :, None].astype(np.uint8)
    img[:, :, 3] = (np.where(inside, edge, 0) * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(FX, "leaf.png"))


def magic_rope():
    """The magic rope connects: a soft rising bell arpeggio with a shimmer on top."""
    buf = np.zeros(int(SR * 1.3))
    for i, f in enumerate([784, 988, 1175, 1568]):
        gain = 0.8 - 0.1 * i
        mix_at(buf, tone(f, 0.9, "sine", decay=4.5), i * 0.07, gain)
        mix_at(buf, tone(f * 2.01, 0.6, "sine", decay=7), i * 0.07, gain * 0.35)
        mix_at(buf, tone(f * 3.02, 0.4, "sine", decay=10), i * 0.07, gain * 0.15)
    n = t(1.0)
    shimmer = rng.standard_normal(len(n)) * np.sin(2 * np.pi * 7 * n) ** 2
    shimmer = np.convolve(shimmer, np.ones(6) / 6, mode="same") * np.exp(-3.5 * n)
    hp = shimmer - np.convolve(shimmer, np.ones(40) / 40, mode="same")
    mix_at(buf, hp * env(len(n), 0.05, 0.3), 0.05, 0.25)
    save("magic_rope.wav", buf, 0.6)


def gift():
    """A present flies over: a quick upward whoosh with a sparkly two-note chime."""
    buf = np.zeros(int(SR * 0.9))
    n = t(0.45)
    f = 300 + 900 * (n / 0.45) ** 1.5
    whoosh = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(n), 0.02, 0.15) * 0.5
    noise = rng.standard_normal(len(n))
    noise = (noise - np.convolve(noise, np.ones(12) / 12, mode="same")) * env(len(n), 0.05, 0.2) * 0.25
    mix_at(buf, whoosh + noise, 0.0)
    mix_at(buf, tone(1319, 0.4, "sine", decay=8), 0.3)
    mix_at(buf, tone(2637, 0.3, "sine", decay=12), 0.3, 0.3)
    mix_at(buf, tone(1760, 0.5, "sine", decay=6), 0.42)
    mix_at(buf, tone(3520, 0.3, "sine", decay=12), 0.42, 0.3)
    save("gift.wav", buf, 0.6)


def found():
    """Entdecken: a lost thing is found. A quick music-box run up with a sparkle on top."""
    buf = np.zeros(int(SR * 1.4))
    for i, f in enumerate([1047, 1319, 1568, 2093, 2637]):
        mix_at(buf, tone(f, 0.9, "sine", decay=5.5), i * 0.06, 0.8)
        mix_at(buf, tone(f * 2.0, 0.5, "sine", decay=9), i * 0.06, 0.25)
        mix_at(buf, tone(f * 4.07, 0.25, "sine", decay=18), i * 0.06, 0.1)
    n = t(0.8)
    sparkle = rng.standard_normal(len(n))
    sparkle = (sparkle - np.convolve(sparkle, np.ones(30) / 30, mode="same")) * np.exp(-5 * n)
    mix_at(buf, sparkle * env(len(n), 0.02, 0.3), 0.25, 0.12)
    save("found.wav", buf, 0.7)


def friend_happy():
    """Entdecken: a toy friend gets its thing back. Two bouncy boings up and a happy trill."""
    buf = np.zeros(int(SR * 1.3))
    for k, (f0, f1) in enumerate([(220, 440), (330, 660)]):
        n = t(0.28)
        f = f0 + (f1 - f0) * (n / 0.28) ** 0.6
        boing = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-6 * n) * env(len(n), 0.005, 0.05)
        mix_at(buf, boing, k * 0.22, 0.8)
    for i in range(8):
        f = [1319, 1568][i % 2]
        mix_at(buf, tone(f, 0.12, "tri", decay=12), 0.5 + i * 0.07, 0.35)
    save("friend_happy.wav", buf, 0.7)


def sleepy():
    """Entdecken: bedtime. A slow music-box tune going down, like a yawn."""
    buf = np.zeros(int(SR * 2.8))
    for i, f in enumerate([1568, 1319, 1175, 988, 784]):
        mix_at(buf, tone(f, 1.4, "sine", decay=2.6), i * 0.38, 0.8 - i * 0.08)
        mix_at(buf, tone(f * 2.0, 0.8, "sine", decay=6), i * 0.38, 0.2)
    save("sleepy.wav", buf, 0.6)


def splash():
    """Gartenrunde: a kart drives through the puddle. A wet "plitsch": a noisy burst with a
    falling bubbly blip and a few droplets after."""
    r = np.random.default_rng(11)
    buf = np.zeros(int(SR * 0.9))
    n = t(0.35)
    noise = r.standard_normal(len(n))
    noise = noise - np.convolve(noise, np.ones(8) / 8, mode="same")  # bright, wet hiss
    mix_at(buf, noise * np.exp(-11 * n) * env(len(n), 0.003, 0.08), 0.0, 0.7)
    n = t(0.18)
    f = 900 * np.exp(-9 * n) + 220
    blip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-14 * n) * env(len(n), 0.002, 0.04)
    mix_at(buf, blip, 0.01, 0.8)
    for k, (at, f0) in enumerate([(0.16, 1500), (0.27, 1900), (0.38, 1300), (0.5, 2100)]):
        n = t(0.07)
        f = f0 * (1.0 + 2.5 * n / 0.07)
        drop = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-40 * n) * env(len(n), 0.001, 0.02)
        mix_at(buf, drop, at, 0.35 - k * 0.05)
    save("splash.wav", buf, 0.7)


def crossing_bell():
    """Weihnachtsrunde: the level crossing's bell while the train crosses. Two bright
    bell strokes, ding-ding, a seamless 0.9 s loop."""
    buf = np.zeros(int(SR * 0.9))
    for at in (0.0, 0.45):
        for f, g, d in ((1480, 0.8, 7), (2960, 0.25, 12), (3810, 0.15, 16), (740, 0.2, 5)):
            mix_at(buf, tone(f, 0.44, "sine", decay=d), at, g)
    save("crossing_bell.wav", buf, 0.6)


def dino():
    """Dino-Vulkan: the T-rex says hello. A toy's roar: a throaty voice that swells, wobbles and
    drops, with a little breath in it. Loud enough to be fun, round enough not to scare."""
    r = np.random.default_rng(5)
    n = t(1.25)
    u = n / n[-1]
    f = 105 + 105 * np.sin(np.pi * np.clip(u * 1.5, 0, 1)) ** 1.2 - 34 * u
    f *= 1 + 0.045 * np.sin(2 * np.pi * 23 * n) + 0.02 * np.sin(2 * np.pi * 7 * n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    voice = sum(np.sin(k * phase + 0.4 * k) * g for k, g in ((1, 1.0), (2, 0.8), (3, 0.62), (4, 0.4), (5, 0.3), (6, 0.18), (8, 0.1)))
    voice += 0.5 * np.sin(phase / 2)                       # the growl below
    voice *= 0.72 + 0.28 * np.sin(2 * np.pi * 31 * n + 2 * np.sin(2 * np.pi * 3 * n))
    breath = np.convolve(r.standard_normal(len(n)), np.ones(14) / 14, mode="same")
    y = np.tanh(1.1 * voice) + 0.9 * breath
    save("dino.wav", y * np.sin(np.pi * u ** 0.55) ** 0.8 * env(len(n), 0.03, 0.2), 0.7)


def _voice(f, n, formants, rough=0.0, seed=1):
    """An animal's throat: a buzzing tone of pitch f(t) through two or three soft resonances."""
    r = np.random.default_rng(seed)
    phase = 2 * np.pi * np.cumsum(f) / SR
    y = np.zeros(len(n))
    for k in range(1, 40):
        fk = f * k
        g = sum(a * np.exp(-((fk - c) / w) ** 2) for c, w, a in formants) + 0.05 / k
        y += np.where(fk < SR * 0.45, g, 0) * np.sin(k * phase + k * k * 0.3) / k ** 0.35
    if rough:
        y += rough * np.convolve(r.standard_normal(len(n)), np.ones(9) / 9, mode="same")
    return y


def farm_animals():
    """Kurvenkurs: the farm says hello as the karts pass. Friendly toy voices: moo, baa, oink, cluck, neigh."""
    n = t(1.5)
    u = n / n[-1]
    f = 118 + 38 * np.sin(np.pi * np.clip(u * 1.25, 0, 1)) - 14 * u
    open_ = np.clip((u - 0.1) / 0.25, 0, 1)
    y = _voice(f, n, ((230, 130, 1.3), (520, 180, 0.7)), 0.05) * (1 - open_) + _voice(f, n, ((480, 200, 1.0), (850, 260, 0.6)), 0.08) * open_
    save("moo.wav", y * np.sin(np.pi * u ** 0.7) ** 0.7 * env(len(n), 0.05, 0.25), 0.6)
    n = t(0.95)
    u = n / n[-1]
    wob = np.sin(2 * np.pi * 9.5 * n)
    f = 300 + 24 * wob - 45 * u
    y = _voice(f, n, ((820, 260, 1.0), (1700, 420, 0.7)), 0.12, 2) * (0.7 + 0.3 * wob)
    save("baa.wav", y * env(len(n), 0.04, 0.22), 0.5)
    buf = np.zeros(int(SR * 0.75))
    for start, lo, hi, d in ((0.0, 190, 330, 0.2), (0.3, 170, 380, 0.32)):
        n = t(d)
        u = n / n[-1]
        y = _voice(lo + (hi - lo) * np.sin(np.pi * u) ** 0.8, n, ((620, 240, 1.0), (1350, 380, 0.8)), 0.5, 3) * (0.65 + 0.35 * np.sin(2 * np.pi * 46 * n))
        mix_at(buf, y * env(len(n), 0.02, 0.08), start)
    save("oink.wav", buf, 0.5)
    buf = np.zeros(int(SR * 1.15))
    for start, d, top in ((0.0, 0.09, 560), (0.2, 0.09, 580), (0.38, 0.09, 560), (0.56, 0.42, 900)):
        n = t(d)
        u = n / n[-1]
        y = _voice(420 + (top - 420) * np.sin(np.pi * u) ** 0.7, n, ((950, 300, 1.0), (2100, 500, 0.5)), 0.15, 4)
        mix_at(buf, y * env(len(n), 0.008, 0.05), start)
    save("cluck.wav", buf, 0.4)
    n = t(1.35)
    u = n / n[-1]
    f = 620 + 330 * np.exp(-3 * u) - 260 * u + 55 * np.sin(2 * np.pi * 11 * n) * np.clip(u * 3, 0, 1)
    y = _voice(f, n, ((1100, 420, 1.0), (2300, 600, 0.5)), 0.2, 5) * (0.75 + 0.25 * np.sin(2 * np.pi * 11 * n))
    save("neigh.wav", y * env(len(n), 0.04, 0.4), 0.45)


def trumpet():
    """The zoo's elephant: a short toot and a long one that climbs and wobbles, like a toy trumpet."""
    buf = np.zeros(int(SR * 1.5))
    for start, d, lo, hi in ((0.0, 0.2, 330, 430), (0.26, 1.05, 380, 640)):
        n = t(d)
        u = n / n[-1]
        f = lo + (hi - lo) * np.sin(np.pi * np.clip(u * 0.8, 0, 1)) ** 0.7 + 14 * np.sin(2 * np.pi * 13 * n) * u
        y = _voice(f, n, ((900, 350, 1.0), (1700, 500, 0.8), (2600, 700, 0.35)), 0.1, 6)
        mix_at(buf, y * env(len(n), 0.03, 0.12), start)
    save("trumpet.wav", buf, 0.42)


def piano():
    """Middle C of a toy piano (small metal bars); the floor piano plays it higher for its other keys."""
    x = t(1.9)
    y = np.zeros(len(x))
    for ratio, gain, decay in ((1.0, 1.0, 2.6), (2.0, 0.42, 3.6), (3.01, 0.22, 5.5), (4.03, 0.12, 8.0), (5.4, 0.16, 16.0), (8.9, 0.07, 28.0)):
        y += gain * np.sin(2 * np.pi * 261.63 * ratio * x) * np.exp(-decay * x)
    y += 0.05 * rng.normal(size=len(x)) * np.exp(-140 * x)
    save("piano.wav", y * env(len(x), 0.003, 0.25), 0.6)


def phone_ring():
    """Kiez-Einsatz: the big red phone. Two rounds of a bright bell, ring-ring, a seamless 1.6 s loop."""
    buf = np.zeros(int(SR * 1.6))
    for start in (0.0, 0.42):
        for k in range(9):
            f = 1560 if k % 2 else 1980
            for g, m, d in ((0.8, 1, 16), (0.3, 2.76, 26), (0.18, 5.4, 40)):
                mix_at(buf, tone(f * m, 0.12, "sine", decay=d), start + k * 0.036, g)
    save("phone_ring.wav", buf, 0.6)


def siren():
    """Kiez-Einsatz: a toy's "ta-tue-ta-ta": two soft brassy notes a fourth apart, a seamless 2.0 s loop."""
    buf = np.zeros(int(SR * 2.0))
    for k, f in enumerate((440.0, 587.33, 440.0, 587.33)):
        x = t(0.5)
        y = sum(np.sin(2 * np.pi * f * h * x) * g for h, g in ((1, 1.0), (2, 0.55), (3, 0.3), (4, 0.12), (5, 0.06)))
        mix_at(buf, np.tanh(0.9 * y) * env(len(x), 0.02, 0.05), k * 0.5)
    save("siren.wav", buf, 0.45)


def hose():
    """Kiez-Einsatz: water from the hose. Rushing noise with little bubbles in it, a seamless 1.5 s loop."""
    r = np.random.default_rng(11)
    n = int(SR * 1.5)
    f = np.fft.rfftfreq(n, 1 / SR)
    shape = np.exp(-((np.log(np.maximum(f, 1)) - np.log(1500)) / 0.9) ** 2)
    y = np.fft.irfft(np.fft.rfft(r.standard_normal(n)) * shape, n)  # whole turns only, so it loops without a click
    y /= np.max(np.abs(y))
    y *= 0.8 + 0.2 * np.sin(2 * np.pi * 8 * np.arange(n) / n)
    for _ in range(26):
        f0 = r.uniform(500, 1300)
        x = t(0.05)
        mix_at(y, np.sin(2 * np.pi * (f0 * x + f0 * 6 * x * x)) * np.exp(-60 * x), r.uniform(0, 1.42), 0.3)
    save("hose.wav", y, 0.4)


def steam():
    """Kiez-Einsatz: a flame goes out: "pffft" and a small happy sigh on top."""
    r = np.random.default_rng(3)
    x = t(0.75)
    noise = np.convolve(r.standard_normal(len(x)), np.ones(5) / 5, mode="same")
    y = noise * np.exp(-6.5 * x) * np.minimum(1, x / 0.02)
    sigh = t(0.4)
    mix_at(y, np.sin(2 * np.pi * (760 * sigh - 420 * sigh ** 2)) * np.sin(np.pi * sigh / 0.4) ** 2, 0.24, 0.28)
    save("steam.wav", y, 0.55)


def giggle():
    """Kiez-Einsatz: a flame gets tickled by the water: "hi-hi-hi-hi"."""
    buf = np.zeros(int(SR * 0.72))
    for k, f in enumerate((980, 1180, 1050, 1260, 1120)):
        x = t(0.1)
        phase = 2 * np.pi * np.cumsum(f * (1 + 0.16 * np.sin(np.pi * x / 0.1))) / SR
        y = (np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)) * np.sin(np.pi * x / 0.1) ** 0.7
        mix_at(buf, y, k * 0.125, 1.0 - 0.1 * k)
    save("giggle.wav", buf, 0.42)


def boing():
    """Kiez-Einsatz: a hop, the big bed: a spring that wobbles down."""
    x = t(0.6)
    f = 190 + 240 * np.exp(-5 * x) + 46 * np.exp(-3 * x) * np.sin(2 * np.pi * 13 * x)
    phase = 2 * np.pi * np.cumsum(f) / SR
    save("boing.wav", (np.sin(phase) + 0.4 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)) * np.exp(-6 * x) * np.minimum(1, x / 0.004), 0.55)


def garage_door():
    """Kiez-Einsatz: the roller door: a run of soft clacks and a thud at the end."""
    r = np.random.default_rng(8)
    buf = np.zeros(int(SR * 1.15))
    for k in range(13):
        x = t(0.05)
        mix_at(buf, (np.sin(2 * np.pi * (240 + 12 * (k % 3)) * x) + 0.4 * r.standard_normal(len(x))) * np.exp(-70 * x), k * 0.068, 0.5)
    x = t(0.2)
    mix_at(buf, np.sin(2 * np.pi * (95 * x - 90 * x * x)) * np.exp(-18 * x), 0.9, 1.0)
    save("garage_door.wav", buf, 0.55)


def meow():
    """Kiez-Einsatz: the cat in the tree. A small, friendly miaow."""
    n = t(0.75)
    u = n / n[-1]
    f = 520 + 330 * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) ** 1.2 - 60 * u + 9 * np.sin(2 * np.pi * 6.5 * n)
    wide = np.clip(np.sin(np.pi * u ** 0.7), 0, 1)
    y = _voice(f, n, ((900, 320, 1.0), (1500, 450, 0.5)), 0.04, 6) * (1 - wide) + _voice(f, n, ((1300, 420, 1.0), (2700, 700, 0.6)), 0.06, 6) * wide
    save("meow.wav", y * np.sin(np.pi * u ** 0.6) ** 0.8 * env(len(n), 0.03, 0.15), 0.5)


def quack():
    """Kiez-Einsatz: the ducks. Two short quacks, the second lower."""
    buf = np.zeros(int(SR * 0.46))
    for start, f0, d in ((0.0, 330, 0.15), (0.2, 300, 0.2)):
        n = t(d)
        u = n / n[-1]
        y = _voice(f0 * (1.12 - 0.3 * u), n, ((1100, 300, 1.0), (2300, 420, 0.8), (620, 160, 0.4)), 0.35, 8) * (0.75 + 0.25 * np.sin(2 * np.pi * 38 * n))
        mix_at(buf, y * env(len(n), 0.01, 0.06), start)
    save("quack.wav", buf, 0.5)


def brush():
    """Kiez-Einsatz: a giant toothbrush on giant teeth, scrub-scrub. A seamless loop of eight strokes."""
    r = np.random.default_rng(31)
    strokes, d = 8, 0.13
    size = int(SR * d)
    buf = np.zeros(size * strokes)
    for k in range(strokes):
        white = r.standard_normal(size)
        soft = np.convolve(white, np.ones(5) / 5, mode="same")
        y = soft - np.convolve(soft, np.ones(40) / 40, mode="same")
        buf[k * size:(k + 1) * size] = y * np.sin(np.pi * np.arange(size) / size) ** 0.7 * (1.0 if k % 2 else 0.7)
    save("brush.wav", buf, 0.4)


def burp():
    """Kiez-Einsatz: the bin lorry has eaten enough. Deep, bubbly, rising a little at the end."""
    n = t(1.25)
    u = n / n[-1]
    f = 74 + 26 * u + 10 * np.sin(2 * np.pi * 5 * n) * (1 - u)
    flap = np.clip(np.sin(2 * np.pi * np.cumsum(23 + 9 * u) / SR), -0.2, 1) + 0.3
    y = _voice(f, n, ((360, 150, 1.0), (780, 220, 0.7), (1500, 400, 0.2)), 0.18, 4) * flap
    save("burp.wav", y * env(len(n), 0.02, 0.22), 0.7)


def munch():
    """Kiez-Einsatz: something falls into the bin lorry's mouth: crunch, gulp."""
    r = np.random.default_rng(5)
    buf = np.zeros(int(SR * 0.42))
    for k, at in enumerate((0.0, 0.11)):
        x = t(0.1)
        mix_at(buf, np.convolve(r.standard_normal(len(x)), np.ones(3) / 3, mode="same") * np.exp(-34 * x) * (0.6 + 0.4 * np.sin(2 * np.pi * 55 * x)), at, 0.5 - 0.1 * k)
    x = t(0.17)
    mix_at(buf, np.sin(2 * np.pi * (240 * x - 420 * x * x)) * np.sin(np.pi * x / 0.17), 0.24, 0.9)
    save("munch.wav", buf, 0.5)


def rock():
    """Kiez-Einsatz: a rock drops into the tipper: a low thud and rolling pebbles."""
    r = np.random.default_rng(14)
    buf = np.zeros(int(SR * 0.7))
    x = t(0.35)
    mix_at(buf, np.sin(2 * np.pi * (92 * x - 60 * x * x)) * np.exp(-13 * x) + 0.3 * r.standard_normal(len(x)) * np.exp(-45 * x), 0.0, 1.0)
    for k in range(9):
        x = t(0.05)
        mix_at(buf, np.sin(2 * np.pi * r.uniform(500, 1300) * x) * np.exp(-90 * x), 0.12 + 0.05 * k + r.uniform(0, 0.03), 0.22 * (1 - k / 10))
    save("rock.wav", buf, 0.62)


def crack():
    """Kiez-Einsatz: the eggshell gets a crack."""
    r = np.random.default_rng(21)
    buf = np.zeros(int(SR * 0.3))
    for k, at in enumerate((0.0, 0.035, 0.06, 0.11)):
        x = t(0.05)
        mix_at(buf, (r.standard_normal(len(x)) + np.sin(2 * np.pi * (2300 - 300 * k) * x)) * np.exp(-110 * x), at, 0.8 - 0.15 * k)
    save("crack.wav", buf, 0.4)


def plop():
    """Kiez-Einsatz: the bus comes out of the mud: a long suck and a fat plop."""
    r = np.random.default_rng(17)
    buf = np.zeros(int(SR * 0.85))
    x = t(0.42)
    u = x / x[-1]
    phase = 2 * np.pi * np.cumsum(120 + 210 * u ** 2) / SR
    mix_at(buf, (np.sin(phase) + 0.5 * np.convolve(r.standard_normal(len(x)), np.ones(30) / 30, mode="same") * 4) * u * (0.6 + 0.4 * np.sin(2 * np.pi * 21 * x)), 0.0, 0.5)
    x = t(0.3)
    mix_at(buf, np.sin(2 * np.pi * np.cumsum(620 * np.exp(-9 * x) + 95) / SR) * np.exp(-9 * x), 0.42, 1.2)
    save("plop.wav", buf, 0.7)


def squelch():
    """Kiez-Einsatz: one tug at the bus in the mud."""
    r = np.random.default_rng(19)
    x = t(0.34)
    u = x / x[-1]
    y = np.sin(2 * np.pi * np.cumsum(150 + 90 * np.sin(np.pi * u) + 40 * np.sin(2 * np.pi * 26 * x)) / SR) + 2.2 * np.convolve(r.standard_normal(len(x)), np.ones(22) / 22, mode="same")
    save("squelch.wav", y * np.sin(np.pi * u) ** 0.8, 0.45)


def gargle():
    """Kiez-Einsatz: the T-Rex rinses his mouth. Deep, wobbly, with bubbles."""
    n = t(2.1)
    r = np.random.default_rng(12)
    f = 105 + 16 * np.sin(2 * np.pi * 1.7 * n) + 9 * np.sin(2 * np.pi * 3.1 * n)
    flap = np.clip(np.sin(2 * np.pi * (17 + 3 * np.sin(2 * np.pi * 1.1 * n)) * n), -0.3, 1) + 0.35
    y = _voice(f, n, ((420, 170, 1.0), (900, 260, 0.5)), 0.12, 9) * flap
    y = y / np.max(np.abs(y))
    for _ in range(46):
        d = r.uniform(0.03, 0.08)
        x = t(d)
        f0 = r.uniform(300, 900)
        mix_at(y, np.sin(2 * np.pi * (f0 * x + f0 * 4 * x * x)) * np.sin(np.pi * x / d), r.uniform(0, 2.0), 0.35)
    save("gargle.wav", y * env(len(n), 0.08, 0.2), 0.5)


def rotor():
    """The rescue helicopter: soft chopping blades over a purring engine. A seamless 0.96 s loop."""
    seconds = 0.96
    n = int(SR * seconds)
    x = np.arange(n) / SR
    beats = 12
    phase = (x * beats / seconds) % 1.0
    r = np.random.default_rng(11)
    noise = np.convolve(np.tile(r.standard_normal(n), 3), np.ones(24) / 24, mode="same")[n:2 * n]
    chop = np.exp(-7.0 * phase) * np.minimum(1.0, phase / 0.06)
    y = chop * (2.6 * noise + 0.8 * np.sin(2 * np.pi * 75 / seconds * x))
    y += 0.16 * np.sin(2 * np.pi * 120 / seconds * x) + 0.08 * np.sin(2 * np.pi * 241 / seconds * x)
    save("rotor.wav", y, 0.6)


def screech():
    """The cheeky pteranodon: "kra-kra!", high and hoarse, not scary."""
    buf = np.zeros(int(SR * 0.75))
    for at, base, long in ((0.0, 780, 0.24), (0.3, 900, 0.36)):
        x = t(long)
        u = x / long
        f = base * (1.0 + 0.35 * np.sin(np.pi * u) - 0.25 * u)
        phase = 2 * np.pi * np.cumsum(f) / SR
        y = (np.sin(phase) + 0.5 * np.sin(2 * phase) + 0.25 * np.sin(3 * phase)) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 62 * x)))
        mix_at(buf, y * np.sin(np.pi * u) ** 0.6, at, 0.6)
    save("screech.wav", buf, 0.42)


def slide():
    """The brachiosaurus as a slide: a slide whistle going down, "hui"."""
    x = t(1.35)
    f = 1500 * np.exp(-0.95 * x) + 22 * np.sin(2 * np.pi * 6.5 * x)
    phase = 2 * np.pi * np.cumsum(f) / SR
    r = np.random.default_rng(3)
    air = np.convolve(r.standard_normal(len(x)), np.ones(5) / 5, "same") * 0.05
    save("slide.wav", (np.sin(phase) + 0.18 * np.sin(2 * phase) + air) * env(len(x), 0.05, 0.25), 0.3)


def page():
    """A thick page of the sticker album turns: a swish that rises and a soft flap."""
    r = np.random.default_rng(9)
    x = t(0.42)
    noise = r.standard_normal(len(x))
    n = len(x)
    freqs = np.fft.rfftfreq(n, 1 / SR)
    low = np.fft.irfft(np.fft.rfft(noise) * np.exp(-((freqs - 1500) / 900) ** 2), n)
    high = np.fft.irfft(np.fft.rfft(noise) * np.exp(-((freqs - 4200) / 1800) ** 2), n)
    s = x / 0.42
    y = (low * (1 - s) + high * s) * np.sin(np.pi * np.minimum(1, s * 1.15)) ** 2
    y = y / np.max(np.abs(y))
    flap = np.sin(2 * np.pi * 130 * x) * np.exp(-45 * np.maximum(0, x - 0.3)) * (x > 0.3)
    save("page.wav", y * 0.7 + flap * 0.6, 0.35)


def whistle():
    """The policeman's whistle: "trrriit"."""
    buf = np.zeros(int(SR * 0.55))
    for at, long in ((0.0, 0.14), (0.18, 0.34)):
        x = t(long)
        f = 2150 + 160 * np.sin(2 * np.pi * 34 * x)
        phase = 2 * np.pi * np.cumsum(f) / SR
        y = np.sin(phase) * (0.75 + 0.25 * np.sin(2 * np.pi * 34 * x)) * env(len(x), 0.012, 0.06)
        mix_at(buf, y, at, 0.8)
    save("whistle.wav", buf, 0.3)


def fizz():
    """A heap of foam bursts: many tiny pops and a soft hiss."""
    r = np.random.default_rng(5)
    n = int(SR * 0.5)
    x = np.arange(n) / SR
    buf = 0.12 * np.convolve(r.standard_normal(n), np.ones(3) / 3, mode="same") * np.exp(-7 * x)
    for k in range(46):
        long = r.uniform(0.008, 0.022)
        y = t(long)
        pop = np.sin(2 * np.pi * r.uniform(700, 2600) * y) * np.exp(-y / long * 4)
        mix_at(buf, pop, 0.42 * r.random() ** 1.6, r.uniform(0.1, 0.4))
    save("fizz.wav", buf * env(n, 0.004, 0.1), 0.45)


def seamless(y, seconds):
    """The end fades into what comes before the start, so the loop has no seam."""
    n = int(SR * seconds)
    fade = np.linspace(0, 1, n)
    out = y[n:].copy()
    out[-n:] = out[-n:] * np.sqrt(1 - fade) + y[:n] * np.sqrt(fade)
    return out


def rain():
    # A soft shower (loop): hiss without bass, and single drops tapping on toys.
    n = int(SR * 9)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spectrum *= np.clip(f / 500, 0, 1) ** 1.2 / (1 + (f / 3800) ** 2) ** 0.8
    hiss = np.fft.irfft(spectrum, n)
    hiss = hiss / np.std(hiss) * 0.09
    hiss *= 1 + 0.12 * np.sin(2 * np.pi * t(9) / 4.5)
    buf = hiss
    for _ in range(420):
        x = t(rng.uniform(0.02, 0.05))
        pitch = rng.uniform(900, 3200)
        tap = np.sin(2 * np.pi * pitch * x * (1 + 2.5 * x)) * np.exp(-x * rng.uniform(90, 170))
        mix_at(buf, tap, rng.uniform(0, 8.9), rng.uniform(0.05, 0.3) ** 1.3)
    save("rain.wav", seamless(buf, 1.0), 0.6)


def crickets():
    # A warm night (loop): three crickets, near and far, each with its own beat.
    buf = np.zeros(int(SR * 9))
    for pitch, every, loud, start in ((4300, 0.62, 1.0, 0.1), (4750, 0.83, 0.5, 0.35), (3900, 1.1, 0.3, 0.2)):
        at = start
        while at < 8.6:
            for k in range(4):
                x = t(0.032)
                mix_at(buf, np.sin(2 * np.pi * pitch * x) * np.sin(np.pi * x / 0.032) ** 1.5, at + k * 0.045, loud * (0.7 + 0.1 * k))
            at += every * rng.uniform(0.94, 1.06)
    save("crickets.wav", seamless(buf, 1.0), 0.4)


def chime():
    """A big metal chime bar, struck softly: middle C, played higher and lower by the game."""
    x = t(1.7)
    f = 523.25
    y = sum(g * np.sin(2 * np.pi * f * k * x) * np.exp(-d * x) for k, g, d in
            [(1, 1.0, 2.6), (2.0, 0.22, 4.0), (2.76, 0.3, 6.5), (5.4, 0.14, 11.0)])
    r = np.random.default_rng(4)
    knock = r.standard_normal(len(x)) * np.exp(-260 * x) * 0.25
    save("chime.wav", (y + knock) * env(len(x), 0.002, 0.3), 0.5)


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 2 and sys.argv[1] == "--only":
        os.makedirs(SFX, exist_ok=True)
        globals()[sys.argv[2]]()  # one sound only: make_sfx.py --only splash
        raise SystemExit(0)
    os.makedirs(SFX, exist_ok=True)
    os.makedirs(FX, exist_ok=True)
    horn()
    star()
    boost()
    beeps()
    ui()
    fanfare()
    applause()
    rumble()
    turbo()
    engine_high()
    train_whistle()
    train_chug()
    sparkle_png()
    dot_png()
    leaf_png()
    magic_rope()
    gift()
    splash()
    crossing_bell()
    dino()
    farm_animals()
    trumpet()
    piano()
    found()
    friend_happy()
    sleepy()
    phone_ring()
    siren()
    hose()
    steam()
    giggle()
    garage_door()
    boing()
    meow()
    quack()
    brush()
    gargle()
    burp()
    munch()
    rock()
    crack()
    plop()
    squelch()
    rotor()
    screech()
    slide()
    page()
    whistle()
    fizz()
    chime()
    rain()
    crickets()
    print("sfx written to", SFX)
