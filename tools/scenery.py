"""Landmark silhouettes and near-field dressing for the five playable districts.
All coordinates are in Godot space. Decorative batches never write collision data.
"""
from shapes import (bpy, Vector, mesh, box, line, part, pipe, sign, physical,
                    paper, ivory, navy, ink, steel, gray, cyan, orange, gold, red, blue, teal)
from math import sin,cos,pi,sqrt
from random import Random, choice as random_choice

D=(-1,1)
rust='a44932'
brass='de8942'
slate='2b4356'
lagoon='197d86'
cool='b7dce2'
ice='d6eafa'
mint='55ffe3'
pink='fc58b8'
violet='812ce2'

def wall_poly(points,z,depth,color):
    """Extrude an XY polygon along Z with consistent normals."""
    pts=list(points)
    n=len(pts)
    if sum(x*pts[(i+1)%n][1]-y*pts[(i+1)%n][0] for i,(x,y) in enumerate(pts))<0:
        pts.reverse()
    verts=[(x,y,z+k*depth*.5) for k in D for x,y in pts]
    sides=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh(verts,[tuple(reversed(range(n))),tuple(range(n,2*n))]+sides,color)

def ribbon(a,b,c,d,color,both=False):
    mesh([a,b,c,d],[(0,1,2,3),(3,2,1,0)] if both else [(0,1,2,3)],color)

def floor_mark(x,z,w,l,color,y=.009,angle=0):
    co,si=cos(angle),sin(angle)
    pts=[(x+u*w*co+v*l*si,y,z+v*l*co-u*w*si) for u,v in [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]]
    mesh(pts,[(0,1,2,3)],color)

def window(x,y,z,w,h,color,normal):
    # One outward-facing panel instead of the six surfaces of a cuboid.
    u=Vector((normal[2],0,-normal[0]))*w*.5
    v=Vector((0,h*.5,0))
    m=Vector((x,y,z))
    ribbon(m-u-v,m+u-v,m+u+v,m-u+v,color)

def cable(a,b,sag,width=.035,flags=False):
    v=Vector(b)-Vector(a)
    prev=a
    for j in range(1,17):
        t=j/16
        q=Vector(a)+t*v-Vector((0,4*sag*t*(1-t),0))
        line(prev,q,width,'2a3242')
        if flags and j not in (1,16):
            tip=(q+Vector(prev))*.5+Vector((.05,-.46-.14*(j%3),.18))
            mesh([prev,q,tip],[(0,1,2),(2,1,0)],[teal,orange,'fbc047','a13e39',ivory][(j+int(a[2]))%5])
        prev=q

def rotunda(x,y,z,r,color,trim):
    profile=[(0,1),(.24,1.01),(.48,.94),(.7,.78),(.88,.52),(1.03,.19),(1.17,.018)]
    for j,((a,u),(b,v)) in enumerate(zip(profile,profile[1:])):
        pipe((x,y+(a+b)*r*.5,z),r*u,(b-a)*r,trim if j==0 else color,16,end=r*v)
    for j in range(0,16,2):
        ang=j*pi/8
        path=[(x+cos(ang)*r*u,y+a*r,z+sin(ang)*r*u) for a,u in profile]
        for p,q in zip(path[1:],path[2:]): line(p,q,.022*r,trim)
    pipe((x,y+1.23*r,z),.033*r,.53*r,trim,8)
    pipe((x,y+1.33*r,z),.09*r,.2*r,gold,8,end=.02*r)

