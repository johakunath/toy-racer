"""All checks of the game, on the PC and in the cloud. Run before every handover:

    tools/check.ps1 [-Quick] [-Jobs N] [-Only "TEXT|TEXT"]      (PC: finds Python and Godot by itself)
    python3 tools/check.py [--quick] [--jobs N] [--only "TEXT|TEXT"]

1. Godot 3 names: scripts must use Godot 4.7 APIs only.
2. Import and parse: every script, scene and resource must load. Then pad mapping, menu, save files, painted tracks.
3. The race scene plays by itself with fake children at the controls: tools/scenarios.json, several at a time,
   plus a hands-off kid race on every track that has none there. "--looks=1" also builds what is only there for
   the eye, so a mistake in that code shows too; the others skip it and are quicker.

No run may take longer than LIMIT seconds. How long each took is kept in .godot/check_times.json, so that the
long ones start first next time. Exit code 0 = all good.
"""
import argparse
import concurrent.futures
import json
import os
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCENARIOS = ROOT / "tools" / "scenarios.json"
TIMES = ROOT / ".godot" / "check_times.json"
LIMIT = 600
GODOT_3 = r"""\b(KinematicBody|Spatial|RigidBody\b(?!3D)|PoolStringArray|PoolVector\w*Array|PoolIntArray|PoolRealArray|Tween\.new\(\)|yield\s*\(|\.instance\s*\(\)|export\s*\(|^\s*export\s+var|^\s*onready\s+var|^\s*tool\s*$|setget\b|\.connect\s*\(\s*"|move_and_slide\s*\([^)]|get_tree\(\)\.change_scene\s*\(|OS\.get_ticks_msec|rand_range\s*\(|\bdeg2rad\b|\brad2deg\b|stepify\s*\(|\.xform\s*\(|translation\b|rect_min_size|rect_position|margin_left|BUTTON_LEFT|KEY_CONTROL\b)"""
TOOLS = (("parse_check", "PARSE CHECK", "Parse every script, scene and resource"),
         ("input_check", "INPUT CHECK", "Gamepad mapping: kid and full mode (simulated pad)"),
         ("menu_check", "MENU CHECK", "Menu flow, two-player race, pause and map soundtracks"),
         ("save_check", "SAVE CHECK", "Saved settings and Baustelle: damaged and restored"),
         ("drawn_track_check", "DRAWN TRACK CHECK", "Malen: scribbled lines become roads"))


def find_godot() -> str:
    for name in ("GODOT", "GODOT_PATH"):
        if os.environ.get(name):
            return os.environ[name]
    here = pathlib.Path(os.environ.get("LOCALAPPDATA", "/nowhere")) / "Programs" / "Godot"
    found = sorted(here.glob("Godot_v4.7*_console.exe"))
    return str(found[-1]) if found else shutil.which("godot") or "godot"


GODOT = find_godot()


def stop(process: subprocess.Popen) -> None:
    """Ends a run of ours with everything it started (on Windows the console program starts the real one)."""
    if os.name == "nt":
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(process.pid)], capture_output=True)
    else:
        os.killpg(process.pid, signal.SIGKILL)


