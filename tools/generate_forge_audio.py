"""Original deterministic two-strike anvil foley; build-time standard Python."""
import math
from pathlib import Path
import random
import struct
import wave

rate = 22050
duration = .75
rng = random.Random(8014)
samples = []
for index in range(int(rate*duration)):
    time = index/rate
    value = 0.0
    for start, gain in [(0.0,.72),(.3,.85)]:
        t = time-start
        if t<0: continue
        transient = (rng.random()*2-1)*math.exp(-t*110)*.3
        ringing = sum(math.sin(t*math.tau*frequency)*math.exp(-t*decay)*amplitude for frequency,decay,amplitude in [(740,12,.28),(1137,14,.17),(1781,20,.11),(2302,25,.07)])
        value += gain*(ringing+transient)*min(1,t/.001)
    samples.append(round(max(-.85,min(.85,value))*32767))
path = Path(__file__).resolve().parents[1]/'assets/audio/forge.wav'
with wave.open(str(path),'wb') as output:
    output.setnchannels(1)
    output.setsampwidth(2)
    output.setframerate(rate)
    output.writeframes(struct.pack('<'+'h'*len(samples),*samples))
print('Generated original forge foley:',path.name,len(samples),'frames')
