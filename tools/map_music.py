"""Original map themes. The scores use one token per eighth note."""
from dataclasses import dataclass
from pathlib import Path
import re
import subprocess
import sys

from imageio_ffmpeg import get_ffmpeg_exe
import numpy as np

import push_and_go as toys


@dataclass(frozen=True)
class Song:
    title: str
    bpm: int
    beats: int
    lead: str
    reply: str
    feel: str
    chords: str
    melody: str


RACE_SONGS = {
    # The painted tracks: a cheeky tune that hops like a crayon, high and low.
    "gemalt": Song(
        "Crayon Carnival", 126, 4, "mallet", "reed", "bounce",
        "D3 G2 A2 D3 Bm2 G2 Em3 A2 G2 D3 A2 D3",
        """
        A4 D5 . F#5 A5 . F#5 D5
        B4 D5 . G5 B5 ~ A5 G5
        E5 . C#5 E5 A5 . G5 E5
        F#5 ~ D5 . A4 ~ . A4
        B4 D5 F#5 . B5 . A5 F#5
        G5 . B5 G5 D5 ~ . D5
        E5 G5 B5 . A5 G5 E5 .
        A5 . C#6 A5 E5 ~ G5 E5
        B5 . G5 B5 D6 ~ B5 G5
        A5 . F#5 A5 D6 ~ A5 .
        C#6 B5 A5 G5 E5 . C#5 E5
        D5 F#5 A5 F#5 D5 ~ . .
        """,
    ),
    # The race through the toy town: the tune of its streets (Town Trolley), now in a hurry.
    "stadtrennen": Song(
        "Town Grand Prix", 134, 4, "mallet", "reed", "sprint",
        "D3 G2 A2 D3 Bm2 G2 Em3 A2 G2 A2 Bm2 A2",
        """
        D5 F#5 A5 F#5 D6 ~ A5 F#5
        B4 D5 G5 D5 B5 ~ G5 D5
        C#5 E5 A5 E5 C#6 ~ A5 E5
        D5 F#5 A5 D6 A5 ~ . A5
        B5 . F#5 B5 D6 . B5 F#5
        G5 . D5 G5 B5 . G5 D5
        E5 G5 B5 E6 D6 B5 G5 E5
        A5 ~ C#6 A5 E5 ~ . A5
        B5 A5 G5 B5 D6 ~ B5 G5
        C#6 B5 A5 C#6 E6 ~ C#6 A5
        D6 C#6 B5 F#5 B5 ~ D6 B5
        A5 G5 E5 C#5 A4 ~ . .
        """,
    ),
    # Round the living room: big hops up to the sofa, and a long run down again.
    "sofasprung": Song(
        "Sofa Safari", 124, 4, "tines", "flute", "bounce",
        "F2 C3 Dm3 Bb2 F2 Gm2 C3 F2 Bb2 F2 Gm2 C3",
        """
        F5 . C5 F5 A5 ~ F5 C5
        E5 . C5 E5 G5 ~ . E5
        D5 F5 A5 D6 . A5 F5 D5
        Bb4 D5 F5 . Bb5 ~ A5 F5
        C5 F5 A5 C6 . A5 F5 .
        Bb5 . G5 D5 G5 ~ . Bb5
        C6 Bb5 G5 E5 C5 . E5 G5
        A5 ~ F5 . C5 ~ . C5
        D5 F5 Bb5 D6 ~ Bb5 F5 .
        C6 . A5 F5 C5 ~ F5 A5
        Bb5 A5 G5 F5 D5 . G5 Bb5
        C6 G5 E5 G5 C5 ~ . .
        """,
    ),
    # An alpine polka with yodel leaps; the accordion answers the flute.
    "bergab": Song(
        "Downhill Yodel", 128, 4, "flute", "reed", "polka",
        "C3 C3 F3 C3 G2 G2 C3 G2 F3 C3 G2 C3",
        """
        G4 C5 E5 . G5 E5 C5 .
        G4 E5 G4 E5 C5 ~ . G4
        A4 C5 F5 . A5 F5 C5 .
        G5 E5 G5 C6 G5 ~ . E5
        D5 G5 B5 . A5 G5 D5 .
        B4 D5 G5 D5 F5 ~ D5 B4
        C5 E5 G5 C6 E5 C6 G5 .
        B5 G5 A5 F5 D5 ~ . G5
        A5 . F5 A5 C6 ~ A5 F5
        G5 . E5 G5 C6 ~ G5 E5
        F5 D5 B4 D5 G5 F5 D5 B4
        C5 G5 E5 G5 C5 ~ . .
        """,
    ),
    "waldkurs": Song(
        "Pinecone Parade", 106, 3, "flute", "mallet", "trail",
        "G2 D3 Em2 Bm2 C3 G2 Am2 D3 C3 Am2 D3 G2",
        """
        B4 D5 G5 ~ D5 B4
        A4 ~ F#4 A4 D5 ~
        E5 G5 B5 ~ A5 G5
        F#5 ~ D5 B4 ~ .
        E5 ~ G5 A5 G5 E5
        D5 B4 D5 G5 ~ A5
        C6 ~ B5 A5 G5 E5
        F#5 E5 D5 A4 ~ .
        G5 ~ E5 C5 E5 G5
        A5 G5 E5 C5 B4 A4
        A4 D5 F#5 ~ E5 D5
        G5 ~ ~ D5 B4 .
        """,
    ),
    "riesenrunde": Song(
        "Big Wheel Bounce", 138, 4, "reed", "tines", "bounce",
        "A2 A2 D3 E3 F#m2 D3 Bm2 E3 D3 Bm2 E3 A2",
        """
        A4 . A4 C#5 . E5 F#5 E5
        C#5 ~ B4 . E5 ~ . C#5
        D5 . F#5 A5 ~ F#5 D5 E5
        G#5 ~ E5 . B4 C#5 D5 .
        F#5 ~ A5 . C#6 ~ B5 A5
        F#5 . D5 E5 A5 ~ . F#5
        F#5 E5 D5 . B4 ~ D5 F#5
        G#5 . A5 G#5 E5 ~ B4 .
        F#5 F#5 A5 . D6 ~ A5 F#5
        B5 . F#5 E5 D5 ~ B4 .
        E5 F#5 G#5 B5 ~ G#5 F#5 E5
        C#5 ~ E5 ~ A5 . E5 .
        """,
    ),
    "wohnzimmer": Song(
        "Cushion Hop", 116, 4, "mallet", "reed", "skip",
        "C3 Am2 Dm3 G2 F2 C3 Dm3 G2 F2 Dm3 G2 C3",
        """
        G5 . E5 . C5 D5 E5 G5
        A5 ~ G5 E5 . C5 E5 .
        F5 A5 . F5 D5 E5 F5 .
        B4 D5 G5 ~ F5 D5 . .
        A5 ~ C6 . A5 G5 F5 E5
        G5 E5 D5 C5 ~ E5 G5 .
        F5 ~ A5 . F5 E5 D5 F5
        G5 . A5 G5 D5 ~ B4 .
        C6 ~ A5 . F5 ~ A5 G5
        F5 . E5 F5 A5 ~ D5 .
        D5 B4 D5 G5 F5 ~ D5 B4
        C5 ~ . E5 G5 ~ C6 .
        """,
    ),
    "gartenrunde": Song(
        "Watering Can Sprint", 129, 4, "flute", "tines", "sprint",
        "E2 B2 C#m3 A2 F#m2 A2 E2 B2 A2 F#m2 B2 E2",
        """
        E5 G#5 . B5 G#5 ~ F#5 E5
        D#5 . F#5 B5 ~ A5 F#5 D#5
        E5 ~ G#5 C#6 B5 . G#5 E5
        A5 ~ F#5 E5 C#5 ~ . E5
        F#5 A5 C#6 ~ A5 . G#5 F#5
        E5 A5 B5 C#6 ~ A5 F#5 E5
        G#5 . E5 B5 G#5 F#5 E5 .
        F#5 G#5 A5 ~ B5 D#6 B5 .
        C#6 ~ A5 . E5 G#5 A5 B5
        A5 F#5 C#5 ~ F#5 A5 C#6 .
        B5 A5 F#5 D#5 B4 ~ F#5 D#5
        E5 ~ G#5 ~ B5 ~ E5 .
        """,
    ),
    "weihnachtsrunde": Song(
        "Tinsel Express", 132, 3, "tines", "flute", "tinsel",
        "Bb2 F2 Gm2 Eb3 Cm3 Eb3 Bb2 F2 Eb3 Cm3 F2 Bb2",
        """
        D5 F5 Bb5 ~ F5 .
        C5 F5 A5 ~ G5 F5
        G5 Bb5 D6 ~ C6 Bb5
        G5 ~ Eb5 . F5 G5
        G5 Eb5 C5 G5 ~ A5
        Bb5 G5 Eb5 ~ F5 G5
        F5 Bb5 D6 ~ C6 Bb5
        A5 ~ F5 C5 ~ .
        Eb6 D6 Bb5 G5 ~ F5
        G5 C6 Bb5 G5 ~ Eb5
        A5 G5 F5 C5 ~ F5
        Bb5 ~ ~ F5 D5 .
        """,
    ),
    "spielplatz": Song(
        "Slide and Swing", 134, 4, "mallet", "flute", "skip",
        "C3 F2 G2 C3 Am2 F2 Dm3 G2 F2 G2 Em2 C3",
        """
        G4 . C5 E5 . G5 E5 C5
        A5 ~ F5 . C5 D5 F5 .
        G5 F5 D5 . B4 ~ D5 F5
        E5 ~ C5 . G5 ~ . .
        C5 E5 A5 . G5 E5 C5 .
        A5 . C6 A5 F5 ~ C5 .
        D5 F5 A5 . F5 D5 A4 .
        B4 D5 G5 . F5 E5 D5 .
        F5 ~ A5 C6 . A5 F5 .
        G5 ~ B5 D6 . B5 G5 .
        G5 B5 E6 . D6 B5 G5 E5
        C6 ~ G5 . E5 . C5 .
        """,
    ),
    "sandburg_strand": Song(
        "Sandcastle Samba", 124, 4, "tines", "reed", "calypso",
        "D3 G2 A2 D3 Bm2 G2 Em3 A2 G2 A2 F#m2 D3",
        """
        A4 . D5 F#5 . A5 ~ F#5
        B5 . G5 D5 . G5 ~ .
        A5 . E5 C#5 . E5 G5 E5
        F#5 ~ . D5 ~ . A4 .
        B4 . D5 F#5 . B5 ~ A5
        G5 . B5 G5 . D5 ~ .
        E5 . G5 B5 . A5 G5 E5
        C#5 ~ . E5 ~ . A5 .
        G5 . B5 D6 ~ B5 . G5
        A5 . C#6 E6 ~ C#6 . A5
        F#5 . A5 C#6 . B5 A5 F#5
        D6 ~ . A5 ~ . D5 .
        """,
    ),
    "dino_vulkan": Song(
        "Dinosaur Stomp", 116, 4, "reed", "mallet", "stomp",
        "Dm3 Dm3 Bb2 C3 F2 Gm2 Bb2 A2 Bb2 C3 Gm2 Dm3",
        """
        D5 . D5 F5 . D5 A4 .
        D5 . F5 A5 ~ G5 F5 .
        D5 . D5 F5 . Bb5 ~ .
        G5 E5 C5 . E5 ~ G5 .
        A5 . A5 C6 . A5 F5 .
        G5 ~ Bb5 . D6 ~ Bb5 G5
        F5 . D5 F5 Bb5 ~ A5 G5
        E5 ~ C#5 . A4 ~ . .
        D5 F5 Bb5 ~ A5 . F5 .
        E5 G5 C6 ~ Bb5 . G5 .
        Bb5 . A5 G5 . F5 E5 G5
        D5 ~ A5 ~ D6 ~ . .
        """,
    ),
    # Starts with "Twinkle, twinkle, little star" (traditional) and flies off from there.
    "piratenbad": Song(
        "Bathtub Buccaneers", 126, 3, "reed", "mallet", "shanty",
        "Dm2 C2 Dm2 A2 Bb2 F2 Gm2 A2 Dm2 C2 Gm2 Dm2",
        """
        D5 ~ D5 D5 E5 F5
        E5 ~ C5 G4 ~ C5
        D5 ~ F5 A5 G5 F5
        E5 C#5 A4 A4 ~ .
        D5 ~ F5 Bb5 ~ A5
        A5 ~ F5 C5 ~ F5
        G5 A5 Bb5 A5 G5 F5
        E5 ~ C#5 A4 ~ .
        A5 F5 D5 F5 ~ A5
        G5 E5 C5 E5 ~ G5
        Bb5 A5 G5 F5 E5 D5
        D5 ~ ~ D5 ~ .
        """,
    ),
    "sternenbahn": Song(
        "Twinkle Rocket", 134, 4, "tines", "flute", "glide",
        "G2 C3 C3 D3 G2 Em2 C3 D3 Em2 C3 Am2 G2",
        """
        G4 . G4 B4 D5 . D5 B4
        E5 . E5 G5 D5 ~ . B4
        C5 . C5 E5 B4 . B4 D5
        A4 . A4 C5 F#4 ~ A4 D5
        G5 ~ D5 . B4 D5 G5 .
        B5 ~ G5 . E5 G5 B5 .
        C6 . B5 G5 E5 . G5 ~
        A5 ~ F#5 D5 A5 ~ . .
        B5 . G5 E5 B5 ~ D6 ~
        C6 . G5 E5 C6 ~ E6 ~
        E6 D6 C6 A5 E5 . A5 C6
        B5 ~ D6 ~ G5 ~ . .
        """,
    ),
}

