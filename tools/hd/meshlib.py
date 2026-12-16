"""Original parametric modelling tools. Coordinates in Godot metres, +Y up, forward -Z."""
import bpy, math, json, struct, os
from mathutils import Vector as V, Matrix
from math import sin,cos,sqrt,pi,tau
from bake import root,tile_index,names
art=root/'art/hd'
dest=root/'game/assets/hd'
def point(p): return (p[0],-p[2],p[1])
def sgnpow(v,n):return math.copysign(abs(v)**n,v)
def mix(a,b,w):
    w=max(0,min(1,w))
    return {a:1-w,b:w}
def norm(a):return V(a).normalized()
class Model:
    def __init__(self,key,kind,lite=False):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version=0
        self.key,self.kind,self.lite=key,kind,lite
        self.pts=[];self.faces=[];self.uv=[];self.smooth=[];self.weights=[]
        self.bones={};self.bone=None
    def bone_def(self,name,a,b,parent=None):
        self.bones[name]=(a,b,parent)
    def face(self,indices,uv,m,s=True):
        idx=tile_index(self.key,m)
        self.faces.append(indices);self.smooth.append(s)
        x=idx%4;y=idx//4
        self.uv.extend([((x+.026+.948*u)/4,1-(y+.026+.948*(1-v))/4) for u,v in uv])
    def vert(self,p,w=None):
        w=self.bone if w is None else w
        if callable(w):w=w(p)
        self.weights.append({w:1.} if isinstance(w,str) else w)
        self.pts.append(point(p))
        return len(self.pts)-1
    def sweep(self,rows,m,n=16,exp=1,axis=(0,1,0),ref=(1,0,0),w=None,fold=0,closed=False):
        # Each row contains the centre, radii, optional blend weights.
        if self.lite:n=max(6,(n//8)*4)
        rings=[];path=[V(r[0]) for r in rows]
        distances=[0.]
        for i in range(1,len(path)):distances.append(distances[-1]+(path[i]-path[i-1]).length)
        ref=V(ref)
        for j,(p,r,h,*rest) in enumerate(rows):
            t=norm(axis) if axis else norm(path[min(j+1,len(rows)-1)]-path[max(j-1,0)])
            if abs(t.dot(ref))>.98:ref=t.orthogonal().normalized()
            b=t.cross(ref).normalized();a=b.cross(t)
            if axis is None:ref=a
            ring=[]
            for i in range(n):
                u=tau*i/n
                cr=sgnpow(cos(u),exp);sr=sgnpow(sin(u),exp)
                wrinkle=fold*sin(j*2.4+2.6*sin(u)+.5*sin(5*u))*sin(pi*j/(len(rows)-1))
                pos=V(p)+(a*cr*r+b*sr*h)*(1+wrinkle)+t*wrinkle*r*.57
                ring.append(self.vert(pos,rest[0] if rest else w))
            rings.append(ring)
        for j,(r,s) in enumerate(zip(rings,rings[1:])):
            v=distances[j]/distances[-1];v2=distances[j+1]/distances[-1]
            for i in range(n):
                k=(i+1)%n
                self.face((r[i],r[k],s[k],s[i]),((i/n,v),((i+1)/n,v),((i+1)/n,v2),(i/n,v2)),m)
        if not closed:
            for j in (0,-1):
                indices=list(range(n))
                if j==0:indices.reverse()
                self.face(tuple(rings[j][i] for i in indices),[(.5+.47*cos(i*tau/n),.5+.47*sin(i*tau/n)) for i in indices],m,False)
    def tube(self,path,r,m,n=8,w=None):
        self.sweep([(p,r,r) for p in path],m,n,axis=None,w=w)
    def oval(self,p,size,m,n=16,rings=9,exp=1,w=None):
        x,y,z=p;a,b,c=size
        rows=[]
        for j in range(rings+1):
            t=(j/rings-.5)*3.10
            f=sgnpow(cos(t),exp)
            rows.append(((x,y+sgnpow(sin(t),exp)*b,z),a*f,c*f))
        self.sweep(rows,m,n,exp,w=w)
    def band(self,p,size,m,axis='Y',n=16,exp=.48,bevel=.13,w=None):
        a,b,c=size
        d,r,h={'Y':(b,a,c),'Z':(c,a,b),'X':(a,c,b)}[axis]
        t=V({'Y':(0,1,0),'Z':(0,0,1),'X':(1,0,0)}[axis])
        u=(0,0,1) if axis=='X' else (1,0,0)
        bvl=min(r,h,d)*bevel
        rows=[(V(p)+t*y,(r/2-f),(h/2-f)) for y,f in ((-d*.5,bvl),(-d*.5+bvl,0),(d*.5-bvl,0),(d*.5,bvl))]
        self.sweep(rows,m,n,exp,axis=t,ref=u,w=w)
    def panel(self,x,depth,outline,m,bevel=.003):
        # Outline coordinates in the side elevation (Z,Y). Bevelled edge loops.
        q=[V(t) for t in outline]
        if sum(a.x*b.y-a.y*b.x for a,b in zip(q,q[1:]+q[:1]))<0:q.reverse()
        lo=[min(p[i] for p in q) for i in range(2)]
        sz=[max(p[i] for p in q)-lo[i] for i in range(2)]
        n=len(q);b=min(bevel,depth*.34);rings=[]
        for shift,cut in [(depth*.5,b),(depth*.5-b,0),(-depth*.5+b,0),(-depth*.5,b)]:
            row=[]
            for j,p in enumerate(q):
                u=(p-q[j-1]).normalized();v=(q[(j+1)%n]-p).normalized()
                bis=(u+v).normalized()
                s=p+V((-bis.y,bis.x))*cut/max(.48,u.dot(bis))
                row.append(self.vert((x+shift,s.y,s.x)))
            rings.append(row)
        for j in (0,3):
            seq=list(range(n))
            if j==0:seq.reverse()
            self.face([rings[j][k] for k in seq],[tuple((q[k][i]-lo[i])/sz[i] for i in range(2)) for k in seq],m,False)
        for j in range(3):
            for i in range(n):
                k=(i+1)%n
                self.face([rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],[(0,0),(1,0),(1,1),(0,1)],m,False)
    def loop(self,p,outer,inner,width,m,n=24,exp=1,axis='Z'):
        x,y,z=p
        t=V((0,0,1) if axis=='Z' else (0,1,0))
        a,b=outer;c,d=inner
        f=width/2;e=min(.0025,width*.16,(a-c)*.3,(b-d)*.3)
        vals=[(-f+e,a,b),(f-e,a,b),(f,a-e,b-e),(f,c+e,d+e),(f-e,c,d),(-f+e,c,d),(-f,c+e,d+e),(-f,a-e,b-e),(-f+e,a,b)]
        self.sweep([(V(p)+t*i,r,h) for i,r,h in vals],m,n,exp,axis=t,closed=True)
    def armature(self):
        arm=bpy.data.armatures.new('PS_Humanoid')
        ob=bpy.data.objects.new('Rig',arm)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active=ob
        bpy.ops.object.mode_set(mode='EDIT')
        for name,(a,b,parent) in self.bones.items():
            eb=arm.edit_bones.new(name)
            eb.head=point(a);eb.tail=point(b)
            if parent:eb.parent=arm.edit_bones[parent]
        bpy.ops.object.mode_set(mode='OBJECT')
        ob.show_in_front=True
        return ob
    def material(self):
        mat=bpy.data.materials.new('PS_'+self.key)
        mat.use_nodes=True
        nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF')
        def node(kind,x,y):
            a=nt.nodes.new(kind);a.location=(x,y);return a
        def tex(suffix,y):
            img=bpy.data.images.load(str(dest/'textures'/(self.key+'_'+suffix+'.png')))
            if suffix!='base':img.colorspace_settings.name='Non-Color'
            t=node('ShaderNodeTexImage',-920,y);t.image=img
            return t.outputs[0]
        nt.links.new(tex('base',460),bs.inputs['Base Color'])
        normal=node('ShaderNodeNormalMap',-455,-360)
        nt.links.new(tex('normal',-280),normal.inputs['Color'])
        nt.links.new(normal.outputs[0],bs.inputs['Normal'])
        orm=node('ShaderNodeSeparateColor',-480,60)
        nt.links.new(tex('orm',80),orm.inputs[0])
        for idx,slot in [(1,'Roughness'),(2,'Metallic')]:nt.links.new(orm.outputs[idx],bs.inputs[slot])
        return mat
    def save(self):
        key=self.key+('_lite' if self.lite else '')
        data=bpy.data.meshes.new(key)
        data.from_pydata(self.pts,[],self.faces)
        data.polygons.foreach_set('use_smooth',self.smooth)
        uv=data.uv_layers.new(name='Surface')
        uv.data.foreach_set('uv',[p for v in self.uv for p in v])
        data.update()
        ob=bpy.data.objects.new('Skin' if self.bones else 'Design',data)
        bpy.context.collection.objects.link(ob)
        ob.data.materials.append(self.material())
        if self.bones:
            rig=self.armature()
            groups={k:ob.vertex_groups.new(name=k) for k in self.bones}
            for i,w in enumerate(self.weights):
                assert w and abs(sum(w.values())-1)<1e-5,(i,w)
                for bone,weight in w.items():
                    if weight>0:groups[bone].add([i],weight,'REPLACE')
            ob.parent=rig;ob.modifiers.new('Human','ARMATURE').object=rig
        bpy.context.view_layer.objects.active=ob
        ob.select_set(True)
        destfile=dest/self.kind/(key+'.glb')
        blend=art/self.kind/(key+'.blend')
        if not self.lite:
            for img in bpy.data.images:
                if img.source=='FILE' and img.filepath:
                    img.filepath='//'+os.path.relpath(img.filepath,blend.parent).replace(chr(92),'/')
            bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True,relative_remap=False)
        bpy.ops.export_scene.gltf(filepath=str(destfile),export_format='GLB',export_animations=False,export_image_format='NONE',export_yup=True,export_skins=True,export_extras=False)
        # glTF external images share one copy across both display meshes.
        raw=destfile.read_bytes()
        end=20+struct.unpack_from('<I',raw,12)[0]
        gl=json.loads(raw[20:end])
        gl['images']=[{'uri':'../textures/'+self.key+'_'+tag+'.png'} for tag in ('base','normal','orm')]
        gl['samplers']=[{'minFilter':9987,'magFilter':9729}]
        gl['textures']=[{'sampler':0,'source':i} for i in range(3)]
        gl['materials']=[{'name':'PS_'+self.key,'pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicRoughnessTexture':{'index':2}},'normalTexture':{'index':1},'occlusionTexture':{'index':2}}]
        for mesh in gl['meshes']:
            for part in mesh['primitives']:part['material']=0
        buf=json.dumps(gl,separators=(',',':')).encode()
        buf+=b' '*(-len(buf)%4)
        destfile.write_bytes(struct.pack('<4sIII4s',b'glTF',2,20+len(buf)+len(raw)-end,len(buf),b'JSON')+buf+raw[end:])
        print('BUILT',key,len(self.pts),sum(len(f)-2 for f in self.faces),len(self.bones),flush=True)
