"""Builds every sound in game/assets/sounds. Sources are CC0 recordings (see docs/Assets.md), layered with synthesis.
Usage: SOUNDS=/folder/with/the/three/repositories python3 tools/audio/build_sounds.py"""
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
# ---- shots: a real recording for the crack, a low thump for weight, the yard for the tail
def shot(n,src,f=1.,crack=1.,low=(120,48,.30,17),lowg=.9,air=.5,tail=.9,length=1.1,drive=2.2,seed=1,t1=.5):
    a=cut(onset(pitch(load(src),f)),0,t1,.0005,.12); snap=filt(noise(.09),'highpass',2200)*env(.09,75); body=filt(noise(.35),'bandpass',(180,1500))*env(.35,20)
    dry=mix((a,crack,0),(thump(*low),lowg,0),(snap,.16*air,0),(body,.22*air,0),length=length); wet=fftconvolve(dry,yard_echo(seed))[:len(dry)]; save(n,dry/np.abs(dry).max()+wet/np.abs(wet).max()*.42*tail,.95,drive)
GUNS=pathlib.Path(os.environ.get('FIREARMS','/tmp/sfx/lib/Prepared SFX Library'))   # The Free Firearm Sound Library, CC0
def stereo(f): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',str(GUNS/(f+'.wav')),'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).reshape(-1,2).astype(float).T
def shots_in(a,gap=1.4):
    """start of every separate shot in a recording"""
    m=np.abs(a).max(0); hot=np.flatnonzero(m>.55*m.max()); s=[]; last=-10**9
    for i in hot:
        if i-last>gap*SR: s.append(i)
        last=i
    return s
def gun(n,near,mid,length,low,lowg,drive,bright=0.,seed=1,most=3):
    """real shots from beside the shooter, with some weight added and the slap of the yard; one mono shot for the distance"""
    a=stereo(near); got=[i for i in shots_in(a) if i+int(length*SR)<a.shape[1]+int(.3*SR)][:most]; made=0
    for k,i in enumerate(got):
        x=a[:,max(0,i-int(.0015*SR)):i+int(length*SR)].copy(); x=np.pad(x,((0,0),(0,max(0,int(length*SR)-x.shape[1])))); N_=int(length*SR); x=x[:,:N_]; x/=np.abs(x).max()
        w=mix((thump(*low),lowg,.001),length=length)[:N_]; e=fftconvolve(x.mean(0),yard_echo(seed+k))[:N_]; e=e/np.abs(e).max()*.16; y=[]
        for c in x: c=filt(c,'highpass',30); c=c+filt(c,'lowpass',150)*.45+filt(c,'highpass',3500)*bright+w+e; y.append(np.tanh(c*drive)/np.tanh(drive))
        y=np.array(y); y/=np.abs(y).max(); fo=np.ones(N_); q=int(length*.45*SR); fo[-q:]=np.linspace(1,0,q)**1.5; y=y*fo*.97
        with wave.open(str(OUT/f'{n.replace("gun","shot")}_{k}.wav'),'wb') as f: f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR); f.writeframes((y.T*32000).astype('<i2').tobytes())
        made+=1
    b=stereo(mid); i=shots_in(b)[0]; x=b[:,max(0,i-int(.002*SR)):i+int((length+.4)*SR)].mean(0); save(n.replace('gun','far'),filt(x,'lowpass',7500),.95,1.5); print(n,'shots',made)
