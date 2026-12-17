"""Original Portline fleet, working loading bays and gatehouse."""
from forge import *
def pallet(x,y,z,n=1):
    for j in range(n):
        h=y+j*.18
        for i in range(-1,2):
            box((x+i*.56,h+.022,z),(.12,.043,1.02),'dbb686:Wood')
            for k in (-1,0,1):box((x+i*.56,h+.083,z+k*.431),(.13,.095,.14),'95694a:Wood')
        for i in range(7):box((x,h+.149,z+(i-3)*.155),(1.27,.046,.131),'f6d6ab:Wood')
    if n>1:physical.append([x,y+n*.089,z,1.25,n*.178,1.04,0])
def axle(x,z,r,width):
    for d in D:
        xx=x+width*d
        wheel(xx,r,z,r,r*.69,'282935:Rubber')
        pipe((xx,r,z),r*.61,r*.68,'bbbec0:Steel',24,'X')
        pipe((xx+d*r*.34,r,z),r*.42,r*.08,'606274:Steel',24,'X')
        pipe((xx+d*r*.4,r,z),r*.23,r*.12,'b2bac5:Paint',20,'X')
        for i in range(8):
            a=i*pi/4
            pipe((xx+d*r*.41,r+r*.29*cos(a),z+r*.29*sin(a)),.024,.03,'ddd4cc:Steel',8,'X')
def hauler(x,z,hue):
    # Refrigerated lorry, sloped windscreen, aero fairing, pressed fenders.
    finishpart('Carriage')
    box((x,.72,z),(1.9,.36,6.94),'2f373a:Steel')
    solid(x,2,z-1.12,2.54,2.62,4.81,'d8e2df:Clad')
    for k in D:
        for j in [0,1]:
            box((x+k*1.306,1+j*2.26,z-1.12),(.09,.136,4.88),'a9b8b9:Steel')
        box((x+k*1.298,1.53,z-1.12),(.065,.54,4.8),hue)
        label(x+1.32*k,2.37,z-1.12,'PORTLINE  /  07',.0055,k*90,'183546')
        for i in range(7):
            box((x+k*1.36,1.04,z-3.18+.684*i),(.033,.081,.34),gold if i%2 else red)
        pipe((x+k*1.016,.6,z+.36),.32,1.89,'959894:Steel',20,'Z')
        for v in (-.34,1.05):pipe((x+k*1.016,.6,z+v),.337,.1,ink,20,'Z')
    zc=z+2.49
    solid(x,1.54,zc,2.49,1.82,2.12,hue)
    panel(x,2.34,zc,2.56,.94,1.92,'233e54:Pane')
    panel(x,2.88,zc-.13,2.57,.22,2.06,hue)
    panel(x,3.11,zc-.68,2.37,.38,.84,hue)
    for d in D:
        box((x+d*1.21,2.35,zc-.95),(.16,1.2,.16),hue)
        beam((x+d*1.22,1.94,zc+1.095),(x+d*1.22,2.89,zc+.81),.068,hue)
        panel(x+d*1.35,2.38,zc+.73,.16,.5,.21,ink)
        beam((x+1.22*d,2.72,zc+.64),(x+1.38*d,2.55,zc+.66),.024,steel)
        panel(x+d*1.257,1.44,zc-.21,.05,.8,1.41,hue)
        box((x+d*1.29,1.63,zc-.72),(.057,.087,.26),ink)
        for j in range(2):box((x+d*1.25,.42+j*.2,zc-.61),(.25,.081,.77),'aab4b7:Tread')
        panel(x+d*.9,1.06,zc+1.133,.59,.21,.15,'f1eccf:Lamp')
        panel(x+d*1.14,1.06,zc+1.23,.127,.21,.05,orange)
        for j in range(6):
            a=pi*j/6
            box((x+d*1.181,.56+.649*sin(a),zc+.18+.649*cos(a)),(.242,.064,.382),ink,False,-a,'X')
    box((x,2.4,zc+1.004),(2.34,.85,.035),'1a3846:Pane',False,-.21,'X')
    panel(x,1.32,zc+1.083,1.28,.8,.12,ink)
    for i in range(6):panel(x,1.01+i*.11,zc+1.163,1.23,.047,.041,gray)
    panel(x,.76,zc+1.18,2.52,.32,.25,'353f44:Steel')
    panel(x,.76,zc+1.329,.64,.18,.05,ivory)
    label(x,.77,zc+1.367,'YH 207',.00142,0,ink)
    for v in [-2.79,-1.57,2.68]:axle(x,z+v,.55,1.16)
    physical.append([x,1.43,zc,2.52,2.86,2.11,0])
    physical.append([x,.49,z-2.1,2.56,.98,2.54,0])
