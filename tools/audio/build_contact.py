"""What a blade does to flesh, cloth, stone, wood, steel and glass, and the short grunts of people who are hit.
Sources: Kenney impacts and RPG audio (CC0), voices from "Male Grunt/Yelling sounds" by HaelDB (CC0, opengameart.org).
Usage: SOUNDS=/folder/with/the/repositories python3 tools/audio/build_contact.py"""
from sound_kit import *
R=np.random.default_rng(41)
def rub(d,lo,hi,rate,grit=.7,up=1.):
    """a point dragged over something: noise in a band, broken up by the grain of the surface"""
    n=int(d*SR); x=np.arange(n)/SR; a=filt(R.standard_normal(n),'bandpass',(lo,hi)); g=np.interp(x,np.arange(0,d+.02,1/rate),R.random(len(np.arange(0,d+.02,1/rate)))**2.2); return a*(1-grit+grit*g*2)*np.sin(np.pi*np.clip(x/d,0,1)**.55)**up
def wet(d,rate=70.):
    """small bubbles: many short sweeps"""
    o=np.zeros(int(d*SR)+2000)
    for q in np.sort(R.random(int(rate*d*1.6))**1.4*d): f=R.uniform(260,1250); L=int(R.uniform(.006,.022)*SR); x=np.arange(L)/SR; i=int(q*SR); o[i:i+L]+=np.sin(2*np.pi*(f*x+f*R.uniform(4,16)*x*x))*np.hanning(L)*R.uniform(.2,1)*(1-q/d*.7)
    return o[:int(d*SR)]
def ting(f,d,decay): x=np.arange(int(d*SR))/SR; return sum(np.sin(2*np.pi*f*m*x+p)*g*np.exp(-x*decay*q) for m,g,q,p in((1,1,1,0),(2.71,.5,1.6,1),(5.15,.28,2.6,2),(8.3,.12,4.,3)))
sl=[onset(load(n)) for n in('knife_slice_1','knife_slice_2')] if list(S.rglob('knife_slice_1.ogg')) else [onset(load('knife_slice')),onset(load('knife_slice_2'))]
chop=onset(load('chop')); lea=load('drop_leather')
# The wet layer is silent since the seventh play test: on a body that no longer groans it sounded like water.
# It is still drawn, so that the random numbers of all sounds after it stay the same.
for i in range(2):
    s=sl[i]; p=k('impact_punch_medium',i+1); h=k('impact_punch_heavy',i)
    save(f'knife_flesh_{i}',mix((cut(s,0,.32),.85,0),(cut(pitch(p,.95),0,.22),.8,.012),(rub(.16,500,3200,150),.35,.01),(wet(.20),0.,.04)),.85,1.8)          # a cut: cloth and skin
    save(f'knife_flesh_stab_{i}',mix((cut(pitch(h,.86),0,.28),1.,0),(cut(pitch(chop,.92+.08*i),0,.26),.55,.004),(filt(cut(pitch(s,.72),0,.34),'lowpass',5200),.75,.018),(wet(.34,95),0.,.05),(cut(pitch(s,.60),.02,.26),.35,.22),(thump(130,48,.16,24),.6,0)),.95,2.1)   # a stab: a thud, the blade going in, and out again
    m=k('impact_mining',i); pl=k('impact_plate_light',i)
    save(f'knife_stone_{i}',mix((rub(.24,1700,8200,210,.75),1.,0),(cut(pitch(pl,1.9),0,.16),.45,0),(ting(3100+240*i,.30,17),.10,.004),(cut(pitch(m,1.4),0,.14),.35,0)),.75,1.5)
    save(f'knife_stone_stab_{i}',mix((cut(pitch(m,1.25),0,.22),1.,0),(cut(pitch(pl,1.7),0,.20),.7,0),(ting(3300+200*i,.40,12),.16,0),(rub(.10,2000,7500,260),.35,.02)),.85,1.6)
    w=k('impact_wood_light',i); wm=k('impact_wood_medium',i+1); pk=k('impact_plank_medium',i)
    save(f'knife_wood_{i}',mix((rub(.22,700,4200,95,.8),.9,0),(cut(pitch(w,1.1),0,.20),.7,0),(filt(cut(s,0,.2),'lowpass',5000),.3,.01)),.75,1.5)
    save(f'knife_wood_stab_{i}',mix((cut(pitch(wm,.92),0,.28),1.,0),(cut(pitch(pk,1.15),0,.2),.55,.002),(cut(pitch(chop,1.05),0,.2),.55,0),(rub(.12,500,2600,70),.35,.20)),.9,1.7)
    mt=k('impact_metal_light',i); tn=k('impact_tin_medium',i)
    save(f'knife_metal_{i}',mix((rub(.27,2600,11000,320,.55),.85,0),(cut(pitch(mt,1.35),0,.38),.7,0),(ting(2350+300*i,.45,9),.22,.004)),.75,1.4)
    save(f'knife_metal_stab_{i}',mix((cut(pitch(k('impact_metal_medium',i),1.2),0,.42),1.,0),(cut(pitch(tn,.95),0,.34),.6,0),(ting(2050+260*i,.5,8),.2,.002)),.85,1.5)
    g=k('impact_glass_light',i); save(f'knife_glass_{i}',mix((cut(pitch(g,1.25),0,.25),.9,0),(rub(.20,4200,13000,420,.5),.45,.01)),.65,1.3)
    c=load(f'cloth_{i+1}'); save(f'knife_soft_{i}',mix((cut(c,0,.32),1.,0),(cut(s,0,.26),.55,0),(cut(k('impact_soft_medium',i),0,.2),.6,0)),.75,1.5)
    save(f'body_bounce_{i}',mix((cut(k('impact_soft_medium',i+2),0,.22),1,0),(cut(lea,0,.2),.5,0)),.75,1.5)       # a grenade that hits somebody