def archway(x,z):
    """True wedge blocks, solid haunches and a recessed tile frieze."""
    for k in D:
        for j in range(6):
            h=.425
            box((x+k*3.15,h*(j+.5),z),(1.65,h-.014,1.58),['e3b07f','cc966b','d59d6d'][j%3])
        for y,w,h,c in [(.14,1.91,.28,'ad6541'),(.39,1.77,.18,'f5cd91'),(2.32,1.75,.13,brass),(2.51,1.88,.22,'ffdd9e')]:
            box((x+k*3.15,y,z),(w,h,1.83),c)
        for s in D:
            box((x+k*3.15,1.39,z+.807*s),(.86,1.44,.047),'98513c')
            box((x+k*3.15,1.39,z+.84*s),(.74,1.31,.049),lagoon)
            for j in [-1,0,1]:
                box((x+k*3.15,1.39+j*.366,z+.87*s),(.225,.225,.04),gold if j==0 else '90d6bb',False,pi/4,'Z')
    n=19
    for i in range(n):
        a=i*pi/n
        b=(i+1)*pi/n
        def pt(t,r):return (x+r*cos(t),2.55+r*sin(t))
        u,v=pt(a,2.91),pt(b,2.91)
        wall_poly([u,v,(v[0],5.63),(u[0],5.63)],z,1.58,'dfac76')
        for r1,r2,t,c in [(2.29,2.42,1.86,'96503a'),(2.42,2.94,1.79,'ffd598' if i%2 else 'c87c4e'),(2.94,3.03,1.71,'9a6040')]:
            wall_poly([pt(a,r1),pt(b,r1),pt(b,r2),pt(a,r2)],z,t,c)
    for k in D:
        box((x+k*3.45,4.07,z),(1.1,3.06,1.57),'dfac76')
    for y,h,w,c in [(5.58,.19,8.28,'995037'),(5.89,.47,8.07,lagoon),(6.18,.18,8.33,'ab6445'),(6.35,.22,8.61,'ffd799')]:
        box((x,y,z),(w,h,1.89),c)
    for j in range(-8,9):
        for k in D:box((x+j*.46,5.88,z+.96*k),(.22,.22,.04),ivory if j%2 else 'f4ad3b',False,.785,'Z')
        if j%2==0:
            box((x+j*.46,6.69,z),(.55,.51,1.41),'d99d67')
            box((x+j*.46,6.96,z),(.66,.095,1.48),'f1c18b')
    for k in D:
        for s in D:
            px=x+k*3.47
            line((px,4.9,z+s*.75),(px,4.9,z+s*1.43),.083,ink)
            pipe((px,4.51,z+s*1.38),.169,.49,'ffb43d',6)
            for d in D:pipe((px,4.51+.287*d,z+s*1.38),.221,.13,ink,6,end=.111)

def souk():
    rng=Random(18)
    for s in D:
        # Staggered blocks beyond the perimeter create a layered desert skyline.
        for i in range(-5,6):
            x=i*7.3
            h=rng.uniform(5,11)
            box((x,h*.5,s*42),(7.6,h,8),rng.choice(['c98860','dda779','f0bc80']))
            box((x,h,s*42),(7.84,.36,8.34),'aa6443')
            if i%3==0:
                rotunda(x,h,42*s,2.83,'2b9e9b',brass)
        for i in [-1,1]:
            x=i*(14 if s*i==1 else 19)
            h=14 if s*i==1 else 18
            z=34*s
            pipe((x,h*.5,z),1.95,h,'dca775',8,end=1.53)
            for y,r,c in [(h-4,1.89,brass),(h-3.63,1.93,teal),(h-3.26,2.14,brass),(h,1.92,'9e6949')]:
                pipe((x,y,z),r,.37,c,8)
            rotunda(x,h+.18,z,1.61,teal,gold)
            for j in range(8):
                ang=j*pi/4
                box((x+1.46*sin(ang),h-1.46,z+1.46*cos(ang)),(.54,1.62,.087),slate,False,ang)
        cable((-6.5,6.4,4.9*s),(10.78,5.86,3.5*s),1.15,flags=True)
        cable((-16.6,8.6,12*s),(-3.64,6.75,9*s),1.8,flags=True)
        cable((3.64,6.78,9*s),(22,9,12*s),1.95,flags=True)
        for x,z in [(9,15*s),(-17,1.91*s)]:
            for j in range(-4,5):
                box((x+j*.49,.54,z),(.46,.87,2.14),'965237' if j%2 else 'b16539')
            for h in [.12,.91]:box((x,h,z),(4.7,.135,2.21),'6d402f')
            for d in D:
                for j in range(3):
                    box((x+d*1.68,.55+j*.129,z+1.1),(1,.081,.06),'e8ac4c')
                pipe((x+2.11*d,3.36,z+1),.14,.26,brass,7,end=.028)
        for z in (3.3*s,):
            for j in [-1,1]:
                box((-2.51,3.71,z+j*1.07),(.09,1.96,1.32),'9e6146')
                box((-2.45,3.71,z+j*1.07),(.091,1.71,1.07),'235c65')
                for n in range(-2,3):
                    box((-2.38,3.73,z+j*1.07+n*.199),(.061,1.66,.04),'d08a52')
                box((-2.45,2.74,z+j*1.07),(.43,.17,1.42),'ffdd9e')
        for i in range(8):
            # Stone paving with offset mortar lines. Kept clear of the tunnel ramps.
            for j in range(-2,3):
                floor_mark(.79*j+.16*(i%2),s*(8.1+i*.76),.76,.731,rng.choice(['c48b60','d9a977','edc58d','d09b6b']),.012)
        for z in (4,7,15):
            for k in range(18):
                x=rng.choice([4,-4])+rng.uniform(-1.1,1.1)
                floor_mark(x,s*z+rng.uniform(-1,1),rng.uniform(.09,.48),rng.uniform(.06,.18),'c59063',.013,rng.random()*pi)
        # Inset shutters along the faces on the tunnel approach.
        for j in range(-2,3):
            for dz in [-2.28,2.28]:
                zz=j*11+dz
                box((21.945*s,3.46,zz),(.156,2.19,1.62),'8c4d31')
                box((21.85*s,3.51,zz),(.084,1.88,1.4),'28757d')
                box((21.806*s,2.49,zz),(.359,.165,1.89),'d89559')
                for i in range(4):
                    box((21.793*s,3.06+.31*i,zz),(.075,.093,1.41),'185059')
        # Mosaic border at the lower entrance.
        for i in range(12):box((-11+(i-5.5)*.44,.031,17.35*s),(.39,.04,.19),teal if i%2 else rust)
    for k in D:
        box((8.5+k*3,1.43,0),(.09,.47,8),brass)
        for j in [-3,-1,1,3]:
            box((8.5+k*3.04,1.45,j),(.12,.48,.49),teal,False,pi/4,'X')
    part("Courtyard")

