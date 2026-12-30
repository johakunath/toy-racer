"""Measures the frame rate on every map with two players and lists the slowest first.

Run on the PC the game is played on, nothing else open:
    tools\\.venv\\Scripts\\python.exe tools\\frame_rates.py            (about 20 minutes)
    ... --only garten        maps whose name contains this
    ... --seconds 15         seconds per map (default 25)

It opens the game's window once per map; the karts drive by themselves. The list also goes to
builds/frame_rates.txt. "step" is what SmoothPlay had to switch off (0 = everything is on).
"""
import argparse
import glob
import os
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
GOOD = 60          # frames a second in the slowest 1 % of the frames


def godot() -> str:
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    found = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Programs\Godot\Godot_v4*_console.exe")))
    return found[-1] if found else shutil.which("godot") or "godot"


def ids(folder: str) -> list:
    return sorted(p.stem for p in (ROOT / "data" / folder).glob("*.tres"))


def maps() -> list:
    out = [(f"Rennen {t}", [f"--track={t}", "--ai=3", "--laps=5"]) for t in ids("tracks")]
    out += [(f"Rennen {t}, Regen", [f"--track={t}", "--ai=3", "--weather=1", "--laps=5"]) for t in ("riesenrunde", "gartenrunde")]
    out += [(f"Rennen {t}, Nacht", [f"--track={t}", "--ai=3", "--weather=2", "--laps=5"]) for t in ("waldkurs", "spielplatz")]
    out.append(("Rennen gemalt", ["--drawing=1", "--ai=3", "--laps=5"]))
    for w in ids("worlds"):
        out.append((f"Entdecken {w}", ["--mode=explore", f"--world={w}"]))
        out.append((f"Entdecken {w}, Nacht", ["--mode=explore", f"--world={w}", "--weather=2"]))
    # With the film running (SofaCinema draws the room once more).
    out.append(("Entdecken wohnzimmer, Film", ["--mode=explore", "--world=wohnzimmer", "--start_at=29,13,-1.571,12.65", "--stay=1"]))
    out.append(("Baustelle, Straße", ["--mode=site", "--input=skilled", "--from=road"]))
    out.append(("Baustelle, alles gebaut", ["--mode=site", "--input=skilled", "--free=1"]))
    out.append(("Verstecken garten", ["--mode=hide", "--world=garten"]))
    out.append(("Fangen spielzeugstadt", ["--mode=tag", "--world=spielzeugstadt"]))
    out.append(("Einsatz", ["--mode=rescue"]))
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", default="")
    parser.add_argument("--seconds", type=int, default=25)
    parser.add_argument("--size", default="1920x1080")
    args = parser.parse_args()
    rows = []
    todo = [m for m in maps() if args.only.lower() in m[0].lower()]
    for k, (name, options) in enumerate(todo):
        print(f"{k + 1}/{len(todo)}  {name} ...", flush=True)
        seconds = args.seconds + (8 if name.startswith("Rennen") else 0)   # a race begins with the count-down
        command = [godot(), "--path", str(ROOT), "--disable-vsync", "--windowed", "--resolution", args.size, "res://scenes/race.tscn",
                   "--", "--smoke", "--perf=1", "--players=2", "--control=mixed", "--input=skilled", "--speed=1", f"--seconds={seconds}", *options]
        try:
            text = subprocess.run(command, capture_output=True, text=True, errors="replace", timeout=args.seconds * 8 + 120).stdout
        except subprocess.TimeoutExpired:
            text = ""
        found = re.search(r"PERF (.*?)  (\d+x\d+)  .*quality_step=(\d+)  avg=(\d+) fps  1%-low=(\d+) fps", text)
        rows.append((int(found[5]), int(found[4]), int(found[3]), name) if found else (-1, -1, -1, name))
    rows.sort()
    lines = ["slowest 1 %   average   step   map"]
    for low, average, step, name in rows:
        mark = "  no result" if low < 0 else "  <-- too slow" if low < GOOD or step > 0 else ""
        lines.append(f"{low:8d} fps {average:6d} fps {step:5d}   {name}{mark}")
    report = "\n".join(lines)
    print("\n" + report)
    out = ROOT / "builds"
    out.mkdir(exist_ok=True)
    (out / "frame_rates.txt").write_text(report + "\n", encoding="utf-8")
    return 0 if all(r[0] >= GOOD and r[2] == 0 for r in rows) else 1


if __name__ == "__main__":
    sys.exit(main())
