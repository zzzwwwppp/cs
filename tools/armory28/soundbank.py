"""PortShift original Foley bank. No external samples."""
import math, wave, random, pathlib, array
out=pathlib.Path(__file__).resolve().parents[2]/'game/audio/armory'
out.mkdir(parents=True,exist_ok=True)
R=32000
for i,code in enumerate("ar47 v9 ax90 p9 h50 k45 mx4 s56 sg12 tanto fold curve".split()):
    for cue in (['fire','empty','reload'] if i<9 else ['fire','heavy','impact'])+['switch','inspect']:
        rng=random.Random(str(i)+cue)
        length={'fire':.41+i%3*.072,'empty':.125,'reload':1.32,'switch':.26,'inspect':.81,'heavy':.54,'impact':.235}[cue]
        buf=[0.]*int(length*R)
        # Decaying sine modes, filtered friction and hard transient layers.
        def layer(at,hz,damp,vol,noise,attack=.001,fall=0.,alpha=.7):
            low=0.
            angle=0.
            for n in range(min(int(6*damp*R),len(buf)-int(at*R))):
                t=n/R
                low+=alpha*(rng.uniform(-1.,1.)-low)
                angle+=math.tau*(hz+fall*math.exp(-40*t))/R
                buf[int(at*R)+n]+=vol*min(1,t/attack)*math.exp(-t/damp)*(math.sin(angle)*(1-noise)+low*noise)
        pitch=1.+.057*(i%5)
        if cue=='fire' and i<9:
            f=[84,139,56,153,98,120,95,103,66][i]
            layer(0,f,7/f,.92,.21,.0015,f*1.9,.27)
            layer(.001,510*pitch,.016,1.34,.97,.0005)
            layer(.004,2.5*f,.067,1.3,.98,.004,0,.24)
            layer(.026,123,.087,.7,.99,.025,0,.12)
            layer(.06,1670*pitch,.012,.22,.69)
        elif cue in ['fire','heavy']:
            layer(0,182,.09,1.,.99,.09,222,.14)
            layer(.07 if cue=='fire' else .16,84,.049,.63,.89,.035,49,.43)
        elif cue=='impact':
            layer(0,107,.044,.9,.58,.001,200,.47)
            layer(.015,781*pitch,.03,.24,.61)
        else:
            cues={'empty':[0,.02],'reload':[0,.087,.51,.63,1.01,1.09],'switch':[.014,.123,.182],'inspect':[.01,.175,.496,.67]}
            if cue!='empty':layer(0,151,.085,.6,1.,.044,0,.21)
            for k,at in enumerate(cues[cue]):
                f=pitch*(284 if k%2 else 592+8*i)
                layer(at,f,.022,.48,.63,.001,143,.68)
                layer(at+.009,3.1*f,.011,.19,.42)
                layer(at+.015,f*.54,.029,.4,.64)
        with wave.open(str(out/(code+'_'+cue+'.wav')),'wb') as file:
            file.setparams((1,2,R,0,'NONE','not compressed'))
            file.writeframes(array.array('h',(int(26500*math.tanh(v)*min(1,(len(buf)-n)/250)) for n,v in enumerate(buf))).tobytes())
print('BANK',len(list(out.glob('*.wav'))))
