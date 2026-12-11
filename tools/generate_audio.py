"""Deterministic original Wayfarer score and foley; Python/numpy build-time only."""
from pathlib import Path
import wave
import numpy as np
RATE=22050
OUT=Path(__file__).resolve().parents[1]/'assets/audio'
OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(51207)
def write(name,a):
    peak=max(1.0,float(np.abs(a).max())/0.78)
    a=np.int16(np.clip(a/peak,-1,1)*32767)
    with wave.open(str(OUT/(name+'.wav')),'wb') as w:
        w.setnchannels(1 if a.ndim==1 else 2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(a.tobytes())
def note(midi,length,voice='harp'):
    t=np.arange(int(length*RATE))/RATE; f=440*2**((midi-69)/12)
    if voice=='harp': a=(np.sin(2*np.pi*f*t)+.28*np.sin(4*np.pi*f*t)+.12*np.sin(6*np.pi*f*t))*np.exp(-t*3.3)
    elif voice=='flute': a=(np.sin(2*np.pi*f*t+.012*np.sin(t*31))+.11*np.sin(4*np.pi*f*t))*np.minimum(t/.05,1)*np.minimum((length-t)/.18,1)*.55
    else: a=(np.sin(2*np.pi*f*t)+.2*np.sin(2*np.pi*f*1.002*t))*np.minimum(t/.3,1)*np.minimum((length-t)/.5,1)*.35
    return a*np.minimum(t/.009,1)
def score(name,bpm,root,minor=False,intense=False,bars=16):
    beat=60/bpm; n=int(beat*4*bars*RATE); mix=np.zeros((n,2))
    def add(a,time,gain,pan=0):
        start=int(time*RATE); idx=(start+np.arange(len(a)))%n
        mix[idx,0]+=a*gain*(.8-pan*.25); mix[idx,1]+=a*gain*(.8+pan*.25)
    progression=[0,5,3 if minor else 4,7]; theme=[0,7,12,9,7,4,2,7,5,4,2,0,2,4,7,12]
    for bar in range(bars):
        chord=root+progression[(bar//2)%4]; third=3 if minor else 4
        for tone in [chord,chord+third,chord+7]: add(note(tone,beat*4,'pad'),bar*4*beat,.13)
        for k in range(8): add(note(chord+[0,7,third+12,7][k%4],beat*1.3), (bar*4+k*.5)*beat,.18,(-1)**k*.5)
        add(note(chord-12,beat*3.8,'pad'),bar*4*beat,.24)
        if bar%4!=3:
            for k in range(2):
                pitch=root+12+theme[(bar*2+k)%16]-(1 if minor and theme[(bar*2+k)%16] in [4,9] else 0)
                add(note(pitch,beat*1.55,'flute'),(bar*4+k*2+.15)*beat,.2,.25)
        if intense:
            for k in range(4):
                t=np.arange(int(RATE*.28))/RATE
                drum=np.sin(2*np.pi*(78*t-45*t*t))*np.exp(-t*18)
                if k%2: drum+=rng.normal(0,.35,len(t))*np.exp(-t*28)
                add(drum,(bar*4+k)*beat,.24)
    # Wrapped stereo delay preserves the loop seam and lets phrases breathe.
    mix+=np.roll(mix,int(.29*RATE),axis=0)*.14+np.roll(mix,int(.43*RATE),axis=0)*.09
    write(name,mix)
for args in [('menu',76,50,False,False),('village',84,55,False,False),('wilderness',72,52,True,False),('combat',120,45,True,True),('boss',104,38,True,True)]: score(*args)
score('victory',110,55,False,False,bars=2)
for i,name in enumerate(['ui_hover','ui_confirm','ui_cancel','pickup','inventory','quest_accept','quest_complete','checkpoint','door','puzzle','treasure','jump','landing','dodge','swing','heavy','impact','hit','hurt','death','heal','exhausted','stagger','enemy_ready','enemy_heavy','enemy_alert','enemy_swing','boss_sweep','boss_slam','boss_thrust','footstep','step_grass','step_dirt','step_stone','step_wood','bird','wind','water']):
    length=8 if name in ['wind','water'] else 1.7 if name=='bird' else .8 if name in ['checkpoint','quest_complete','treasure','heal'] else .12 if name.startswith('step') or name=='footstep' else .32
    t=np.arange(int(RATE*length))/RATE
    noise=rng.normal(0,1,len(t)); smooth=np.convolve(noise,np.ones(24)/24,mode='same')
    if name in ['wind','water']:
        a=smooth*.19*(.8+.2*np.sin(t*2*np.pi/length)); a[:220]*=np.linspace(0,1,220); a[-220:]*=np.linspace(1,0,220)
    elif name=='bird': a=np.sin(2*np.pi*(1500*t+160*np.sin(t*12)))*(.5+.5*np.sin(t*19))**10*np.sin(np.pi*t/length)*.18
    elif name in ['ui_hover','ui_confirm','ui_cancel','pickup','inventory','quest_accept','quest_complete','checkpoint','puzzle','treasure','heal']:
        a=note(67+i%8,length)*.24+note(74+i%8,length)*.14
    else:
        f=75 if name in ['heavy','boss_slam','death','landing','step_wood'] else 130+i*8
        a=(smooth*.9+np.sin(2*np.pi*(f*t-f*.6*t*t))*.27)*np.exp(-t*9)*np.minimum(t/.006,1)*.5
    write(name,a)
print('Composed',len(list(OUT.glob('*.wav'))),'original audio files')
