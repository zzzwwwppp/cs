"""Port Shift / independent PBR trim-sheet baker. Run with Blender's bundled Python."""
from pathlib import Path
import math,struct,zlib,sys
import numpy as np
root=Path(__file__).resolve().parents[2]
art=root/'art/hd/textures'
output=root/'game/assets/hd/textures'
actors={
 'deep':('233e59','182734','2482e3','487298'),
 'frost':('72868f','324354','2c87d9','abbeca'),
 'sand':('b29974','564133','d8352b','c4b394'),
 'shade':('37393f','222329','b92e3c','625156'),
 'black':('324961','22252a','2774ae','777c80'),
 'umber':('917e62','513e32','a63524','9d7750')}
styles=[
 ('415664','df692c'),('374250','56c6cc'),('3c475c','699bdb'),('b1afa2','d29332'),
 ('272733','916eaa'),('4e5962','6ccbbe'),('215373','accdd9'),('565c51','d6a13a'),
 ('75332c','f58245'),('b2b8b2','238f9b'),('3e484b','6e87c6'),('94aeba','397199'),
 ('766452','d69641'),('63312c','f46942'),('424c44','d2a752')]
names=list(actors)+['p%02d'%j for j in range(15)]
modern=["ar47","v9","ax90","p9","h50","k45","mx4","s56","sg12","tanto","fold","curve"]
names+=modern
styles+=[["3d444a","8e603a"],["444c4d","929876"],["484843","a78961"],["343940","666c73"],["86888a","816343"],["4b514b","929a84"],["585a4b","a99d7c"],["5a564d","86775e"],["3b3e42","784c34"],["444a50","546149"],["6c6b5f","ad7f44"],["47484a","854841"]]
def png(path,img):
    img=np.ascontiguousarray(img,dtype=np.uint8)
    h,w,c=img.shape
    def chunk(tag,b):
        return struct.pack('>I',len(b))+tag+b+struct.pack('>I',zlib.crc32(tag+b))
    raw=b''.join(b'\0'+r.tobytes() for r in img)
    path.parent.mkdir(exist_ok=True,parents=True)
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,3))+chunk(b'IEND',b''))
def tile_index(key,m):
    return (m*5+names.index(key)*3)%16
