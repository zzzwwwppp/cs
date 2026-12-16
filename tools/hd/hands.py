from meshlib import *

def hand(m,d,origin,scale=1.,detailed=False):
    side='R' if d>0 else 'L'
    wrist='Hand'+side
    fore='Forearm'+side
    def p(x,y,z):return V(origin)+V((x*d,y,z))*scale
    m.bone_def(wrist,p(.052,-.005,.066),p(.052,.004,-.031),fore)
    m.bone=wrist
    def panel(pos,dims,c,axis='X',n=12,ex=.53):
        m.band(p(*pos),V(dims)*scale,c,axis,n,ex)
    m.sweep([(p(x,y,z),r*scale,h*scale) for z,x,y,r,h in [
        (-.062,.046,0,.012,.034),(-.047,.048,0,.023,.053),(-.015,.053,.002,.026,.063),
        (.014,.055,.003,.024,.063),(.04,.052,.002,.027,.054),(.063,.053,-.004,.031,.043),
        (.081,.056,-.005,.034,.042)]],9,24 if detailed else 12,.8,(0,0,1))
    panel((.075,.003,.004),(.021,.103,.065),1)
    panel((.085,.006,.01),(.011,.073,.044),4)
    for j in range(3):
        m.tube([p(.091,.017-j*.009,-.001),p(.091,.012-j*.009,.019)],.0022*scale,3 if j==0 else 10,6)
    if detailed:
        for t in (-1,1):
            for i in range(9):
                z=-.023+.007*i
                m.tube([p(.081,t*.043,z),p(.081,t*.043,z+.0038)],.00068,6,5)
        for j in range(6):
            panel((.082,-.02+.007*j,.045),(.009,.003,.019),1)
    lengths=[1,1.045,.97,.84]
    for j in range(5):
        if j<4:
            y=.044-.029*j
            f=lengths[j]
            pts=[(.055,y,-.017),(.054,y,-.046*f),(.033,y+.001,-.065*f),(.007,y+.002,-.066*f),(-.018*f,y+.003,-.057*f),(-.036*f,y+.006,-.041*f),(-.038*f,y+.008,-.031*f)]
            r=.014 if j!=3 else .0126
        else:
            pts=[(.052,.022,.039),(.029,.039,.043),(.009,.05,.049),(-.018,.057,.046),(-.035,.059,.026),(-.045,.058,.008),(-.046,.057,-.003)]
            r=.0158
        seq=[p(*a) for a in pts]
        digit=['Index','Middle','Ring','Little','Thumb'][j]
        bones=[digit+str(n+1)+side for n in range(3)]
        for k in range(3):
            m.bone_def(bones[k],seq[2*k],seq[2*k+2],wrist if k==0 else bones[k-1])
        rows=[]
        for k,loc in enumerate(seq):
            rr=r*scale*[.84,1.07,1,.96,.91,.84,.44][k]
            w=mix(wrist,bones[0],.42) if k==0 else mix(bones[0],bones[1],.45) if k==2 else mix(bones[1],bones[2],.46) if k==4 else bones[min(k//2,2)]
            if detailed and k in (2,4):
                rows.append((loc.lerp(seq[k-1],.19),rr*.9,rr*.94,w))
            rows.append((loc,rr,rr*1.04,w))
        m.sweep(rows,9 if j!=4 else 1,14 if detailed else 8,.87,None,(0,1,0),closed=False)
        m.bone=bones[0]
        if j!=4:
            panel((.067,y,-.035),(.019,.024,.037),4,'X',12 if detailed else 8,.70)
            if detailed:
                for k in range(3):
                    panel((.076,y,-.043+.008*k),(.004,.018,.003),2)
        if detailed:
            m.bone=bones[1]
            x,y,z=pts[3]
            panel((x,y,z-.012 if j!=4 else z+.01),(.032,.021,.009),4,'Z')
            for t in (-1,1):panel((x+.009*t,y,z-.016 if j!=4 else z+.014),(.003,.019,.003),2,'Z',8)
            m.bone=bones[2]
            m.oval(seq[5],V((r*.91,r*.9,r*.99))*scale,4,10,5)
        m.bone=wrist
    # Cuff follows the forearm; flexible wrist bridges both bones.
    for k,(z,r,c) in enumerate([(.077,.048,1),(.1,.05,4),(.117,.052,1)]):
        m.bone=mix(wrist,fore,.36+k*.27)
        panel((.055+.009*k,-.006-.006*k,z),(r*1.93,r*2.06,.033),c,'Z',20 if detailed else 10,.81)
    if detailed:
        panel((.111,-.004,.103),(.013,.077,.036),9)
        for j in range(4):panel((.119,-.026+.013*j,.102),(.004,.006,.029),10)
        for j in range(2):panel((.071,-.061,.098+j*.011),(.065,.007,.005),2)
    m.bone=fore

def arms(key):
    m=Model(key,'arms')
    m.bone_def('Root',(0,-.3,.18),(0,-.2,.18))
    for d in (-1,1):
        side='R' if d>0 else 'L'
        org=V((0,-.113,.005 if d>0 else -.276))
        end=org+V((d*.052,-.005,.066))
        start=org+V((d*.222,-.155,.391))
        fore='Forearm'+side
        m.bone_def(fore,start,end,'Root')
        m.bone=fore
        path=[(org+V((d*x,y,z)),r,r*1.06) for z,x,y,r in [
            (.08,.055,-.007,.041),(.108,.07,-.012,.046),(.137,.092,-.022,.058),
            (.154,.098,-.032,.059),(.166,.104,-.039,.061),(.182,.113,-.044,.058),
            (.211,.129,-.056,.067),(.228,.137,-.064,.071),(.24,.139,-.071,.066),
            (.263,.151,-.078,.073),(.277,.16,-.088,.075),(.29,.167,-.093,.073),
            (.315,.179,-.109,.079),(.345,.198,-.126,.082),(.395,.226,-.158,.084),(.515,.28,-.214,.081)]]
        m.sweep(path,0,32,.91,None,fold=.057)
        m.sweep(path[2:5],1,28,.9,None)
        for k in (2,4,9,12):
            a=path[k][0];b=path[k+1][0];r=path[k][1]+.002
            m.sweep([(a,r,r*1.05),(a.lerp(b,.35),r+.002,r*1.08),(a.lerp(b,.56),r,r*1.06)],1 if k!=4 else 10,28,.94,None)
        for side_ in (-1,1):
            m.tube([a+V((r*side_*.41,r*.931,.0)) for a,r,_ in path[4:]],.0016,1,7)
        hand(m,d,org,1,True)
    m.save()
