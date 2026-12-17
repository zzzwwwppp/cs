"""Port Shift 2.5 map-only generator. Godot metres, Y up. Never exports character assets."""
from pathlib import Path
import sys,math,random,json
from collections import defaultdict
here=Path(__file__).resolve().parent
sys.path[:0]=[str(here),str(here.parent)]
import shapes as sh
from shapes import *
from materials import items,folder,save as save_pixels
import numpy as np
import bpy,bmesh
from mathutils import Vector
from math import sin,cos,pi
names=['harbor','dunes','polar','pier','neon']
level=names.index(sys.argv[sys.argv.index('--')+1])
name=names[level]
# Multiplication of measured pigment and authored paint; these slots remain separate in glTF.
slots={'Road':(0,6),'Slab':(1,6),'Cement':(2,4),'Wood':(3,2.6),'Wear':(4,3),'Tread':(5,1.8),'Clad':(6,3.2),'Blind':(7,2.9),'Stone':(8,4.5),'Plaster':(9,3.6),'Paver':(10,3.5),'Snow':(11,5),'Tile':(12,2.6),'Brick':(13,3.4),'Paint':(2,2),'Rubber':(0,2),'Pane':(2,2),'Lamp':(2,1),'Ocean':(11,9),'Leaf':(9,1),'Ice':(11,3),'Cloth':(9,1.6),'Glass':(11,2),'Mark':(2,1),'Steel':(4,4)}
groups=defaultdict(lambda:[[],[],[],[]])
details={'doors':[],'lamps':[],'labels':[],'fans':[],'bolts':[],'flags':[],'motors':[],'wires':[],'areas':[]}
rng=random.Random(124+level)
D=(-1,1)
origbox=sh.box
rawpipe=sh.pipe
hint=''
model='Base'
override=''
def finishpart(label,*a,**kw):
    global model
    model=label
def infer(c,p,s):
    x,y,z=p
    a,b,d=s
    if level==3 and a>200:return 'Ocean'
    if a>3 and d>2 and abs(y+b/2)<.006:
        return ['Road','Paver','Snow','Slab','Road'][level]
    if level==2 and c=='40fff6' and abs(y-5.13)<.02:return 'Glass'
    if level==1 and c in ['548041','88ad4e','458359']:return 'Leaf'
    if c in ['40fff6','55ffe3','f4ffff','fc58b8','f854ba','ff85ad','ab82ff','ff77c5','bd65fc'] and (y>1.8 or level==4):return 'Lamp'
    if c in ['295678','73b5c8','5ba6be','27395b','b7dce2']:return 'Pane'
    if y<.05 and y>-.1 and b<.075:return 'Mark'
    if level==1:
        if c in ['815647','795540','886040','724938','b16539','965237','6d402f']:return 'Wood'
        if c in ['ecc597','ffdfaa','efd09b','dda779','f0bc80','c98860','dca775']:return 'Plaster' if b>2 else 'Stone'
        if c in ['b77853','aa6443'] or y<0:return 'Stone'
        if c in [ivory,teal,red] and y>2.5:return 'Cloth'
    if level==2 and (c=='d9eaf5' or (a>4 and b<.34 and y>4.75) or max(abs(x),abs(z))>31):return 'Snow'
    if c in ['b9733e','df994e','f5b768','ffca79','ffbf69','af8059','c39061','c79567','ba8451','8852a6']:return 'Wood'
    if c in ['dfded2','e2dfcf','88a6b7','9bb9bf','485472','64728d'] or (level==4 and y<0):return 'Cement'
    if c in ['e9e4d8','f8efda','cedfe2','829aaa'] or (level==0 and b>3 and d<.7):return 'Clad'
    if level==0 and b<.39 and a>9 and abs(z)>27.6:return 'Blind'
    if level==4 and b>6 and min(a,d)>4:return 'Brick'
    if b<.28 and a>1.8 and d>1.7:return 'Tread'
    if c in [navy,ink,'14223c','2b4356']:return 'Steel'
    return 'Paint'
def painted(c,k):
    if k=='Snow':return 'e5effa'
    if k in ('Road','Slab','Paver'):return 'edede9'
    if k=='Wood':return 'ffdeb9' if c in ['df994e','b9733e','815647','886040'] else 'fff8e2'
    if k=='Clad':return 'dededa' if c in ['e9e4d8','f8efda','cedfe2'] else c
    if k=='Pane':return '436073'
    if k=='Plaster':return 'ffe6c2'
    if k=='Stone':return 'edd1a5'
    return c