def mountain(x,z,r,h):
    rng=Random(int(x*181+z*517))
    dx=r*rng.uniform(-.45,.54)
    dz=r*rng.uniform(-.35,.29)
    n=10
    rings=[]
    for k,(s,t) in enumerate(((1,-.07),(.64,.4),(.46,.62),(.16,.88),(.025,1.))):
        row=[]
        for i in range(n):
            a=i*2*pi/n+.086*k
            size=r*s*rng.uniform(.72,1.22)
            yy=h*(t+rng.uniform(-.065,.065) if k!=2 else t+rng.uniform(-.15,.14))
            row.append((x+cos(a)*size+t*dx,yy,z+sin(a)*size+t*dz))
        rings.append(row)
    for k in range(4):
        for i in range(n):
            a,b=rings[k],rings[k+1]
            j=(i+1)%n
            palette=['5689b3','5782a5','6b9ec5','7eaec5'] if k<2 else ['ecf5fc','d7e8f4','b8d6e9','dae8ff']
            mesh([a[i],b[i],b[j]],[(0,1,2)],rng.choice(palette))
            mesh([a[i],b[j],a[j]],[(0,1,2)],rng.choice(palette))
    mesh(rings[-1],[tuple(reversed(range(n)))],paper)

def radar(x,y,z,d):
    # Tapered support, offset axis and a concave, faceted parabolic dish.
    pipe((x,y+.49,z),.89,1,slate,10,end=.53)
    pipe((x,y+.86,z),.71,.19,orange,10)
    pipe((x,y+1.6,z),.29,1.62,gray,8)
    ori=Vector((x,y+2.24,z))
    normal=Vector((-.41*d,.7,.6*d)).normalized()
    u=normal.cross(Vector((0,1,0))).normalized()
    v=normal.cross(u)
    def disk(k,r):
        ang=k*pi/9
        return ori+u*(r*cos(ang))+v*(r*sin(ang))+normal*(r*r*.177)
    for j in range(18):
        mesh([ori,disk(j,.78),disk(j+1,.78)],[(0,1,2),(2,1,0)],cool)
        for r in (1.56,2.34):
            ribbon(disk(j,r-.78),disk(j,r),disk(j+1,r),disk(j+1,r-.78),paper if j%3 else cool,True)
        line(disk(j,2.34),disk(j+1,2.34),.095,orange)
        if j%3==0:line(disk(j,2.29),ori+normal*2.15,.045,steel)
    line(ori+normal*1.9,ori+normal*2.42,.31,navy)

