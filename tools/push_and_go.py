"""Synthesis and score for Push and Go and its two gameplay cues."""
from functools import lru_cache
import math
import wave

import numpy as np


RATE = 44_100
TAU = 2 * np.pi
RACE_BPM = 126
FINAL_LAP_BPM = 145
SEED = 20261212
rng = np.random.default_rng(SEED)


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def taper(x, attack, release):
    front = np.clip(x / attack, 0, 1)
    back = np.clip((x[-1] - x) / release, 0, 1)
    return (front * front * (3 - 2 * front)) * (back * back * (3 - 2 * back))


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def tone(x, f, phase=0):
    return np.sin(TAU * f * x + phase)


def noise_band(x, low, high):
    bins = np.fft.rfftfreq(len(x), 1 / RATE)
    bins[0] = 1
    shape = 1 / np.sqrt(1 + (low / bins) ** 6)
    shape /= np.sqrt(1 + (bins / high) ** 8)
    y = np.fft.irfft(np.fft.rfft(rng.standard_normal(len(x))) * shape, n=len(x))
    return y / np.std(y)


def mallet(f, x):
    # Rosewood bar modes and a separate short strike.
    fundamental = tone(x, f) * np.exp(-x / .28)
    modes = .27 * tone(x, f * 3.99, .4) * np.exp(-x / .048)
    modes += .12 * tone(x, f * 9.02, .7) * np.exp(-x / .017)
    strike = .046 * noise_band(x, 950, 4100) * np.exp(-x / .016)
    return (fundamental + modes + strike) * taper(x, .004, .08)


def tines(f, x):
    y = tone(x, f) * np.exp(-x / .38)
    y += .21 * tone(x, 2.013 * f, .3) * np.exp(-x / .18)
    y += .11 * tone(x, 4.04 * f, .6) * np.exp(-x / .053)
    y += .04 * tone(x, 6.81 * f, 1.7) * np.exp(-x / .043)
    return y * taper(x, .003, .095)


def flute(f, x):
    vibrato = .23 * np.sin(TAU * 5.3 * x) * (1 - np.exp(-x / .16))
    phase = TAU * f * x + vibrato + .47 * (1 - np.exp(-x / .019))
    y = .78 * np.sin(phase)
    y += (.18 + .12 * np.exp(-x / .062)) * np.sin(phase * 2)
    y += .08 * np.sin(phase * 3 + .8)
    y += .059 * noise_band(x, 700, 4600)
    return y * (.74 + .26 * np.exp(-x / .25)) * taper(x, .025, .078)


def string(f, x):
    phase = TAU * f * x + .21 * (1 - np.exp(-x / .041))
    y = np.zeros_like(x)
    for partial in range(1, 13):
        stiffness = 1 + .00008 * (partial * partial - 1)
        amp = math.sin(.19 * np.pi * partial) * .79 ** (partial - 1) / partial ** .65
        y += amp * np.sin(phase * partial * stiffness + partial * .34) * np.exp(-x * (4 + partial * 2))
    y += .05 * noise_band(x, 1100, 3600) * np.exp(-x / .013)
    return y * taper(x, .003, .048)


def bass(f, x):
    phase = TAU * f * x + .58 * (1 - np.exp(-x / .021))
    y = .73 * np.sin(phase) + .43 * np.sin(phase * 2 + .7)
    y += .23 * np.sin(phase * 3 + 1.2) * np.exp(-x / .22)
    y += .10 * np.sin(phase * 5) * np.exp(-x / .06)
    y += .06 * noise_band(x, 390, 2350) * np.exp(-x / .022)
    return y * np.exp(-x / .33) * taper(x, .006, .045)


def kick(x):
    phase = TAU * (49 * x + 1.12 * (1 - np.exp(-x / .021)))
    click = .11 * noise_band(x, 160, 2400) * np.exp(-x / .013)
    return (.92 * np.sin(phase) * np.exp(-x / .085) + click) * taper(x, .002, .02)


def rim(x):
    return (
        .49 * tone(x, 624) * np.exp(-x / .016)
        + .19 * tone(x, 1232, .4) * np.exp(-x / .022)
        + .51 * noise_band(x, 480, 4700) * np.exp(-x / .042)
    ) * taper(x, .002, .026)