def bake(key):
    seed=names.index(key)
    rng=np.random.default_rng(22031+seed)
    fabric=key in actors
    if fabric: main,sub,accent,trim=actors[key]
    else:
        main,accent=styles[seed-6]
        sub='232b32';trim='87939a'
    # Physical families: fabric, webbing, ceramic, accent paint, silicone, steel,
    # thread, smoked glass, carbon, leather, outer shell, tabs, knits, edge, ink, badge.
    palette=[main,sub,'363f48',accent,'212329','818a8f','cec6ab','183142','252b31',
             sub if key in ('black','umber') else '393838',trim,accent,main,'a9b0b2','11161c','e6e8da']
    if key in modern:
        palette[9]=accent
        palette[6]='5a5949'
        palette[13]='c1c0b9'
        palette[7]='193439'
    relief=np.load(art/'relief.npz')
    maps=np.empty((4,2048,2048,3),dtype=np.uint8)
    size=1024
    y,x=np.mgrid[:size,:size].astype('f')/size
    twopi=math.pi*2
    def field(n):
        p=rng.standard_normal((n,n),dtype=np.float32)
        a=x*n;b=y*n
        i=a.astype(int);j=b.astype(int)
        u=a-i.astype('f');v=b-j.astype('f')
        u=u*u*(3-2*u);v=v*v*(3-2*v)
        return (p[j,i]*(1-u)+p[j,(i+1)%n]*u)*(1-v)+(p[(j+1)%n,i]*(1-u)+p[(j+1)%n,(i+1)%n]*u)*v
    noise=field(10); cloud=field(25);grain=field(110)
    wear=field(53)
    a=np.sin(x*twopi*99);b=np.sin(y*twopi*99)
    cross=np.sin((x-y)*twopi*42)
    camo=field(7)+.45*noise+.24*cloud
    def sample(f):
        return f.reshape(512,2,512,2).mean((1,3))
    for m,hexval in enumerate(palette):
        tint=np.frombuffer(bytes.fromhex(hexval),dtype='uint8').astype('f')
        dust=rng.standard_normal(x.shape,dtype='f')
        brushed=rng.standard_normal((size,1),dtype='f')
        cloth=(fabric and m in (0,1,6,10,12)) or (key in modern and m==6)
        metal=m in (5,13) or (not fabric and m in (0,2,3,10,11))
        leath=m==9 and key!='umber'
        spec=.53 if metal else (.72 if cloth else .62)
        metallic=.87 if m in (5,13) else (.48 if metal else .03)
        height=.055*dust+.085*grain
        signal=dust*3.4+grain*1.9+cloud*1.7+noise*1.8
        if cloth or m==8 or (key=='umber' and m==9):
            weave=(a+b)*.54+cross*(1.12 if m==8 else .36)
            if m in (1,12):weave+=.72*np.cos(y*twopi*48)
            height+=weave*.32
            signal+=weave*(10 if m==8 else 6)
            if key in ('frost','sand') and m in (0,12):
                signal+=np.select([camo>.85,camo<-.55],[22,-26],default=0)
        elif m==4:
            grip=np.maximum(0,np.sin((x+y)*twopi*33)*np.sin((x-y)*twopi*33))
            height+=grip*.88;signal+=grip*12
        elif key in modern and m==9:
            wood=np.sin((y+noise*.012+cloud*.003)*twopi*44)
            knots=np.sin((y+x*.045+grain*.001+cloud*.009)*twopi*11)
            signal+=wood*9+knots*11+brushed*6
            height+=wood*.15+knots*.11
            spec=.52
        elif leath:
            pebble=np.tanh(grain*2+cloud*.52)
            height+=pebble*.38
            signal+=pebble*5;spec=.45
        elif m==7:
            height*=.025;spec=.14;metallic=.46
            signal=.32*signal+33*np.exp(-((x-y*.51-.27)*5)**2)+14*np.cos(6*y)
        elif metal:
            height+=.058*brushed
            signal+=brushed*(5.5 if m==5 else 2.4)
            if m==5:spec=.35
        edge=np.minimum(np.minimum(x,1-x),np.minimum(y,1-y))
        ridge=np.exp(-((edge-.044)/.007)**2)
        if cloth or leath:
            stitches=ridge*(np.cos((x+y)*twopi*46)>-.35)
            height+=stitches*.65;signal+=stitches*16
        elif m!=7:
            for _ in range(42):
                cx,cy=rng.uniform(.04,.96,2)
                slope=rng.uniform(-1.8,1.8); length=rng.uniform(.008,.096)
                i=int(cx*size);j=int(cy*size);l=int(length*size)+1
                sl=np.s_[max(0,j-2*l):j+2*l,max(0,i-l):i+l]
                scar=np.maximum(0,1-abs((y[sl]-cy-slope*(x[sl]-cx)))*610)*np.maximum(0,1-abs(x[sl]-cx)/length)
                height[sl]-=scar*.8;signal[sl]+=scar*47
            chip=np.clip((.043-edge)*48+wear*.75+grain*.25-1.1,0,1)
            signal+=chip*50;height-=chip*.6
        # High resolution relief to tangent space, curvature and eight horizon probes.
        du=(np.roll(height,-1,1)-np.roll(height,1,1))
        dv=(np.roll(height,-1,0)-np.roll(height,1,0))
        d=np.sqrt(1+du*du+dv*dv)
        curve=4*height
        ao=np.zeros_like(x)
        for axis in (0,1):
            for sign in (-1,1):
                other=np.roll(height,sign,axis)
                curve-=other
                ao+=np.maximum(0,other-height)+.47*np.maximum(0,np.roll(height,sign*6,axis)-height)
        albedo=sample(signal+np.clip(curve,-1,1)*3)
        idx=tile_index(key,m)
        o=maps[:,(idx//4)*512:(idx//4+1)*512,(idx%4)*512:(idx%4+1)*512]
        def quant(x,q=2):return np.clip(np.rint(x/q)*q,0,255).astype('uint8')
        o[0]=np.clip(tint+np.rint(albedo/2)[...,None]*2,1,255)
        o[1,:,:,0]=quant(128-127*sample(du/d),4)
        o[1,:,:,1]=quant(128+127*sample(dv/d),4)
        o[1,:,:,2]=quant(128+127*sample(1/d),2)
        o[2,:,:,0]=quant(255-22*sample(ao)-14*sample(np.exp(-edge*43)),4)
        o[2,:,:,1]=quant(255*spec+sample(6*grain+5*cloud+4*noise)-albedo*.4,4)
        o[2,:,:,2]=int(metallic*255)
        if m==4:
            # Selected-to-active Cycles projection from the high resolution grip surface.
            normal=o[1].astype('f')/127.5-1
            macro=relief['NORMAL'].astype('f')/127.5-1
            normal[:,:,:2]+=macro[:,:,:2]*.84
            normal/=np.maximum(.001,np.linalg.norm(normal,axis=2,keepdims=True))
            o[1]=quant(127.5*(normal+1),2)
            o[2,:,:,0]=quant(o[2,:,:,0]*(.27+.73*relief['AO'][:,:,0]/255.),2)
        o[3,:,:,0]=quant(128+55*sample(curve),4)
        o[3,:,:,1]=m*16
        o[3,:,:,2]=quant(128+61*sample(height),4)
    for arr,suffix in zip(maps,['base','normal','orm','bake']):
        png((art if suffix=='bake' else output)/(key+'_'+suffix+'.png'),arr)
    print('BAKED',key,flush=True)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor
    args=sys.argv[1:] or names
    with ProcessPoolExecutor(max_workers=4) as pool:
        list(pool.map(bake,args))