def facade(x,z,w,l,c):
    for k in D:
        zz=z+k*l*.5
        box((x,4.21,zz+.26*k),(w+.36,.41,.52),slate)
        for d in D:
            xx=x+d*(w*.25+1)
            box((xx,2.02,zz),(2.74,1.56,.48),navy)
            box((xx,2.05,zz),(2.46,1.31,.53),'396489')
            for j in [-1,1]:box((xx+.42*j,2.07,zz),(.096,1.4,.56),steel)
            for h in [.36,3.53]:box((xx,h,zz),(2.91,.17,.59),c)
            box((x+2*d,1.9,zz),(.22,3.83,.73),navy)
            for i in range(4):
                box((x+2*d,.21+i*.325,zz),(.24,.15,.75),gold,False,.33*d,'Z')
            box((x+d*w*.5,2.12,zz),(.47,4.29,.64),steel)
        box((x,3.86,zz),(4.45,.45,.68),c)
        for j in [-1,0,1]:box((x+.44*j,3.82,zz),(.23,.16,.73),paper)
        for t in D:
            box((x+k*w*.5,2.34,z+t*(l/4+1)),(.54,.89,l/2-2.48),navy)
            box((x+k*w*.5,2.34,z+t*(l/4+1)),(.57,.63,l/2-2.84),'3787a0')
    for k in D:
        xx=x+k*3.86
        box((xx,5.25,z), (1.12,.72,2.15),steel)
        for j in range(7):box((xx,5.62,z+(j-3)*.26),(.96,.06,.13),ink)

def polar():
    for d in D:
        x,z=13*d,10*d
        facade(x,z,10,12,blue)
        radar(x-1.84*d,4.94,z-2.99*d,d)
        # Perimeter observatories and buried service lines.
        xx=-12*d
        zz=34*d
        pipe((xx,3.75,zz),5.4,7.5,steel,12)
        for h,r,c in [(5.86,5.45,ink),(6.28,5.57,orange),(7.06,5.58,ice)]:
            pipe((xx,h,zz),r,.59,c,12)
        rotunda(xx,7.46,zz,4.96,paper,steel)
        for i in range(12):
            angle=pi*i/6
            box((xx+5.36*sin(angle),4.1,zz+5.36*cos(angle)),(1.68,1.23,.16),'3ca4be',False,angle)
        for k in D:
            x=-14*d; z=10*d+2.74*k
            for y,r,c in [(.23,1.72,steel),(.57,1.72,ice),(2.9,1.72,slate),(3.24,1.6,gray)]:
                pipe((x,y,z),r,.21,c)
            pipe((x,3.51,z),1.55,.45,paper,12,end=.83)
            pipe((x,3.9,z),.38,.42,ink,10)
            pipe((x,4.12,z),.5,.14,orange,10)
            for h in [.26,2.46,2.83]:
                box((7*d,h,1.85*k),(.86,.18,.81),orange if h==2.46 else steel)
            for j in range(5):
                box((7*d,1.14+j*.21,1.85*k),(.59,.074,.63),gold)
        # Outrigger trusses and end housings, no new rail across the ramps.
        box((0,6.39,2.21*d),(16.57,.51,.36),steel)
        box((0,6.39,2.404*d),(11.27,.109,.071),cyan)
        box((0,3.06,2.03*d),(16.2,.31,.29),navy)
        for x in [-6.35,0,6.35]:
            box((x,4.13,2*d),(3.22 if x else 3.77,.11,.23),navy)
            box((x,5.38,2*d),(.116,2.24,.165),slate)
            for k in D:
                xx=x+1.43*k
                line((xx,6.2,2.13*d),(xx-.46*k,5.84,2.13*d),.17,steel)
                box((xx,3.85,2.13*d),(.155,1.25,.16),orange)
        for i in range(-3,4):
            for h in (3.3,4.3):pipe((20*d,h,i*7),.45,.24,navy,10,'Z')
        for j in range(12):
            for k in D:
                floor_mark(3.65*d+1.54*k,d*(10.03+.49*j),.17,.25,orange,.017,.32*d)
        for j in range(-24,25):
            floor_mark(1.23*d,j,.093,.71,'a4c6dc')
        for k in [-1,1]:
            for j in range(40):
                floor_mark(6.51*k,.49*j*d,.08,.35,steel,.015)
    box((0,6.61,0),(16.39,.17,4.96),ice)
    for i in range(-7,8):box((i,2.87,0),(.17,.179,4.28),steel)
    for z in D:
        box((0,6.62,z*2.37),(3.46,.93,.35),navy)
        sign(0,6.65,z*2.562,'03',.139,cyan,z)
    part('Observatories')