def mesh(vs,fs,c):
    vs=list(vs)
    if not vs:return
    c,k=(c.split(':') if ':' in c else (c,override or hint))
    a=vs[0]
    k=k or infer(c,a,(0,0,0))
    if abs(a[0])>25 or abs(a[2])>31:
        bucket='Horizon'
    elif k in ('Road','Slab','Ocean','Paver','Ice') or (k=='Snow' and a[1]<=0):bucket='Ground'
    elif k in ('Glass','Leaf','Cloth'):bucket='Flexible'
    elif model in ['Fittings','Workshop','Cabin','Retail','Market','Science','Carriage']:bucket=model
    else:bucket='West' if a[0]<-8 else ('East' if a[0]>8 else 'Spine')
    if bucket=='Horizon' and k not in ['Lamp','Pane','Snow','Plaster','Ocean','Brick']:k='Paint'
    if k=='Ocean':bucket='Water'
    verts,faces,cols,mats=groups[bucket]
    n=len(verts)
    verts.extend(point(v) for v in vs)
    used=set()
    for face in fs:
        key=tuple(sorted(face))
        if key in used:
            faces.append(tuple(range(len(verts),len(verts)+len(face))))
            verts.extend(point(vs[j]) for j in face)
            cols.extend([painted(c,k)]*len(face))
        else:faces.append(tuple(n+j for j in face))
        used.add(key)
    mats.extend([k]*len(fs))
    cols.extend([painted(c,k)]*len(vs))
def box(p,s,c,solid=False,ang=0,axis='Y'):
    global hint
    if min(s)<=0:return
    hint=infer(c,p,s)
    origbox(p,s,c,solid,ang,axis)
    hint=''
def pipe(p,r,h,c,n=16,axis='Y',end=None):
    rawpipe(p,r,h,c,min(40,max(n,round(r*38))) if r>.15 else max(n,10),axis,end)
def beam(p,q,r,c,n=10):
    v=Vector(q)-Vector(p)
    u=v.orthogonal().normalized()*r
    w=v.normalized().cross(u)
    vs=[Vector(t)+u*cos(i*2*pi/n)+w*sin(i*2*pi/n) for t in [p,q] for i in range(n)]
    fs=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    mesh(vs,fs,c)
def wheel(x,y,z,r,w,c,axis='X',n=28):
    rings=[(.59,-.48),(.87,-.5),(.985,-.34),(1,.28),(.93,.48),(.71,.5),(.57,.4),(.57,-.43)]
    pts=[]
    for a,b in rings:
        for i in range(n):
            u,v=r*a*cos(i*2*pi/n),r*a*sin(i*2*pi/n)
            pts.append((x+w*b,y+u,z+v) if axis=='X' else (x+u,y+v,z+w*b))
    fs=[]
    for j in range(len(rings)):
        k=(j+1)%len(rings)
        for i in range(n):
            v=(i+1)%n
            fs.append((j*n+i,j*n+v,k*n+v,k*n+i))
    mesh(pts,fs,c)
def solid(x,y,z,w,h,d,c):box((x,y,z),(w,h,d),c,True)
def lamp(x,y,z,color='ffe2ad',power=2.3,radius=7):
    details['lamps'].append([x,y,z,color,power,radius])
def label(x,y,z,text,size=.007,angle=0,tint='f9ede1',glow=False):
    details['labels'].append([x,y,z,text,size,angle,tint,glow])
def stud(x,y,z):
    details['bolts'].append([x,y,z])
def panel(x,y,z,w,h,d,s='dae2dd'):
    # Painted panel with rolled corners cut from a continuous eight-sided profile.
    r=min(.09,w*.15,h*.18)
    q=[(-w/2+r,-h/2),(w/2-r,-h/2),(w/2,-h/2+r),(w/2,h/2-r),(w/2-r,h/2),(-w/2+r,h/2),(-w/2,h/2-r),(-w/2,-h/2+r)]
    mesh([(x+a,y+b,z+t*d*.5) for t in D for a,b in q],[tuple(reversed(range(8))),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],s)