def voice(n,src,f,lo=95,hi=6800):
    a=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',str(S/'grunts'/(src+'.wav')),'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).astype(float).copy()
    e=np.sqrt(np.convolve(a*a,np.ones(441)/441,'same')); on=np.flatnonzero(e>e.max()*.05); a=a[max(0,on[0]-300):min(len(a),on[-1]+900)]; a=pitch(filt(filt(a,'highpass',lo),'lowpass',hi),f); a[:120]*=np.linspace(0,1,120)
    e=np.sqrt(np.convolve(a*a,np.ones(1323)/1323,'same')); a=a/(e+e.max()*.10)**.25   # only a little more even; a groan has to die away
    q=int(min(.14*SR,len(a)*.35)); a[-q:]*=np.linspace(1,0,q)**1.4; save(n,a,.80,1.1)
for i,(s_,f) in enumerate((('3grunt4',1.),('3grunt5',.97),('3grunt3',.95),('3grunt1',1.02))): voice(f'grunt_hurt_{i}',s_,f)
for i,(s_,f) in enumerate((('3grunt6',.95),('3grunt2',.92),('3grunt1',.90))): voice(f'grunt_fall_{i}',s_,f)
def splash(n,d,low,seed):
    """water thrown up, then drops coming back"""
    global R; R=np.random.default_rng(seed); body=filt(noise_(d),'bandpass',(300,2600))*env(d,9./d*.6,.004); hiss=filt(noise_(d),'bandpass',(2200,8500))*env(d,6./d*.7,.02); save(n,mix((body,1.,0),(hiss,.38,.015),(thump(low,low*.45,.22,18),.9,0),(wet(d*.9,60),.55,.06)),.8,1.4)
noise_=lambda t:R.standard_normal(int(t*SR))
splash('splash',.95,150,5); splash('splash_small',.42,260,6)
# ---- a blade in a bare head: short and dense, bone under it, nothing wet
R=np.random.default_rng(77)
for i in range(2):
    s=sl[i]; h=k('impact_punch_heavy',i+1); w=k('impact_wood_heavy',i)
    save(f'knife_head_{i}',mix((cut(pitch(h,.98+.05*i),0,.20),1.,0),(cut(pitch(chop,1.12),0,.16),.75,.002),(filt(cut(pitch(w,1.35),0,.09),'highpass',500),.42,.003),(cut(pitch(s,.92),.01,.20,.002,.08),.70,.012),(thump(165,60,.10,38),.55,0)),.95,2.0)