WORLD_SONGS = {
    # Painting: calm and curious, with room between the notes for the crayon.
    "malen": Song(
        "Scribble Stroll", 96, 4, "tines", "flute", "stroll",
        "G2 Em2 C3 D3 G2 Bm2 Am2 D3 C3 G2 Am2 G2",
        """
        D5 . G5 . B5 ~ A5 G5
        E5 ~ . G5 E5 ~ . .
        E5 . G5 . C6 ~ B5 G5
        A5 ~ F#5 . D5 ~ . .
        B5 . D6 . B5 ~ G5 D5
        F#5 ~ . B5 F#5 ~ . D5
        C5 . E5 . A5 ~ G5 E5
        F#5 ~ A5 . D5 ~ . .
        G5 . E5 G5 C6 ~ . G5
        B5 . G5 ~ D5 ~ . .
        A5 . E5 . C5 ~ E5 A5
        G5 ~ ~ . D5 ~ G5 .
        """,
    ),
    # Scoop, pat, plop: short notes with room for the bricks, a run up before the clock ends.
    "sandkasten": Song(
        "Scoop and Pop", 124, 4, "mallet", "tines", "skip",
        "F3 Bb3 F3 C3 Dm2 Bb3 Gm2 C3 Bb3 F3 C3 F3",
        """
        F4 . A4 C5 . A4 C5 .
        D5 . Bb4 D5 F5 ~ D5 .
        C5 . A4 F4 . A4 C5 F5
        E5 . C5 E5 G5 ~ . .
        F5 . F5 D5 A4 . D5 F5
        D5 . F5 Bb5 . A5 F5 .
        G5 . Bb5 G5 D5 . G5 A5
        G5 E5 C5 E5 G5 ~ C6 .
        Bb5 . F5 D5 . F5 Bb5 .
        A5 . C6 A5 F5 ~ C5 .
        E5 F5 G5 A5 Bb5 G5 E5 C5
        F5 . A5 . F5 ~ . .
        """,
    ),
    "wohnzimmer": Song(
        "Little Things", 77, 3, "tines", "flute", "waltz",
        "F2 C3 Dm3 Am2 Bb2 F2 Gm2 C3 Bb2 Gm2 C3 F2",
        """
        A4 ~ C5 F5 ~ .
        E5 ~ D5 C5 ~ .
        F5 . A5 ~ G5 F5
        E5 ~ C5 A4 ~ .
        Bb4 D5 F5 ~ G5 .
        A5 ~ C5 F5 ~ .
        G5 F5 D5 Bb4 ~ D5
        E5 ~ D5 C5 ~ .
        D5 ~ F5 Bb5 ~ .
        A5 G5 D5 ~ Bb4 .
        G4 . C5 E5 ~ D5
        F5 ~ ~ C5 ~ .
        """,
    ),
    "spielzeugstadt": Song(
        "Town Trolley", 98, 4, "reed", "mallet", "stroll",
        "D3 G2 D3 A2 Bm2 G2 Em2 A2 G2 Em2 A2 D3",
        """
        D5 F#5 A5 . F#5 ~ E5 D5
        B4 ~ D5 G5 . E5 D5 B4
        A4 . D5 F#5 E5 D5 A4 .
        C#5 ~ E5 ~ A5 G5 E5 .
        F#5 B5 . A5 F#5 ~ D5 F#5
        G5 ~ B5 . D6 ~ B5 G5
        E5 G5 B5 A5 G5 E5 D5 .
        C#5 . E5 A5 ~ B5 A5 E5
        D6 ~ B5 G5 B5 A5 G5 .
        E5 ~ G5 B5 A5 ~ E5 .
        E5 F#5 G5 A5 C#6 ~ B5 A5
        F#5 ~ E5 F#5 D5 ~ . .
        """,
    ),
    # Toy piano and marbles: small steps, like the first song on a real piano.
    "kinderzimmer": Song(
        "Rainy Day Rug", 104, 4, "tines", "mallet", "stroll",
        "C3 Am2 F2 G2 C3 Em3 F2 G2 Am2 F2 Dm3 G2",
        """
        C5 . E5 . G5 ~ E5 C5
        A4 . C5 E5 A5 ~ . G5
        F5 . A5 F5 C5 . D5 E5
        D5 ~ B4 G4 D5 ~ . .
        E5 . G5 . C6 ~ B5 G5
        E5 . B4 E5 G5 ~ . F#5
        F5 . C5 F5 A5 . G5 F5
        G5 E5 D5 B4 G4 ~ . G4
        A4 C5 E5 . A5 G5 E5 .
        F5 . A5 C6 A5 ~ F5 .
        D5 F5 A5 . F5 E5 D5 .
        B4 D5 G5 F5 D5 ~ B4 .
        """,
    ),
    "garten": Song(
        "Under the Oak", 92, 4, "flute", "tines", "skip",
        "G2 C3 G2 D3 Em3 C3 Am2 D3 C3 G2 D3 G2",
        """
        D5 . G5 B5 ~ A5 G5 .
        E5 G5 ~ C6 B5 ~ G5 .
        D5 . G5 A5 B5 ~ D6 B5
        A5 ~ F#5 . D5 E5 F#5 .
        G5 ~ B5 . E5 F#5 G5 .
        A5 G5 E5 ~ C5 . E5 G5
        A5 . C6 ~ B5 A5 E5 .
        F#5 A5 ~ D6 . C6 A5 F#5
        G5 . E5 G5 C6 ~ . B5
        D6 ~ B5 G5 . D5 G5 B5
        A5 . C6 A5 F#5 ~ D5 E5
        G5 ~ . B5 G5 ~ ~ .
        """,
    ),
}

