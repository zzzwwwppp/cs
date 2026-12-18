"""Run Godot checks in order, using a separate profile. Requires a prior import."""
import argparse
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".work" / "check24"
MARKERS = {
    "rules28": "RULES ERRORS 0",
    "registry28": "ERRORS 0",
    "classic24": "CLASSIC ERRORS 0",
    "personal24": "PASS timed personal",
    "zones24": "ZONE 4 ",
    "flags24": "FLAG ERRORS 0",
    "rotation24": "PASS restored inventory",
    "sites24": "SITES 4 ",
    "doors25": "DOORS ERRORS 0",
    "matrix24": "MATRIX ERRORS 0",
    "round23": "ROUND ERRORS 0",
    "squad23": "BOT ERRORS 0",
    "controls": "CONTROLS ERRORS 0",
    "input23": "100 cycles ERRORS 0",
    "poses23": "DEATH fall",
    "audio23": "SPATIAL 24 cursor=4",
    "solo": "SOLO ERRORS 0",
    "items": "FIELD ERRORS 0",
    "optics": "OPTICS ERRORS 0",
    "levels": "MAP ERRORS 0",
}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("godot", help="Godot 4.6.1 console executable")
    parser.add_argument("--complete", action="store_true", help="Also play six full matches")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, APPDATA=str(OUT), LOCALAPPDATA=str(OUT))
    checks = MARKERS.copy()
    if args.complete:
        checks["complete24"] = "COMPLETE ERRORS 0"
    failed = []
    for name, marker in checks.items():
        log = OUT / (name + ".log")
        result = subprocess.run([args.godot, "--headless", "--path", str(ROOT / "game"),
                                 "--fixed-fps", "60", "--quit-after","580000" if name=="complete24" else "30000", "--log-file", str(log),
                                 "--script", f"res://tests/{name}.gd"],
                                cwd=ROOT, env=env, timeout=600, capture_output=True)
        data = log.read_text("utf-8", errors="replace") if log.exists() else ""
        errors = [line for line in data.splitlines() if ("ERROR:" in line or "FAIL " in line)
                  and "Failed to read the root certificate store" not in line]
        if result.returncode or errors or marker not in data:
            print("FAILED", name, result.returncode, log, errors[:3], flush=True)
            failed.append(name)
        else:
            print("PASS", name, "warnings", data.count("WARNING:"), flush=True)
    print(f"{len(checks)-len(failed)}/{len(checks)} completed. Logs in {OUT}")
    return int(bool(failed))

if __name__ == "__main__":
    raise SystemExit(main())
