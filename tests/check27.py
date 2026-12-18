"""Run the 2.7 combat cases against an imported project in an isolated profile."""
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".work/qa27"
OUT.mkdir(exist_ok=True, parents=True)
ENV = dict(os.environ, APPDATA=str(OUT), LOCALAPPDATA=str(OUT))
failed = []
for name in ("zones27", "damage27", "feedback27", "blend27", "input27", "impact27", "report27", "training27"):
    log = OUT / (name + ".log")
    proc = subprocess.run([sys.argv[1], "--headless", "--path", str(ROOT/"game"),
                           "--fixed-fps", "60", "--quit-after", "2200", "--log-file", str(log),
                           "--script", "res://tests/"+name+".gd"],
                          cwd=ROOT, env=ENV, capture_output=True, timeout=150)
    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    errors = [s for s in lines if ("ERROR:" in s or "FAIL " in s or "WARNING:" in s)
              and "Failed to read the root certificate store" not in s]
    if proc.returncode or errors or not any(s.endswith("ERRORS 0") for s in lines):
        failed.append(name)
        print("FAILED", name, proc.returncode, errors[:5], flush=True)
    else:
        print("PASS", name, lines[-1], flush=True)
print("2.7 failures", failed)
raise SystemExit(int(bool(failed)))