NOTES = dict(zip("CDEFGAB", (0, 2, 4, 5, 7, 9, 11)))
QUALITY = {"": (0, 4, 7), "m": (0, 3, 7)}
# Positions are in eighths. The lines above define both meter and harmony.
GROOVES = {
    "trail": ((0, 3), (2, 5), (1, 4), .78),
    "bounce": ((0, 3, 4, 7), (1, 4, 7), (2, 6), 1.0),
    "skip": ((0, 4, 7), (1, 3, 6), (2, 6), .82),
    "sprint": ((0, 2, 4, 6), (1, 3, 5, 7), (2, 6), .88),
    "tinsel": ((0, 3), (1, 4), (2, 5), .62),
    "shanty": ((0, 3), (1, 2, 4, 5), (3,), .95),
    "waltz": ((0,), (2, 4), (4,), .20),
    "calypso": ((0, 3, 6), (1, 2, 5), (3, 6), .72),
    "stomp": ((0, 2, 4, 6), (3, 7), (2, 6), 1.15),
    "glide": ((0, 3, 4, 6), (1, 2, 5, 6), (2, 6), .8),
    "polka": ((0, 4), (2, 3, 6), (2, 6), .9),
    "stroll": ((0, 4, 7), (1, 3, 5), (2, 6), .48),
}


