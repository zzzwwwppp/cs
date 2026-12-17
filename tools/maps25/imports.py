"""Set Godot's portable texture import presets. Preserve existing generated UIDs."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[2]
for path in (root/'game/terrain').glob('*.import'):
    text=path.read_text(encoding='utf-8')
    if '.hdr.' not in path.name:
        for k,v in {'compress/mode':'2','compress/normal_map':'1' if '_normal.' in path.name else '0','mipmaps/generate':'true','detect_3d/compress_to':'0'}.items():
            text=re.sub('^'+k+'=.*',k+'='+v,text,flags=re.M)
        path.write_text(text,encoding='utf-8')
