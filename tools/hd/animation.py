"""Transfer the shared Godot rest-relative poses to editable Blender Actions."""
import bpy,json
from pathlib import Path
art=Path(__file__).resolve().parents[2]/'art/hd'
dest=art/'animations'
bpy.ops.wm.open_mainfile(filepath=str(art/'characters/deep.blend'),load_ui=False,use_scripts=False)
bpy.context.preferences.filepaths.save_version=0
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
rig.animation_data_create()
scene=bpy.context.scene
scene.render.fps=30
clips=json.loads((dest/'motions.json').read_text())
for name,frames in clips.items():
    anim=bpy.data.actions.new(name)
    anim.use_fake_user=True
    rig.animation_data.action=anim
    channels={k for f in frames for k in f if not any(k.startswith(d) for d in ('Index','Middle','Ring','Little','Thumb'))}
    for j,frame in enumerate(frames):
        for k in channels:
            bone=rig.pose.bones[k]
            values=frame.get(k,[0,0,0,1,0,0,0])
            bone.rotation_mode='QUATERNION'
            bone.rotation_quaternion=values[3:]
            bone.keyframe_insert(data_path='rotation_quaternion',frame=j+1,group=k)
            if k=='Hips':
                bone.location=values[:3]
                bone.keyframe_insert(data_path='location',frame=j+1,group=k)
    print('ACTION',name,len(frames),len(channels))
rig.animation_data.action=bpy.data.actions['walk']
scene.frame_end=len(clips['walk'])
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'humanoid.blend'),compress=True)
