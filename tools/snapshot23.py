"""Cumulative stage files. Extract on top of the verified 2.2 archive."""
from pathlib import Path
import hashlib,json,zipfile,sys,os
os.chdir(Path(__file__).resolve().parents[1])
base=Path('.work/versions/v23')
hashes=json.loads((base/'protected.json').read_text())
for n,expected in hashes.items():
    assert hashlib.sha256(Path(n).read_bytes()).hexdigest()==expected,n
out=base/('stage-'+sys.argv[1]+'.zip')
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
    for top in ['game','tests','tools','preview/v23']:
        for p in Path(top).rglob('*'):
            if p.is_file() and p.as_posix() not in hashes and not {'.godot','__pycache__'}.intersection(p.parts):
                z.write(p)
    for p in list(Path('.').glob('*.md'))+[Path('PLAY.txt')]:z.write(p)
print(out,len(hashes),'protected files unchanged',zipfile.ZipFile(out).testzip())
