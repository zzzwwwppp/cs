"""PortShift 2.7 original one-shots. Run with standard Python 3."""
import math
import random
import struct
import wave
from pathlib import Path

DEST = Path(__file__).resolve().parents[2] / 'game/audio/combat'
DEST.mkdir(parents=True, exist_ok=True)
RATE = 24000
rng = random.Random(2701)


def render(key, notes, decay, grit, smooth, repeat=0, fall=0):
    length = decay * 6 + repeat * .07
    out = []
    noise = 0
    for i in range(int(RATE * length)):
        t = i / RATE
        noise += (rng.uniform(-1, 1) - noise) * smooth
        y = 0.
        for n in range(repeat+1):
            u = t - n * .07
            if u < 0:
                continue
            tone = sum(math.sin(math.tau * f * (1.19**n) * (u - fall*u*u)) *
                       math.exp(-u*(1+j*.43)/decay) / (1+j*.36)
                       for j, f in enumerate(notes))
            y += min(1, u*1600) * (tone+grit*noise*math.exp(-u/decay)) * (.83**n)
        out.append(y * min(1., (length-t)*200))
    gain = 12300 / max(map(abs, out))
    with wave.open(str(DEST / (key+'.wav')), 'wb') as file:
        file.setparams((1, 2, RATE, 0, 'NONE', 'NONE'))
        file.writeframes(struct.pack('<%dh' % len(out), *(round(v*gain) for v in out)))


for style, pitch in enumerate((1., .74, 1.31)):
    for key, freq, tail, noise, repeats in (
        ('body', 795, .018, 1., 0), ('head', 1600, .042, .35, 0),
        ('guard', 413, .034, .68, 0), ('shatter', 567, .049, 3., 1),
        ('visor', 1275, .037, 2., 1), ('finish', 920, .057, .23, 1),
        ('chain', 659, .071, .12, 2), ('low', 82, .061, .11, 1),
        ('empty', 387, .011, 1.8, 0)):
        partials = ((1, 1.51, 3.27), (1, 2, 3), (1, 2.72))[style]
        render(key+str(style), [freq*pitch*r for r in partials],
               tail*(.7 if style==2 else 1.), noise*(.4 if style else 1),
               .69, repeats, .45 if style==1 else .02)

for i, params in enumerate([
    ([155, 311], .034, 5, .45), ([327, 778], .038, 4, .61),
    ([278, 890, 1644], .04, 3, .4), ([822, 1962, 3877], .073, 1, .83),
    ([171, 493], .03, 2, .21), ([2315, 3628, 5057], .065, 2, .94),
    ([98], .053, 10, .18), ([86, 162], .071, 14, .09),
    ([1236, 2468], .061, 2, .67), ([253, 485], .081, 4, .29),
    ([358, 870], .022, .81, .67)]):
    render('surface'+str(i), *params, int(i in (5, 8)), .84 if i==9 else .1)
print('Original WAV:', len(list(DEST.glob('*.wav'))))
