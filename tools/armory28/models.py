"""Original Port Shift 28 cosmetic shells. The meshes are solid visual props."""
from pathlib import Path
import sys,math
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"hd"))
from meshlib import Model
from bake import modern

# Seven-segment industrial inventory stamps. Left-side and right-side inlays.
def build(key,lite=False):
    i=modern.index(key)
    m=Model(key,"equipment",lite)
    W=[.095,.089,.105,.073,.084,.09,.096,.10,.091,.047,.046,.049][i]
    L=[.73,.49,1.04,.29,.37,.52,.76,.82,.87,.34,.28,.29][i]
    def plate(points,mat=0,depth=W,x=0,b=.003):
        m.panel(x,depth,[(-s,y) for s,y in points],mat,b)
    def block(s,y,w,h,d,c=0,x=0,axis='Z',e=.29,n=20):
        m.band((x,y,-s),(w,h,d),c,axis,n,e,.115)
    def roundel(s,y,d,r,c=1,x=0):
        block(s,y,2*r,2*r,d,c,x,'Z',1,32)
    def bolt(s,y,x,r=.008):
        block(s,y,.006,r*2,r*2,2,x,'X',1,16)
        if not lite:
            block(s,y,.007,r,r,14,x,'X',1,8)
            block(s,y,.008,r*.19,r*.79,5,x)
    def stamp(s,y,x):
        if lite:return
        k=.002
        for num in str(2801+i):
            for j in ((0,1,3,4,5,6),(3,6),(0,3,2,4,1),(0,3,2,6,1),(5,2,3,6),(0,5,2,6,1),(0,5,2,6,1,4),(0,3,6),(0,1,2,3,4,5,6),(0,3,5,2,6,1))[int(num)]:
                dx,dy=((1,2),(1,-2),(1,0),(2,1),(0,-1),(0,1),(2,-1))[j]
                block(s+dx*k,y+dy*k,.001,k*(.31 if j<3 else 1.6),k*(1.64 if j<3 else .31),13,x,'X',.23,8)
            s+=.007
        for n in range(3):
            plate([(s,.0+y),(s+.005,.006+y),(s+.009,y+.006),(s+.004,y)],6,.001,x,.00015)
            s+=.006
    def grip():
        plate([(-.032,-.014),(.052,-.02),(.043,-.066),(.007,-.181),(-.069,-.176),(-.045,-.093)],4,.071,0,.007)
        block(-.031,-.176,.08,.019,.088,1,0,'Y')
        for side in [-1,1]:
            plate([(-.036,-.063),(.023,-.06),(-.001,-.156),(-.057,-.155)],8,.006,.036*side)
            if not lite:
                for j in range(7):block(-.008-j*.003,-.077-j*.011,.004,.003,.043,1,side*.04)
            bolt(-.012,-.067,side*.037,.006)
    def sights(end):
        for s in (-.048,end):
            block(s,.066,.069,.02,.039,1)
            if s<0:
                for d in [-1,1]:block(s,.082,.019,.022,.025,2,d*.022)
            else:block(s,.078,.014,.03,.015,1)
            if not lite:
                for d in [-1,1] if s<0 else [0]:
                    roundel(s-.013,.087,.004,.0028,15,d*.022)
    def optic(long):
        y=.161 if long else .143
        for s in [.031,.171]:
            block(s,.092,.075,.078,.037,1)
            roundel(s,y,.035,.052,1)
            bolt(s,.084,.039)
        roundel(.108,y,.342 if long else .254,.043,2)
        for s,d,r in [(-.075 if long else -.025,.117,.056),(.274 if long else .242,.132,.068 if long else .05)]:
            roundel(s,y,d,r,1)
            for j in range(5):
                roundel(s-.032+j*.014,y,.007,r+.004,2 if j else 10)
            for t in [-1,1]:
                roundel(s+t*d*.5,y,.004,r*.76,7)
                m.loop((0,y,-s-t*d*.52),(r,r),(r*.78,r*.78),.012,14,32)
        block(.099,y+.056,.066,.036,.066,1,0,'Y',1)
        for j in [-1,1]:block(.099,y,.033,.06,.06,2,j*.05,'X',1)
        if not lite:
            for j in range(20):
                a=j*math.pi/10
                block(.099+.033*math.cos(a),y+.056,.003,.025,.004,5,.033*math.sin(a))
    def tail(wood,cut):
        if cut:
            for y in [.016,-.044]:roundel(-.163,y,.237,.014,5)
            plate([(-.286,.045),(-.238,.048),(-.236,-.09),(-.28,-.133)],1,.071)
        else:
            plate([(-.31,.016),(-.254,.034),(-.162,.025),(-.109,.004),(-.052,.008),(-.057,-.051),(-.198,-.069),(-.297,-.132)],9 if wood else 2,.082,0,.008)
            block(-.224,.031,.076,.029,.154,9 if wood else 4)
            for d in [-1,1]:
                bolt(-.228,-.029,.042*d)
                if not wood:plate([(-.282,-.01),(-.18,-.005),(-.273,-.081)],8,.005,.041*d)
        block(-.305,-.053,.08,.173,.021,4)
    def rail(a,b,h):
        block((a+b)/2,h,.047,.014,b-a,14)
        if not lite:
            for j in range(int((b-a)/.019)):
                block(a+.01+.019*j,h+.009,.059,.009,.012,2)
    if i in (3,4):
        grip()
        block(.103,-.018,.071,.057,.297,1)
        plate([(-.066,.053),(L-.027,.053),(L,.022),(L,-.012),(-.072,-.016)],0,W,0,.006)
        if i==4:
            plate([(.106,.056),(L-.04,.066),(L,.027),(L,-.034),(.24,-.058),(.10,-.036)],2,W+.007)
            block(.265,.062,.031,.017,.125,5)
        else:
            block(.177,-.048,.053,.013,.083,8)
        roundel(L,.018,.009,.022,14)
        sights(L-.045)
        plate([(.026,-.035),(.139,-.035),(.126,-.09),(.021,-.092)],4,.032)
        for d in [-1,1]:
            x=d*(W/2+.001)
            for j in range(8 if not lite else 3):block(-.053+j*.011,.021,.004,.048,.005,14,x)
            bolt(.061,-.019,x)
            stamp(.046,.021,x+d*.001)
            if i==4:
                for j in range(4):block(.26+j*.019,.031,.006,.019,.012,14,x+.004*d)
    elif i<9:
        grip()
        tail(i in (0,8),i in (1,5))
        end=[.50,.349,.565,0,0,.39,.527,.602,.425][i]
        plate([(-.089,.014),(-.062,.057),(.144,.061),(.235,.032),(.216,-.042),(.128,-.071),(-.057,-.053)],0,W,0,.007)
        block(.064,.017,W+.004,.079,.281,0)
        block(.092,-.051,.041,.049,.11,1)
        roundel((end+L)*.5,.009,L-end+.14,.022 if i!=2 else .018,5)
        roundel(L-.041,.009,.092,.032 if i!=2 else .027,1)
        roundel(L+.005,.009,.004,.017,14)
        for n in range(4):roundel(L-.079+.021*n,.009,.006,.034,2)
        if i==0:
            # Laminate furniture and strongly curved silhouette.
            roundel(.357,.019,.288,.052,9)
            block(.328,.05,.078,.042,.20,9)
            roundel(.539,.036,.138,.017,2)
            plate([(.105,-.044),(.198,-.042),(.211,-.135),(.255,-.229),(.18,-.267),(.121,-.156)],2,.068)
            for d in [-1,1]:
                for j in range(3):
                    t=.129+.022*j
                    m.tube([(d*.035,-.064,-t),(d*.035,-.142,-t-.018),(d*.035,-.239+j*.008,-t-.063)],.003,14)
            sights(.566)
        elif i==1:
            roundel(.255,.02,.207,.055,1)
            for j in range(7):roundel(.189+j*.024,.02,.01,.059,2)
            plate([(.095,-.044),(.147,-.044),(.12,-.269),(.067,-.264)],2,.048)
            sights(.29)
        elif i==5:
            block(.265,.011,.092,.109,.263,0)
            block(.13,-.159,.058,.213,.068,1)
            block(.13,-.257,.063,.025,.078,5)
            for j in range(6):block(.325+j*.013,.003,.102,.088,.006,14)
            rail(-.05,.39,.059)
            sights(.359)
        elif i==8:
            roundel(.406,-.053,.653,.022,2)
            roundel(.315,-.044,.256,.054,9)
            for j in range(11):roundel(.22+.018*j,-.044,.009,.056,1)
            block(.138,-.022,.10,.055,.19,2)
            sights(.8)
        else:
            block((end+.185)*.5,.007,.093,.098,end-.16,0)
            if i==2:
                plate([(.133,-.044),(.238,-.034),(.224,-.154),(.125,-.152)],1,.081)
                block(-.176,.033,.084,.066,.201,0)
                roundel(.722,.01,.23,.024,2)
            elif i==6:
                plate([(.105,-.044),(.197,-.046),(.214,-.232),(.126,-.223)],1,.071)
                block(.17,-.21,.079,.038,.098,6)
                sights(.492)
            else:
                plate([(.101,-.046),(.196,-.046),(.224,-.17),(.131,-.184)],0,.078)
                block(.284,-.065,.099,.043,.157,8)
            rail(-.068,end,.059)
            for d in [-1,1]:
                for j in range(int((end-.24)/.037)):
                    block(.223+j*.037,.021,.005,.024,.027,14,.047*d,'X',.72)
                    if not lite:block(.223+j*.037,-.011,.005,.013,.023,8,.047*d)
            if i in [2,7]:optic(i==2)
        block(.254,-.062,.08,.039,.128,4)
        for d in [-1,1]:
            x=d*(W*.5+.004)
            block(.068,.025,.008,.039,.14,2,x)
            block(.062,.023,.009,.017,.098,14,x)
            for n in [-.044,.105,.181]:bolt(n,-.017,x)
            stamp(.035,-.019,x+d*.003)
            if not lite:
                for j in range(5):block(-.064+j*.012,.023,.004,.05,.004,1,x)
                for t in [.19,end-.018]:
                    bolt(t,-.003,d*.05)
    else:
        # The three knives all use the same wrist position and gameplay reach.
        roundel(.005,-.057,.185,.038,4)
        for d in [-1,1]:
            plate([(-.09,-.031),(.085,-.029),(.095,-.073),(.058,-.09),(-.081,-.086)],(8,9,6)[i-9],.014,.033*d)
            for z in (-.063,.012,.074):bolt(z,-.056,.04*d,.009 if z<.07 else .014)
            stamp(-.044,-.051,.041*d)
        shape=[[(.083,-.024),(.267,-.024),(.349,-.051),(.303,-.074),(.092,-.084)],
               [(.078,-.038),(.227,-.019),(.29,-.042),(.231,-.076),(.083,-.076)],
               [(.074,-.023),(.167,-.011),(.238,-.029),(.293,-.091),(.279,-.146),(.242,-.088),(.171,-.067),(.084,-.076)]][i-9]
        plate(shape,5,.017,0,.0025)
        for d in [-1,1]:
            plate([(a,b+.007) for a,b in shape[2:]]+[(.116,-.056)],13,.002,d*.009,.0003)
        if i==9:
            block(.091,-.054,.048,.14,.016,1)
            for j in range(7):block(.117+j*.011,-.023,.022,.009,.005,2)
        if i==10:
            for d in [-1,1]:bolt(.102,-.044,.016*d,.008)
        if i==11:m.loop((0,-.057,.115),(.041,.041),(.03,.03),.019,2,32)
    m.save()

for key in sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else modern:
    build(key)
    build(key,True)
