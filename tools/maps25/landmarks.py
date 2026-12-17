"""Map-specific architecture, street furniture and interior modules."""
from forge import *
from logistics import axle,pallet
def vessel(x,y,z,r,h,c):
    profile=[(0,.43),(.1,.56),(.44,1.),(.66,.94),(.81,.58),(.87,.38),(.95,.4),(.97,.49),(1,.49),(1,.31),(.92,.29),(.73,.28)]
    for (a,u),(b,v) in zip(profile,profile[1:]):
        if a!=b:pipe((x,y+(a+b)*h*.5,z),u*r,abs(b-a)*h,c,18,end=r*v)
    pipe((x,y+h*.984,z),.489*r,h*.032,c,18)
    pipe((x,y+h*1.002,z),.32*r,.005,'251d1a:Rubber',18)
    for height in [.51,.61]:pipe((x,y+height*h,z),r*(1.014-(height-.48)*.27),h*.034,'ffd694:Paint',18)
def house_window(x,y,z,d):
    # Shutters, carved corbels, sills and freestanding balcony enclosure.
    box((x,y,z),(1.52,1.93,.21),'603a28:Wood')
    box((x,y,z+d*.12),(1.32,1.67,.088),'20434c:Pane')
    for side in D:
        xx=x+.43*side
        box((xx,y,z+.2*d),(.46,1.71,.089),'1a665f:Paint')
        for j in range(8):box((xx,y-.68+.192*j,z+.25*d),(.42,.074,.071),'b9874b:Wood',False,.32,'X')
    box((x,y-1.07,z+d*.49),(2.89,.19,1.38),'db9565:Stone')
    for s in D:
        beam((x+s, y-1.91,z),(x+s,y-1.08,z+d*1.08),.086,'9b6338:Wood')
        pipe((x+s*1.33,y-.54,z+1.11*d),.069,.97,teal)
    for j in range(-6,7):
        pipe((x+j*.207,y-.59,z+1.11*d),.041,.87,'614435:Wood')
        pipe((x+j*.207,y-.59,z+1.11*d),.075,.23,'876341:Wood',10,end=.052)
    beam((x-1.42,y-.15,z+1.11*d),(x+1.42,y-.15,z+1.11*d),.086,'7d5a40:Wood')
