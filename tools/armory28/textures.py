"""V2.8 armory trim sheets. Normal, albedo and packed AO, roughness and metal."""
import sys
from pathlib import Path
from concurrent.futures import ProcessPoolExecutor
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'hd'))
from bake import bake,modern
if __name__=='__main__':
    with ProcessPoolExecutor(max_workers=3) as pool:
        list(pool.map(bake,sys.argv[1:] or modern))
