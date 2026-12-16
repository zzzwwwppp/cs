"""Verify the installable ZIP and optionally all source entries against local files."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile
import sys

root = Path(__file__).resolve().parents[1]
dist = root / "build"
prefix = "PortShift-V2.3"
def digest(stream):
    h = sha256()
    for chunk in iter(lambda: stream.read(2**20), b""):
        h.update(chunk)
    return h.digest()

def verify(kind, base):
    path = dist / (prefix + "-" + kind + ".zip")
    with ZipFile(path) as bundle:
        paths = set(bundle.namelist())
        assert len(paths) == len(bundle.infolist())
        if kind == "Win64":
            assert paths == {prefix + ".exe", "PLAY.txt", "ART_LICENSES.md", "NOTICE.txt"}
        else:
            assert {"game/project.godot", "game/scripts/room.gd", "game/scripts/squad.gd", "PROGRESS.md",
                    "tools/hd/animation.py", "TEST_REPORT.md"}.issubset(paths)
            assert all(f"game/navigation/zone{i}.res" in paths for i in range(5))
            print("Blender", sum(p.endswith(".blend") for p in paths), "PNG shots",
                  sum(p.startswith("preview/v23/") and p.endswith(".png") for p in paths))
        for name in paths:
            with bundle.open(name) as zipped, (base / name).open("rb") as original:
                assert digest(zipped) == digest(original), name
        print("CRC and SHA256 all entries identical", kind, len(paths), path.stat().st_size)

verify("Win64", dist)
if "--source" in sys.argv:
    verify("Source", root)