def dunes():
    details['areas']=['西市香料巷','日晷门','东侧水台','南驿站','北集市','砂岩地窖']
    finishpart('Market')
    # A walk-through riad in place of the solid house.
    entry(-18,0,15.26,5.7,4.8,'dea77b:Plaster')
    for side in D:
        solid(-18+side*2.74,2.4,12,.26,4.8,6.5,'dfbe91:Stone')
        solid(-18+side*2,2.38,8.81,1.64,4.76,.27,'e2b080:Plaster')
        for j in range(5):box((-18+side*2.5,2+j*.34,12),(.24,.071,5.74),'7b3c26:Wood')
        for j in range(14):
            vessel(-18+side*2.42,2.05+(j%4)*.34,10.03+.31*j,.118,.241,teal if j%3 else orange)
    solid(-18,4.83,12,6.24,.32,7.33,'cfa579:Stone')
    solid(-18,4.12,8.8,2.5,1.28,.32,'eece95:Plaster')
    box((-18,.006,12),(4.6,.01,6.24),'ad693c:Tile')
    lamp(-18,3.05,11.74,'ffd295',4.56,7)
    label(-18,3.81,15.45,'月 泉 陶 坊',.007,0,'206359')
    house_window(-18,4.0,15.47,1)
    for x,z in [(-5,3.3),(-18,12),(-18,-12),(8.46,-.05)]:
        y=6 if x==-5 else 5 if x<0 else 5.79
        for dx in D:
            for dz in D:pipe((x+.62*dx,y+.45,z+.62*dz),.07,.9,ink)
        pipe((x,y+1.6,z),1.02,1.79,'b48562:Wood',28)
        pipe((x,y+2.72,z),1.16,.45,'8d6949:Wear',28,end=.18)
        for j in (1,1.92,2.37):pipe((x,y+j,z),1.055,.09,'643c2b:Steel',28)
    for d in D:
        house_window(-5,4.37,5.71*d,d)
        for j in range(-2,3):
            house_window(6*j,4.13,28.44*d,-d)
            x=j*6
            box((x,3.11,29.8*d),(5.91,6.22,2.78),'edbb7a:Plaster')
        # Archivolt with individual radial voussoirs and polychrome inlays.
        for j in range(23):
            a=(j+.5)*pi/23
            for side in D:
                x=2.55*cos(a)
                y=3.03+2.55*sin(a)
                z=9*d+side*.93
                box((x,y,z),(.52,.333,.28),'dfab6a:Stone' if j%2 else 'f2d89d:Plaster',False,a,'Z')
                if j%2:box((x,y,z+side*.159),(.176,.176,.041),teal,False,a+.78,'Z')
        for side in D:
            for j in range(6):
                box((side*3.14,.27+j*.53,9*d+1.01*d),(1.32,.48,.13),'d7b28c:Stone')
                box((side*3.14,.27+j*.53,9*d+1.09*d),(.25,.25,.065),teal,False,pi*.25,'Z')
        for x,z in [(9,15*d),(-17,1.91*d)]:
            for j in range(6):
                xx=x-1.84+j*.73
                box((xx,1.23,z),(.7,.29,1.29),'ac764d:Wood')
                for k in range(4):
                    for v in range(3):
                        fruit=[orange,red,'94ac4b',gold][(j+k//3)%4]
                        fx,fz=xx+(v-1)*.194,z+(k-1.51)*.28
                        pts=[(fx+.103*sin(a)*cos(b),1.425-.094*cos(a),fz+.106*sin(a)*sin(b)) for a in [.09,.64,1.27,1.83,2.39,3.06] for b in [2*pi*k/10 for k in range(10)]]
                        mesh(pts,[(q+j,q+10+j,q+10+(j+1)%10,q+(j+1)%10) for q in range(0,50,10) for j in range(10)],fruit)
                        pipe((fx,1.526,fz),.009,.03,'3d5f22',5)
            for j in range(16):
                xx=x+(j-7.5)*.328
                pipe((xx,2.79,z+1.63),.164,.125,ivory if j%2 else '1b8276:Cloth',14,'Z')
            for i in D:
                vessel(x+1.98*i,1.08,z+.78,.21,.72,'bf6635:Paint')
        for k in range(6):
            xx=-21.73 if d<0 else 21.73
            zz=k*8-20
            for j in range(6):
                box((xx,1.91+j*.29,zz+.02*rng.random()),(.13,.26,rng.uniform(.72,2.03)),'bf8145:Stone')
        for j in range(3):
            box((-11,-.6,j*3*d),(5.53,.16,.22),'5a3927:Wood')
        lamp(-11,-1.02,d*4.6,'ffbb76',3.81,7)
        details['flags'].append([-3.6,6.5,d*9,1])
        cable((-20,7,d*12),(1,6,d*9),1.56)
def enrich(which):
    globals()[which]()
def polar():
    details['areas']=['低温装置区','冰芯连廊','光谱实验室','南观测哨','北观测哨','设备廊']
    finishpart('Science')
    # Instrument wall, cold storage pods and a glazed service hatch.
    for d in D:
        x,z=13*d,10*d
        entry(x+.02,0,z+5.997*d,4.0,3.63,'eef5f4:Clad')
        for k in D:
            console(x+3.25*k,0,z-5.19*d,d)
            physical.append([x+3.25*k,.6,z-5.19*d,1.94,1.2,.75,0])
            for j in range(3):
                zz=z+d*(3.04+j*.82)
                xx=x+k*4.16
                pipe((xx,1.31,zz),.37,2.6,'91bfc4:Pane',22)
                for h in [.17,.52,1.94,2.55]:pipe((xx,h,zz),.399,.17,'adb9c3:Steel',22)
                pipe((xx,2.76,zz),.361,.41,orange if j==0 else blue,20,end=.21)
                beam((xx,2.87,zz),(xx,4.3,zz),.085,steel)
            physical.append([x+4.19*k,1.38,z+3.86*d,1.09,2.76,2.67,0])
            pipe((x+3*k,3.71,z),.22,11.44,'a0bcc8:Steel',24,'Z')
            for i in range(-4,5):pipe((x+3*k,3.71,z+i*1.29),.241,.12,orange,24,'Z')
            for i in range(40):
                xx=x+rng.uniform(-5.11,5.11)
                length=rng.uniform(.21,.91)
                pipe((xx,4.68-length*.5,z+k*6.38),.012,length,'d4f6fd:Ice',8,end=rng.uniform(.038,.097))
            for i in range(7):
                panel(x+3.41*k,1.11+i*.26,z+d*6.24,2.43,.21,.097,'e0eaf0:Paint')
            mm=x+k*3.5
            box((mm,2.76,z+d*6.34),(2.36,.92,.13),'354b5e:Steel')
            label(mm,2.8,z+d*6.42,'A  /  13' if d>0 else 'B  /  03',.0057,0 if d>0 else 180,'ffb259')
            lamp(x+k*2.4,3.68,z+2.54*d,'ffc790',4.2,6.61)
        label(x,3.63,z+d*6.45,'冰 芯 实 验 室' if d>0 else '极 地 观 测 站',.0056,0 if d>0 else 180,'ebfbff')
        floor_y=.012
        box((x,floor_y,z),(9.65,.017,11.62),'deebfa:Tread')
        for k in D:
            box((x+1.47*k,.03,z),(.09,.018,11.48),gold)
        lamp(x,3.77,z-3.12*d,'67d8ff',3.4,7.2)
        for k in range(-4,5):
            box((k*1.72,6.163,d*1.73),(.087,.12,.42),cyan)
            if k or d<0:box((k*1.72,5.05,d*2.105),(.09,2.31,.13),steel)
        for offset in [-5,0,5]:
            box((offset,6.18,d*1.49),(2.55,.09,.165),cyan)
        for k in [-1,1]:
            lamp(4.7*k,5.97,d*.7,'69d6ff',2,5)
        for j in range(3):
            xx=d*(12+2*j)
            pipe((xx,5.09,z-.67*d),.66,.64,'8f979b:Steel',24)
            pipe((xx,5.46,z-.67*d),.74,.14,'ecfeff:Snow',24)
            pipe((xx,5.29,z-.67*d),.657,.084,blue,20)
        for j in range(-4,5):
            xx=j*4
            # Eroded ice shelves behind the playing boundary.
            rings=[]
            for height,rad in [(-.52,4.9),(2.51,3.12),(rng.uniform(4,8),1.5)]:
                for i in range(10):
                    a=i*pi/5
                    rings.append((xx+cos(a)*rad,height+rng.random(),d*33+sin(a)*rad))
            mesh(rings,[(r+i,r+(i+1)%10,r+(i+1)%10+10,r+10+i) for r in [0,10] for i in range(10)]+[tuple(reversed(range(20,30)))],'bbdeed:Ice')
        for j in [-2,-1,1,2]:
            x2=21.6*d
            pipe((x2,3.32,j*8),.071,6.6,ink)
            details['flags'].append([x2,6.45,j*8,2])
    # Only the replicated window occupies this opening.
    door(0,3.99,2.,3.55,2.28,True)


def pier():
    details['areas']=['驳船栈桥','转运堆场','港务办公楼','南码头','北泊位','舱底']
    finishpart('Cabin')
    # Permanently moored lighter with a through pilothouse on the elevated deck.
    entry(-10,2.7,-3.48,5.8,3.68,'dfe4df:Clad')
    solid(-10,6.51,0,6.43,.29,7.56,'e1e4dd:Wear')
    for d in D:
        solid(-10+2.78*d,3.27,0,.21,1.14,6.98,'ebe8dc:Paint')
        solid(-10+2.78*d,5.98,0,.22,.92,6.98,'d5e1e1:Clad')
        box((-10+2.78*d,4.69,0),(.082,1.7,6.98),'a5ddde:Glass')
        physical.append([-10+2.78*d,4.69,0,.11,1.7,6.98,0])
        for j in range(-2,3):
            box((-10+2.78*d,4.65,j*1.51),(.204,1.74,.125),'476668:Steel')
        for j in range(-3,4):
            pillar=-10+3.25*d
            pipe((pillar,3.17,j*2.39),.05,.99,ivory)
            pipe((pillar,1.52,j*2.34),.39,.22,'acb7be:Steel',24,'X')
            pipe((pillar+.116*d,1.52,j*2.34),.318,.08,'2e5871:Pane',24,'X')
        for h in [.47,1.01]:
            beam((-10+3.24*d,2.7+h,-7.35),(-10+3.24*d,2.7+h,7.35),.042,'e6c49b:Wear')
        solid(-10+2.01*d,4.52,3.47,1.65,3.62,.26,'eae7db:Clad')
        console(-10+1.83*d,2.7,-2.8)
        physical.append([-10+1.83*d,3.37,-2.8,1.74,1.34,.65,0])
        label(-10+2.11*d,5.86,3.65,'07',.009,0,'254d63')
        box((-10+d*1.75,6.24,0),(.082,.15,5.7),'fff4cf:Lamp')
        for j in (-1,1):
            x=-10+2.05*d
            z=3.72*j
            wheel(x,4.32,z,.44,.169,'ed551c:Paint','Z')
            for a in range(4):
                t=(a+.5)*pi/2
                box((x+cos(t)*.338,4.32+sin(t)*.338,z),(.193,.136,.167),ivory,False,t,'Z')
        # Original port authority rooms, marked safety aisles and timber mooring piles.
        xx,zz=15,d*11.5
        console(xx+3.43,0,zz-4.71*d,d)
        physical.append([xx+3.43,.6,zz-4.71*d,1.98,1.2,.8,0])
        for k in D:
            pallet(xx+3.47*k,0,zz+3.43*d,5)
            box((xx+3.45*k,2.66,zz+5.74*d),(2.55,1.031,.14),'193f52:Steel')
            label(xx+3.45*k,2.69,zz+5.83*d,'港 务  /  '+('01' if k<0 else '02'),.0045,0 if d>0 else 180)
        lamp(15,3.95,zz,'ffd9a5',3.9,9)
        for j in range(-3,4):
            pipe((21.97*d,.45,j*8),.28,2.9,'9e7056:Wood')
            pipe((21.97*d,1.53,j*8),.314,.25,'aa6e49:Wear')
            cable((21.97*d,1.58,j*8),(28.41*d,2.58,j*7),1.145)
        for j in range(14):
            x=-72+j*11
            h=rng.uniform(2.,14.)
            box((x,h/2-1,73*d),(10.93,h,11),'879091:Clad')
            box((x,h-1,73*d),(11.18,.36,11.38),'334950:Steel')
            for row in range(int((h-1)*.31)):
                box((x,1.17+3.12*row,67.42*d),(9.85,.87,.37),'2a474b:Pane')
                for col in range(-2,3):
                    box((x+col*1.94,1.17+3.12*row,67.16*d),(.26,1.42,.23),'a9b6bc:Steel')
            if j%2:pipe((x-1.7,h+.37,73*d),2.41,3.04,'768e92:Wear')
            if j%3==0:pipe((x,h+4,75*d),1.16,13,'a7674c:Wear',16,end=.46)
        label(-10,1.32,8.2*d,'远 洋  /  海 巡 07',.009,0 if d>0 else 180)
        label(34*d,9.37,-11.7*d,'PORTLINE   MARINE',.016,0 if d>0 else 180,'19334b')
        details['flags'].append([-10+d*.26,11.,.31,3])
        for j in [-2,0,2]:
            lamp(-10,5.83,j,'ffdcae',2.17,5.3)
    solid(-10,6.26,3.48,2.53,.25,.26,navy)
    door(-10,5.18,3.48,2.31,.95,True)
    pipe((-10,8.59,.31),.115,5.66,'d2d7d0:Paint')
    for h in (7.4,8.7,10.54):
        beam((-11.73,h,.31),(-8.27,h,.31),.068,ivory)
        for k in D:cable((-10,11.19,.31),(-10+1.73*k,h,.31),.13)
    pipe((-10,11.48,.31),.15,.26,'ff5353:Lamp')
    for j in range(83):
        box((-17,.032,j*.51-21),(5.07,.023,.49),'d4a278:Wood')
        for d in D:stud(-17+2.22*d,.052,j*.51-21)

def car(x,y,z,hue):
    # Cross sections define the bonnet, wheel arches, windscreen and fastback.
    slices=[(-2.13,.72,.69),(-1.94,.87,.86),(-1.03,.92,.97),(-.32,.91,1.48),(.74,.91,1.49),(1.41,.886,1.09),(2.03,.82,.98),(2.24,.67,.71)]
    verts=[]
    for dz,w,h in slices:
        for dx,dy in [(-w*.89,.22),(-w,.58),(-w*.93,min(.91,h-.08)),(-w*.78,h),(.78*w,h),(.93*w,min(.91,h-.08)),(w,.58),(.89*w,.22)]:
            verts.append((x+dx,y+dy,z+dz))
    for j in range(7):
        for i in range(8):
            a=8*j+i
            b=8*j+(i+1)%8
            mat='283545:Pane' if j in [2,3,4] and i in [2,3,4] and not (i==3 and j==3) else hue
            mesh([verts[k] for k in (a,a+8,b+8,b)],[(0,1,2,3)],mat)
    mesh(verts[:8],[tuple(range(8))],hue)
    mesh(verts[-8:],[tuple(reversed(range(8)))],hue)
    for d in D:
        panel(x,y+.51,z+2.107*d,1.58,.49,.156,hue)
        for k in D:
            panel(x+k*.526,y+.657,z+2.219*d,.414,.099,.113,'ff5641:Lamp' if d>0 else '84aff9:Lamp')
            panel(x+k*.9,y+1.051,z-.55,.211,.146,.181,hue)
        panel(x,y+.433,z+2.235*d,.49,.16,.013,ivory)
        axle(x,z+1.31*d,.33,.815)
        for j in [-1,1]:
            box((x+j*.932,y+.78,z+.73*d),(.048,.041,.212),'bdd1df:Steel')
            box((x+j*.851,y+.341,z),(.121,.068,1.86),'161922:Rubber')
    physical.append([x,y+.603,z,1.84,1.206,4.17,0])
def neon():
    details['areas']=['星潮商店街','流光天桥','东岸食街','南环路','夜航广场','地下停车场']
    finishpart('Retail')
    car(-9.6,0,19.51,'bb3242:Paint')
    car(18.54,0,-15.55,'447685:Paint')
    car(19.52,0,15.32,'cd9131:Paint')
    entry(19,0,9.45,5.85,4.61,'a8554b:Brick')
    solid(19,4.89,6,6.08,.43,7.07,'2b3945:Steel')
    solid(19,2.31,2.55,5.94,4.65,.18,'8b4543:Brick')
    solid(21.83,2.31,6,.23,4.62,6.91,'9b584c:Brick')
    solid(19,7.55,6,5.92,5.1,6.94,'78698e:Brick')
    box((19,.016,6),(5.68,.024,6.91),'ce7d5d:Tile')
    for k in D:
        solid(16.12,.55,6+k*2.34,.22,1.12,2.31,teal)
        solid(16.12,3.92,6+k*2.34,.22,1.51,2.31,navy)
        box((16.12,2.14,6+k*2.34),(.091,2.11,2.31),'3d5a60:Glass')
        physical.append([16.12,2.14,6+k*2.34,.14,2.11,2.31,0])
    solid(20.27,.55,5.53,.93,1.12,5.35,'b58354:Wood')
    box((20.26,1.16,5.54),(1.19,.14,5.43),'f6b469:Wood')
    for i in range(6):
        z=3.42+i*.87
        pipe((19.22,.41,z),.089,.82,steel)
        pipe((19.22,.84,z),.319,.15,'bf4a2a:Paint')
        physical.append([19.22,.5,z,.47,.92,.47,0])
        for y,r in [(3.14,.176),(3.27,.27),(3.47,.319),(3.67,.267),(3.83,.174)]:
            pipe((19.6,y,z),r,.18,'ff693e:Lamp',16)
        pipe((19.6,4.12,z),.032,.65,ink)
        vessel(20.46,1.23,z,.09,.36,'512e17:Pane')
    lamp(18.3,2.83,6,'ff6d3f',5,7)
    for z in (5.74,-5.74):
        # Secondary panes in the convenience-store transom.
        door(-12,3.19,z,3.21,.78,True)
    box((16.,4.13,6),(.36,1.18,7.09),'38263b:Brick')
    label(15.76,4.16,6,'海 灯  ·  小 馆',.011,-90,'ff9561',True)
    label(19,6.08,10.02,'深 夜 食 堂',.009,0,'ff7b6e',True)
    for d in D:
        angle=0 if d>0 else 180
        label(-15,4.34,6.27*d,'星 潮 便 利 店',.012,angle,'b3ffff',True)
        label(-16.93,7.11,17.54*d,'跃 港    /    LIVE',.0137,angle,'6cfbfd',True)
        label(6.31,9.86,28.05*d,'城 市 天 台',.013,180-angle,'ff93f4',True)
        label(-11.82,7.28,10.98*d+.32*d,'光\n速\n站',.018,angle,'ff9bd9',True)
        label(14.93,5.91,5.41*d+.33*d,'极\n昼',.019,angle,'bbf8ff',True)
        label(12,-1.48,5.04*d,'P    /    B1',.009,angle,'87faff',True)
        lamp(-13,3.25,4.4*d,'26acfb',4.1,10.8)
        lamp(-9,3.8,12*d,'ff37b1',4.8,12)
        lamp(12,-1.55,4*d,'439bfc',4.2,9)
        lamp(15,4.1,9.91*d,'ff435b',4,11)
        for k in D:
            for j in [-1,1]:
                x=6.03*k
                z=d*(12.6+4.91*j)
                lamp(x,5.14,z,'ebaa54',3.42,8.42)
                cable((x,5.75,z),(21*k,10.2,d*12),1.9)
        for i in range(-2,3):
            box((12,-.648,i*3.33),(3.24,.081,.223),'71ffff:Lamp')
        for j in range(4):
            xx=-20.5+2.1*j
            box((xx,6.01,17.25*d),(1.34,.82,.59),'ada6a7:Steel')
            for k in range(6):box((xx,5.73+k*.11,17.571*d),(1.2,.043,.08),ink)
        for j in range(-5,6):
            x=j*9.38
            h=rng.uniform(31.,62.)
            box((x,h*.5,49*d),(8.96,h,10.23),'334063:Steel')
            for k in range(int(h*.28)):
                box((x,2.82*k+3,43.8*d),(7.33,.46,.28),'62568b:Lamp' if j%3 else '376c9a:Lamp')
        for j in range(9):
            box((-14-j*.59,5.55,d*5.99),(.18,1.14,.15),'ff3192:Lamp' if j%2 else '20e6ff:Lamp')
    for i in range(5):
        x=-16.66+i*.75
        panel(x,1.412,3.7,.58,.18,.49,teal)
        for j in range(4):pipe((x-.19+j*.129,1.75,3.7),.058,.46,[red,blue,gold,ivory][j],10)
    for j in range(-2,3):
        lamp(-15,4.2,j*2.1,'b0f0f9',1.53,6)
    label(19,6.04,-10.04,'夜  航',.018,180,'ff79cb',True)