gun('gun_ironhorn','AK-47/C_28P','AK-47/C_31P',1.25,(120,44,.30,16),.42,1.5,.10,1)
gun('gun_swiftlet','Carl Gustav M45/G_31P','Carl Gustav M45/G_20P',.85,(150,60,.18,26),.30,1.4,.05,2)
gun('gun_bulkhead','Nova/O_21P','Nova/O_17P',1.45,(98,36,.42,11),.60,1.7,.05,3)
gun('gun_heron','Tikka/W_29P','Tikka/W_24P',1.80,(100,34,.50,9),.55,1.7,.08,4)
gun('gun_tern','Walther PPQ/X_39P','Walther PPQ/X_31P',.90,(165,66,.18,26),.32,1.4,.06,5)
# ---- handling
ak=load('ak47_reload'); sg=load('remington_reload'); de=load('deagle_reload'); cl=[load(f'cloth_{i}') for i in(1,2,3,4)]; click=load('metal_click'); latch=load('metal_latch'); lea=load('handle_small_leather')
def handle(n,a,c=0,g=.25,peak=.8): save(n,mix((a,1,0),(cut(cl[c],0,min(.5,len(cl[c])/SR)),g,0)),peak,1.5)
handle('mag_out',cut(ak,.08,.56),0); handle('mag_in',cut(ak,.70,1.36),1); handle('bolt',cut(ak,1.62,2.28),2,.18)
handle('smg_mag_out',pitch(cut(ak,.08,.56),1.18),0); handle('smg_mag_in',pitch(cut(ak,.70,1.36),1.18),1); handle('smg_bolt',pitch(cut(ak,1.62,2.28),1.22),2,.15)
handle('sniper_mag_out',pitch(cut(ak,.08,.56),.84),0); handle('sniper_mag_in',pitch(cut(ak,.70,1.36),.84),1); handle('sniper_bolt_open',mix((pitch(cut(latch,0,.25),.9),.45,0),(pitch(cut(sg,3.36,3.70),1.16),1,.05)),2,.12); handle('sniper_bolt_close',mix((pitch(cut(sg,3.66,4.02),1.10),1,0),(pitch(cut(latch,0,.25),.8),.5,.20)),3,.12)
handle('shell_1',cut(sg,.03,.46),0,.12,.7); handle('shell_2',cut(sg,.46,.85),1,.12,.7); handle('shell_3',cut(sg,.86,1.27),2,.12,.7); handle('pump',cut(sg,3.36,4.02),3,.12,.9)
handle('pistol_mag_out',pitch(cut(ak,.08,.50),1.35),0,.2,.7); handle('pistol_mag_in',cut(de,2.20,2.72),1); handle('pistol_slide',cut(de,3.10,3.78),2,.12)
# taking a weapon in hand: sling and cloth, a small rattle, then the grip settling. No tones.
def draw(n,p,g,c): save(n,mix((pitch(cut(cl[c],0,.5),.95),.9,0),(cut(lea,0,.35),.55,.05),(pitch(cut(latch,0,.25),p),.35*g,.13),(pitch(cut(ak,.86,1.08),p),.42*g,.24)),.62,1.3)
draw('draw_rifle',.95,1.,0); draw('draw_smg',1.15,.9,1); draw('draw_shotgun',.86,1.1,2); draw('draw_sniper',.82,1.,3); draw('draw_pistol',1.45,.6,1)
save('aim',mix((pitch(cut(cl[3],0,.22),1.2),.8,0),(pitch(cut(click,0,.08),.8),.15,.05)),.30); save('dry',pitch(cut(onset(load('ak47_click')),0,.14),1.05),.55)
# ---- feet: Kenney steps with a boot heel under them, and water for the wet yard
for i in range(5):
    st=onset(load(f'footstep_concrete_00{i}') if (S/'kenney-impact-sounds-for-godot').rglob(f'footstep_concrete_00{i}.ogg') and list((S/'kenney-impact-sounds-for-godot').rglob(f'footstep_concrete_00{i}.ogg')) else load(f'footstep_concrete_{i}'),.08); wd=onset(load(f'footstep_wood_00{i}') if list((S/'kenney-impact-sounds-for-godot').rglob(f'footstep_wood_00{i}.ogg')) else load(f'footstep_wood_{i}'),.08)
    p=R.uniform(.88,1.02); heel=thump(150,62,.09,48); scuff=filt(noise(.12),'bandpass',(1500,6500))*env(.12,34,.012); drip=filt(noise(.16),'bandpass',(2600,9000))*env(.16,26,.02)*(1+.8*np.sin(np.arange(int(.16*SR))/SR*2*np.pi*R.uniform(38,60)))
    save(f'step_stone_{i}',mix((cut(pitch(st,p),0,.24),1,0),(heel,.42,0),(scuff,.09,.015),(drip,.045,.02)),.85,1.6); save(f'step_wood_{i}',mix((cut(pitch(wd,p*.94),0,.26),1,0),(thump(120,70,.14,26),.55,0),(scuff,.05,.02)),.85,1.6)
