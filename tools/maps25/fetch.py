"""Fetch original CC0 texture maps and skies once. The game runs entirely offline."""
import json, subprocess, hashlib
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import urlparse
home=Path(__file__).resolve().parents[2]
cache=home/'.work/pbr'
cache.mkdir(parents=True,exist_ok=True)
items=["asphalt_02","cracked_concrete","concrete_wall_007","wood_planks","rusty_metal_02","metal_plate","box_profile_metal_sheet","painted_metal_shutter","large_sandstone_blocks","clay_plaster","cobblestone_floor_03","snow_02","dirty_tiles","brick_wall_001","kloofendal_48d_partly_cloudy_puresky","qwantani_dusk_2_puresky"]
def download(url,path,md5=''):
    if not path.exists() or (md5 and hashlib.md5(path.read_bytes()).hexdigest()!=md5):
        loc=urlparse(url)
        assert loc.scheme=='https' and loc.hostname in ['api.polyhaven.com','dl.polyhaven.org','dl.polyhaven.com']
        tmp=path.with_suffix(path.suffix+'.part')
        subprocess.run(['curl.exe','--retry','2','--max-time','75','-LfsS','-A','PortShiftMapTools/2.5 (offline asset build)',url,'-o',str(tmp)],check=True)
        if md5:assert hashlib.md5(tmp.read_bytes()).hexdigest()==md5
        tmp.replace(path)
def fetch(name):
    try:
        api=cache/(name+'.json')
        download('https://api.polyhaven.com/files/'+name,api)
        files=json.loads(api.read_text('utf8'))
        hdr='hdri' in files
        result={}
        for typ in (['hdri'] if hdr else ['Diffuse','nor_gl','Rough','AO','Metal']):
            if typ not in files:continue
            size='2k' if hdr or name in items[:2] else '1k'
            choices=files[typ].get(size,files[typ]['1k'])
            ext='hdr' if hdr else 'jpg' if 'jpg' in choices else 'png'
            rec=choices[ext]
            path=cache/(name+'_'+typ+'.'+ext)
            download(rec['url'],path,rec['md5'])
            result[typ]=dict(file=path.name,url=rec['url'],md5=rec['md5'])
        (cache/(name+'.sources')).write_text(json.dumps(result,indent=2),'utf8')
        print(name, list(result),flush=True)
    except Exception as err:print('SKIP',name,str(err)[:235],flush=True)
if __name__=='__main__':
    with ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(fetch,items))
