"""Read-only replay of the V2.5 solid builder. No baking or mesh export."""
import sys, json
from pathlib import Path
from collections import Counter

root = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(root / 'tools/maps25'))
import forge as f

slots = {'Brick':1, 'Plaster':1, 'Stone':2, 'Paver':2, 'Tile':2, 'Tread':3, 'Steel':3,
         'Paint':3, 'Wear':3, 'Blind':3, 'Clad':3, 'Wood':4, 'Pane':5, 'Glass':5,
         'Snow':7, 'Ice':8, 'Ocean':9, 'Rubber':10, 'Cloth':10, 'Lamp':10}


class Registry(list):
    def append(self, b):
        x, y, z, w, h, d, slope = b
        slot = f.override or f.hint
        # Solid boxes have a paint slot. Ramps, boundaries and curved props
        # are manually authored collision proxies in districts25.py.
        kind = slots.get(slot, 0)
        if not slot:
            kind = [3, 2, 8, 3, 0][f.level]
        if f.level == 1 and abs(y+h/2)<.01:
            kind = 6
        if f.level == 1 and h > 3 and w < .55 and d < .55:
            kind = 4
        if f.level == 2 and slot == 'Paint' and h>2:
            kind = 8
        if f.level == 3 and h == 12:
            kind = -1  # invisible guard above the sea
        self.codes.append(kind)
        super().append(b)


reg = Registry()
reg.codes = []
f.physical = f.sh.physical = reg
original = f.origbox
def typed_box(p, s, color, *args):
    if ':' in color:
        f.hint = color.split(':')[1]
    original(p,s,color,*args)
f.origbox = typed_box
from districts25 import construct
construct(f.name)
if f.level == 0:
    from logistics import yard
    yard()
else:
    from landmarks import enrich
    enrich(f.name)
pairs = [(b, c) for b,c in zip(reg, reg.codes)
         if abs(b[0])-b[3]*.5<22.6 and abs(b[2])-b[5]*.5<28.6]
data = root / 'game/assets' / (('arena' if f.level == 0 else f.name)+'.json')
solids = json.loads(data.read_text())
assert len(pairs)==len(solids), (len(pairs),len(solids))
for (b,c),saved in zip(pairs,solids):
    assert max(abs(a-t) for a,t in zip(b,saved)) < .001, (b,saved)
codes = [c for b,c in pairs]
(root / 'game/scripts/combat' / ('surface%d.json'%f.level)).write_text(json.dumps(codes)+'\n')
print("SURFACES",f.name,len(codes),Counter(codes))
