"""Port Shift. Distances in metres, +Y up, -Z forward. Run with Blender -b -P."""
import bpy, math, random, json
from mathutils import Vector, Matrix
from pathlib import Path
from math import sin,cos,pi
root=Path(__file__).resolve().parent.parent
out=root/'game'/'assets'
out.mkdir(exist_ok=True,parents=True)
(root/'art').mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
random.seed(48)
mat=bpy.data.materials.new("Enamel")
mat.use_fake_user=True
mat.use_nodes=True
nt=mat.node_tree
vc=nt.nodes.new("ShaderNodeVertexColor")
vc.layer_name='Color'
bs=nt.nodes.get("Principled BSDF")
nt.links.new(vc.outputs['Color'],bs.inputs["Base Color"])
bs.inputs['Roughness'].default_value=.79
ivory='fff3d9'; paper='f4ffff'; navy='243952'; steel='436078'; gray='7691a1'; ink='16293d'
gold='ffb32d'; sun='ffda57'; orange='f56b36'; teal='15979e'; cyan='40fff6'; red='f3484c'; blue='2789ff'
verts=[]; faces=[]; cols=[]; physical=[]
def point(v): return (v[0],-v[2],v[1])
def mesh(vs,fs,c):
    n=len(verts)
    verts.extend(point(v) for v in vs)
    faces.extend([tuple(n+j for j in f) for f in fs])
    cols.extend([c]*len(vs))
def box(p,s,c,solid=False,ang=0,axis='Y'):
    x,y,z=p
    a,b,d=[k/2 for k in s]
    pts=[(i*a,j*b,k*d) for j in (-1,1) for k in (-1,1) for i in (-1,1)]
    if ang:
        m=Matrix.Rotation(ang,3,axis)
        pts=[m@Vector(u) for u in pts]
    mesh([(x+i,y+j,z+k) for i,j,k in pts],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],c)
    if solid:
        physical.append([*p,*s,ang if axis=='X' else 0])
def pipe(p,r,h,c,n=12,axis='Y',end=None):
    m=Matrix.Rotation({'Z':pi/2,'X':-pi/2,'Y':0}[axis],3,'X' if axis=='Z' else 'Z')
    vs=[Vector(p)+m@Vector((a*cos(i*2*pi/n),y,a*sin(i*2*pi/n))) for y,a in [(-h/2,r),(h/2,r if end is None else end)] for i in range(n)]
    fs=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)]
    mesh(vs,fs,c)
def line(a,b,w,c):
    start,end=Vector(a),Vector(b)
    mid=(end+start)*.5
    v=(end-start)*.5
    u=v.orthogonal().normalized()*w*.5
    t=u.cross(v.normalized())
    mesh([mid+u*i+v*j+t*k for j in (-1,1) for k in (-1,1) for i in (-1,1)],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],c)
def part(name,origin=(0,0,0),bevel=0):
    data=bpy.data.meshes.new(name)
    pivot=Vector(point(origin))
    data.from_pydata([Vector(v)-pivot for v in verts],[],faces)
    data.materials.append(mat)
    attr=data.color_attributes.new('Color','BYTE_COLOR','POINT')
    palette={c:tuple(int(c[i:i+2],16)/255 for i in (0,2,4))+(1,) for c in set(cols)}
    for i,c in enumerate(cols): attr.data[i].color_srgb=palette[c]
    data.update()
    ob=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(ob)
    ob.location=pivot
    ob.select_set(True)
    if bevel:
        mod=ob.modifiers.new('Chamfer','BEVEL')
        mod.width=bevel
        mod.segments=1
        mod.use_clamp_overlap=False
        mod.harden_normals=True
        ob.modifiers.new('Normals','WEIGHTED_NORMAL')
    verts.clear();faces.clear();cols.clear()
def trim_distant_faces():
    """Export only. Retain the full geometry in the editable Blender file."""
    import bmesh
    for ob in bpy.context.scene.objects:
        if ob.type!='MESH' or ob.modifiers or ob.matrix_world != Matrix.Identity(4):
            continue
        bm=bmesh.new()
        bm.from_mesh(ob.data)
        bm.normal_update()
        dead=[]
        for face in bm.faces:
            n=face.normal
            # Upper bound for the projection of any camera in the arena,
            # including the underground routes, jumps and overview cameras.
            limit=22.75*abs(n.x)+28.75*abs(n.y)+(10.5 if n.z>=0 else -4.5)*n.z
            if min(n.dot(v.co) for v in face.verts)>limit+.05:
                dead.append(face)
        if dead:
            bmesh.ops.delete(bm,geom=dead,context='FACES')
            bm.to_mesh(ob.data)
            ob.data.update()
        bm.free()