def brush(x):
    return (
        .61 * noise_band(x, 2600, 8300) * np.exp(-x / .037)
        + .27 * noise_band(x, 720, 2800) * np.exp(-x / .065)
    ) * taper(x, .012, .023)


def hand_drum(x):
    phase = TAU * (187 * x + .38 * (1 - np.exp(-x / .019)))
    y = .60 * np.sin(phase) + .19 * np.sin(phase * 1.62)
    y += .15 * noise_band(x, 440, 2900) * np.exp(-x / .015)
    return y * np.exp(-x / .066) * taper(x, .002, .023)


def add(buffer, signal, seconds, gain, pan=0):
    start = round(seconds * RATE)
    indices = (start + np.arange(len(signal))) % len(buffer)
    stereo_pan = np.array([np.sqrt(1 - pan), np.sqrt(1 + pan)])
    buffer[indices] += signal[:, None] * stereo_pan * gain


def room(stereo, wet):
    reflected = np.zeros_like(stereo)
    taps = (
        (.023, .16, False), (.037, .18, True), (.053, -.08, False),
        (.071, .14, True), (.101, .11, False), (.139, .07, True),
        (.179, .061, True), (.227, -.043, False), (.281, .032, True),
    )
    for delay, amount, crossfeed in taps:
        source = stereo[:, ::-1] if crossfeed else stereo
        # Average two nearby taps to soften the reflected transients.
        first = np.roll(source, round(delay * RATE), axis=0)
        second = np.roll(first, 9 + int(delay * 61), axis=0)
        reflected += (first + second) * (.5 * amount)
    return stereo + reflected * wet


# Four bars per phrase. "." is a rest, "~" sustains the previous note.
# Notes are MIDI pitches with each row divided into eight eighth notes.
A = (
    "66 . 69 71 69 . 66 64",
    "62 ~ . 66 64 66 69 .",
    "71 . 74 76 74 . 71 69",
    "66 64 62 ~ . . 64 65",
    "66 . 69 71 69 . 66 64",
    "62 ~ . 66 64 66 69 .",
    "71 . 74 76 78 . 76 74",
    "73 ~ 69 ~ . 64 69 73",
)
B = (
    "76 ~ 73 69 . 72 76 .",
    "77 ~ 74 69 ~ 67 65 .",
    "67 . 70 72 74 ~ 72 70",
    "69 ~ . 66 64 ~ . .",
    "71 ~ 74 78 76 . 74 71",
    "76 ~ 73 ~ 71 . 68 64",
    "69 . 71 74 73 ~ 69 67",
    "66 ~ . 64 62 ~ . .",
)
A_VARIATION = (
    "66 . 69 71 69 . 66 64",
    "62 ~ . 66 64 66 69 .",
    "71 . 74 76 74 . 71 69",
    "66 64 62 ~ . 69 73 76",
    "78 ~ 76 74 73 . 69 66",
    "69 71 73 ~ 71 . 69 .",
    "71 . 74 76 78 . 76 74",
    "73 ~ 69 ~ . 64 69 73",
)
C = (
    "78 ~ . 76 74 76 78 ~",
    "81 ~ 78 76 73 . 76 .",
    "79 78 76 ~ 74 . 72 69",
    "70 ~ 67 65 67 ~ . 65",
    "66 . 69 73 74 ~ 73 69",
    "68 ~ . 71 73 71 68 64",
    "69 . 74 76 77 76 73 69",
    "74 ~ ~ . 69 ~ 64 65",
)
# Bass pitch, fifth or alternate bass pitch, three inverted chord tones.
D6 = (38, 45, (57, 59, 66))
D_FSHARP = (42, 45, (57, 62, 66))
D7 = (38, 45, (54, 60, 69))
G6 = (43, 50, (59, 62, 64))
G_MINOR = (43, 50, (58, 62, 69))
A7 = (45, 40, (55, 61, 64))
B_MINOR = (47, 42, (57, 62, 66))
E7 = (40, 47, (56, 62, 66))
F_MAJOR = (41, 48, (57, 60, 64))
C_MAJOR = (36, 43, (55, 60, 64))
A_SECTION = (D6, D_FSHARP, G6, A7, B_MINOR, E7, G6, A7)
HARMONY = (
    *A_SECTION,
    C_MAJOR, F_MAJOR, G_MINOR, D6, B_MINOR, E7, A7, D6,
    *A_SECTION,
    B_MINOR, D_FSHARP, D7, G_MINOR, D6, E7, A7, D6,
)


