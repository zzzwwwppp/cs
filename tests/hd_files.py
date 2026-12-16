"""Check the deliverable offline. Optional first argument is a path to a 2.1 source backup."""
from pathlib import Path
import json, zipfile, struct, sys
root=Path(__file__).resolve().parents[1]
hd=root/'game/assets/hd'
gallery=root/'preview/hd'
keys=['deep','frost','sand','shade','black','umber']+['p%02d'%i for i in range(15)]
def png(path):
    with path.open('rb') as f:
        head=f.read(24)
        assert head[:8]==b'\x89PNG\r\n\x1a\n',path
        return struct.unpack_from('>II',head,16)
for key in keys:
    for suffix in ['base','normal','orm']:
        path=hd/'textures'/(key+'_'+suffix+'.png')
        assert png(path)==(2048,2048)
        config=Path(str(path)+'.import').read_text('utf-8')
        assert 'mipmaps/generate=true' in config and 'compress/mode=2' in config,path
    assert png(gallery/'textures'/(key+'.png'))==(1200,300)
glbs=list(hd.rglob('*.glb'))
assert len(glbs)==36
for path in glbs:
    raw=path.read_bytes()
    magic,version,length,chunk,kind=struct.unpack_from('<4sIII4s',raw,0)
    assert magic==b'glTF' and version==2 and length==len(raw) and kind==b'JSON'
    info=json.loads(raw[20:20+chunk])
    assert len(info['images'])==3
    for entry in info['images']:assert (path.parent/entry['uri']).is_file()
    surface=info['materials'][0]
    assert surface['occlusionTexture']['index']==surface['pbrMetallicRoughness']['metallicRoughnessTexture']['index']==2
    assert surface['normalTexture']['index']==1
    assert all('TEXCOORD_0' in primitive['attributes'] for mesh in info['meshes'] for primitive in mesh['primitives'])
    if path.stem in keys[:6]:assert len(info['skins'][0]['joints'])==(47 if path.stem in keys[:4] else 35)
    src=root/'art/hd'/path.parent.name/(path.stem.replace('_lite','')+'.blend')
    assert src.is_file()
for i in range(15):
    assert png(root/'game/icons'/('%02d.png'%i))==(900,480)
    for tag in ('play','model'):assert png(gallery/(tag+'%02d.png'%i))==(1920,1080)
for i in range(4):
    for k in range(3):assert png(gallery/('hero%d-%d.png'%(i,k)))==(1920,1080)
for width,height in [(2560,1440),(2520,1080),(1680,1050)]:
    for tag in ['first','lobby','lens']:assert png(gallery/(tag+'%dx%d.png'%(width,height)))==(width,height)
for i in range(48):assert (gallery/'inspect_frames'/('%02d.jpg'%i)).is_file()
print('PASS 36 GLBs, 63 PBR PNGs, 21 image strips, 15 icons, views & inspection')
if len(sys.argv)>1:
    with zipfile.ZipFile(sys.argv[1]) as z:
        checked=0
        for f in z.namelist():
            if f.endswith('/'):continue
            if f.startswith(('game/assets/','game/gear/','game/cards/','art/')) or f in ['tools/model.py','tools/districts.py','tools/shapes.py','tools/scenery.py','tools/kit.py','game/scripts/district.gdshader','game/scripts/match.gd','game/scripts/field.gd','game/scripts/catalog.gd','game/scripts/sound.gd','game/scripts/fx.gd']:
                a=z.read(f);b=(root/f).read_bytes()
                if Path(f).suffix in ['.gd','.py','.gdshader','.tres','.json','.import']:a,b=a.replace(b'\r\n',b'\n'),b.replace(b'\r\n',b'\n')
                assert a==b,f
                checked+=1
        orig=z.read('game/scripts/arena.gd').decode('utf-8').replace('\r','')
        new=(root/'game/scripts/arena.gd').read_text('utf-8')
        assert orig[orig.index('func load_level'):]==new[new.index('func load_level'):]
        assert orig[orig.index('const LEVELS'):orig.index('# The title screen')]==new[new.index('const LEVELS'):new.index('# The title screen')]
        print('PASS 2.1 baseline',checked,'files + map lighting, spawn and loading blocks')