save('land',mix((cut(pitch(load('impact_soft_heavy_000') if list(S.rglob('impact_soft_heavy_000.ogg')) else load('impact_soft_heavy_0'),.85),0,.4),1,0),(thump(110,45,.18,22),.8,0),(cut(cl[2],0,.3),.35,.03)),.85,1.5)
def k(n,i): 
    for q in(f'{n}_00{i}',f'{n}_{i}'):
        if list(S.rglob(q+'.ogg')): return onset(load(q),.08)
    raise SystemExit(n)
for i in range(3):
    dust=filt(noise(.35),'bandpass',(900,5200))*env(.35,13,.006)
    save(f'hit_stone_{i}',mix((cut(pitch(k('impact_mining',i),1.15),0,.3),1,0),(dust,.22,.01)),.8,1.6); save(f'hit_wood_{i}',mix((cut(pitch(k('impact_wood_medium',i),1.05),0,.3),1,0),(cut(pitch(k('impact_plank_medium',i),1.3),0,.22),.6,0),(dust,.08,.01)),.8,1.6); save(f'hit_metal_{i}',mix((cut(pitch(k('impact_metal_medium',i),1.25),0,.6),1,0),(filt(noise(.05),'highpass',4000)*env(.05,90),.4,0)),.75,1.4); save(f'hit_glass_{i}',cut(k('impact_glass_medium',i),0,.6),.7); save(f'hit_soft_{i}',mix((cut(k('impact_soft_medium',i),0,.25),1,0),(cut(cl[i],0,.2),.4,0)),.6,1.4)
    save(f'hit_body_{i}',mix((cut(pitch(k('impact_punch_medium',i),.92),0,.25),1,0),(cut(k('impact_soft_heavy',i),0,.25),.6,0),(filt(noise(.10),'bandpass',(700,3200))*env(.10,40),.16,.004)),.85,1.8); save(f'fall_{i}',mix((cut(cl[i],0,.5),.7,0),(cut(pitch(k('impact_soft_heavy',i),.72),0,.45),1,.30),(cut(lea,0,.3),.5,.38),(cut(pitch(k('impact_soft_medium',i),.8),0,.3),.45,.52)),.85,1.5); save(f'casing_{i}',mix((cut(pitch(k('impact_metal_light',i),2.1+.2*i),0,.18),1,0),(cut(pitch(k('impact_metal_light',(i+1)%5),2.5),0,.14),.5,.09),(cut(pitch(k('impact_metal_light',(i+2)%5),2.8),0,.12),.25,.16)),.45)
save('gun_drop',mix((cut(k('impact_metal_heavy',1),0,.5),.8,0),(cut(k('impact_plate_light',2),0,.4),.6,.11)),.7,1.4); save('head',mix((cut(pitch(k('impact_punch_heavy',1),1.1),0,.25),1,0),(cut(pitch(k('impact_plate_light',0),1.5),0,.2),.35,0)),.85,1.8); save('confirm',mix((pitch(cut(latch,0,.2),1.3),.8,0),(thump(95,60,.14,24),.7,.0)),.5); save('ui',pitch(cut(click,0,.1),1.1),.35)
# ---- knife, grenades and helmets
handle('knife_draw',mix((cut(onset(load('draw_knife_1')),0,.55),1,0),(cut(lea,0,.3),.5,.04)),1,.15,.6)
def swish(t0,f0,f1,d):
    n=int(d*SR); x=np.arange(n)/n; a=noise(d); lo=filt(a,'bandpass',(f0*.5,f0*1.4)); hi=filt(a,'bandpass',(f1*.5,f1*1.4)); return (lo*(1-x)+hi*x)*np.sin(np.pi*x)**2.2