def lead(buffer, melody, bar, beat_seconds):
    notes = melody.split()
    assert len(notes) == 8
    for i, note in enumerate(notes):
        if note in {".", "~"}:
            continue
        hold = 1
        while i + hold < 8 and notes[i + hold] == "~":
            hold += 1
        duration = (.5 * hold + .10) * beat_seconds
        at = (4 * bar + .5 * i + .043 * (i % 2)) * beat_seconds
        accent = (1 if i % 2 == 0 else .87) * rng.uniform(.93, 1.06)
        f = hz(int(note))
        if 8 <= bar < 16 or (bar >= 24 and i <= 3):
            add(buffer, flute(f, clock(duration)), at, .135 * accent, -.11)
            add(buffer, mallet(f, clock(.29)), at, .060 * accent, .18)
        else:
            add(buffer, mallet(f, clock(duration + .22)), at, .196 * accent, -.12)
            if i in (0, 4) and bar % 4 != 3:
                add(buffer, tines(f * 2, clock(.58)), at + .009, .028 * accent, .30)


def rhythm(buffer, bar, chord, beat_seconds):
    root, alternate, voicing = chord
    start = 4 * bar
    strong = bar % 8
    next_root = HARMONY[(bar + 1) % len(HARMONY)][0]
    approach = next_root - 1 if next_root > root else next_root + 1
    if approach < 35:
        approach += 12
    if approach > 48:
        approach -= 12
    bass_notes = [
        (0, root, .87), (1.51, alternate, .45),
        (2.03, root + 12 if strong in (0, 4) else root, .72),
        (3.53, approach, .41),
    ]
    if strong in (3, 7):
        bass_notes[2] = (2.29, alternate, .55)
        bass_notes[3] = (3.27, approach, .47)
    for beat, note, length in bass_notes:
        add(buffer, bass(hz(note), clock(length * beat_seconds)), (start + beat) * beat_seconds, .178, -.03)

    chords_at = ((.56, .059), (1.34, .040), (2.57, .053), (3.62, .041))
    if 8 <= bar < 16:
        chords_at = ((.50, .045), (1.76, .046), (2.54, .046))
    for beat, gain in chords_at:
        for i, note in enumerate(voicing):
            offset = i if beat < 2 else 2 - i
            add(
                buffer, string(hz(note), clock(.19 + .025 * i)),
                (start + beat) * beat_seconds + offset * .008, gain, .39 - .06 * i,
            )

    for beat, gain in ((0, .224), (2 if strong % 2 == 0 else 2.54, .162)):
        add(buffer, kick(clock(.27)), (start + beat) * beat_seconds, gain)
    for beat, gain in ((1.014, .124), (3.017, .137)):
        add(buffer, rim(clock(.17)), (start + beat) * beat_seconds, gain, -.20)
    for i in range(8):
        brush_gain = (.043 if i % 2 else .019) * rng.uniform(.78, 1.17)
        add(buffer, brush(clock(.14)), (start + .5 * i + .051 * (i % 2)) * beat_seconds, brush_gain, .41)
    if strong not in (0, 4):
        for beat, gain in ((1.57, .066), (2.77, .077), (3.62, .052)):
            add(buffer, hand_drum(clock(.19)), (start + beat) * beat_seconds, gain, -.47)
    if strong in (3, 7):
        for i, note in enumerate((voicing[2], voicing[1], voicing[0])):
            add(buffer, tines(hz(note + 12), clock(.48)), (start + 2.25 + .42 * i) * beat_seconds, .047, .36)
        for beat in (3.31, 3.56, 3.78):
            add(buffer, hand_drum(clock(.145)), (start + beat) * beat_seconds, .068, -.43)


def race_theme(bpm=RACE_BPM):
    global rng
    rng = np.random.default_rng(SEED)
    beat_seconds = 60 / bpm
    melody = (*A, *B, *A_VARIATION, *C)
    assert len(melody) == len(HARMONY)
    buffer = np.zeros((round(len(melody) * 4 * beat_seconds * RATE), 2))
    for bar, (phrase, chord) in enumerate(zip(melody, HARMONY)):
        lead(buffer, phrase, bar, beat_seconds)
        rhythm(buffer, bar, chord, beat_seconds)
    return room(buffer, .65)


