from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from shapes import *
import scenery
# Walkable boundaries, shelves, canopies and ramps are generated with their collision twins.
sand='ecc597'; trim='b77853'; stone='ffdfaa'; asphalt='29384d'; pink='f854ba'; ice='c2e4f8'
def solid(x,y,z,w,h,d,c):
    box((x,y,z),(w,h,d),c,True)
def finish(name):
    if verts: part('District')
    scenery.decorate(name)
    (out/(name+'.json')).write_text(json.dumps(physical,separators=(',',':')))
    save(name)
    physical.clear()
def bounds(c,band):
    for d in (-1,1):
        for x,z,w,l in [(22.25*d,0,.5,57),(0,28.25*d,44,.5)]:
            solid(x,1.42,z,w,2.84,l,c)
            physical.append([x,6,z,w,8,l,0])
            box((x,2.85,z),(w+.08,.18,l+.08),band)
        team=red if d>0 else blue
        box((0,1.39,d*27.92),(8,2.66,.22),team)
        sign(0,1.4,d*27.78,'01' if d>0 else '02',.36,ivory,-d)
        for i in [-1,1]:
            box((i*8,.013,d*23),(8,.02,.14),team)
            for j in range(4):
                box((i*(2.6+j*.52),.018,d*21),(.29,.018,1),team,False,.38)
def floor(c):
    solid(0,-.24,0,44,.48,56,c)
def ramp(x,z,k,w,L,h,c,y=0,steps=True):
    slope=math.atan(h/L)*k
    physical.append([x,y+h*.5-.135,z,w,.25,math.hypot(h,L),slope])
    if steps:
        n=round(h/.18)
        for i in range(n):
            height=h*(i+1)/n
            zz=z+k*(.5-(i+.5)/n)*L
            box((x,y+height/2,zz),(w,height,L/n+.003),c)
            if i%3==0:box((x,y+height-.025,zz+k*L/n*.5),(w,.05,.03),gold)
    else:box((x,y+h*.5-.135,z),(w,.25,math.hypot(h,L)),c,False,slope,'X')
def tunnel(x,w,top,base,cap,glow):
    for d in (-1,1):
        end=x+w*.5*d
        span=22-d*end
        solid(end+d*span/2,-.25,0,span,.5,56,top)
        solid(x,-.25,d*22.5,w,.5,11,top)
        solid(end+d*.11,-1.79,0,.22,3.58,34,base)
        ramp(x,13.5*d,-d,w,7,3.5,base,-3.5,False)
        for k in [-1,1]:
            box((x+(w*.5-.12)*k,-1.37,d*6),(.13,.16,8),glow)
        box((x,.023,d*17.09),(w,.04,.17),glow)
    solid(x,-3.67,0,w,.34,20,base)
    solid(x,-.215,0,w,.43,17,cap)
    for z in range(-8,9,4):
        box((x,-.49,z),(w,.12,.27),ink)
        box((x,-.573,z),(w*.64,.045,.114),paper)
    for i in range(4):
        for d in (-1,1):box((x+.41*d,.02,(i-1.5)*3),(.96,.02,.22),glow,False,-.51*d)
