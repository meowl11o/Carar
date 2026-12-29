"""Only original synthesized non-musical Foley, engine and nature ambiences."""
import numpy as np, wave, pathlib
from scipy.signal import butter,sosfilt
p=pathlib.Path(__file__).resolve().parents[1]/'project'/'art'
rng=np.random.default_rng(42);sr=22050
def emit(key,a,level):
 a=np.asarray(a);a=(np.clip(a/max(np.abs(a).max(),.001)*level,-1,1)*32766).astype('<i2')
 with wave.open(str(p/(key+'.wav')),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(sr);f.writeframes(a.tobytes())
def noise(t,low,hi):return sosfilt(butter(3,[low,hi],fs=sr,btype='bandpass',output='sos'),rng.normal(size=len(t)))
def tm(s):return np.arange(int(sr*s))/sr
t=tm(3);ph=t*28+.025*np.sin(2*np.pi*t*3);period=ph%1;beats=np.exp(-period*9)*(np.sin(2*np.pi*period*1.35)+.5*np.sin(2*np.pi*period*4.4));a=beats+noise(t,42,650)*(.26+.5*np.exp(-period*8))+.17*np.sin(2*np.pi*t*14);emit('motor',a,.73)
t=tm(3);emit('tyres',noise(t,80,1700)*(.8+.15*np.sin(2*np.pi*t*12)),.26)
t=tm(13);a=noise(t,130,1750)*(.62+.16*np.sin(2*np.pi*t/13))*.24+noise(t,2400,6800)*.05
for onset,freq in [(1.4,2400),(1.6,3200),(3.1,3100),(6,2530),(9.05,2740),(9.3,3080),(10.2,3610)]:
 u=np.maximum(0,t-onset);env=(u>0)*np.exp(-u*28)*np.minimum(1,u*190);a+=.18*env*np.sin(2*np.pi*(freq*u+1340*u*u+14*np.sin(33*u)))
emit('shore',a,.43)
t=tm(.29);emit('tool',np.exp(-t*48)*(noise(t,450,8400)+.72*np.sin(2*np.pi*1810*t)),.6)
t=tm(.33);emit('thud',np.exp(-t*23)*(noise(t,65,2150)+.8*np.sin(2*np.pi*(110*t-66*t*t))),.63)
t=tm(.8);emit('starter',noise(t,130,1500)*(.62+.35*np.sin(2*np.pi*t*13))+.33*np.sin(2*np.pi*(82*t+58*t*t)),.68)

