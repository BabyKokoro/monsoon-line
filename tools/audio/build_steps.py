"""Steps and landing. The old ones had nine tenths of their sound below 250 Hz, which the speakers of a laptop or a phone do not play, so nobody heard his
own feet. Here the heel and the grit under the sole carry the step, and the low part only gives it weight. Sources: Kenney Impact Sounds, CC0 (docs/Assets.md).
Usage: SOUNDS=/folder/with/the/repository python3 tools/audio/build_steps.py"""
from sound_kit import *
def band(a,lo,hi): a=filt(filt(a,'highpass',lo,6),'lowpass',hi,2); return a/(np.abs(a).max()+1e-9)
def grain(t,lo,hi,d,a,rough):
    """grit under the sole: many small crackles, no even hiss"""
    n=int(t*SR); g=np.where(R.random(n)<rough,R.standard_normal(n)*3,R.standard_normal(n)*.25); return band(g*env(t,d,a),lo,hi)
def share(a): s=np.abs(np.fft.rfft(a))**2; f=np.fft.rfftfreq(len(a),1/SR); return [round(100*s[(f>=x)&(f<y)].sum()/s.sum()) for x,y in((0,250),(250,1000),(1000,4000),(4000,22050))]
def keep(n,a,peak,drive): save(n,a,peak,drive); b=load_file(OUT/(n+'.wav')); print('   share below 250, to 1000, to 4000, above:',share(b))
for i in range(5):
    p=R.uniform(.92,1.08); st=k('footstep_concrete',i); sn=k('footstep_snow',i); wd=k('impact_wood_medium',i); cp=k('footstep_carpet',i); toe=R.uniform(.060,.078)
    heel=mix((band(pitch(st,p*1.15),320,3200),1.,0),(grain(.035,900,4200,120,.0006,.10),.55,0)); sole=mix((band(pitch(st,p*.95),380,2600),.50,0),(grain(.11,1300,6000,34,.010,.035),.34,0),(band(sn,900,5000),.26,0))
    keep(f'step_stone_{i}',mix((heel,1.,0),(sole,.85,toe),(thump(140,75,.07,55),.30,0),(band(cp,300,1800),.18,.01),length=.24),.85,1.5)
    knock=mix((band(pitch(wd,p*.62),230,2400),1.,0),(grain(.025,800,3200,150,.0006,.10),.35,0))
    keep(f'step_wood_{i}',mix((knock,1.,0),(band(pitch(wd,p*.55),260,1700),.42,toe),(grain(.09,1200,5000,38,.010,.03),.16,toe),(thump(130,90,.09,40),.36,0),length=.27),.85,1.5)
soft=k('impact_soft_heavy',0); st=k('footstep_concrete',1)
keep('land',mix((band(pitch(soft,.9),90,2600),.8,0),(band(pitch(st,.9),320,3200),.9,0),(band(pitch(st,1.05),350,3000),.7,.045),(grain(.16,1100,5500,24,.006,.04),.35,.02),(thump(120,55,.15,26),.42,0),length=.42),.85,1.5)