def run(args: list, limit: int = LIMIT) -> tuple:
    process = subprocess.Popen([GODOT, "--path", str(ROOT), "--headless", *args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, encoding="utf-8", errors="replace", start_new_session=os.name != "nt")
    try:
        said, _ = process.communicate(timeout=limit)
        return process.returncode, said
    except subprocess.TimeoutExpired:
        # A crash can hang in Godot's own crash report (24 Dec 2026): show what it had printed so far.
        stop(process)
        said, _ = process.communicate()
        return 1, said + f"\nERROR: still running after {limit} s (crashed and hung?)"


def script_errors(text: str) -> list:
    return [line for line in text.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Lambda capture at index", line)]


def engine_errors(text: str) -> list:
    """Errors the engine reports about something a script did: the race goes on, but a line did nothing."""
    return [found.group(1) for found in re.finditer(r"^(ERROR: .*)\n +at: .*\n +GDScript backtrace", text, re.M)]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--quick", action="store_true")
    parser.add_argument("--jobs", type=int, default=max(3, (os.cpu_count() or 4) - 3))
    parser.add_argument("--only", default="")
    opts = parser.parse_args()
    failed = []

    def report(name: str, ok: bool, detail: str = "") -> None:
        print(("  PASS  " if ok else "  FAIL  ") + name, flush=True)
        if not ok:
            failed.append(name)
            print("\n".join("        " + line for line in detail.splitlines()[:45] if line.strip()), flush=True)

    pattern = re.compile(GODOT_3, re.I)
    hits = []
    for folder in ("scripts", "tools"):
        for file in (ROOT / folder).rglob("*.gd"):
            if ".venv" in file.parts:
                continue
            for n, line in enumerate(file.read_text(encoding="utf-8").splitlines(), 1):
                if pattern.search(re.sub(r"#.*$", "", line)):
                    hits.append(f"{file.name}:{n}: {line.strip()}")
    report("Godot 4.7 names only (no Godot 3 API)", not hits, "\n".join(hits))

    # With --only too: without it a new class_name is unknown and every run hangs until its time limit.
    _, out = run(["--import"])
    report("Import project", not script_errors(out), "\n".join(script_errors(out)))
    pool = concurrent.futures.ThreadPoolExecutor(opts.jobs)

    def tool(item: tuple) -> tuple:
        script, word, name = item
        code, out = run(["--fixed-fps", "60", "--script", f"res://tools/{script}.gd"])
        return name, code == 0 and f"{word}: PASS" in out and not script_errors(out), "\n".join(line for line in out.splitlines() if word in line or "ERROR" in line)

    if not opts.only:
        for result in pool.map(tool, TOOLS):
            report(*result)

    scenarios = [(s["name"], s["args"]) for s in json.loads(SCENARIOS.read_text(encoding="utf-8"))]
    for track in sorted((ROOT / "data" / "tracks").glob("*.tres")):
        wanted = {f"--track={track.stem}", "--input=none", "--speed=0"}
        if not any(wanted <= set(args) for _, args in scenarios):
            scenarios.append((f"{track.stem}: 2 kids (hands off) + 3 AI, Kid speed", sorted(wanted)))
    if opts.quick:
        scenarios = scenarios[:1]
    scenarios = [s for s in scenarios if any(part.strip().lower() in s[0].lower() for part in opts.only.split("|"))]

    try:
        times = json.loads(TIMES.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        times = {}
    scenarios.sort(key=lambda s: -times.get(s[0], LIMIT))

    def race(scenario: tuple) -> tuple:
        begun = time.monotonic()
        code, out = run(["--fixed-fps", "60", "res://scenes/race.tscn", "--", "--smoke", *scenario[1]])
        times[scenario[0]] = round(time.monotonic() - begun)
        return scenario[0], code == 0 and "SMOKE RESULT: PASS" in out and not script_errors(out) and not engine_errors(out), out

    begun = time.monotonic()
    for k, done in enumerate(concurrent.futures.as_completed([pool.submit(race, s) for s in scenarios]), 1):
        name, ok, out = done.result()
        report(f"[{k}/{len(scenarios)}] {name}", ok, "\n".join(line for line in out.splitlines() if re.search(r"SMOKE|ERROR|Lambda|crash|signal|^\[\d+\]", line)))
    pool.shutdown()
    TIMES.parent.mkdir(exist_ok=True)
    TIMES.write_text(json.dumps(times, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(scenarios)} runs in {(time.monotonic() - begun) / 60:.0f} min, {opts.jobs} at a time")
    print("ALL CHECKS PASSED" if not failed else "CHECKS FAILED: " + "; ".join(failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
