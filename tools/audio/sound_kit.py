"""Shared tools of the sound builders: loading, cutting, filtering, mixing and saving."""
import os,subprocess,wave,pathlib,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve,resample
SR=44100; S=pathlib.Path(os.environ.get('SOUNDS','/tmp/snd')); OUT=pathlib.Path(__file__).parents[2]/'game/assets/sounds'; OUT.mkdir(parents=True,exist_ok=True); R=np.random.default_rng(7)
def find(n):
    for d in('GunLib','kenney-impact-sounds-for-godot','kenney-rpg-audio-for-godot'):
        for p in (S/d).rglob(n+'.ogg'): return p
    raise SystemExit('missing '+n)
def load(n): 
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',str(find(n)),'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float).copy(); return a/(np.abs(a).max()+1e-9)
def load_file(p):
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',str(p),'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float).copy(); a/=np.abs(a).max()+1e-9; return a[max(0,int(np.argmax(np.abs(a)>.1))-60):]
def filt(a,k,f,o=2): return sosfilt(butter(o,np.array(f)/(SR/2),k,output='sos'),a)
def cut(a,t0,t1,fi=.003,fo=.04):
    a=a[int(t0*SR):int(t1*SR)].copy(); n,m=int(fi*SR),min(int(fo*SR),len(a)//2); a[:n]*=np.linspace(0,1,n); a[-m:]*=np.linspace(1,0,m); return a
def pitch(a,f): return resample(a,max(8,int(len(a)/f)))
def mix(*parts,length=None):
    n=int((length or max(t+len(a)/SR for a,g,t in parts))*SR)+1; o=np.zeros(n)
    for a,g,t in parts: i=int(t*SR); k=min(len(a),n-i); o[i:i+k]+=a[:k]*g
    return o
def onset(a,th=.18): i=np.argmax(np.abs(a)>th); return a[max(0,i-int(.002*SR)):]
def noise(t): return R.standard_normal(int(t*SR))
def env(t,d,a=.001): x=np.arange(int(t*SR))/SR; return np.minimum(1,x/a)*np.exp(-x*d)
def thump(f0,f1,t,d): x=np.arange(int(t*SR))/SR; f=f1+(f0-f1)*np.exp(-x*28); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-x*d)
def yard_echo(seed,t=1.5):
    """slap-backs from the brick wall and sheds, then an open-air tail"""
    r=np.random.default_rng(seed); n=int(t*SR); h=r.standard_normal(n)*np.exp(-np.arange(n)/SR*4.6)*.030; h=filt(h,'lowpass',2600)
    for d,g in((.047,.30),(.083,.22),(.139,.17),(.21,.11),(.33,.07)): i=int(d*SR); k=int(.012*SR); h[i:i+k]+=filt(r.standard_normal(k),'lowpass',3400)*np.exp(-np.arange(k)/SR*300)*g*.30
    return h
def finish(a,peak=.95,drive=1.):
    a=filt(a,'highpass',32); a=np.tanh(a/np.abs(a).max()*drive)/np.tanh(drive); return a/np.abs(a).max()*peak
def save(n,a,peak=.95,drive=1.,sr=SR):
    a=finish(a,peak,drive); k=int(.012*SR); a[-k:]*=np.linspace(1,0,k)
    with wave.open(str(OUT/(n+'.wav')),'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((a*32000).astype('<i2').tobytes())
    print(f'{n}: {len(a)/SR:.2f} s')
def k(n,i):
    """one of the numbered Kenney impacts"""
    for q in(f'{n}_00{i}',f'{n}_{i}'):
        if list(S.rglob(q+'.ogg')): return onset(load(q),.08)
    raise SystemExit(n)
