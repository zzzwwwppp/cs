"""Verify the installable ZIP and optionally all source entries against local files."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile
import sys
import struct

root = Path(__file__).resolve().parents[1]
dist = root / "build"
prefix = "PortShift-V2.7"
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
            assert {"game/scripts/combat/rig.tscn","game/scripts/combat/reactions.res","art/combat/reactions.blend",
                    "game/rules/damage27.tres","game/rules/BALANCE27.md","game/tests/damage27.gd",
                    "preview/v27/PortShift-V2.7.mp4","preview/v27/report.jpg","preview/v27/zones.jpg"} <= paths
            assert sum(p.startswith("game/audio/combat/") and p.endswith(".wav") for p in paths)==38
            assert {"game/project.godot", "game/scripts/room.gd", "game/scripts/squad.gd", "PROGRESS.md",
                    "tools/hd/animation.py", "game/rules/defaults.tres", "game/scripts/modes/elimination.gd",
                    "game/scripts/systems/spectator.gd", "game/tests/matrix24.gd", "tests/network24.py", "TEST_REPORT.md"}.issubset(paths)
            assert {"game/ui/fonts/OFL.txt","game/ui/fonts/NotoSansSC.ttf","preview/v26/index.html","game/tests/layout26.gd"} <= paths
            assert sum(p.startswith('game/ui/icons/') and p.endswith('.svg') for p in paths)>=40
            for name in "home modes maps join lobby inventory heroes team buy score spectate result profile settings loading".split():
                raw=bundle.read(f"preview/v26/{name}.jpg")
                assert struct.unpack_from(">HH",raw,raw.index(b"\xff\xc0")+5)==(1080,1920),name
            for i in range(24):
                assert struct.unpack_from(">II",bundle.read(f"game/icons/{i:02}.png"),16)==(1200,640)
            print('V2.6 primary screenshots, icons, fonts and comparison site verified')
            assert all(f"game/navigation/zone{i}.res" in paths for i in range(5))
            assert all(f"game/rules/zone{i}.tres" in paths for i in range(5))
            for name in "create rules lobby team classic personal domination flags rotation spectate chase score round result profile buy".split():
                assert f"preview/v24/{name}_1920x1080.png" in paths
            assert {'tools/maps25/forge.py','art/maps25/sources.json','preview/v25/index.html','game/tests/sites24.gd'}<=paths
            for i, district in enumerate(['harbor','dunes','polar','pier','neon']):
                assert f'art/maps25/{district}.blend' in paths
                assert f'game/assets/{district}_world.json' in paths
                assert f'game/terrain/{district}_light.png' in paths
                for key in 'top wide vista fps0 fps1 fps2 fps3 fps4 detail0 detail1 detail2 inside0 inside1 low quality before old'.split():
                    frame=f'preview/v25/{i}-{key}.jpg'
                    raw=bundle.read(frame)
                    marker=raw.find(b'\xff\xc0')
                    if marker<0:marker=raw.find(b'\xff\xc2')
                    assert marker>=0 and struct.unpack_from('>HH',raw,marker+5)==(1080,1920),frame
                assert bundle.read(f'preview/v25/{i}-low.jpg')!=bundle.read(f'preview/v25/{i}-quality.jpg')
            print("Verified 85 1920x1080 screenshots and comparison inputs")
            assert sum(p.endswith('_orm.png') and p.startswith('game/terrain/') for p in paths)==14
            print("Blender", sum(p.endswith(".blend") for p in paths), "PNG shots",
                  sum(p.startswith("preview/v24/") and p.endswith(".png") for p in paths))
        for name in paths:
            with bundle.open(name) as zipped, (base / name).open("rb") as original:
                assert digest(zipped) == digest(original), name
        print("CRC and SHA256 all entries identical", kind, len(paths), path.stat().st_size)

verify("Win64", dist)
if "--source" in sys.argv:
    verify("Source", root)
