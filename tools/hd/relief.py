"""Blender Cycles selected-to-active rubber relief bake. One reusable non-colour trim."""
from pathlib import Path
import bpy,math
import numpy as np
root=Path(__file__).resolve().parents[2]
dest=root/'art/hd/textures'
dest.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.samples=8
scene.render.bake.margin=4
scene.render.bake.cage_extrusion=.022
scene.render.bake.use_selected_to_active=True
scene.render.bake.normal_space='TANGENT'
bpy.ops.mesh.primitive_plane_add(size=1)
target=bpy.context.object
target.name='Rubber_Low'
mat=bpy.data.materials.new('Bake_target')
mat.use_nodes=True
target.data.materials.append(mat)
node=mat.node_tree.nodes.new('ShaderNodeTexImage')
mat.node_tree.nodes.active=node
mesh=bpy.data.meshes.new('Rubber_High')
n=384
verts=[]
faces=[]
for y in range(n+1):
    for x in range(n+1):
        u=x/n;v=y/n
        def arch(value):
            return (.5+.5*math.cos(value*math.tau))**.44
        stripe=arch((v+.32*abs(u-.5))*19)
        t=min(1,min(u,1-u,v,1-v)*14)
        h=.002+.0055*stripe*t+.0023*math.exp(-((min(u,1-u,v,1-v)-.058)/.016)**2)
        verts.append((u-.5,v-.5,h))
        if x and y:
            i=y*(n+1)+x
            faces.append((i-n-2,i-n-1,i,i-1))
mesh.from_pydata(verts,[],faces)
mesh.update()
mesh.polygons.foreach_set('use_smooth',[True]*len(faces))
high=bpy.data.objects.new('Tread_294912_tri',mesh)
bpy.context.collection.objects.link(high)
high.select_set(True)
target.select_set(True)
bpy.context.view_layer.objects.active=target
data={}
for t in ['NORMAL','AO']:
    im=bpy.data.images.new('Relief_'+t,width=512,height=512,float_buffer=True)
    im.colorspace_settings.name='Non-Color'
    node.image=im
    bpy.ops.object.bake(type=t)
    pixels=np.empty(len(im.pixels),dtype='f')
    im.pixels.foreach_get(pixels)
    block=pixels.reshape(512,512,4)[::-1,:,:3]
    print(t,block.min(),block.max(),block.std(),flush=True)
    data[t]=np.round(255*np.clip(block,0,1)).astype('uint8')
    im.filepath_raw=str(dest/('rubber_'+t+'.png'))
    im.file_format='PNG'
    im.save()
    im.use_fake_user=True
np.savez_compressed(dest/'relief.npz',**data)
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'relief.blend'),compress=True)
