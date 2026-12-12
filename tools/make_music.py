"""Generate the menu tune, map themes and Gute Nacht music box.

    tools/.venv/Scripts/python.exe tools/make_music.py

Writes the 44.1 kHz stereo loops used by the Music autoload.
The lullaby score uses one bar per string, six eighth notes per bar. "~" holds
the previous note and "." is a rest.
"""
import os
from pathlib import Path
import re
import wave

import numpy as np
import map_music
import push_and_go

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "music")
SR = 44100

NOTE_INDEX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {
    "C": ["C3", "E3", "G3"], "G": ["G2", "B2", "D3"], "F": ["F2", "A2", "C3"],
}


def freq(name):
    m = re.match(r"^([A-G])([#b]?)(\d)$", name)
    n = NOTE_INDEX[m.group(1)] + {"#": 1, "b": -1, "": 0}[m.group(2)]
    midi = 12 * (int(m.group(3)) + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12)


def t(n):
    return np.arange(n) / SR


def adsr(n, a=0.01, d=0.08, s=0.6, r=0.08):
    e = np.full(n, s)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = max(1, min(na, n))
    e[:na] = np.linspace(0, 1, na)
    if na + nd < n:
        e[na:na + nd] = np.linspace(1, s, nd)
    nr = max(1, min(nr, n))
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


# --- Instruments: each returns a mono signal for one note of n samples -------------------------

def music_box(f, n):
    """A music box: a bright tine an octave up, ringing out slowly."""
    x = t(n)
    f = f * 2
    y = np.sin(2 * np.pi * f * x) + 0.25 * np.sin(2 * np.pi * f * 3.9 * x) * np.exp(-14 * x)
    return y * np.exp(-2.2 * x) * adsr(n, 0.002, 0.0, 1.0, 0.08)


def bass(f, n):
    x = t(n)
    y = 2 / np.pi * np.arcsin(np.sin(2 * np.pi * f * x)) + 0.25 * np.sin(4 * np.pi * f * x)
    return y * adsr(n, 0.005, 0.1, 0.7, 0.04)


def pad(freqs, n):
    x = t(n)
    y = np.zeros(n)
    for f in freqs:
        for detune in (0.997, 1.003):
            ph = (f * detune * x) % 1.0
            y += 2 * ph - 1  # saw
    k = 24
    y = np.convolve(y, np.ones(k) / k, "same")  # soften
    return y / (len(freqs) * 2) * adsr(n, 0.15, 0.2, 0.8, 0.25)


# --- Sequencer ---------------------------------------------------------------------------------

def render_line(bars, instrument, eighth, total, gain=1.0):
    """Melody text -> signal. A note lasts until the next note or rest."""
    out = np.zeros(total + SR * 2)
    tokens = []
    for bar in bars:
        tokens += bar.split()
    i = 0
    while i < len(tokens):
        tok = tokens[i]
        if tok in (".", "~"):
            i += 1
            continue
        length = 1
        while i + length < len(tokens) and tokens[i + length] == "~":
            length += 1
        n = int(length * eighth * SR)
        start = int(i * eighth * SR)
        sig = instrument(freq(tok), n + int(0.05 * SR))
        out[start:start + len(sig)] += sig * gain
        i += length
    return out


def render_lullaby():
    eighth = 60.0 / 84 / 2
    bar_len = eighth * 6
    total = int(len(LULLABY_CHORDS) * bar_len * SR)
    left = np.zeros(total + SR * 2)
    right = np.zeros(total + SR * 2)

    def add(sig, at, gain, pan=0.0):
        s = int(at * SR)
        left[s:s + len(sig)] += sig * gain * (1 - pan)
        right[s:s + len(sig)] += sig * gain * (1 + pan)

    mel = render_line(LULLABY_MELODY, music_box, eighth, total)
    left[:len(mel)] += mel * 0.30
    right[:len(mel)] += mel * 0.30
    for b, chord in enumerate(LULLABY_CHORDS):
        at = b * bar_len
        notes = CHORDS[chord]
        add(pad([freq(x) * 2 for x in notes], int(bar_len * SR)), at, 0.12, -0.3)
        add(bass(freq(notes[0]), int(bar_len * SR * 0.9)), at, 0.14)

    # Small room: two short echoes, quieter on the other side.
    for delay, g in ((0.11, 0.18), (0.23, 0.10)):
        d = int(delay * SR)
        left[d:] += right[:-d] * g
        right[d:] += left[:-d] * g

    # Seamless loop: whatever rings past the end is folded back onto the start.
    tail = len(left) - total
    left[:tail] += left[total:]
    right[:tail] += right[total:]
    left, right = left[:total], right[:total]
    stereo = np.stack([left, right], axis=1)
    stereo /= np.max(np.abs(stereo)) + 1e-9
    return stereo * 0.8


def save(name, stereo):
    os.makedirs(OUT, exist_ok=True)
    data = (stereo * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("%s: %.1f s" % (name, len(stereo) / SR))


# "Guten Abend, gut' Nacht" (Brahms' lullaby, public domain) in 3/4: six eighths per bar.
LULLABY_CHORDS = ["C", "C", "C", "C", "F", "C", "G", "G", "G", "G", "G", "C",
                  "C", "F", "C", "C", "F", "C", "F", "C", "G", "C", "C", "C"]
LULLABY_MELODY = [
    "E5 ~ E5 ~ G5 ~", "~ ~ E5 ~ E5 ~", "G5 ~ ~ ~ E5 ~", "G5 ~ C6 ~ B5 ~", "A5 ~ ~ ~ A5 ~", "G5 ~ ~ ~ D5 ~",
    "E5 ~ F5 ~ D5 ~", "~ ~ D5 ~ E5 ~", "F5 ~ ~ ~ D5 ~", "F5 ~ B5 ~ A5 ~", "G5 ~ ~ ~ B5 ~", "C6 ~ ~ ~ ~ ~",
    "C5 ~ C5 ~ C6 ~", "~ ~ A5 ~ F5 ~", "G5 ~ ~ ~ E5 ~", "C5 ~ C5 ~ C6 ~", "~ ~ A5 ~ F5 ~", "G5 ~ ~ ~ ~ ~",
    "E5 ~ C5 ~ F5 ~", "G5 ~ ~ ~ E5 ~", "D5 ~ ~ ~ ~ ~", "C5 ~ ~ ~ ~ ~", ". . . . . .", ". . . . . .",
]

if __name__ == "__main__":
    out = Path(OUT)
    out.mkdir(parents=True, exist_ok=True)
    push_and_go.save(out / "menu.wav", push_and_go.menu_theme(), -5)
    push_and_go.save(out / "race.wav", push_and_go.race_theme(), -3)
    push_and_go.save(out / "race_final.wav", push_and_go.race_theme(push_and_go.FINAL_LAP_BPM), -3)
    save("lullaby.wav", render_lullaby())
    map_music.write_tracks(out)
