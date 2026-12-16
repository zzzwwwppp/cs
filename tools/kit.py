from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from shapes import *
# Each silhouette uses a different composition of floating energy cells, fins and housings.
import re
dark='151d2a'; alloy='4b6075'; edge='8498ad'; rubber='222c3d'; bone='d8dedf'
colors=["ff8532","26e1f5","69c5ff","ffab46","b099ff","4fe7df","25b7ff","ffcb44","ff5732","5cedff","819fff","7edaff","ff9c28","ff6824","45cbff","ff7440","4ce6c8","ffe964","ff5028","c383ff","66bdff","ffaa37","7aeaff","60f6a0"]
def ring(x,y,z,r,w,c,n=12):
    for k in range(n):
        a=2*pi*k/n
        box((x+sin(a)*r,y+cos(a)*r,z),(2.04*r*math.tan(pi/n),w,w),c,False,-a,'Z')
def cell(x,y,z,r,l,c):
    pipe((x,y,z),r,l,dark,10,'Z')
    for v in [-.42,-.28,.27,.41]:
        pipe((x,y,z+l*v),r*1.06,l*.105,c if v<0 else alloy,10,'Z')
    pipe((x,y,z-l*.5),r*.7,.015,c,10,'Z')
    pipe((x,y,z-l*.516),r*.41,.023,rubber,10,'Z')
def gloves(left):
    for d in ([-1,1] if left else [1]):
        x=.014 if d>0 else -.07
        z=.015 if d>0 else -.305
        y=-.125
        box((x,y,z),(.147,.153,.153),dark)
        for j in range(4):
            box((x-.061*d,y+.058-.036*j,z-.011),(.065,.033,.158),rubber)
            box((x-.086*d,y+.058-.036*j,z-.026),(.024,.027,.081),alloy)
        box((x+.063*d,y+.04,z-.063),(.057,.071,.151),rubber,False,.33*d)
        box((x+.07*d,y,z),(.036,.10,.108),alloy)
        for j in range(3):
            box((x+.09*d,y+.03-j*.03,z),(.012,.012,.057),tone)
        end=(x+d*.29,-.365,z+.4)
        line((x,y-.02,z+.03),end,.163,rubber)
        line((x+.063*d,-.184,z+.087),(x+.225*d,-.31,z+.317),.19,alloy)
        for k,c in enumerate((dark,tone,dark)):
            line((x+(.05+k*.023)*d,-.17-k*.018,z+.071+k*.03),(x+(.073+k*.023)*d,-.188-k*.018,z+.101+k*.03),.199,c)
    part('Gloves',bevel=.005)
