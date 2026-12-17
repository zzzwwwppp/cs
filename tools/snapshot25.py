"""Write a cumulative delta over the local verified 2.4 source package."""
from pathlib import Path
import sys, zipfile, zlib
root=Path(__file__).resolve().parents[1]
store=root/'.work/versions/v25'
with zipfile.ZipFile(store/'PortShift-V2.4-Source.zip') as base:
    locked=0
    original={f.filename:f.CRC for f in base.infolist()}
    for path, expected in original.items():
        if path.startswith(('game/assets/hd/','game/assets/kit/','game/icons/','art/hd/','game/gear/','tools/hd/')):
            assert zlib.crc32((root/path).read_bytes())==expected,path
            locked+=1
    with zipfile.ZipFile(store/('stage-'+sys.argv[1]+'.zip'),'w',zipfile.ZIP_DEFLATED) as out:
        for folder in ['tools','game','art/maps25','preview/v25','tests','.']:
            for p in ((root/folder).rglob('*') if folder!='.' else list(root.glob('*.md'))+[root/'PLAY.txt']):
                if not p.is_file() or {'.godot','__pycache__'}.intersection(p.parts):continue
                path=p.relative_to(root).as_posix()
                if path not in original or zlib.crc32(p.read_bytes())!=original[path]:
                    out.write(p,path)
    with zipfile.ZipFile(out.filename) as check:
        assert check.testzip() is None
        print(locked,'protected files intact,',len(check.namelist()),'updates',out.filename)
