"""Pack the photographed texture channels. Run inside Blender, after fetch.py."""
from pathlib import Path
import bpy, numpy as np, sys, json, hashlib, shutil
sys.path.insert(0,str(Path(__file__).parent))
from fetch import items, cache, home
folder=home/'game/terrain'
folder.mkdir(exist_ok=True)
def save(name,p):
    h,w=p.shape[:2]
    buf=np.ones((h,w,4),dtype='f')
    buf[:,:,:3]=p
    img=bpy.data.images.new(name,width=w,height=h,alpha=False)
    img.colorspace_settings.name='Non-Color'
    img.pixels.foreach_set(buf.ravel())
    img.file_format='PNG'
    img.filepath_raw=str(folder/(name+'.png'))
    img.save()
    bpy.data.images.remove(img)
def read(path):
    img=bpy.data.images.load(str(path))
    img.colorspace_settings.name='Non-Color'
    w,h=img.size
    buf=np.empty((h,w,4),dtype='f')
    img.pixels.foreach_get(buf.ravel())
    bpy.data.images.remove(img)
    return buf[:,:,:3].copy()
def build():
    atlas=np.zeros((4*256,4*256,3),'f')
    manifest={}
    record=home/'art/maps25/sources.json'
    previous=json.loads(record.read_text('utf8')) if record.exists() else {}
    info=json.loads((cache/'assets.json').read_text('utf8')) if (cache/'assets.json').exists() else {}
    for i,name in enumerate(items):
        metadata=json.loads((cache/(name+'.sources')).read_text('utf8'))
        manifest[name]=dict(author=list(info.get(name,{}).get('authors',{})) or previous.get(name,{}).get('author',[]),site='https://polyhaven.com/a/'+name,license='CC0-1.0',channels=metadata)
        def file(k):
            d=metadata[k]
            path=cache/d['file']
            assert hashlib.md5(path.read_bytes()).hexdigest()==d['md5']
            return path
        if 'hdri' in metadata:
            shutil.copyfile(file('hdri'),folder/(name+'.hdr'))
            continue
        for t,suffix in [('Diffuse','base'),('nor_gl','normal')]:shutil.copyfile(file(t),folder/(name+'_'+suffix+'.jpg'))
        col=read(file('Diffuse'))
        step=col.shape[0]//256
        x=i%4*256
        y=768-i//4*256
        atlas[y:y+256,x:x+256]=col[::step,::step][:256,:256]
        orm=read(file('Rough'))
        orm[:,:,0]=read(file('AO'))[:,:,0]
        orm[:,:,2]=read(file('Metal'))[:,:,0] if 'Metal' in metadata else (.34 if i in [4,7] else .0)
        save(name+'_orm',orm)
        print(name, col.shape, np.round(col.mean((0,1)),2))
    save('contact_sheet',atlas)
    (folder/'contact_sheet.png').replace(cache/'contact_sheet.png')
    (home/'art/maps25').mkdir(exist_ok=True)
    (home/'art/maps25/sources.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),'utf8')
if __name__=='__main__':build()