def vent(x,y,z,d):
    pipe((x,y,z),.864,.21,steel,16,'Z')
    pipe((x,y,z+.119*d),.754,.08,ink,16,'Z')
    for j in range(6):
        t=j*pi/3
        box((x+.376*cos(t),y+.376*sin(t),z+.17*d),(.566,.212,.048),gray,False,t+.39,'Z')
    pipe((x,y,z+.224*d),.213,.123,orange,10,'Z')
    for j in range(-3,4):box((x,y+.18*j,z+.30*d),(1.22,.048,.039),slate)

def yard():
    for d in D:
        x=d*16
        for k in D:
            wall_poly([(x-6.41,7.37),(x+6.41,7.37),(x+2.74,9.09),(x-2.74,9.09)],k*11.44,.18,'829aaa')
            box((x,8.17,11.57*k),(6.42,.92,.18),ink)
            for i in range(-3,4):box((x+.88*i,8.17,11.68*k),(.761,.732,.109),'5ba6be')
            for i in D:
                box((x+4.693*i,8.31,k*11.52),(4.26,.173,.32),navy,False,-.443*i,'Z')
            for j in D:
                xx=x+4.51*j
                vent(xx,5.83,11.25*k,k)
                for h in [.36,2.39,3.81]:
                    box((xx,h,11.24*k),(2.71,.118,.15),steel)
                for i in range(-4,5):
                    box((xx+i*.27,3.07,k*11.23),(.133,1.22,.06),'b9c2c1')
                for h in (.55,1.06,1.57):
                    box((x+3.19*j,h,11.33*k),(.43,.24,.15),gold,False,.42*j,'Z')
            box((x,4.66,k*11.58),(5.89,.105,.17),paper)
            for j in (4.59,10.47):
                pipe((9.644*d,3.48,k*j),.14,6.98,steel,8)
                for h in (.48,2.11,4.08,6.31):pipe((9.644*d,h,k*j),.184,.122,gold,8)
        for i in D:
            box((x+i*4.65,8.24,0),(4.28,.141,23.48),'4c697d',False,-.44*i,'Z')
            for j in range(-7,8):
                box((x+i*4.65,8.29,j*1.64),(4.19,.15,.091),steel,False,-.44*i,'Z')
        box((x,9.17,0),(5.81,.23,23.66),navy)
        for j in (-6,0,6):
            pipe((x,9.7,j),.682,.92,gray,10)
            pipe((x,10.12,j),.887,.17,steel,10)
            pipe((x,9.97,j),.742,.14,orange,10)
        # Floodlight towers behind spawn and electrical leads.
        for side in D:
            xx=side*18.62
            pipe((xx,6.65,29.4*d),.2,13.3,steel,8)
            box((xx,13.12,29.39*d),(3.65,1.53,.47),ink)
            for j in range(-2,3):
                for k in D:box((xx+j*.68,13.12+k*.328,29.11*d),(.57,.52,.19),ivory)
            cable((xx,12.23,29.4*d),(23.8*side,14.19,8),2.68)
        for j in range(-6,7):
            box((d*8.48,.009,4*j),(.44,.014,1.19),steel)
            for i in range(6):floor_mark(d*8.48,4*j+(i-2.5)*.17,.28,.092,ink,.021)
        for i in (range(-8,9) if d>0 else []):
            line((i*2.85-1.34,13.74,7.14),(i*2.85+1.34,15.18,7.14),.133,rust)
        box((d*22.5,12.58,7.51),(2.7,2.18,3.23),gold)
        box((d*22.5,12.78,7.51),(2.79,1.18,3.27),navy)
    part('RoofLights')