def frame(i,L):
    short=i in [1,3,4,5,6]
    w=[.137,.129,.122,.099,.125,.15,.139,.171,.148,.122,.118,.131,.184,.177,.191][i]
    h=.135 if short else .16
    box((0,-.095,.001),(.091,.207,.103),dark,False,-.21,'X')
    box((0,-.19,.025),(.107,.033,.128),alloy)
    box((0,0,-L*.31),(w,h,L*.61+.115),rubber)
    shell=bone if i in (3,9,11) else alloy
    box((0,.014,-.052),(w+.017,h,.167),shell)
    if not short:
        box((0,-.031,.069),(w*.84,.147,.124),dark)
    if i==0:
        box((0,-.014,-.33),(.19,.13,.274),alloy)
        for d in (-1,1):
            box((.086*d,.026,-.333),(.04,.096,.256),tone,False,.17,'X')
        cell(0,0,-.492,.072,.225,tone)
    if i==1:
        cell(0,.01,-.274,.089,.218,tone)
        box((0,-.099,-.15),(.115,.21,.097),alloy,False,.26,'X')
    if i==2:
        for d in [-1,1]:
            box((d*.071,0,-.37),(.051,.129,.49),alloy)
            box((d*.071,.016,-.62),(.043,.06,.304),tone)
        cell(0,0,-.664,.062,.32,tone)
        box((0,-.108,-.22),(.115,.181,.138),rubber)
    if i==3:
        box((0,.035,-.175),(.125,.085,.227),bone)
        box((0,-.038,-.185),(.084,.07,.106),tone)
        cell(0,.022,-.262,.049,.104,tone)
    if i==4:
        pipe((0,0,-.154),.115,.157,alloy,8,'X')
        for d in (-1,1):
            pipe((.08*d,0,-.154),.081,.021,tone,8,'X')
            pipe((.094*d,0,-.154),.056,.018,dark,8,'X')
        cell(0,.018,-.28,.079,.163,tone)
    if i==5:
        for d in (-1,1):
            cell(d*.061,.005,-.213,.056,.226,tone)
            box((d*.077,.064,-.16),(.046,.04,.213),edge)
    if i==6:
        box((0,.033,-.245),(.157,.088,.299),alloy)
        for d in [-1,1]:box((.074*d,.035,-.284),(.027,.05,.218),tone)
        box((0,-.11,-.242),(.09,.224,.087),dark,False,-.44,'X')
        cell(0,0,-.4,.049,.124,tone)
    if i==7:
        for k in range(6):
            a=k*pi/3
            cell(.072*cos(a),.072*sin(a),-.36,.041,.296,tone)
        pipe((0,-.128,-.16),.123,.208,alloy,10,'X')
    if i==8:
        box((0,-.139,-.225),(.108,.237,.116),alloy,False,.33,'X')
        cell(0,0,-.427,.068,.447,tone)
        for k in range(5):box((0,.046,-.255-k*.057),(.17,.159-k*.018,.034),tone if k==1 else alloy,False,-.29,'X')
    if i==9:
        for d in (-1,1):
            box((d*.079,.021,-.387),(.053,.14,.414),bone,False,.11*d)
            box((d*.068,-.017,-.534),(.031,.088,.274),tone,False,-.075*d)
        cell(0,0,-.478,.049,.467,tone)
    if i==10:
        cell(0,.008,-.449,.075,.474,tone)
        box((0,-.081,-.28),(.18,.086,.344),dark)
        box((0,.067,-.312),(.108,.068,.337),alloy)
        for d in (-1,1):box((d*.07,.014,-.25),(.04,.068,.295),rubber,False,-.1,'X')
    if i==11:
        cell(0,0,-.628,.047,.564,tone)
        box((0,-.035,-.34),(.119,.135,.431),bone)
        for d in [-1,1]:
            box((d*.068,-.07,-.512),(.039,.043,.295),alloy,False,-.235,'X')
        for k in range(4):pipe((0,0,-.615-.049*k),.079,.028,bone,8,'Z')
    if i==12:
        for d in [-1,1]:cell(d*.079,0,-.328,.079,.351,tone)
        box((0,-.079,-.274),(.243,.073,.182),alloy)
    if i==13:
        for d in [-1,1]:cell(0,.066*d,-.366,.069,.365,tone)
        for k in range(4):box((0,0,-.24-.059*k),(.175,.236,.033),alloy,False,-.2,'X')
    if i==14:
        box((0,-.139,-.142),(.28,.208,.201),alloy)
        for d in [-1,1]:
            box((d*.141,-.14,-.153),(.033,.134,.16),rubber)
            cell(d*.061,0,-.52,.059,.389,tone)
        box((0,.057,-.307),(.226,.14,.302),alloy)
        box((0,.122,-.266),(.147,.068,.195),dark)
    part('Chassis',bevel=.009)
    for d in [-1,1]:
        for k in range(3+i%4):
            box((d*(w*.5+.011),.017,-.108+k*.022),(.012,.057,.012),tone if k==0 else dark,False,-.24,'X')
        box((d*w*.4,-.033,.036),(.019,.059,.048),tone)
    box((0,.003,.061 if short else .134),(w*.73,.06,.012),dark)
    for k in range(4):
        box(((k-1.5)*.016,.009,.07 if short else .143),(.011,.028,.006),tone)
    if zoom:
        box((0,.104,-.12),(.083,.046,.126),dark)
        if zoom[0]==1:
            ring(0,.164,-.125,.054,.015,alloy,8)
            ring(0,.164,-.138,.052,.008,tone,8)
        else:
            for z,r,c in [(-.011,.067,dark),(-.044,.061,tone),(-.144,.056,alloy),(-.248,.069,dark)]:
                pipe((0,.167,z),r,.048 if z!=-.144 else .18,c,12,'Z')
            pipe((0,.167,.015),.052,.012,'153553',12,'Z')
            ring(0,.167,.024,.044,.004,tone)
            pipe((0,.232,-.126),.03,.031,edge,10)
    part('Optic')
    for d in [-1,1]:
        for k in range(6):
            box((d*w*.32,.095,-.026-k*.016),(.013,.009,.008),dark)
        for y in [-.025,.055]:
            pipe((d*w*.29,y,.032),.008,.011,edge,6,'Z')
    part('Fine')
