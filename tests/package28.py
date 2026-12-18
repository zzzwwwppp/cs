"""Verify the installable ZIP and optionally all source entries against local files."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile
import sys
import struct

root = Path(__file__).resolve().parents[1]
dist = root / "build"
prefix = "PortShift-V2.8"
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
            assert paths == {prefix + ".exe", "PLAY.txt", "ART_LICENSES.md", "NOTICE.txt", "OFL.txt"}
        else:
            assert {"game/project.godot","game/scripts/room.gd","game/scripts/equipment/weapon_controller.gd",
                    "game/scripts/systems/reconnect.gd","game/rules/BALANCE28.md","PROGRESS.md",
                    "tools/armory28/models.py","tools/armory28/soundbank.py","tools/armory28/textures.py",
                    "game/tests/demo28.gd","game/tests/soak28.gd","game/tests/review28.gd","tests/reconnect28.py",
                    "art/combat/reactions.blend","game/scripts/combat/reactions.res","game/scripts/combat/rig.tscn",
                    "game/ui/fonts/NotoSansSC.ttf","game/ui/fonts/OFL.txt","tests/results28.txt",
                    "preview/v28/PortShift-V2.8.mp4","preview/v28/index.html","TEST_REPORT.md"} <= paths
            assert all(f"game/navigation/zone{i}.res" in paths for i in range(5))
            assert all(f"game/rules/zone{i}.tres" in paths for i in range(5))
            assert all(f"art/maps25/{d}.blend" in paths for d in ["harbor","dunes","polar","pier","neon"])
            assert sum(p.startswith("game/audio/armory/") and p.endswith(".wav") for p in paths)==60
            assert sum(p.startswith("game/audio/combat/") and p.endswith(".wav") for p in paths)==38
            assert sum(p.startswith("game/gear/") and p.endswith(".tres") for p in paths)==20
            assert "game/scripts/comms.gd" not in paths
            codes="p9 h50 v9 k45 ar47 mx4 s56 sg12 ax90 tanto fold curve".split()
            for code in codes:
                assert f"art/hd/equipment/{code}.blend" in paths
                for suffix in ("","_lite"):assert f"game/assets/hd/equipment/{code}{suffix}.glb" in paths
                for layer in ("base","normal","orm"):
                    file=f"game/assets/hd/textures/{code}_{layer}.png"
                    assert struct.unpack_from(">II",bundle.read(file),16)==(2048,2048),file
                assert struct.unpack_from(">II",bundle.read(f"game/icons/{code}.png"),16)==(1200,640)
                for suffix in ["first","third","inspect"]+([] if code in codes[-3:] else ["display"]):
                    raw=bundle.read(f"preview/v28/{code}-{suffix}.jpg")
                    assert struct.unpack_from(">HH",raw,raw.index(b"\xff\xc0")+5)==(1080,1920)
            from re import findall
            for ref in findall('(?:src|href|poster)="([^"#]+)"',bundle.read('preview/v28/index.html').decode()):
                assert (root/'preview/v28'/ref).resolve().relative_to(root).as_posix() in paths,ref
            print("Verified 12 model pairs, 36 PBR images, 45 gear screenshots, 98 WAV files, all gallery references")
        for name in paths:
            with bundle.open(name) as zipped, (base / name).open("rb") as original:
                assert digest(zipped) == digest(original), name
        print("CRC and SHA256 all entries identical", kind, len(paths), path.stat().st_size)

verify("Win64", dist)
if "--source" in sys.argv:
    verify("Source", root)