def merge_droid_trim():
    # Bake the bevel on the parent before merging the unrounded inlays.
    # The local pivot remains on the original animated mesh.
    for trim in list(bpy.context.scene.objects):
        if not trim.parent or not trim.name.endswith('Trim'):
            continue
        body=trim.parent
        bpy.ops.object.select_all(action='DESELECT')
        bpy.context.view_layer.objects.active=body
        body.select_set(True)
        for mod in list(body.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
        trim.select_set(True)
        bpy.ops.object.join()
    bpy.ops.object.select_all(action='SELECT')

def save(name):
    (root/'art'/name).parent.mkdir(exist_ok=True,parents=True)
    (out/name).parent.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/(name+'.blend')),compress=True)
    if name in ('harbor','dunes','polar','pier','neon'):
        trim_distant_faces()
    elif name in ('coral','azure'):
        merge_droid_trim()
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True,export_animations=False,export_cameras=False)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
# Stencilled gantry signs
letters={'0':['111','101','101','101','111'],'1':['010','110','010','010','111'],'2':['111','001','111','100','111'],'3':['111','001','111','001','111'],'7':['111','001','010','010','010'],'A':['010','101','111','101','101'],'B':['110','101','110','101','110'],'C':['111','100','100','100','111']}
def sign(x,y,z,word,unit,c,side=1,wall=False):
    for i,ch in enumerate(word):
        for j,row in enumerate(letters[ch]):
            for k,b in enumerate(row):
                if b=='1':
                    offset=(i*4+k+1-2*len(word))*unit*side
                    yy=y+(2-j)*unit
                    if wall:box((x,yy,z-offset),(.024,unit*1.005,unit*1.005),c)
                    else:box((x+offset,yy,z),(unit*1.005,unit*1.005,.024),c)
def crate(x,z,w=1.7,y=0):
    box((x,y+w/2,z),(w*.96,w*.98,w*.96),'b9733e',True)
    for d in (-1,1):
        for k in range(-2,3):
            box((x+k*w*.17,y+w/2,z+w*.481*d),(w*.156,w*.84,.024),'df994e')
            box((x+w*.481*d,y+w/2,z+k*w*.17),(.024,w*.84,w*.156),'df994e')
        for i in (-1,1):
            box((x+i*w*.435,y+w/2,z+d*w*.44),(.13*w,w,.13*w),'ffca79')
            box((x,y+w*(.5+.44*i),z+d*w*.44),(w,.12*w,.136*w),'f5b768')
            box((x+d*w*.44,y+w*(.5+.44*i),z),(.136*w,.12*w,w),'f5b768')
            box((x+i*w*.436,y+w*.91,z+d*w*.44),(.15*w,.175*w,.15*w),steel)
        box((x,y+w/2,z+d*w*.504),(w*1.11,.104*w,.04),'ffbf69',False,.78*d,'Z')
        box((x+d*w*.504,y+w/2,z),(.04,.104*w,w*1.11),'ffbf69',False,.78*d,'X')
    for i in (-1,1): box((x+i*w*.3,y+w*.99,z),(.14*w,.03,w),'f5b768')
def cargo(x,z,color,shade,y=0):
    box((x,y+1.35,z),(6.6,2.7,2.64),color,True)
    for d in (-1,1):
        for i in range(-10,11):
            box((x+.296*i,y+1.35,z+1.336*d),(.12,2.46,.065),shade)
        for h in (.085,2.615):
            box((x,y+h,z+d*1.34),(6.75,.17,.12),shade)
            box((x+d*3.31,y+h,z),(.15,.17,2.7),shade)
            for i in (-1,1):
                box((x+i*3.18,y+h,z+d*1.31),(.32,.17,.2),navy)
                box((x+i*2.82,y+h,z+d*1.409),(.24,.095,.02),sun)
        for i in (-1,1):
            box((x+i*3.24,y+1.35,z+d*1.32),(.145,2.45,.16),shade)
            box((x+3.31*d,y+1.35,z+i*.62),(.055,2.25,1.18),shade)
            for off in (-.35,.35):pipe((x+3.37*d,y+1.35,z+i*.62+off),.035,2.27,ivory,6)
        for k in range(3):box((x+(k*.35-1.8)*d,y+1.62,z+1.386*d),(.22,.73,.035),ivory,False,-.38*d,'Z')
        box((x+2.22*d,y+1.98,z+1.39*d),(.84,.34,.04),navy)
        for k in range(6): box((x+(1.96+.08*k)*d,y+1.98,z+1.415*d),(.034,.16,.02),ivory)
    for i in range(-10,11):box((x+i*.29,y+2.70,z),(.11,.035,2.5),shade)
