"""tools/check.ps1 for Linux (cloud sessions): the same checks, with the scenarios read from it.

Run:  python3 tools/check_linux.py [--quick] [--jobs N] [--only "TEXT|TEXT"]
"""
import argparse
import concurrent.futures
import os
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", shutil.which("godot") or "godot")
SHEET = (ROOT / "tools" / "check.ps1").read_text(encoding="utf-8")


def run(args: list, limit: int = 600) -> tuple:
    try:
        done = subprocess.run([GODOT, "--path", str(ROOT), "--headless", *args], capture_output=True, text=True, timeout=limit)
        return done.returncode, done.stdout + done.stderr
    except subprocess.TimeoutExpired as late:
        # A crash can hang in Godot's own crash report (24 Dec 2026): show what it had printed so far.
        said = b"".join(part if isinstance(part, bytes) else part.encode() for part in (late.stdout, late.stderr) if part)
        return 1, said.decode(errors="replace") + f"\nERROR: still running after {limit} s (crashed and hung?)"


def script_errors(text: str) -> list:
    return [line for line in text.splitlines() if re.search(r"SCRIPT ERROR|Parse Error|Compile Error|Failed to load script", line)]


def engine_errors(text: str) -> list:
    """Errors the engine reports about something a script did: the race goes on, but a line did nothing."""
    return [found.group(1) for found in re.finditer(r"^(ERROR: .*)\n +at: .*\n +GDScript backtrace", text, re.M)]


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--quick", action="store_true")
    parser.add_argument("--jobs", type=int, default=3)
    parser.add_argument("--only", default="")
    opts = parser.parse_args()
    failed = []

    def report(name: str, ok: bool, detail: str = "") -> None:
        print(("  PASS  " if ok else "  FAIL  ") + name, flush=True)
        if not ok:
            failed.append(name)
            print("\n".join("        " + line for line in detail.splitlines()[:45] if line.strip()), flush=True)

    pattern = re.compile(re.search(r"\$godot3 = '(.*)'", SHEET).group(1), re.I)
    hits = []
    for folder in ("scripts", "tools"):
        for file in (ROOT / folder).rglob("*.gd"):
            for n, line in enumerate(file.read_text(encoding="utf-8").splitlines(), 1):
                if pattern.search(re.sub(r"#.*$", "", line)):
                    hits.append(f"{file.name}:{n}: {line.strip()}")
    report("Godot 4.7 names only (no Godot 3 API)", not hits, "\n".join(hits))

    # With --only too: without it a new class_name is unknown and every run hangs until its time limit.
    _, out = run(["--import"])
    report("Import project", not script_errors(out), "\n".join(script_errors(out)))
    if not opts.only:
        for script, word in (("parse_check", "PARSE CHECK"), ("input_check", "INPUT CHECK"), ("menu_check", "MENU CHECK"),
                             ("drawn_track_check", "DRAWN TRACK CHECK")):
            _, out = run(["--fixed-fps", "60", "--script", f"res://tools/{script}.gd"])
            report(word, f"{word}: PASS" in out and not script_errors(out),
                   "\n".join(line for line in out.splitlines() if word in line or "ERROR" in line))

    scenarios = [(name, re.findall(r"'([^']*)'", args)) for name, args in
                 re.findall(r"@\{ Name = ['\"](.*?)['\"];\s*Args = @\((.*?)\) \}", SHEET) if "${id}" not in name]
    for track in sorted((ROOT / "data" / "tracks").glob("*.tres")):
        wanted = {f"--track={track.stem}", "--input=none", "--speed=0"}
        if not any(wanted <= set(args) for _, args in scenarios):
            scenarios.append((f"{track.stem}: 2 kids (hands off) + 3 AI, Kid speed", sorted(wanted)))
    if opts.quick:
        scenarios = scenarios[:1]
    scenarios = [s for s in scenarios if any(part.strip().lower() in s[0].lower() for part in opts.only.split("|"))]

    def race(scenario: tuple) -> tuple:
        code, out = run(["--fixed-fps", "60", "res://scenes/race.tscn", "--", "--smoke", *scenario[1]])
        return scenario[0], code == 0 and "SMOKE RESULT: PASS" in out and not script_errors(out) and not engine_errors(out), out

    with concurrent.futures.ThreadPoolExecutor(opts.jobs) as pool:
        for name, ok, out in pool.map(race, scenarios):
            report(name, ok, "\n".join(line for line in out.splitlines() if re.search(r"SMOKE|ERROR|crash|signal|^\[\d+\]", line)))
    print("ALL CHECKS PASSED" if not failed else "CHECKS FAILED: " + "; ".join(failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