def midi(note):
    letter, accidental, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", note).groups()
    return 12 * (int(octave) + 1) + NOTES[letter] + {"": 0, "#": 1, "b": -1}[accidental]


def reed(frequency, x):
    phase = 2 * np.pi * frequency * x + .24 * np.sin(2 * np.pi * 5.2 * x) * x
    y = np.sin(phase) + .32 * np.sin(phase * 2 + .3)
    y += .22 * np.sin(phase * 3) + .09 * np.sin(phase * 4 + .4)
    return y * (.64 + .36 * np.exp(-x / .12)) * toys.taper(x, .014, .06)


def sleigh(x):
    ring = toys.tone(x, 2190) + .67 * toys.tone(x, 3120, .4) + .45 * toys.tone(x, 4260, .7)
    return .57 * toys.brush(x) + .24 * ring * np.exp(-x / .05) * toys.taper(x, .009, .032)


INSTRUMENTS = {"flute": toys.flute, "tines": toys.tines, "mallet": toys.mallet, "reed": reed}


def render(song, bpm):
    toys.rng = np.random.default_rng(116)
    eighth = 30 / bpm
    meter = song.beats * 2
    chords = song.chords.split()
    bars = [line.split() for line in song.melody.strip().splitlines()]
    assert len(bars) == len(chords) == 12
    assert all(len(bar) == meter for bar in bars)

    sections = (0, 0, 4, 4, 0, 8)
    buffer = np.zeros((round(len(sections) * 4 * meter * eighth * toys.RATE), 2))
    bass_hits, chops, backbeat, drums = GROOVES[song.feel]
    swing = .13 if song.feel in {"skip", "stroll"} else .045
    for section, phrase in enumerate(sections):
        instrument = INSTRUMENTS[song.reply if section in (1, 3) else song.lead]
        for bar in range(4):
            score_bar = phrase + bar
            start = (4 * section + bar) * meter
            tokens = bars[score_bar]
            note, quality, octave = re.fullmatch(r"([A-G][#b]?)(m?)(\d)", chords[score_bar]).groups()
            root = midi(note + octave)
            voicing = tuple(root + 12 + interval for interval in QUALITY[quality])

            def add(sound, step, gain, pan=0):
                at = (start + step + (swing if int(step) % 2 else 0)) * eighth
                toys.add(buffer, sound, at, gain, pan)

            for i, token in enumerate(tokens):
                if token in (".", "~"):
                    continue
                hold = 1
                while i + hold < meter and tokens[i + hold] == "~":
                    hold += 1
                duration = (.85 * hold + .23) * eighth
                if instrument in (toys.mallet, toys.tines):
                    duration += .16
                pitch = toys.hz(midi(token))
                add(instrument(pitch, toys.clock(duration)), i, .197 if i % 2 == 0 else .155, -.12)
                if i == 0 and section in (2, 5):
                    add(toys.tines(pitch * 2, toys.clock(.38)), i + .05, .027, .31)

            for n, step in enumerate(bass_hits):
                note = root if n % 2 == 0 else root + 7
                next_step = bass_hits[n + 1] if n + 1 < len(bass_hits) else meter
                length = min(.66, (next_step - step) * eighth * .85)
                add(toys.bass(toys.hz(note), toys.clock(length)), step, .15 if n == 0 else .114)
            for n, step in enumerate(chops):
                for i, note in enumerate(voicing[n % 3:] + voicing[:n % 3]):
                    color = toys.tines if song.feel == "tinsel" else toys.string
                    add(color(toys.hz(note), toys.clock(.25)), step + .05 * i, .064, .33 - .09 * i)
            add(toys.kick(toys.clock(.22)), 0, .18 * drums)
            if song.feel in {"sprint", "stomp", "glide"}:
                add(toys.kick(toys.clock(.19)), 4, .14 * drums)
            for step in backbeat:
                hit = toys.hand_drum if song.feel in {"trail", "stomp"} else toys.rim
                add(hit(toys.clock(.14)), step + .03, .107 * drums, -.24)
            for step in range(1, meter, 2):
                texture = sleigh if song.feel == "tinsel" else toys.brush
                add(texture(toys.clock(.13)), step, .044 * drums, .39)
            if bar == 3 and section in (1, 3, 5):
                add(toys.hand_drum(toys.clock(.13)), meter - .47, .070 * drums, -.31)
    return toys.room(buffer, .65)


