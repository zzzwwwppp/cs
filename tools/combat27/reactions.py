"""Create additive, in-place shock poses and a quaternion exchange file."""
import bpy
import json
from math import radians
from mathutils import Euler
from pathlib import Path

root = Path(__file__).resolve().parents[2] / "art"
dest = root / "combat"
dest.mkdir(exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(root / "hd/characters/deep.blend"),
                         load_ui=False, use_scripts=False)
bpy.context.preferences.filepaths.save_version = 0
rig = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
rig.animation_data_create()
scene = bpy.context.scene
scene.render.fps = 60
scene.frame_start, scene.frame_end = 1, 19
poses = {
    "body":{"Chest":(-7, 1, 0), "Spine":(-3, 0, 0), "Head":(5, 0, 0)},
    "visor":{"Neck":(-7, 3, 3), "Head":(-10, -5, -1), "Chest":(-3, 0, 1)},
    "guard":{"Chest":(-4, 0, -2), "UpperArmL":(0, 4, 3), "UpperArmR":(0, -4, -3)},
    "head":{"Head":(-12, 5, 6), "Neck":(-6, -2, 2), "Spine":(-4, 0, 0)}}
for suffix, sign in (("L", 1), ("R", -1)):
    poses["side"+suffix] = {"Chest":(-4, sign*8, sign*5), "Spine":(-2, 0, sign*3)}
    poses["arm"+suffix] = {"UpperArm"+suffix:(6, sign*7, sign*5),
                           "Forearm"+suffix:(-6, 0, sign*5), "Chest":(-3, sign*4, 0)}
    poses["leg"+suffix] = {"Thigh"+suffix:(-5, 0, sign*3), "Shin"+suffix:(8, 0, 0),
                           "Spine":(4, sign*2, sign*4)}
clips = {}
for key, pose in poses.items():
    action = bpy.data.actions.new("PS27_"+key)
    action.use_fake_user = True
    rig.animation_data.action = action
    tracks = clips[key] = {}
    for bone_id, angles in pose.items():
        bone = rig.pose.bones[bone_id]
        bone.rotation_mode = "QUATERNION"
        curve = tracks[bone_id] = []
        for frame, weight in [(1, 0), (3, .79), (5, 1), (9, .45), (14, -.10), (19, 0)]:
            bone.rotation_quaternion = Euler([radians(a*weight) for a in angles]).to_quaternion()
            bone.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=bone_id)
            curve.append([(frame-1)/60, *bone.rotation_quaternion])
    rig.animation_data.action = None
rig.animation_data.action = bpy.data.actions["PS27_body"]
scene.frame_set(5)
(dest / "reactions.json").write_text(json.dumps(clips, indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(dest/"reactions.blend"), compress=True)
print("PS27 ACTIONS", len(clips))
