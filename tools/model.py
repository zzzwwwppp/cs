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
def save(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/(name+'.blend')),compress=True)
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
# Deck and wayfinding
box((0,-.22,0),(45,.44,57),'aebfc6',True)
for x in range(-20,21,4):box((x,.002,0),(.023,.004,56),'879faa')
for z in range(-28,29,4):box((0,.002,z),(44,.004,.022),'879faa')
for d in (-1,1):
    box((d*9,.007,0),(.14,.009,55),ivory)
    for z in range(-26,27,2): box((d*9.32,.007,z),(.16,.01,1.26),sun)
    for z in (-18,-12,12,18):
        for x in (-16,0,16):
            for j in (-1,1):box((x+.35*j,.01,z),(.86,.008,.22),ivory,False,-.54*j*(1 if z<0 else -1))
    box((0,.01,21*d),(43,.01,.2),ivory)
    for i in range(20):box(((i-9.5)*2.12,.01,21.45*d),(1.17,.01,.34),sun,False,.22)
    for i in range(6):box((d*19.9,.01,(i-2.5)*8),(.18,.01,6),gold)
for i in range(36):
    a=i*pi/18
    box((sin(a)*2.7,.014,cos(a)*2.7),(.44,.01,.17),ivory,False,a)
for i in (-1,0,1):box((i*.74,.015,0),(.5,.014,2.0),gold,False,-.33)
part('Deck')
for d in (-1,1):
    accent=red if d>0 else blue
    shade='ba3a52' if d>0 else '2163ab'
    # perimeter and spawn gates
    box((0,3,28.25*d),(45,6,.5),'e2dfcf',True)
    box((0,1,27.98*d),(44,2,.06),shade)
    box((0,6,28*d),(45,.23,.8),steel)
    box((d*22.25,3,0),(.5,6,56),'dfded2',True)
    box((d*22,1,0),(.05,2,56),steel)
    box((d*22,6,0),(.72,.25,56),navy)
    for i in range(-5,6):
        box((22*d,3,i*5),(.34,6,.24),gray)
        box((i*4,3,28*d),(.25,6,.4),gray)
    box((0,4.1,29*d),(17,8.2,2.1),accent)
    for x in (-6,6):
        box((x,3.95,27.78*d),(.5,7.9,.7),steel)
        box((x,1.2,27.64*d),(.54,2.4,.85),gold)
    box((0,2.52,27.85*d),(11.8,5.04,.19),navy)
    for i in range(13): box((0,.2+.38*i,27.75*d),(11.6,.34,.08),steel)
    box((0,5.16,27.55*d),(13,.3,1.5),navy)
    box((0,5.01,26.98*d),(4,.1,.28),paper)
    box((0,8.25,28.65*d),(17.8,.28,3),navy)
    sign(0,6.52,27.9*d,'01' if d>0 else '02',.34,ivory,-d)
    for x in (-9,9):
        for i in range(3):box((x+.52*i*d,3.8,27.87*d),(.28,1.24,.1),accent,False,.33*d,'Z')
    # Midfield and spawn cover
    cargo(-4.95*d,4*d,'f47a39' if d>0 else '207fb5','cb512b' if d>0 else '1a608e')
    cargo(5.65*d,15*d,teal,'12747c')
    crate(-5.6*d,17*d,2)
    crate(-7.62*d,17*d,2)
    crate(-6.82*d,17*d,1.5,2)
    crate(7.86*d,9*d,1.7)
    crate(-7.42*d,-1.7*d,1.45)
    crate(18.7*d,17*d,2)
    crate(16.9*d,17*d,1.5)
    crate(-12.2*d,20*d,1.6)
    crate(12*d,1.8*d,1.55)
    crate(16*d,-2*d,1.85)
    part('CargoRed' if d==1 else 'CargoBlue')
    # Side warehouses
    trim='217681' if d<0 else '4464a2'
    for k in (-1,1):
        for a,b in ((10,13),(19,22)):
            x=d*(a+b)/2
            box((x,3.5,k*11),(b-a,7,.32),'e9e4d8',True)
            box((x,1.15,k*11),(b-a,2.3,.38),trim)
        box((16*d,5.9,11*k),(6,2.2,.32),'e9e4d8',True)
        for x in (10,13,19,22):box((x*d,3.54,11*k),(.24,7.08,.57),navy)
        box((16*d,4.75,11*k),(6.3,.34,.62),gold,True)
        box((16*d,5.96,11.19*k),(4.2,1.84,.12),trim)
        sign(16*d,5.96,11.27*k,'A1' if d<0 else 'B2',.265,paper,k)
        box((10*d,3.6,k*7.5),(.33,7.2,7),'f8efda',True)
        box((10*d,1.1,k*7.5),(.39,2.2,7),trim)
        for i in range(14): box((9.81*d,4.7,k*(4.25+i*.49)),(.11,4.8,.065),'d6d6c7')
        box((9.7*d,4.7,k*7.5),(.18,1.55,5.98),navy)
        for i in range(5):box((9.59*d,4.7,k*(5.24+i*1.13)),(.072,1.29,1.01),'73b5c8')
        box((10*d,3.58,k*4),(.62,7.16,.36),steel)
        box((10*d,1.12,k*4),(.68,2.24,.4),gold)
        for i in range(3):box((10*d,.5+i*.52,k*4),(.69,.16,.415),navy)
        # stairs rise towards the center of the warehouse
        for i in range(12):
            h=.2*(i+1)
            box((19.75*d,h/2,k*(9.8-i*.4)),(3.86,h,.406),steel)
            box((19.75*d,h-.04,k*(9.97-i*.4)),(3.86,.08,.075),gold)
        slope=math.atan(.5)*k
        physical.append([19.75*d,1.12,k*7.6,3.86,.32,5.37,slope])
        box((19.75*d,1.2,k*2.6),(3.86,2.4,5.2),trim,True)
        box((19.75*d,2.33,k*2.6),(3.94,.16,5.23),steel)
        box((17.75*d,2.33,k*2.6),(.1,.16,5.23),gold)
        for i in (1,3,5): box((17.89*d,2.89,k*i),(.11,1,.11),gold)
        for h in (2.86,3.37):box((17.89*d,h,k*3),(.12,.095,4.1),gold,True)
    box((10*d,5.97,0),(.4,2.36,8),trim,True)
    box((10*d,4.8,0),(.68,.27,8.4),navy)
    sign(9.74*d,5.94,0,'A' if d<0 else 'B',.37,ivory,-d,True)
    for j in (-1,1):
        for i in range(3):box((9.75*d,5.9,j*(1.6+.49*i)),(.075,1.25,.27),gold,False,.32*j,'X')
    for x in (12.3,19.7):box((x*d,7.26,0),(5.68,.24,23.5),'cedfe2',True)
    for x in (9.53,22.47):box((x*d,7.24,0),(.3,.46,23.57),trim)
    for i in range(-2,3):
        box((16*d,7,i*5.5),(12.92,.36,.28),navy)
        box((16*d,6.78,i*5.5),(2.82,.1,.25),paper)
    part('WarehouseA' if d<0 else 'WarehouseB')
