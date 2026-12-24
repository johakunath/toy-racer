"""Does the exported game work? (cloud sessions; on the PC tools/export.ps1 builds and starts the exe itself)

Packs the game with the Windows preset, puts Godot's Linux program beside the pack and plays: one race on every
track, one mission of every job, every world. The pack is the same data the Windows exe carries, so this finds
files that are missing in the export (a script that needs something from tools/, a folder that lists differently).

Run:  python3 tools/export_check_linux.py <folder for the build> [--jobs N] [--only TEXT]
Needs the Linux export template (linux_release.x86_64) in Godot's folder for export templates; it can be taken out
of the official .tpz on github.com/godotengine/godot/releases.
"""
import argparse
import concurrent.futures
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TEMPLATES = pathlib.Path.home() / ".local/share/godot/export_templates"


def ids(folder: str) -> list:
    return sorted(f.stem for f in (ROOT / "data" / folder).glob("*.tres"))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=pathlib.Path)
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--only", default="")
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    pack = out / "game.pck"
    done = subprocess.run(["godot", "--headless", "--path", str(ROOT), "--export-pack", "Windows Desktop", str(pack)], capture_output=True, text=True)
    bad = [line for line in (done.stdout + done.stderr).splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Cannot export", line)]
    if bad or not pack.exists():
        print("EXPORT FAILED", *bad[:10], sep="\n  ")
        return 1
    print(f"  pack: {pack.stat().st_size / 1e6:.0f} MB")
    template = sorted(TEMPLATES.glob("4.*/linux_release.x86_64"))
    if not template:
        print("  no Linux export template: only packed, not played")
        return 1
    game = out / "game.x86_64"
    shutil.copy(template[-1], game)
    game.chmod(0o755)

    plays = [(f"track {t}", [f"--track={t}", "--input=none", "--speed=0", "--seconds=40", "--laps=1"]) for t in ids("tracks")]
    plays += [(f"world {w}", ["--mode=explore", f"--world={w}", "--players=2", "--input=skilled", "--speed=0", "--seconds=30"]) for w in ids("worlds")]
    plays += [(f"mission {m}", ["--mode=rescue", f"--mission={m}", "--players=1", "--input=none", "--speed=0", "--finish=1", "--seconds=420"]) for m in ids("missions")]

    def play(item: tuple) -> tuple:
        name, options = item
        try:
            run = subprocess.run([str(game), "--headless", "--fixed-fps", "60", "--", "--smoke", *options], capture_output=True, text=True, errors="replace", timeout=900)
            text = run.stdout + run.stderr
        except subprocess.TimeoutExpired:
            text = "SMOKE still running after 900 s"
        # A cut-off race cannot pass or fail; it has to get to its last second without a script error.
        wrong = re.findall(r"SCRIPT ERROR.*|Failed loading.*|ERROR: (?:Cannot|Failed|Resource file not found).*", text)
        ended = "SMOKE RESULT" in text and ("PASS" in text or "--finish=1" not in options)
        return name, ended and not wrong, wrong[:3] or text.splitlines()[-3:]

    plays = [p for p in plays if args.only in p[0]]
    failed = 0
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        for name, ok, why in pool.map(play, plays):
            print(f"  {'PASS' if ok else 'FAIL'}  exported game: {name}", *([] if ok else why), sep="\n        " if not ok else "", flush=True)
            failed += not ok
    print("EXPORT CHECK: " + ("ALL PASSED" if not failed else f"{failed} FAILED"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