def crate(x,z,w=1.7,y=0):
    if level==1 and x==15:x,z=18.9,4.3*(1 if z>0 else -1)
    sh.crate(x,z,w,y)
    for d in D:
        for s in D:
            for t in D:stud(x+s*w*.43,y+w*(.5+t*.42),z+d*w*.523)
        box((x-.18*w*d,y+w*.65,z+w*.507*d),(.23*w,.16*w,.012),'e6dec3:Mark')
        for v in range(8):
            box((x-.23*w*d+v*w*.012,y+w*.64,z+w*.515*d),(.006*w,.07*w,.007),'272625:Mark')
        for i in D:box((x+w*i*.33,y+w*.5,z+w*.52*d),(.033,w,.012),'6b7471:Steel')
def cargo(x,z,color,shade,y=0):
    global override
    override='Paint'
    sh.cargo(x,z,color,shade,y)
    override=''
    for d in D:
        for off in [-.84,-.41,.41,.84]:
            for h in [.29,.85,2.42]:box((x+3.39*d,y+h,z+off),(.094,.12,.14),'b4bab9:Steel')
            beam((x+d*3.43,y+.85,z+off),(x+d*3.43,y+.84,z+off+.27),.027,'bfc2ae:Steel')
        label(x+d*.29,y+1.59,z+d*1.425,'PORTLINE',.00445,0 if d>0 else 180)
        label(x+d*2.09,y+.5,z+d*1.424,'PSU   04'+str(int(abs(x*10)))+'7',.002,0 if d>0 else 180)
        for j in range(4):
            box((x+d*2.32,y+.25+j*.043,z+d*1.4),(.43-.057*j,.022,.027),ivory)
            stud(x+d*2.91,y+.11,z+d*1.41)
def cable(a,b,y=.8):
    details['wires'].append([*a,*b,y])
def door(x,y,z,w=2.1,h=2.75,glass=False):
    details['doors'].append([x,y,z,w,h,glass])
def entry(x,y,z,w=5.5,h=3.5,c='c0c3c4:Clad'):
    for d in D:solid(x+d*(w+2.1)/4,y+h/2,z,(w-2.1)/2,h,.2,c)
    solid(x,y+(h+2.65)/2,z,2.1,h-2.65,.2,c)
    door(x,y,z,2.1,2.65)
    for d in D:
        box((x+1.12*d,y+1.34,z),(.14,2.68,.32),navy)
        box((x+1.12*d,y+.57,z),(.16,1.08,.34),gold)
    box((x,y+2.7,z),(2.36,.16,.34),navy)
    box((x,y+2.84,z),(.94,.083,.29),'7bffda:Lamp')
def console(x,y,z,d=1):
    box((x,y+.41,z),(1.85,.81,.63),'596574:Steel')
    panel(x,y+.84,z,2,.095,.74,gray)
    for j in D:
        pipe((x+.44*j,y+1,z),.052,.38,navy)
        panel(x+.44*j,y+1.37,z,.87,.57,.12,ink)
        panel(x+.44*j,y+1.37,z+.067*d,.79,.49,.025,'184161:Lamp')
        for i in range(4):box((x+.44*j-.13,y+1.22+i*.076,z+.09*d),(.35+rng.random()*.17,.023,.018),'3fcada:Lamp')
sh.mesh=mesh
sh.box=box
sh.pipe=pipe
sh.part=finishpart
part=finishpart
import scenery
def material(k):
    mat=bpy.data.materials.new('PS25_'+k)
    mat.use_nodes=True
    tree=mat.node_tree
    bs=tree.nodes.get('Principled BSDF')
    def node(kind,x,y):
        n=tree.nodes.new('ShaderNode'+kind);n.location=x,y
        return n
    def img(post,y):
        n=node('TexImage',-850,y)
        im=bpy.data.images.load(str(folder/(items[slots[k][0]]+post)),check_existing=True)
        if 'base' not in post:im.colorspace_settings.name='Non-Color'
        n.image=im
        return n.outputs[0]
    def link(a,b):tree.links.new(a,b)
    vc=node('VertexColor',-570,600)
    vc.layer_name='Color'
    mix=node('MixRGB',-290,320)
    mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=.65 if k in ['Paint','Steel','Clad'] else .91
    link(vc.outputs[0],mix.inputs[1])
    link(img('_base.jpg',350),mix.inputs[2])
    link(mix.outputs[0],bs.inputs['Base Color'])
    sep=node('SeparateColor',-390,-60)
    link(img('_orm.png',-30),sep.inputs[0])
    for i,key in [(1,'Roughness'),(2,'Metallic')]:link(sep.outputs[i],bs.inputs[key])
    bump=node('NormalMap',-390,-380)
    link(img('_normal.jpg',-390),bump.inputs['Color'])
    link(bump.outputs[0],bs.inputs['Normal'])
    if k=='Lamp':
        link(vc.outputs[0],bs.inputs['Emission Color'])
        bs.inputs['Emission Strength'].default_value=2
    return mat