def _star():
    # A wooden "tick" followed by a small, rising metal charm.
    buffer = np.zeros((round(.84 * RATE), 2))
    for at, note, gain, pan in ((0, 69, .18, -.03), (.045, 74, .41, -.18),
                                (.115, 78, .35, .05), (.184, 81, .31, .17),
                                (.203, 86, .10, -.11)):
        x = clock(.27 if at < .04 else .52)
        sound = mallet(hz(note), x) if at == 0 else tines(hz(note), x)
        add(buffer, sound, at, gain, pan)
    return room(buffer, .31) * taper(clock(.84), .003, .095)[:, None]


def _turbo():
    # Spring latch, spinning gear and a short push of air.
    buffer = np.zeros((round(.76 * RATE), 2))
    for at, gain, pan in ((.004, .18, -.17), (.036, .098, .08)):
        add(buffer, rim(clock(.075)), at, gain, pan)
    x = clock(.59)
    phase = TAU * (88 * x + 165 * x ** 2 + 330 * x ** 3)
    rotor = .63 * np.sin(phase) + .19 * np.sin(phase * 2.016 + .3)
    rotor += .14 * np.sin(phase * 3.01) + .065 * np.sin(phase * 5.02)
    spin = .63 + .37 * np.sin(TAU * (24 * x + 41 * x ** 2)) ** 2
    gust = noise_band(x, 370, 1680) * (1 - np.exp(-x / .064)) * np.exp(-x / .34)
    hiss = noise_band(x, 1470, 4800) * np.exp(-((x - .233) / .102) ** 2)
    envelope = taper(x, .035, .29)
    add(buffer, rotor * spin * envelope, .020, .29)
    add(buffer, (gust * .14 + hiss * .039) * envelope, .05, 1, .12)
    return room(buffer, .25) * taper(clock(.76), .004, .11)[:, None]


def menu_theme():
    """A quieter 16-bar arrangement for the title screen and Entdecken."""
    global rng
    rng = np.random.default_rng(SEED)
    beat_seconds = 60 / 88
    melody = (*A, *B)
    buffer = np.zeros((round(len(melody) * 4 * beat_seconds * RATE), 2))
    for bar, (phrase, chord) in enumerate(zip(melody, HARMONY[:len(melody)])):
        root, alternate, voicing = chord
        start = 4 * bar
        tokens = phrase.split()
        for i, note in enumerate(tokens):
            if note in {".", "~"}:
                continue
            at = (start + .5 * i + .053 * (i % 2)) * beat_seconds
            gain = .20 if i % 2 == 0 else .115
            add(buffer, mallet(hz(int(note)), clock(.49)), at, gain, -.12)
            if i in (0, 4):
                add(buffer, tines(hz(int(note)), clock(.72)), at + .013, .048, .36)
        for beat, note in ((0, root), (2, alternate)):
            add(buffer, bass(hz(note), clock(.57)), (start + beat) * beat_seconds, .128)
        for beat, order in ((.66, (0, 1, 2)), (2.68, (2, 1, 0))):
            for i, index in enumerate(order):
                at = (start + beat) * beat_seconds + .024 * i
                add(buffer, string(hz(voicing[index]), clock(.37)), at, .083, .28)
        for beat in (1, 3):
            add(buffer, brush(clock(.14)), (start + beat) * beat_seconds, .026, -.36)
    return room(buffer, .77)


@lru_cache(maxsize=1)
def gameplay_cues():
    """Recreate the audition cues in their original deterministic render order."""
    race_theme()
    return _star().mean(axis=1), _turbo().mean(axis=1)


def save(path, signal, peak_db):
    if signal.ndim == 2:
        signal = signal - signal.mean(axis=0)
        signal = np.tanh(1.44 * signal / np.max(np.abs(signal)))
    signal = signal * (10 ** (peak_db / 20) / np.max(np.abs(signal)))
    channels = signal.shape[1] if signal.ndim > 1 else 1
    with wave.open(str(path), "wb") as file:
        file.setparams((channels, 2, RATE, 0, "NONE", "not compressed"))
        file.writeframes(np.rint(signal * 32767).astype("<i2").tobytes())