for i in range(2): save(f'knife_swing_{i}',mix((swish(0,900,2400+500*i,.24),1,0),(cut(cl[i],0,.2),.18,.02)),.55,1.2); 
save('knife_hit',mix((cut(k('impact_punch_medium',2),0,.22),1,.02),(cut(onset(load('knife_slice')),0,.3),.7,0)),.85,1.7); save('knife_wall',mix((cut(pitch(k('impact_plate_light',1),1.5),0,.25),.8,0),(cut(k('impact_mining',2),0,.2),.5,0)),.6,1.4)
handle('pin',mix((pitch(cut(latch,0,.22),1.7),.7,0),(pitch(cut(click,0,.1),1.4),1,.13),(pitch(cut(k('impact_metal_light',0),0,.12),2.2),.4,.20)),1,.12,.6); save('throw',mix((swish(0,420,1100,.30),1,0),(cut(cl[2],0,.3),.6,0)),.5,1.2)
for i in range(3): save(f'bounce_{i}',mix((cut(pitch(k('impact_metal_light',i),1.15+.1*i),0,.30),1,0),(cut(k('impact_generic_light',i) if list(S.rglob('impact_generic_light*')) else k('impact_mining',i),0,.18),.5,0)),.7,1.4)
ex=onset(load('explosion')); far=filt(noise(2.4),'lowpass',420)*env(2.4,1.7,.03); debris=sum(np.pad(cut(pitch(k('impact_mining',int(R.integers(0,3))),R.uniform(1.1,1.9)),0,.12)*R.uniform(.1,.35),(int(q*SR),0))[:int(2.0*SR)] if False else mix((cut(pitch(k('impact_mining',int(R.integers(0,3))),R.uniform(1.1,1.9)),0,.12),R.uniform(.1,.35),q),length=2.0) for q in R.uniform(.35,1.5,16))
boom=mix((cut(pitch(ex,.72),0,1.6,.0005,.5),1,0),(thump(74,26,1.0,5.5),1.3,0),(filt(noise(.12),'highpass',1500)*env(.12,40),.5,0),(far,.55,.05),(debris,.5,.1),length=2.5); w_=fftconvolve(boom,yard_echo(11,1.8))[:len(boom)]; save('explosion',boom/np.abs(boom).max()+w_/np.abs(w_).max()*.45,.98,3.4)
fb=mix((cut(pitch(ex,1.45),0,.7,.0005,.3),1,0),(filt(noise(.30),'highpass',1200)*env(.30,22),1.,0),(thump(160,50,.3,16),.8,0),length=1.4); save('flash_bang',fb/np.abs(fb).max()+(lambda q:q/np.abs(q).max()*.4)(fftconvolve(fb,yard_echo(12))[:len(fb)]),.98,3.)
x=np.arange(int(3.2*SR))/SR; save('ringing',(np.sin(2*np.pi*3150*x)+.5*np.sin(2*np.pi*4720*x+.4)+.25*np.sin(2*np.pi*6260*x))*np.minimum(1,x/.03)*np.exp(-x*1.15),.42,1.)
hs=filt(noise(3.0),'bandpass',(1800,7000))*np.minimum(1,np.arange(int(3.0*SR))/SR/.05)*np.exp(-np.arange(int(3.0*SR))/SR*.95)+filt(noise(3.0),'bandpass',(300,1200))*env(3.0,1.1,.05)*.5; save('smoke_hiss',mix((cut(pitch(ex,2.2),0,.25),.5,0),(hs,.8,.03),length=3.0),.7,1.5)
# a round glancing off a steel helmet: bright clang, body of the shell, a short whine
for i in range(2):
    d_=.55; q=np.arange(int(d_*SR))/SR; whine=np.sin(2*np.pi*np.cumsum(3900-1700*q/d_+90*np.sin(2*np.pi*31*q))/SR)*env(d_,7.5,.004); save(f'helmet_{i}',mix((cut(pitch(k('impact_metal_heavy',i),1.55),0,.5),1,0),(cut(pitch(k('impact_plate_medium',i),1.35),0,.5),.8,0),(whine,.20,.012),(filt(noise(.03),'highpass',3000)*env(.03,120),.5,0)),.95,1.9)