def emit():
    library={}
    for key,(vv,ff,cc,mm) in groups.items():
        data=bpy.data.meshes.new(key)
        data.from_pydata(vv,[],ff)
        codes=sorted(set(mm))
        for m in codes:
            if m not in library:library[m]=material(m)
            data.materials.append(library[m])
        mi=np.array([codes.index(k) for k in mm],dtype=np.int32)
        data.polygons.foreach_set('material_index',mi)
        attrs=data.color_attributes.new('Color','BYTE_COLOR','POINT')
        palette={c:np.array([int(c[i:i+2],16)/255 for i in (0,2,4)]+[1.]) for c in set(cc)}
        pigments=np.array([palette[c] for c in cc],'f')
        # Micro-occlusion at the foot of walls and across recesses.
        xyz=np.array(vv,dtype='f')
        pigments[:,:3]*=(.78+.22*np.clip(xyz[:,2:3]/1.7,0,1))
        if key in ['Ground','Water']:pigments[:,:3]=.98
        attrs.data.foreach_set('color_srgb',pigments.ravel())
        data.update()
        if data.validate():print('repaired invalid faces',key)
        uv=data.uv_layers.new(name='Metric')
        mapping=[]
        for face,m in zip(data.polygons,mm):
            nx,ny,nz=face.normal
            if abs(nz)>max(abs(nx),abs(ny)):
                u,v,sign=0,1,(1 if nz>0 else -1)
            elif abs(nx)>abs(ny):u,v,sign=1,2,(1 if nx>0 else -1)
            else:u,v,sign=0,2,(-1 if ny>0 else 1)
            scale=slots[m][1]
            for j in face.vertices:
                a=vv[j]
                mapping.extend([a[u]*sign/scale,a[v]/scale])
        uv.data.foreach_set('uv',np.array(mapping,'f'))
        ob=bpy.data.objects.new('District_'+key,data)
        bpy.context.collection.objects.link(ob)
        if key in ['Workshop','Cabin','Carriage','Retail','Science']:
            mod=ob.modifiers.new('Edge rolling','BEVEL')
            mod.width=.012
            mod.segments=1
            mod.use_clamp_overlap=False
            mod.limit_method='ANGLE'
            mod.angle_limit=.93
            mod.harden_normals=True
        print(key,len(vv),len(ff),codes)
    bpy.context.view_layer.update()
    # Save links relative to the artwork folder so the ZIP is movable.
    blend=root/'art/maps25'/(name+'.blend')
    for img in bpy.data.images:
        if img.source=='FILE' and img.filepath:
            img.filepath='//../../game/terrain/'+Path(img.filepath).name
    bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True,relative_remap=False)
    for ob in bpy.context.scene.objects:
        tri=ob.modifiers.new('Export triangles','TRIANGULATE')
        tri.min_vertices=4
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_apply=True,export_yup=True,export_animations=False,export_cameras=False,export_image_format='NONE',export_vertex_color='ACTIVE',export_texcoords=True,export_normals=True,export_tangents=True)
    print("EXPORTED",name,len(physical),len(library))
def build():
    from districts25 import construct
    construct(name)
    if name=='harbor':
        from logistics import yard
        yard()
    else:
        from landmarks import enrich
        enrich(name)
    physical[:]=[b for b in physical if abs(b[0])-b[3]*.5<22.6 and abs(b[2])-b[5]*.5<28.6]
    (out/(('arena' if level==0 else name)+'.json')).write_text(json.dumps(physical,separators=(',',':')))
    (out/(name+'_world.json')).write_text(json.dumps(details,separators=(',',':'),ensure_ascii=False),'utf8')
    from lighting import bake
    bake(level,name,physical,details)
    emit()
if __name__=='__main__':
    sys.modules['forge']=sys.modules[__name__]
    build()
