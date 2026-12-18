import zipfile
from pathlib import Path
import os
os.chdir(Path(__file__).resolve().parent.parent)
dst=Path('build/PortShift-V2.8-Source.zip')
dst.parent.mkdir(exist_ok=True)
paths=[Path(p) for p in ['README.md','PLAY.txt','.gitignore','GALLERY.md','CHANGELOG.md','TEST_REPORT.md','PROGRESS.md','ART_LICENSES.md'] if Path(p).exists()]
for folder in ['game','tools','art','preview','tests']:
    paths.extend(p for p in Path(folder).rglob('*') if p.is_file() and '.godot' not in p.parts and '__pycache__' not in p.parts)
with zipfile.ZipFile(dst,'w',zipfile.ZIP_DEFLATED) as z:
    for p in paths:z.write(p)
print(dst,len(paths),zipfile.ZipFile(dst).testzip())