# Gantry, cable trolley, distant silos and port skyline
for d in (-1,1):
    for z in (6,9):
        box((d*23.8,7.55,z),(1.05,15.1,1.05),orange)
        box((0,14.4,z),(51,1.48,.72),gold)
        for h in (13.61,15.2):box((0,h,z),(51.3,.18,.89),orange)
        for i in range(-11,12):box((2*i,14.39,z),(.19,1.5,.81),'e99422')
        for i in range(-12,13):box((i*2,15.74,z),(.09,1.02,.09),gold)
        box((0,16.21,z),(51,.085,.09),gold)
    for i in range(4):
        x=d*(29+random.uniform(0,6));z=d*(20-i*3.9)
        pipe((x,5.75,z),2.6,11.5,'ede9d9',16)
        pipe((x,12.32,z),2.6,1.64,gray,16,end=.75)
        for h in (8.7,10.5):pipe((x,h,z),2.64,.54,orange,16)
    for i in range(2):
        x=d*(14+i*5);z=d*41
        pipe((x,10.6,z),1.46,21.2,'e4e2cb',12,end=1.01)
        for h in (13,16,19,21):pipe((x,h,z),1.265 if h<=16 else 1.1,1.12,orange,12)
    for i in range(-4,5):
        h=random.uniform(6,13)
        box((i*9,h/2,d*38),(8.9,h,7),'88a6b7')
        box((i*9,h,d*38),(9,.41,7.4),steel)
        box((i*9,h-.93,d*34.45),(7.7,.69,.15),teal)
        box((d*40,h/2,i*9),(7,h,9),'9bb9bf')
box((-6,13,7.5),(5,1.54,4.3),navy)
box((-6,12.3,7.5),(4.5,.52,4),gold)
for x in (-7,-5):
    for z in (7,8):pipe((x,10.83,z),.055,2.96,ink,6)
box((-6,9.38,7.5),(2.7,.6,1.54),gold)
for i in range(5):box((-7+i*.49,9.38,7.5),(.23,.6,1.56),navy,False,-.34,'Z')
for i in range(36):
    a=i*pi/18
    x,z=sin(a)*100,cos(a)*100
    h=random.uniform(19,44)
    pipe((x,h/2-6,z),26,h,'9cc8d6',7,end=random.uniform(3,12))
    if i%2==0:
        for j in range(4):pipe((x+j*6,56+sin(a*9)*12+random.random()*3,z),random.uniform(6,12),3.5,'f8ffff',9,end=5)