def forklift(x,z):
    finishpart('Carriage')
    solid(x,.66,z,1.54,1.02,2.45,'e19b23:Paint')
    panel(x,.98,z-.94,1.58,.66,.75,'d38c1d:Paint')
    panel(x,1.33,z-.62,.61,.56,.29,'312e31:Rubber')
    panel(x,1.129,z,.8,.23,.86,ink)
    for side in D:
        for k in D:
            beam((x+side*.701,.84,z+k*.78),(x+side*.675,2.44,z+k*.72),.057,ink)
        for offset in [.46,.64]:box((x+side*offset,1.46,z+1.24),(.117,2.86,.21),navy)
        box((x+side*.38,.081,z+2.05),(.161,.074,1.55),steel)
        box((x+side*.38,.49,z+1.44),(.158,.91,.089),steel)
        pipe((x+side*.57,2.47,z+.69),.104,.18,'f5efe2:Lamp',16,'Z')
    for i in range(6):box((x,2.42,z-.72+i*.29),(1.61,.089,.14),ink)
    for y in [.21,1.,2.86]:box((x,y,z+1.24),(1.4,.1,.26),navy)
    axle(x,z-.82,.329,.63)
    axle(x,z+.81,.397,.68)
    pipe((x,1.67,z+1.31),.06,2.3,gray)
    pipe((x-.61,2.603,z-.53),.104,.21,'ff9412:Lamp')
    physical.append([x,1.19,z+1.18,1.4,2.36,.28,0])
    label(x,1,z-1.339,"07",.0033,180,ink)
    pallet(x,.13,z+2.154,2)
    for d in D:box((x+d*.305,.75,z+2.16),(.593,.664,.82),'f5c994:Wood')
    physical.append([x,.76,z+2.16,1.2,.68,.81,0])
def intake(x,y,z,d):
    pipe((x,y,z),.85,.2,steel,32,'Z')
    pipe((x,y,z+d*.115),.76,.09,ink,32,'Z')
    pipe((x,y,z+d*.245),.15,.178,orange,20,'Z')
    for j in range(-4,5):
        box((x,y+j*.16,z+.32*d),(1.48*(1-(j*.2)**2)**.5,.024,.03),steel)
