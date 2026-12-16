"""Validate source mesh bindings and skin weights by reopening the real .blend files."""
from pathlib import Path
import bpy
root=Path(__file__).resolve().parents[2]
art=root/'art/hd'
for folder in ['characters','arms','equipment','animations']:
    for path in sorted((art/folder).glob('*.blend')):
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
        mesh=next(o for o in bpy.context.scene.objects if o.type=='MESH')
        assert mesh.data.uv_layers.active is not None,path
        tex=[n.image for n in mesh.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE']
        assert len(tex)==3
        for t in tex:
            assert Path(bpy.path.abspath(t.filepath)).is_file(),t.filepath
            assert tuple(t.size)==(2048,2048)
        if folder!='equipment':
            assert mesh.parent.type=='ARMATURE'
            assert all(abs(sum(g.weight for g in v.groups)-1)<.0001 for v in mesh.data.vertices)
            assert len(mesh.parent.data.bones)==(35 if folder=='arms' else 47)
        if folder=='animations':
            assert len(bpy.data.actions)==16
        print('VERIFIED',path.stem,flush=True)