part('Harbor')
(out/'arena.json').write_text(json.dumps(physical,separators=(',',':')))
save('harbor')
# Team service droids. Separate pivots for locomotion and look animation.
for paint,tint,name in [(red,'bb2d49','coral'),(blue,'205cc6','azure')]:
    box((0,1.07,0),(.59,.57,.38),paint)
    box((0,.82,0),(.53,.14,.35),navy)
    box((0,1.13,.213),(.45,.48,.22),steel)
    box((0,1.13,.313),(.35,.37,.082),tint)
    box((0,1.13,-.196),(.45,.25,.088),tint)
    part('Shell',bevel=.039)
    for i in (-1,0,1):
        box((i*.087,1.15,-.246),(.044,.14,.02),paper,False,-.32,'Z')
        box((i*.082,1.14,.364),(.044,.15,.03),gold,False,.32,'Z')
    pipe((0,1.37,0),.17,.15,navy)
    part('Badges')
    box((0,1.594,-.025),(.606,.50,.53),paint)
    box((0,1.578,-.19),(.625,.323,.34),ink)
    box((0,1.82,-.085),(.18,.086,.35),ivory)
    for d in (-1,1):
        box((d*.303,1.57,.013),(.116,.27,.22),tint)
        box((d*.337,1.572,.02),(.076,.18,.14),ivory)
        box((d*.113,1.574,-.347),(.085,.124,.066),cyan)
    box((0,1.768,-.253),(.68,.079,.286),paint)
    part('Helmet',(0,1.39,0),.032)
    for d,side in [(-1,'L'),(1,'R')]:
        x=d*.162
        box((x,.491,0),(.241,.57,.272),navy)
        box((x,.34,-.037),(.256,.291,.296),paint)
        box((x,.375,-.18),(.157,.12,.06),ivory)
        box((x,.139,-.065),(.293,.241,.445),ink)
        box((x,.061,-.067),(.296,.119,.45),steel)
        part('Leg'+side,(x,.75,0),.028)
        x=d*.346
        box((x,1.212,-.032),(.239,.266,.336),paint)
        box((x,1.162,-.126),(.194,.219,.414),navy)
        box((x*.88,1.112,-.329),(.232,.228,.223),tint)
        box((x*.75,1.112,-.497),(.199,.193,.232),ink)
        box((x,1.204,-.191),(.251,.071,.117),ivory)
        part('Arm'+side,(x,1.24,0),.03)
    save(name)
for index,(name,paint,light,length) in enumerate([('arc',orange,cyan,.57),('spark',teal,sun,.38),('nova','8450dc','ffda44',.61)]):
    # Stylized energy projectors, local origin at palm
    box((0,0,-length*.45),(.193,.175,length*.82),navy)
    box((0,.017,-length*.55),(.217,.159,length*.51),paint)
    box((0,-.026,-.042),(.17,.158,.201),steel)
    box((0,-.1,-.057),(.108,.225,.109),ink)
    box((0,.073,-.097),(.15,.062,.144),ivory)
    if index==2:
        for d in (-1,1):
            box((d*.115,-.004,-.36),(.075,.188,.365),paint)
            box((d*.12,.016,-.39),(.078,.061,.209),light)
    part('Hull',bevel=.019)
    for z,r,h,c in [(-length*.86,.114,.10,ink),(-length*.93,.105,.04,light),(-length,.106,.052,steel),(-length-.03,.075,.02,light)]:
        pipe((0,.01,z),r,h,c,10,'Z')
    box((0,.028,.061),(.13,.079,.016),ink)
    for i in range(4):box(((i-1.5)*.027,.026,.072),(.018,.04,.01),light)
    for d in (-1,1):
        for i in range(3):
            box((d*.11,.022,-length*.37-i*.046),(.011,.07,.023),ivory,False,-.38,'X')
        box((d*.063,.116,-.073),(.028,.064,.05),ink)
        box((d*.063,.127,-.046),(.017,.021,.007),light)
    box((0,.116,-length*.718),(.027,.052,.03),light)
    box((0,.102,-length*.51),(.099,.014,length*.242),ink)
    box((0,.111,-length*.51),(.052,.011,length*.20),light)
    part('Cells')
    box((0,-.127,-.026),(.161,.162,.198),ink)
    box((.019,-.159,.076),(.18,.17,.114),ivory)
    box((.081,-.232,.205),(.203,.208,.287),steel,False,.35,'X')
    box((.072,-.215,.159),(.219,.209,.064),paint,False,.35,'X')
    if index!=1:
        box((-.082,-.103,-.341),(.138,.155,.184),ink)
        box((-.159,-.162,-.286),(.154,.147,.118),ivory)
        box((-.238,-.238,-.217),(.217,.19,.282),steel,False,-.64)
        for i in range(3): box((-.129,-.07,-.388+i*.048),(.057,.103,.042),navy)
    part('Sleeve',bevel=.016)
    save(name)
print('PORT SHIFT: assets built')
