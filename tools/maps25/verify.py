"""Run with Blender in background after exporting all five districts."""
import bpy
from pathlib import Path
import json,struct
root=Path(__file__).resolve().parents[2]
for name in ['harbor','dunes','polar','pier','neon']:
    bpy.ops.wm.open_mainfile(filepath=str(root/'art/maps25'/(name+'.blend')))
    textures=set()
    for mat in bpy.data.materials:
        if not mat.name.startswith('PS25_'):continue
        maps=[n.image for n in mat.node_tree.nodes if n.type=='TEX_IMAGE']
        assert len(maps)>=3,mat.name
        for im in maps:
            target=Path(bpy.path.abspath(im.filepath)).resolve()
            assert target.is_file() and target.parent==root/'game/terrain',target
            textures.add(target)
    assert len(textures)>=12
    for ob in bpy.context.scene.objects:
        if ob.type=='MESH':assert ob.data.uv_layers.active and ob.data.materials,ob.name
    data=(root/'game/assets'/(name+'.glb')).read_bytes()
    doc=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    primitives=[p for m in doc['meshes'] for p in m['primitives']]
    for p in primitives:
        assert {'POSITION','NORMAL','TEXCOORD_0','COLOR_0','TANGENT'}<=p['attributes'].keys()
        assert doc['materials'][p['material']]['name'].startswith('PS25_')
    print('VERIFIED',name,len(primitives),'surfaces',len(textures),'linked textures',flush=True)