def palm(x,z,scale=1):
    s=scale
    pipe((x,2.65*s,z),.37*s,5.3*s,'886040',9,end=.19*s)
    for i in range(11):pipe((x,(.38+i*.45)*s,z),.34*s,.113*s,trim,8,end=.29*s)
    physical.append([x,2.4*s,z,.53*s,4.8*s,.53*s,0])
    for i in range(12):
        a=i*pi/6+.18*sin(x*z)
        v=Vector((sin(a),0,cos(a)))*s
        t=Vector((cos(a),0,-sin(a)))*s*.57
        p=Vector((x,5.2*s,z))
        m=p+v*1.5+Vector((0,(1.0 if i%2 else .38)*s,0))
        tail=p+v*(2.6+.66*(i%2))+Vector((0,(-.99 if not i%2 else .36)*s,0))
        for j in range(7):
            def spine(f):return (1-f)**2*p+2*f*(1-f)*(m+Vector((0,.86,0)))+f*f*tail
            u=j/7
            for side in (-1,1):
                def frond(f):
                    return spine(f+.056)+t*side*sin(pi*f)**.48*.78-Vector((0,.17,0))
                scenery.ribbon(spine(u),spine(u+.144),frond(u+.137),frond(u),['548041','88ad4e','458359'][(i+j//5)%3],True)
def arch(x,z):
    # Keep the original passage envelope separate from the arched mesh.
    for d in (-1,1):
        physical.append([x+3.15*d,2.6,z,1.66,5.2,1.58,0])
    physical.append([x,5.84,z,8,.68,1.77,0])
    scenery.archway(x,z)

def house(x,z,w,h,d):
    solid(x,h/2,z,w,h,d,sand)
    box((x,h-.22,z),(w+.31,.29,d+.32),trim)
    for k in (-1,1):
        for i in (-1,0,1):
            if h>4:
                box((x+i*w*.29,h-1.64,z+(d*.5+.03)*k),(1.18,1.58,.14),'815647')
                box((x+i*w*.29,h-1.57,z+(d*.5+.11)*k),(.91,1.22,.12),teal)
                box((x+i*w*.29,h-2.41,z+(d*.5+.16)*k),(1.48,.18,.44),stone)
        for i in range(int(d/1.1)):
            box((x+(w*.5+.1)*k,h-.32,z-d*.5+.59+i*1.1),(.64,.26,.21),'795540')
def market(x,z,hue):
    solid(x,.51,z,4.6,1.02,2.1,trim)
    for k in (-1,1):
        for d in (-1,1):solid(x+2.11*d,1.65,z+k,.11,3.3,.11,'724938')
    for i in range(10):
        c=hue if i%2 else ivory
        box((x+(i-4.5)*.51,3.19,z),(.517,.11,3.4),c,False,.094,'X')
        box((x+(i-4.5)*.51,2.86,z+1.62),(.513,.42,.1),c)
        for j in range(3):pipe((x+(i-4.5)*.41,1.13,z+j*.4-.32),.195,.25,[orange,'7daf4c',gold][i%3],7,end=.115)
# Sun vault
tunnel(-11,5.5,'efd09b',trim,sand,stone)
bounds(sand,trim)
for k in (-1,1):
    arch(0,9*k)
    house(10*k,33*k,14,9,8)
    for i in range(-2,3):
        house(k*25,i*11,6,random.randrange(5,12),9.9)
    for x,z in [(18,18),(-18,6),(-6,14),(20,-2)]:palm(x,k*z,.93+random.random()*.33)
    house(-5,3.3*k,4.9,6,4.7)
    house(-18,12*k,5,5.5,6.9)
    market(9,15*k,teal if k>0 else red)
    market(-17,1.91*k,orange)
    ramp(8.3,k*7,k,4,6,2.9,trim)
    crate(15,6*k)
    crate(3.9,17*k)
    scenery.rotunda(-5,6,3.3*k,1.96,'239da0',gold)
    for i in range(7):
        box((-6.7+i*.55,6.26,5.5*k),(.34,.62,.41),stone)
solid(8.5,1.45,0,6,2.9,8,sand)
box((8.5,2.78,0),(6.18,.29,8.26),trim)
for k in (-1,1):
    for d in (-1,1):solid(8.5+d*2.4,4.3,k*3.5,.15,2.8,.15,trim)
for i in range(11):
    box((8.5+(i-5)*.54,5.69-.36*cos((i-5)*.3),0),(.55,.1,7.76),ivory if i%2 else teal)
finish('dunes')

def lab(x,z,w,l,c):
    for d in (-1,1):
        for k in (-1,1):
            solid(x+w*.5*d,2.15,z+k*(l/4+1),.4,4.3,l/2-2,paper)
            box((x+w*.5*d,1.13,z+k*(l/4+1)),(.5,.5,l/2-1.98),c)
            solid(x+(w*.25+1)*k,2.2,z+l*.5*d,w/2-2,4.4,.4,ice)
        solid(x,4.04,z+l*.5*d,4,.73,.54,steel)
        box((x,3.72,z+l*.5*d),(3.83,.18,.59),cyan)
    solid(x,4.55,z,w+.91,.46,l+.9,ivory)
    box((x,4.86,z),(w+.98,.25,l+.98),paper)
    for i in range(3):
        box((x,4.28,z+(i-1)*3),(w-.31,.21,.39),navy)
        box((x,4.12,z+(i-1)*3),(3.26,.12,.21),cyan)
        pipe((x+i*.71,5.22,z),.31,.69,steel)
glacier=scenery.mountain
floor('d9eaf5')
bounds('a7c2d7',steel)
for k in (-1,1):
    for i in range(-3,4):
        glacier(k*35,i*12,random.uniform(7,11),random.uniform(8,22))
        glacier(i*13,42*k,9,random.uniform(9,21))
    lab(k*13,k*10,10,12,blue)
    for j in range(-3,4):
        pipe((k*21.93,1.55,j*7),1.64,3.1,paper,9,end=.41)
        box((k*20,4.15,j*7),(.29,3.3,.32),navy)
        for h in (3.3,4.3):pipe((k*20,h,j*7),.36,7,orange if h<4 else steel,10,'Z')
    ramp(3.65*k,5.5*k,k,3.4,7,3.24,gray)
    crate(-5*k,15*k,2)
    crate(-7.08*k,15*k,2)
    for j in (-1,1):
        pipe((-14*k,1.57,10*k+2.74*j),1.69,3.14,paper)
        pipe((-14*k,1.96,10*k+2.74*j),1.73,.64,blue)
        physical.append([-14*k,1.57,10*k+2.74*j,3.1,3.14,3.1,0])
    for z in (-1,1):solid(7*k,1.6,z*1.85,.56,3.2,.58,navy)
    box((0,.016,19*k),(39,.026,.14),blue)
solid(0,3.08,0,16,.32,4,steel)
for x in (-7.77,7.77):
    for z in (-1.85,1.85):solid(x,4.8,z,.24,3.18,.24,navy)
    for j in range(-2,3):box((x,6.43,j*.82),(.77,.18,.54),blue)
for d in [-1,1]:
    for x in (-6.35,0,6.35):
        w=3.22 if x else 3.77
        solid(x,3.6,2*d,w,.76,.23,paper)
        box((x,3.64,2*d),(w,.16,.285),cyan)
        for k in (-1,1):box((x+k*(w*.5-.07),5.22,2*d),(.135,2.48,.14),steel)
solid(0,6.38,0,16,.22,4.73,paper)
part('Station')
for d in [-1,1]:
    for x in (-6.35,0,6.35): solid(x,5.13,2*d,3.22 if x else 3.77,2.28,.072,cyan)
part('Glass')
finish('polar')
# Breakwater freight terminal
def truck(x,z,c):
    solid(x,1.28,z,2.72,1.68,5.63,navy)
    box((x,1.69,z+.73),(2.81,2.27,4.14),c)
    box((x,1.91,z-2.31),(2.66,2.54,1.92),ivory)
    box((x,2.33,z-2.51),(2.71,.89,1.62),'295678')
    box((x,.82,z-3.3),(2.79,.46,.24),steel)
    box((x,1.28,z-3.3),(1.47,.52,.16),navy)
    physical.append([x,1.74,z-2.26,2.62,2.88,1.94,0])
    for d in (-1,1):
        box((x+d,1.28,z-3.31),(.51,.26,.15),gold)
        for i in (-2,.86,2.13):
            pipe((x+1.27*d,.54,z+i),.55,.46,ink,12,'X')
            pipe((x+1.51*d,.54,z+i),.31,.12,gray,10,'X')
        for j in range(-3,4):box((x+1.42*d,1.68,z+.76+j*.53),(.07,2.17,.078),steel)
def crane(x,z):
    for k in (-1,1):
        line((x+3*k,0,z),(x,12,z),.83,gold)
        line((x,12,z),(x+8*k,15,z),.13,navy)
    box((x,13,z),(26,1,.78),orange)
    box((x-4,11.69,z),(3.41,1.94,2.76),gold)
    box((x-4,11.92,z),(3.5,.8,2.81),navy)
    for j in range(-6,7):
        box((x+2*j,14,z),(.32,2.64,.59),gold,False,(-1)**j*.76,'Z')
    box((x,14.91,z),(26,.26,.75),orange)
    for k in (-1,1):pipe((x+k+4,10,z),.045,5.6,ink)
    box((x+4,7.22,z),(3,.54,1.81),orange)
box((0,-1.43,0),(600,.2,600),'157694')
for i in range(600):
    scenery.floor_mark(random.uniform(-89,89),random.uniform(-92,92),random.uniform(.65,4),.15,'5ccacb',-1.285)
solid(0,-.78,0,44,1.56,56,'8fa4ae')
for k in [-1,1]:
    for i in range(-7,8):
        pipe((k*21.8,.77,i*3.88),.19,1.54,steel,8)
        box((k*21.8,1.5,i*3.88),(.31,.19,.31),gold)
    physical.append([k*22.25,4,0,.51,12,59,0])
    physical.append([0,4,k*28.25,45,12,.5,0])
    for h in [.61,1.28]:
        box((21.8*k,h,0),(.087,.087,56),gold)
        box((0,h,k*27.8),(44,.087,.087),steel)
    for i in range(-5,6):box((i*4,.75,k*27.8),(.18,1.5,.18),navy)
    crane(k*24,k*14)
    ramp(-10,k*11,k,3.98,6,2.7,steel)
    lab(15,k*11.5,10,11,orange)
    cargo(3.51*k,k*17,orange,'c14933')
    truck(4.7,k*7,teal if k>0 else orange)
    crate(-16,15*k,2)
    crate(18,2*k,1.8)
    for i in range(0 if k>0 else 1,11):scenery.floor_mark(.27,i*2*k,.2,1.22,sun,.014)
    box((0,.019,24.61*k),(11,.028,.18),red if k>0 else blue)
    if k==1:
        for j in range(80):scenery.floor_mark(-17,j*.51-20,5,.46,['c39061','af8059','af8059','c79567','ba8451'][j%5],.017)
    # Cargo freighters offshore
    scenery.freighter(34*k,k)
solid(-10,1.35,0,6.3,2.7,16,navy)
for d in (-1,1):
    box((-10+d*3.17,2.43,0),(.14,.46,16),gold)
    for i in range(-3,4):box((-10+d*3.1,1.14,i*2.45),(.33,2.4,.24),steel)
cargo(-10,1,teal,'186c75',2.7)
cargo(9,-.4,'4b82b4','385579')
part('Terminal')
finish('pier')
# Neon retail district
tower=scenery.tower_windows
def lamp(x,z):
    pipe((x,2.64,z),.106,5.28,navy)
    line((x,5,z),(x-1,5.55,z),.13,steel)
    box((x-1.36,5.46,z),(1.08,.16,.5),cyan)
    pipe((x,.45,z),.236,.9,gold)
tunnel(12,7,asphalt,'485472',asphalt,pink)
bounds(ink,'6359bd')
for k in [-1,1]:
    for i in range(-3,4):
        tower(28*k,i*9,11,8.7,random.randint(13,32),[pink,cyan,'ab82ff'][i%3])
        tower(i*9,34*k,8.62,11,random.randint(11,28),[cyan,'bd65fc',pink][i%3])
    for z in [-18,-8,8,18]:
        lamp(6*k,z)
        for j in range(9):box(((j-4)*1.16,.017,z),(.68,.023,2.59),'8395ab')
    for i in range(-12,13):box((.26*k,.017,i*2),(.096,.026,1.23),gold)
    box((6.44*k,.018,0),(.17,.02,56),cyan if k<0 else pink)
    truck(-3,k*12,steel)
    tower(-17,13*k,8,8,13,cyan if k<0 else pink)
    tower(19,6*k,5.8,7,10,pink if k<0 else cyan)
    ramp(4.1*k,6.5*k,k,3.2,9,3.68,'64728d')
    for j in range(4):
        box((12+(j-1.5)*1.72,-3.475,k*4),(.16,.024,4.4),gold)
    for j in (-1,1):
        solid(12+2.85*j,-2,k*6,.56,3,.56,steel)
        box((12+2.85*j,-2,k*6),(.61,.62,.61),gold)
solid(0,3.51,0,19,.34,4,navy)
for d in [-1,1]:
    box((0,3.46,d*2.04),(19,.149,.104),pink)
    for x in [-8,0,8]:
        solid(x,4.14,d*1.92,3,.88,.16,steel)
        box((x,4.61,d*1.92),(3,.1,.21),cyan)
        solid(x,1.7,d*1.81,.41,3.4,.41,navy)
# Open storefront with counter and illuminated shelves
solid(-15,4.92,0,11,.33,12,navy)
solid(-20,2.46,0,.36,4.92,12,steel)
for d in [-1,1]:
    solid(-17,2.4,5.85*d,6,4.8,.31,steel)
    solid(-10,2.4,5.85*d,.35,4.8,.35,pink)
    box((-15,4.36,d*6),(11.21,.91,.38),teal)
    for j in [-1,1]:box((-15,4.36+j*.51,d*6),(11.25,.128,.41),cyan)
    solid(-16, .65, d*3.7,4.6,1.3,1.38,'8852a6')
for j in range(4):
    box((-19.41,.67+j*.76,0),(.91,.11,10),navy)
    for i in range(-10,11):box((-19.28,1.02+j*.76,i*.46),(.55,.62,.358),[pink,teal,gold,ivory,red][(i+j)%5])
for i in range(-2,3):box((-15,4.68,i*2),(6,.11,.19),paper)
finish('neon')
