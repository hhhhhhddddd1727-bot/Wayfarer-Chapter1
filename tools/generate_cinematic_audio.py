"""Original, deterministic 180-second score and sound design, no external samples."""
from pathlib import Path
import wave
import numpy as np
RATE=22050
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/audio/cinematic'
OUT.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(120180)
score=np.zeros((RATE*180,2),dtype=np.float32)
effects=np.zeros_like(score)
def add(target,a,at,gain=1,pan=0):
 start=int(at*RATE); end=min(len(target),start+len(a))
 if start<0 or end<=start:return
 a=a[:end-start]
 if a.ndim==1:a=np.column_stack((a*(.8-pan*.3),a*(.8+pan*.3)))
 target[start:end]+=a*gain
def tone(midi,duration,kind='string'):
 t=np.arange(int(duration*RATE))/RATE; f=440*2**((midi-69)/12)
 attack=.45 if kind=='string' else .01
 env=np.minimum(t/attack,1)*np.minimum((duration-t)/.6,1)
 if kind=='harp':return (np.sin(2*np.pi*f*t)+.34*np.sin(4*np.pi*f*t)+.18*np.sin(6*np.pi*f*t))*np.exp(-t*2.2)*env
 if kind=='bell':return (np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.76*t)+.2*np.sin(2*np.pi*f*5.4*t))*np.exp(-t*1.1)*env
 a=np.zeros_like(t)
 for k in range(1,7):
  a+=np.sin(2*np.pi*f*k*t+.018*k*np.sin(2*np.pi*4.8*t))*(1/k**1.8)
 a+=.1*np.sin(2*np.pi*f*1.002*t)
 return a*env*.55
theme=[7,12,14,12,7,9,5,4,2,7,4,0]
def passage(begin,end,root,beat,intensity,minor=False):
 bar=0; at=begin
 while at<end:
  chord=root+[0,5,3 if minor else 4,7][bar%4]
  third=3 if minor else 4
  for k in [0,third,7,12]: add(score,tone(chord+k,min(beat*4.3,end-at)),at,.10+intensity*.05,(k-6)/12)
  add(score,tone(chord-12,min(beat*4.2,end-at)),at,.20)
  for j in range(8):
   stamp=at+j*beat*.5
   if stamp<end:add(score,tone(chord+[0,7,third+12,7][j%4],1.8,'harp'),stamp,.10,.65*(-1)**j)
  if bar%3!=2:
   for j in range(2):
    stamp=at+(j*2+.2)*beat
    if stamp<end:add(score,tone(root+12+theme[(bar*2+j)%12],beat*1.8),stamp,.17)
  if intensity>.3:
   for j in range(4):
    stamp=at+j*beat
    t=np.arange(int(.7*RATE))/RATE
    a=np.sin(2*np.pi*(63*t-18*t*t))*np.exp(-t*10)+rng.normal(0,.1,len(t))*np.exp(-t*30)
    add(score,a,stamp,.12*intensity)
  at+=beat*4;bar+=1
passage(0,37,50,.84,.0)
passage(37,62,45,1.05,.1,True)
passage(62,98,38,.72,.8,True)
passage(110.4,151,40,1.3,.08,True)
passage(151,180,50,1.05,.08)
# Rising ritual pressure, low impact, ringing debris and the collapse wave.
t=np.arange(int(9*RATE))/RATE
swell=(np.sin(2*np.pi*(80*t+18*t*t))*.12+np.sin(2*np.pi*61.7*t)*.16+rng.normal(0,.04,len(t)))*(t/9)**1.5
add(score,swell,98,.8)
t=np.arange(int(5*RATE))/RATE
collapse=(rng.normal(0,.23,len(t))+np.sin(2*np.pi*(72*t-5*t*t))*.5)*np.exp(-t*1.25)*np.minimum(t/.025,1)
add(effects,collapse,102,.65)
for stamp in [1,16,28,41,64,74,100,127,164,174]: add(effects,tone(62 if stamp<98 else 57,4,'bell'),stamp,.12)
for stamp in [66,71,76,96,99,101]:
 t=np.arange(int(2*RATE))/RATE
 add(effects,rng.normal(0,.2,len(t))*np.exp(-t*2)*np.minimum(t/.01,1),stamp,.2)
# Non-wrapped reverb. Enforce exact silence *after* reverberation.
for target in [score,effects]:
 dry=target.copy()
 for delay,gain in [(.19,.12),(.37,.09),(.61,.055)]:
  n=int(delay*RATE);target[n:]+=dry[:-n,::-1]*gain
 s,e=int(107.4*RATE),int(110.4*RATE)
 target[s:e]=0
 target[:int(.8*RATE)]*=np.linspace(0,1,int(.8*RATE))[:,None]
 target[-int(2*RATE):]*=np.linspace(1,0,int(2*RATE))[:,None]
 peak=np.max(np.abs(target));target*=.72/max(peak,.72)
def write(name,a):
 with wave.open(str(OUT/(name+'.wav')),'wb') as w:
  w.setnchannels(2);w.setsampwidth(2);w.setframerate(RATE)
  w.writeframes(np.int16(np.clip(a,-1,1)*32767).tobytes())
write('opening-score',score);write('opening-effects',effects)
print('CINEMATIC_AUDIO: original stereo score/effects 180.000 seconds, silence 107.4–110.4')
