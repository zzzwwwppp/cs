"""blender -b --factory-startup --python-exit-code 1 -P tools/hd/build.py -- deep black p00"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from people import person
from hands import arms
from devices import design
from bake import names,modern
for name in sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [x for x in names if x not in modern and not x.startswith('p')]:
    if name.startswith('p'):
        design(int(name[1:]))
        design(int(name[1:]),True)
    elif name in ('black','umber'):arms(name)
    else:person(name)
