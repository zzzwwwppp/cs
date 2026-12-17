"""Offline planar irradiance and contact bake from static colliders + light sources.
R sky access / ambient occlusion, G local light, B surface decal (grease / wetness).
The deck is mapped once across 48x60 metres. Its origin is the south-west corner.
"""
from materials import save
import numpy as np
def bake(level,name,blocks,meta):
    N=1024
    Z,X=np.mgrid[0:N,0:N].astype('f')
    X=(X+.5)*(48/N)-24
    Z=30-(Z+.5)*(60/N)
    rgb=np.zeros((N,N,3),'f')
    ao=rgb[:,:,0]
    ao[:]=1.
    for x,y,z,w,h,d,a in blocks:
        if a or y+h*.5<.3:continue
        roof=y-h*.5>1.85
        if roof and (w*d<5 or y>10):continue
        spread=2.6 if roof else min(1.38,h*.58)
        u=slice(max(0,int((30-z-d/2-spread)*N/60)),max(0,int((30-z+d/2+spread)*N/60)+1))
        v=slice(max(0,int((24+x-w/2-spread)*N/48)),max(0,int((24+x+w/2+spread)*N/48)+1))
        if not X[u,v].size:continue
        dx=abs(X[u,v]-x)-w/2
        dz=abs(Z[u,v]-z)-d/2
        dist=np.hypot(np.maximum(dx,0),np.maximum(dz,0))
        f=np.clip(1-dist/spread,0,1)
        if roof:ao[u,v]*=1-f*.28
        else:ao[u,v]*=1-.53*f**2-.32*f**13
    ao[:]=np.clip(ao,.12,1)
    for x,y,z,c,p,r in meta['lamps']:
        rgb[:,:,1]+=np.clip(1-((X-x)**2+(Z-z)**2+y*y)/(r*r),0,1)**3*p*.34
    wet=rgb[:,:,2]
    rng=np.random.default_rng(709+level)
    # Track paths, oil pools and boot sole impressions are baked as independent imprints.
    if level in [0,3,4]:
        for i in range(145 if level==4 else 49):
            x,z=rng.uniform(-21,21),rng.uniform(-26,26)
            dx=(X-x)/rng.uniform(.35,2.8)
            dz=(Z-z)/rng.uniform(.28,1.5)
            field=1-dx*dx-dz*dz+.12*np.sin(7*dx+5*dz)+.13*np.cos(9*dz-dx)+.05*np.sin(21*dx+8*dz)
            wet[:]=np.maximum(wet,np.clip(field*6,0,1)*rng.uniform(.55,1.))
        for x,z in [(-2,-17),(2,19),(6,-10),(-5,9)]:
            for side in (-1,1):
                dist=X-(x+.036*(Z-z)**2+side*.79)
                edge=np.clip(1-abs(Z-z)/7,0,1)
                ao[:]*=1-edge*(.33+np.sin(Z*34+dist*25)*.08)*((abs(dist)<.143)&(abs(dist)>.025))
    if level==2:
        for j in range(-21,22):
            for i in [-1,1]:
                dx=X-(1.6+.27*np.sin(j*.54)+i*.13)
                dz=Z-j*.96-i*.24
                ao[:]*=1-((dx*15)**2+(dz*6.7)**2<1)*.32
        wet[:]=np.clip(.54+.38*np.sin(X*.62)+.27*np.sin(Z*.48),0,1)
    save(name+'_light',np.clip(rgb,0,1))