# heard by whoever shoots: a short knock on steel, no ringing. The long ring above is only for the one who wears the helmet.
for i in range(2): save(f'helmet_hit_{i}',mix((cut(pitch(k('impact_plate_medium',i),1.55),0,.20),1,0),(cut(pitch(k('impact_metal_medium',i),1.2),0,.16),.7,0),(cut(k('impact_punch_medium',i),0,.15),.5,.004)),.8,1.6)
GLASS=[load_file(S/f'mtg/mods/default/sounds/default_break_glass.{i}.ogg') for i in(1,2,3)]   # three real panes breaking
def splinters(d,n,lo=1.0,hi=1.9):
    """pieces of glass landing one after another: short bits cut from the recordings"""
    out=[]
    for q in np.sort(d*R.beta(1.1,2.2,n)): g=GLASS[int(R.integers(1,3))]; a=R.uniform(.05,len(g)/SR-.13); b=cut(pitch(g,R.uniform(lo,hi)),a*.5,a*.5+R.uniform(.03,.10),.0008,.03); out.append((b/(np.abs(b).max()+1e-6),R.uniform(.05,.34)*(1-.6*q/d),q))
    return mix(*out,length=d+.2)
for i in range(3):
    a,b,c=(GLASS[(i+k)%3] for k in range(3)); crack=filt(noise(.05),'highpass',2200)*env(.05,120.)
    save(f'glass_break_{i}',mix((crack,.35,0),(thump(260,110,.09,42.),.30,0),(a,1.,0),(pitch(b,.92),.75,.012),(pitch(c,1.12),.55,.03),(splinters(1.25,34),.8,.16)),.95,1.5)
save('glass_floor',splinters(.8,16,1.1,2.1),.6,1.2); save('knife_stab',mix((swish(0,600,2100,.17),1,0),(cut(cl[2],0,.22),.35,0)),.55,1.2)
save('helmet_drop',mix((cut(pitch(k('impact_plate_medium',2),1.05),0,.5),1,0),(cut(pitch(k('impact_plate_light',1),1.2),0,.35),.5,.19),(cut(pitch(k('impact_plate_light',2),1.35),0,.3),.28,.33)),.7,1.4); save('hurt',mix((cut(k('impact_punch_heavy',2),0,.3),1,0),(thump(80,40,.25,14),.8,0)),.8,1.6)
# ---- harbour: 16 s that loops without a seam
n=16*SR; m=n+2*SR; t=np.arange(m)/SR; sea=sum(filt(R.standard_normal(m),'bandpass',b)*(.35+.65*(.5+.5*np.sin(2*np.pi*t/p+q))**2)*g for b,p,q,g in(((120,700),8.,0,1.),((400,2200),5.33,1.7,.45),((60,220),16.,.6,.9))); wind=filt(R.standard_normal(m),'bandpass',(180,520))*(.4+.6*(.5+.5*np.sin(2*np.pi*t/16+2)))*.55; a=sea+wind
for q in range(7): i=int(R.uniform(.5,15)*SR); d=pitch(cut(load(f'creak_{q%3+1}'),0,.7),R.uniform(.45,.6)); a[i:i+len(d)]+=d[:m-i]*.35*np.abs(a).std()*3
f=np.linspace(0,1,2*SR); a[:2*SR]=a[:2*SR]*f+a[n:]*(1-f); a=a[:n]; a=filt(a,'lowpass',5000); a/=np.abs(a).max()
with wave.open(str(OUT/'harbour.wav'),'wb') as w: b=resample(a,16*22050); w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050); w.writeframes((b/np.abs(b).max()*22000).astype('<i2').tobytes())