def prop(i):
    if i==15:
        pipe((0,0,-.07),.124,.16,rubber,8,end=.086)
        for j in range(3):pipe((0,-.055+.053*j,-.07),.128-.011*j,.018,tone,8)
        pipe((0,.095,-.07),.058,.052,edge,8)
    if i==16:
        pipe((0,0,-.06),.073,.285,alloy)
        for j in [-1,1]:
            pipe((0,.093*j,-.06),.088,.047,dark)
            pipe((0,.059*j,-.06),.078,.02,tone)
        for j in range(5):box(((j-2)*.026,0,.012),(.015,.067,.014),rubber)
    if i==17:
        pipe((0,0,-.069),.071,.228,tone,8)
        for d in [-1,1]:pipe((0,d*.105,-.069),.098,.061,alloy,8)
        for k in range(4):box((.061*sin(pi*k/2),0,-.069+.061*cos(pi*k/2)),(.047,.203,.047),dark)
    if i==18:
        box((0,-.02,-.058),(.148,.214,.137),rubber)
        for j in range(5):box((0,-.08+j*.037,-.058),(.158,.021,.147),tone if j%2 else alloy)
        pipe((0,.107,-.058),.039,.078,edge,8)
    if i==19:
        pipe((0,0,-.068),.113,.119,alloy,8,'Z')
        for k in range(3):ring(0,0,.001,.028+.029*k,.011,tone,10)
        for d in [-1,1]:box((d*.084,.11,-.069),(.022,.18,.035),dark,False,-.42*d,'Z')
    if i==20:
        box((0,0,-.08),(.274,.32,.126),dark)
        for d in [-1,1]:
            box((d*.102,.178,-.08),(.074,.116,.117),alloy)
            box((d*.072,.037,0),(.127,.131,.049),alloy,False,-.23*d,'Z')
        for k in range(3):box((0,-.028-.045*k,.002),(.23,.031,.044),edge)
    if i==21:
        pipe((0,0,-.067),.161,.18,alloy,10,end=.126)
        pipe((0,.108,-.067),.126,.042,dark,10,end=.081)
        box((0,.018,.064),(.238,.069,.079),dark)
        box((0,.017,.106),(.205,.026,.016),tone)
        for d in [-1,1]:pipe((.148*d,-.018,-.052),.062,.042,rubber,8,'X')
    if i==22:
        cell(0,0,-.011,.044,.255,alloy)
        box((0,0,-.119),(.055,.189,.037),dark)
        for d in [-1,1]:
            box((0,.026*d,-.246),(.032,.049,.267),tone if d==1 else edge,False,-.084*d,'X')
        box((0,0,-.36),(.019,.044,.137),tone,False,-.217,'X')
    if i==23:
        box((0,0,-.069),(.258,.18,.145),bone)
        for d in [-1,1]:box((d*.118,0,-.069),(.032,.191,.154),alloy)
        box((0,0,.008),(.13,.128,.022),'108065')
        for j in (0,1):box((0,0,.025),(.089,.027,.014),paper,False,j*pi/2,'Z')
        box((0,.105,-.068),(.133,.039,.076),rubber)
    part('Device',bevel=.005)
for i,tone in enumerate(colors):
    data=(root/'game'/'gear'/('%02d.tres'%i)).read_text(encoding='utf8')
    zoom=[int(x) for x in re.findall(r'\d+',re.search('optics = (.*)',data)[1].split('(')[1])]
    L=float(re.search('reach = (.*)',data)[1])
    if i<15:frame(i,L)
    else:prop(i)
    gloves(i<15 and L>.4)
    for k in range(3):box(((k-1)*.045,-.23,0),(.031,.008,.106),tone,False,.35)
    part('Beacon')
    save('kit/%02d'%i)