def freighter(x,d):
    # Three waterline sections forming a flared bow, flat stern and painted stripe.
    def rim(y,w,l):
        return [(x+w*u,y,d*l*v) for u,v in [(-.86,-1),(-1,-.94),(-1,.65),(-.79,.85),(-.31,.98),(0,1),(.31,.98),(.79,.85),(1,.65),(1,-.94),(.86,-1)]]
    rings=[rim(*r) for r in [(-2,5.1,24),(.14,6.22,26),(.35,6.29,26.3),(2.04,6.53,27),(2.2,6.58,27.08)]]
    for j in range(4):
        for i in range(11):
            k=(i+1)%11
            a,b=rings[j],rings[j+1]
            ribbon(a[i],a[k],b[k],b[i],[rust,ivory,navy,orange][j],True)
    mesh(rings[-1],[tuple(range(11)),tuple(reversed(range(11)))],steel)
    for i in range(-9,9):
        for k in D:
            pipe((x+6.35*k,2.68,d*i*1.79),.072,.96,ivory,6)
            pipe((x+6.53*k,1.37,d*i*1.79),.209,.18,ink,8,'X')
    for k in D:
        box((x+6.35*k,3.1,0),(.066,.087,33.2),ivory)
        box((x+k*5.81,5.26,-15.8*d),(.16,5.98,7.6),ivory)
        for j in range(-3,4):
            box((x+k*5.96,5.43,(-15.8+j)*d),(.19,.67,.68),slate)
    for j in range(3):
        w=11.66-j*1.1
        y=3.59+2.72*j
        box((x,y,-15.8*d),(w,2.72,7.72),ivory)
        box((x,y+1.25,-15.8*d),(w+.63,.22,8.33),steel)
        for i in range(-3,4):
            box((x+1.15*i,y+.25,-11.88*d),(.96,.86,.18),navy)
    box((x,11.2,-15.8*d),(11.62,2.16,6.72),ivory)
    box((x,11.48,-15.8*d),(11.87,1.03,6.88),'245476')
    box((x,12.36,-15.8*d),(12.31,.27,7.17),navy)
    for j in range(-5,6):box((x+j,11.52,-12.37*d),(.122,1.19,.14),paper)
    pipe((x,14.4,-15.8*d),.104,4.1,ivory)
    for h in (13.7,15,16.05):box((x,h,-15.8*d),(3.44,.127,.12),navy)
    for k in D:
        line((x,15.73,-15.8*d),(x+4.4*k,12.4,-15.8*d),.044,steel)
    box((x,9,-21.3*d),(4.25,13,3.18),rust)
    box((x,15.1,-21.3*d),(4.38,1.37,3.28),ink)
    sign(x,11,-19.63*d,'07',.4,ivory,d)
    for j in range(-2,5):
        for h in range(1+j%3):
            for k in D:
                z=3.69*j*d
                y=3.56+2.74*h
                box((x+k*2.86,y,z),(5.67,2.68,3.48),[orange,teal,red,blue][(j+h+(k+1)//2)%4])
                box((x+k*5.71,y,z),(.1,2.15,.073),slate)
                if k*d<0:
                    # Riveted panels facing inland. These strips need only one face.
                    for i in (-1,1):
                        window(x+k*5.745,y,z+i*1.56,.116,2.58,steel,(k,0,0))
                        window(x+k*5.748,y+.28,z+i*.71,.074,1.66,ivory,(k,0,0))
                    window(x+k*5.743,y+1.2,z,3.42,.128,steel,(k,0,0))
                    window(x+k*5.746,y+.78,z+.97,.43,.23,gold,(k,0,0))
                if h==j%3:
                    for i in range(-4,5):
                        window(x+k*2.86+i*.58,y,z+1.75*d,.142,2.36,slate,(0,0,d))
                box((x+k*5.71,y-1.22,z),(.1,.13,3.51),slate)

def haulage(x,z):
    # Cabin glass, roof deflector, mirrors, taillights and latch frames.
    box((x,3.22,z-2.37),(2.52,.15,1.41),steel)
    box((x,2.32,z-3.35),(2.43,.69,.08),'2c5163')
    for j in range(-2,3):
        box((x,1.27+.1*j,z-3.39),(1.31,.049,.07),gray)
    for d in D:
        box((x+d*1.47,2.01,z-2.71),(.236,.43,.271),ink)
        box((x+d*1.35,1.47,z-2.42),(.075,.064,.44),ink)
        box((x+d*.64,1.74,z+2.84),(1.22,1.94,.15),slate)
        box((x+d*.64,1.74,z+2.925),(1.08,1.81,.06),'9bb4bd')
        pipe((x+d*.32,1.73,z+3),.048,1.73,ink,7)
        box((x+d*.96,.68,z+2.88),(.54,.21,.12),red)
        for a in (-2,.86,2.13):
            pipe((x+1.58*d,.54,z+a),.167,.072,navy,8,'X')
        box((x+1.425*d,1.05,z+.73),(.054,.148,4.11),gold)

def pier():
    for k in D:
        facade(15,k*11.5,10,11,orange)
        haulage(4.7,k*7)
        # Secondary shore cranes with cable stays and angular crane houses.
        x=-13*k
        z=k*47
        for t in D:
            line((x+6*t,-1.5,z),(x+1*t,14,z),1.27,rust)
            line((x,-1,z+7*t),(x,14,z),.88,orange)
            line((x,24,z),(x+15*t,16,z),.13,steel)
            line((x+2*t,16,z),(x,24,z),.67,orange)
        box((x,15.71,z),(34,1.12,2.14),orange)
        box((x-9,14,z),(6.88,3.46,3.91),rust)
        for i in (-1,1):pipe((x+8+i,10,z),.084,11,navy,6)
        box((x+8,4.42,z),(5.14,2.68,2.34),teal)
        for j in range(-5,6):
            # Outboard mooring posts.
            x=22.68*k
            pipe((x,-.64,j*5),.48,2.44,'7a4a38',9)
            pipe((x,.46,j*5),.51,.34,ivory,9)
            pipe((x,.19,j*5),.53,.17,orange,9)
        for j in range(-9,10):
            floor_mark(-17+2.22*k,j*2,.133,.19,ink,.027)
        for j in range(4):
            floor_mark(-10+(j-1.5)*.67,6.15*k,.35,1.71,gold,2.713,.37)
        for i in range(2):
            box((-10+2.84*k,2.714,(-1+2*i)*4),(.133,.032,7.78),ivory)
    for i in range(15):
        box((-10,2.706,i-7),(6.12,.01,.025),steel)
    part('Breakwater')

def tower_windows(x,z,w,l,h,c):
    """Lite façades with textural variation only on the street-facing sides."""
    box((x,h/2,z),(w,h,l),'252846',True)
    for j in range(1,int(h/2.8)):
        y=j*2.8
        box((x,y,z),(w+.13,.15,l+.14),'3c4265')
        for d in D:
            for i in range(int(w/1.4)):
                tint=random_choice(['454665','374469',c,'555871'])
                if z*d>21: continue
                xx=x-w/2+1+1.35*i
                window(xx,y+1.2,z+(l*.5+.042)*d,1.05,1.56,tint,(0,0,d))
                if tint==c:window(xx,y+1.04,z+(l*.5+.062)*d,1.07,.09,ink,(0,0,d))
            for i in range(int(l/1.4)):
                tint=random_choice([c,'464877','353856'])
                if x*d>21: continue
                window(x+(w*.5+.051)*d,y+1.3,z-l/2+1+1.36*i,1.07,1.64,tint,(d,0,0))
    for d in D:
        box((x+(w*.5+.08)*d,h*.5,z-l*.49),(.142,h,.14),c)
        box((x+d*w*.31,h+.79,z),(1.64,1.59,2.24),slate)
    box((x,h,z),(w+.34,.28,l+.43),c)
    pipe((x,h+2,z),.078,4,steel,6)
    pipe((x,h+4,z),.14,.31,pink,6)

def neon():
    for k in D:
        haulage(-3,k*12)
        # Cinema and lantern panels; text is supplied by Godot.
        for x,y,z,w,h,c in [(-17,7.1,17.16*k,7.45,2.51,cyan),(19,6,9.69*k,5.27,3.36,pink),(-5.25,8.3,28.44*k,7.1,6.21,pink),(6.25,9.75,28.34*k,9.05,4.62,violet)]:
            box((x,y,z),(w,h,.37),'13142d')
            for d in D:
                box((x+d*w*.5,y,z),( .12,h+.08,.54),c)
                box((x,y+d*h*.5,z),(w,.12,.53),c)
        # Oversize neon sunset motif and the Port Shift slashes.
        for j in range(-7,8):
            w=sqrt(1-(j/7.6)**2)*4.81
            box((-5.25,8.46+.309*j,k*28.21),(w,.244,.12),pink if j<0 else 'ff995b')
        for j in (-1,0,1):
            box((6.25+j*1.61,9.75,k*28.07),(1.1,3.15,.14),mint if j>0 else pink,False,-.36*k,'Z')
        for j in range(-4,5):
            line((j*2-1,2.89,2*k),(j*2,3.38,2*k),.105,'5a6082')
            line((j*2+1,2.89,2*k),(j*2,3.38,2*k),.105,'5a6082')
        box((0,2.89,2*k),(18.2,.11,.11),steel)
        for x in (-8,0,8):
            box((x,4.16,k*2.032),(2.88,.654,.085),ink)
            for j in range(-2,3):
                box((x+j*.42,4.16,k*2.09),(.16,.48,.068),cyan if k<0 else pink,False,.38*k,'Z')
        for i in range(-3,4):
            x=-15+i*1.33
            pipe((x,3.53,k*5.86),.24,.51,orange if i%2 else pink,8)
            for d in D:pipe((x,3.53+.295*d,k*5.86),.206,.082,ink,8)
        for i in range(5):
            xx=6.75+i*.285
            floor_mark(xx,17.43*k,.155,1.5,pink,.025,.14*k)
        for d in D:
            x=6*d
            z=8*k
            box((x,3.43,z),(.49,1.27,.47),ink)
            for i,c in enumerate([mint,gold,pink]):
                pipe((x,3.07+.36*i,z+k*.238),.146,.089,c if i==2 else slate,10,'Z')
        for j in range(-7,8):
            floor_mark(7.48*k,j*3,1.76,2.91,'363856',.011)
        for j in range(6):
            pipe((12+(j-2.5)*.78,-.79,k*4),.141,8,slate if j%2 else pink,8,'Z')
        for xx,yy,zz,col in [(-11.82,7.34,10.98*k,pink),(14.93,5.9,5.41*k,cyan)]:
            box((xx,yy,zz),(1.74,5.88,.42),'191d38')
            for v in D:
                box((xx+(-1.12 if xx<0 else 1.12),yy+v*2.36,zz),(.82,.15,.22),steel)
                box((xx+.83*v,yy,zz),(.11,5.97,.51),col)
                box((xx,yy+2.91*v,zz),(1.73,.102,.54),col)
        # Side entrance lights, shutter ribs and sill bands.
        for j in range(4):
            z=k*(10.52+1.71*j)
            box((-12.91,2.51,z),(.22,3.48,1.53),'27395b')
            box((-12.78,3.89,z),(.14,.131,1.53),cyan)
            box((-12.78,.68,z),(.14,.11,1.53),pink)
        for h in (2.67,2.89,3.11):
            box((-3,h,k*12+2.94),(2.16,.067,.085),steel)
        for side in D:
            xx=4.1*k+1.53*side
            line((xx,3.73,2*k),(xx,.05,11*k),.101,mint)
    # LED canopy over shop, bank of refrigerated cases underneath.
    for j in range(5):
        z=(j-2)*2.14
        box((-19.03,1.86,z),(.085,3.68,.095),cyan)
    for h in (1,1.76,2.52,3.28):box((-18.927,h-.284,0),(.06,.059,10),pink)
    box((-9.59,4.36,0),(.48,.97,11.78),'14223c')
    for y in [3.92,4.84]:box((-9.32,y,0),(.14,.088,11.83),mint)
    part('NightMarket')

def decorate(name):
    count=len(physical)
    {'dunes':souk,'polar':polar,'pier':pier,'neon':neon,'harbor':yard}[name]()
    assert len(physical)==count, 'Dressing may not change the playable layout'