scenery.vent=intake
def yard():
    details['areas']=['西库办公室','中转通道','东库装卸台','南侧发车区','北侧收货区','检修走廊']
    hauler(19.87,-17.35,'d9782f')
    hauler(-19.81,17.15,'287485')
    forklift(-9.45,11.8)
    forklift(9.63,-15.15)
    finishpart('Workshop')
    # Upper west office built on the existing accessible landing.
    entry(-19.81,2.4,2.01,3.92,3.11)
    solid(-19.81,5.62,0,4.07,.22,4.24,'adb6bd:Clad')
    for d in D:
        solid(-19.81+d*1.912,3.,0,.138,1.19,4.,'76838c:Clad')
        solid(-19.81+d*1.912,5.17,0,.14,.74,4.,navy)
        for j in range(-2,3):box((-19.81+d*1.912,4.19,j),(.16,1.38,.055),ink)
        box((-19.81+d*1.912,4.19,0),(.041,1.24,3.91),'98bac3:Glass')
        physical.append([-19.81+d*1.912,4.16,0,.125,1.53,4,0])
        box((-19.81+d*.73,5.46,0),(.16,.071,2.35),'fff1db:Lamp')
    solid(-19.81,3.01,-2,3.92,1.22,.16,steel)
    solid(-19.81,5.16,-2,3.92,.73,.16,steel)
    door(-19.81,3.62,-2,3.86,1.18,True)
    console(-19.81,2.42,-1.57)
    physical.append([-19.81,2.88,-1.57,1.94,.96,.69,0])
    label(-19.82,5.27,2.13,'西库  /  调度室',.0046)
    lamp(-19.56,4.89,0)
    for d in D:
        finishpart('Fittings')
        for k in D:
            x=16*d
            z=11.41*k
            for i in range(13):
                box((x,4.7-i*.092,z),(5.85,.083,.13),'989c96:Blind')
            physical.append([x,4.11,z,5.85,1.28,.13,0])
            label(x,3.285,z+k*.12,'CLEARANCE   3.40 m',.0039,0 if k>0 else 180)
            lamp(x,4.6,8*k,'ffe6cb',2.6,8)
            for off in [-4.51,4.51]:
                details['fans'].append([x+off,5.83,k*11.46,k,.73])
                for j in D:
                    for i in range(4):stud(x+off+j*1.23,2.1+i*.38,z)
            for side in D:
                xx=x+2.88*side
                beam((xx,.1,k*11.71),(xx,1.3,k*11.71),.117,gold,16)
                for i in range(3):pipe((xx,.34+i*.33,k*11.71),.123,.109,ink)
                physical.append([xx,.65,k*11.71,.21,1.3,.21,0])
            box((10.35*d,1.23,k*6.36),(.32,1.31,.92),'af392b:Paint')
            pipe((10.69*d,.79,k*6.36),.152,1.15,'cd3b29:Paint')
            pipe((10.69*d,1.35,k*6.36),.101,.19,steel)
            label(10.56*d,1.64,6.36*k,'消防',.0038,90*d)
        label(0,3.68,d*27.53,'跃港物流     /     PORTLINE',.011,180 if d>0 else 0)
        for i in range(-3,4):
            pipe((16*d,6.12,i*3),.35,3.06,'858c91:Steel',24,'Z')
            pipe((16*d,6.12,i*3+1.43),.38,.12,'5e6867:Steel',24,'Z')
            for h in D:pipe(((16+h*.46)*d,6.48,i*3),.023,1.14,ink)
        for x in (11.5,20.4):
            beam((x*d,5.21,-10.6),(x*d,5.21,10.6),.088,'ab4134:Paint')
        for i in (-2,0,2):
            lamp(14*d,5.13,i*2.54,'ffd7ab',2.52,9.55)
            for j in D:box(((14+j*.42)*d,5.77,i*2.54),(.18,.132,2.71),'fff4e2:Lamp')
        for j in D:
            for i in range(3):box((d*10.36,4.7,j*(5.4+i*1.81)),(.045,1.87,.063),ink)
        pallet(20*d,0,13.9*d,5)
        for h in range(4):
            x=d*21.46
            pipe((x,7.17,-24+h*16),.127,14.34,'646365:Steel')
            box((x,13.2,-24+h*16),(1.82,.161,.124),steel)
            if h<3:
                for v in [-.64,0,.64]:
                    cable((x+v,13.34,-24+h*16),(x+v,13.34,-8+h*16),1.43)
        details['flags'].append([21.4*d,14.17,8,0])
        for j in range(3):
            x=d*(9.9+j*3.05)
            pipe((x,6.1,32*d),1.455,12.2,'c1c9cb:Clad',32)
            for h in (1,5,9,11.88):pipe((x,h,32*d),1.51,.23,'ac6136:Wear',32)
            for i in range(26):beam((x-.31,.38+i*.444,30.53*d),(x+.31,.38+i*.444,30.53*d),.035,steel)
            for k in D:pipe((x+.34*k,6.35,30.53*d),.042,12.6,navy)
        for j in [-17,-4,4,17]:
            pipe((3*d,.012,j),.51,.018,'50585b:Tread',32)
            for n in range(-3,4):box((3*d+n*.104,.024,j),(.037,.012,.46),ink)
        for j in range(5):
            x=d*(31+6*j)
            for k in D:
                box((x,6,36*k),(5.87,12,9),'a6aeb0:Clad')
                for n in range(3):box((x,n*2+6,31.45*k),(5.28,.71,.15),'657c8b:Pane')
        for j in range(-3,4):
            x=23*d
            box((x,3.56,j*8),(1.9,7.12,7.93),'918782:Brick')
            for n in range(6):box((22.013*d,5.12,j*8-3+n*1.15),(.13,1.47,1.047),'647686:Pane')
    for x in range(-21,22,3):
        for z in (6,9):line((x,15.1,z-.53),(x+1.49,13.72,z-.53),.095,'a54829:Wear')
    label(6.4,14.5,9.57,'跃 港    /    07    PORTLINE   TERMINAL',.016)
    cable((-21,12.8,24),(21,12.8,24),2.16)
    for d in D:
        for k in D:
            box((d*9.43,3.12,k*7.38),(.65,.893,1.84),'c7d0ce:Paint')
            for i in range(10):box((d*9.081,2.78+i*.074,k*7.38),(.057,.034,1.63),'4c575e:Steel')
            for offset in D:
                box((d*9.38,2.609,k*7.38+offset*.7),(.87,.09,.086),ink)
                beam((d*9.75,2.16,k*7.38+offset*.7),(d*9.04,2.6,k*7.38+offset*.7),.037,steel)
            label(9.712*d,1.6,8.16*k,"装卸区   "+("A" if d<0 else "B"),.005,-90*d)
            label(8*k,4.7,27.81*d,"入库  /  IN" if k>0 else "发车  /  OUT",.006,180 if d>0 else 0,ink)
    for i in range(9):
        box((5.45, .011, 18.5+i*.25),(4.3,.008,.12),ivory,False,.04)
        box((-5.45, .011, -18.5-i*.25),(4.3,.008,.12),ivory,False,.04)
