"""Collect the actual Blender edit and UV editor screens from an open source project."""
import bpy, traceback
from pathlib import Path
out=Path(__file__).resolve().parents[2]/'preview/hd'
out.mkdir(exist_ok=True,parents=True)
state=0
def inspect():
    global state
    try:
        win=bpy.context.window_manager.windows[0]
        area=max(win.screen.areas,key=lambda a:a.width*a.height)
        region=next(r for r in area.regions if r.type=='WINDOW')
        with bpy.context.temp_override(window=win,area=area,region=region):
            if state==0:
                bpy.ops.object.select_all(action='DESELECT')
                obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
                bpy.context.view_layer.objects.active=obj
                obj.select_set(True)
                for o in bpy.context.scene.objects:
                    if o.type=='ARMATURE':o.hide_set(True)
                bpy.ops.object.mode_set(mode='EDIT')
                bpy.ops.mesh.select_all(action='DESELECT')
                area.spaces.active.overlay.show_stats=True
                area.spaces.active.overlay.show_floor=False
                area.spaces.active.shading.color_type='SINGLE'
                area.spaces.active.shading.single_color=(.42,.59,.72)
                area.spaces.active.region_3d.view_perspective='ORTHO'
                bpy.ops.view3d.view_axis(type='FRONT')
                bpy.ops.view3d.view_all(center=False)
                bpy.ops.view3d.view_orbit(type='ORBITLEFT',angle=.48)
            elif state==1:
                bpy.ops.screen.screenshot(filepath=str(out/'blender_mesh.png'))
                bpy.ops.mesh.select_all(action='SELECT')
                area.type='IMAGE_EDITOR'
                area.ui_type='UV'
                area.spaces.active.image=bpy.data.images.get('deep_base.png')
            elif state==2:
                bpy.ops.uv.select_all(action='DESELECT')
                bpy.ops.image.view_all(fit_view=True)
            elif state==3:
                bpy.ops.screen.screenshot(filepath=str(out/'blender_uv.png'))
                print('SCREENS_OK',flush=True)
                bpy.ops.wm.quit_blender()
                return None
        state+=1
        return 1.35
    except Exception:
        traceback.print_exc()
        bpy.ops.wm.quit_blender()
        return None
bpy.app.timers.register(inspect,first_interval=2.)