def save_ogg(path, signal, title, peak_db):
    signal -= signal.mean(axis=0)
    signal = np.tanh(1.38 * signal / np.max(np.abs(signal)))
    signal *= 10 ** (peak_db / 20) / np.max(np.abs(signal))
    subprocess.run(
        [
            get_ffmpeg_exe(), "-hide_banner", "-loglevel", "error", "-y",
            "-f", "f32le", "-ar", str(toys.RATE), "-ac", "2", "-i", "pipe:0",
            "-c:a", "libvorbis", "-q:a", "6", "-metadata", f"title={title}", str(path),
        ],
        input=signal.astype("<f4").tobytes(),
        check=True,
    )


def write_tracks(out: Path, only=""):
    """All themes, or only the race themes of one track."""
    for track_id, song in RACE_SONGS.items():
        if only and only != track_id:
            continue
        name = f"race_{track_id}"
        save_ogg(out / f"{name}.ogg", render(song, song.bpm), song.title, -3.5)
        save_ogg(
            out / f"{name}_final.ogg", render(song, round(song.bpm * 1.15)),
            f"{song.title} (Final Lap)", -3.5,
        )
        print(f"{track_id}: {song.title} + final lap", flush=True)
    for world_id, song in WORLD_SONGS.items():
        if only and only != world_id:
            continue
        save_ogg(out / f"explore_{world_id}.ogg", render(song, song.bpm), song.title, -6.0)
        print(f"{world_id}: {song.title}", flush=True)


if __name__ == "__main__":
    # `python tools/map_music.py <track id>` writes only that track's two files
    # (or that world's one).
    write_tracks(Path(__file__).resolve().parents[1] / "assets" / "music", "".join(sys.argv[1:2]))
