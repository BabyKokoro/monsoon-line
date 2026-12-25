"""Reference shooting model for Monsoon Line. The Godot version must give the same results. Run: python3 ballistics.py
Two separate things decide where a bullet goes:
  recoil: the aim itself climbs along a learnable path and settles after firing (the player can pull against it)
  spread: a random cone that grows with movement, jumping, hip fire and long bursts (the player can only avoid it)"""
import json,math,random,pathlib
H=pathlib.Path(__file__).parent; D=json.loads((H/'items.json').read_text()); G={w['id']:w for w in D['weapons'] if 'recoil_up' in w}
STANCE=dict(crouch=.75,stand=1.0,walk=1.0,run=1.0,air=1.0); MOVE=dict(crouch=0.,stand=0.,walk=.45,run=1.0,air=2.6)
def seed_of(i): return sum((k+1)*ord(c) for k,c in enumerate(i))
def path(w,n):
    """fixed recoil step in degrees for shot n (0 = first): climbs first, then sways left and right"""
    s=w['settle_shots']; k=min(n/s,1.); up=w['recoil_up']*((1.15-.25*k) if n<s else .34); ph=seed_of(w['id'])%7*.9
    side=w['recoil_side']*(.25+.95*k)*math.sin(ph+n*2*math.pi/(s*1.55)); return side,up
def spread(w,stance,ads,heat):
    """cone radius in degrees"""
    b=w['spread_ads'] if ads else w['spread_hip']; return (b+heat*(1. if ads else 1.35))*STANCE[stance]+w['spread_move']*MOVE[stance]*(1. if ads else .8)
def damage(w,d,head=False):
    a,b,m=w['range_near'],w['range_far'],w['damage_far']; f=1. if d<=a else m if d>=b else 1-(1-m)*(d-a)/(b-a); return w['damage']*f*(w['head'] if head else 1.)
def burst(w,n,stance='stand',ads=True,control=0.,rng=random,every=None):
    """returns bullet directions (x,y degrees) from the aim point. control 0..1 = how well the shooter pulls the climb back"""
    dt=every or 60/w['rpm']; ax=ay=heat=0.; cx=cy=0.; out=[]
    for i in range(n):
        r=spread(w,stance,ads,heat)
        for _ in range(w['pellets']):
            a=rng.random()*2*math.pi; q=r*math.sqrt(rng.random()); out.append((ax-cx+q*math.cos(a),ay-cy+q*math.sin(a),i))
        sx,sy=path(w,i); j=lambda:1+rng.uniform(-.18,.18); ax+=sx*j(); ay+=sy*j(); heat=min(heat+w['bloom'],w['bloom']*12)
        idle=max(0.,dt-60/w['rpm']); ax*=math.exp(-w['recovery']*idle); ay*=math.exp(-w['recovery']*idle); heat*=math.exp(-w['recovery']*idle*1.4)
        if i>=1: cx+=(ax-cx)*control; cy+=(ay-cy)*control   # a hand reacts one shot late
        if idle: cx*=math.exp(-w['recovery']*idle); cy*=math.exp(-w['recovery']*idle)
    return out
def on_target(x,y,d,ty=1.25):
    """aim at the chest of a 1.8 m person d metres away: body ellipse, legs, head"""
    X=math.tan(math.radians(x))*d; Y=ty+math.tan(math.radians(y))*d
    if (X/.105)**2+((Y-1.66)/.135)**2<=1: return 'head'
    if abs(X)<=.23 and .95<=Y<=1.50: return 'body'
    if abs(X)<=.19 and 0<=Y<.95: return 'legs'
def rate(i,n,d,N=1500,seed=3,**k):
    r=random.Random(seed); w=G[i]; h=t=0
    for _ in range(N):
        for x,y,_i in burst(w,n,rng=r,**k): t+=1; h+=on_target(x,y,d) is not None
    return h/t
if __name__=='__main__':
    def ok(n,c): print(('PASS ' if c else 'FAIL ')+n); assert c,n
    p=lambda v:f'{100*v:.0f}%'
    a=rate('ironhorn',1,25); b=rate('ironhorn',3,25,control=.0); s0=rate('ironhorn',20,25); s5=rate('ironhorn',20,25,control=.55); s8=rate('ironhorn',20,25,control=.85); run=rate('ironhorn',5,25,stance='run'); air=rate('ironhorn',5,25,stance='air'); hip=rate('ironhorn',5,25,ads=False); tap=rate('ironhorn',10,45,every=.38); sp45=rate('ironhorn',10,45,control=.55)
    print(f'IRONHORN at 25 m: first shot {p(a)}, 3 shots {p(b)}, 20 shots no control {p(s0)}, average control {p(s5)}, skilled {p(s8)}, running {p(run)}, jumping {p(air)}, hip {p(hip)}'); print(f'IRONHORN at 45 m: tapping {p(tap)}, spraying with average control {p(sp45)}')
    ok('a still, aimed first shot hits at 25 m',a>=.97); ok('short bursts beat long uncontrolled sprays',b>s0+.25); ok('holding the trigger without control mostly misses at 25 m',s0<.35); ok('pulling against recoil helps',s0+.15<s5<s8); ok('even skilled spraying is not certain',s8<.97)
    ok('running and jumping cost accuracy',a>run>air and run<.6 and air<.25); ok('tapping beats spraying at 45 m',tap>sp45+.1)
    sn,sh=rate('heron',1,45),rate('heron',1,25,ads=False); print(f'HERON: scoped at 45 m {p(sn)}, unscoped at 25 m {p(sh)}'); ok('sniper is precise scoped and poor unscoped',sn>.97 and sh<.2)
    m1,m2=rate('swiftlet',8,8,stance='run',control=.55),rate('ironhorn',8,8,stance='run',control=.55); print(f'RUNNING at 8 m: Swiftlet {p(m1)}, Ironhorn {p(m2)}'); ok('SMG is the better weapon on the move',m1>m2+.1)
    c,f=[sum(damage(G['bulkhead'],d) for x,y,_ in burst(G['bulkhead'],1,rng=random.Random(k),) if on_target(x,y,d)) for k in range(400) for d in(5,)],[sum(damage(G['bulkhead'],d) for x,y,_ in burst(G['bulkhead'],1,rng=random.Random(k)) if on_target(x,y,d)) for k in range(400) for d in(25,)]; print(f'BULKHEAD mean damage: 5 m {sum(c)/400:.0f}, 25 m {sum(f)/400:.0f}'); ok('shotgun ends a fight up close and fades at range',sum(c)/400>=95 and sum(f)/400<30)
    ok('damage falls with distance and never rises',all(damage(w,d+1)<=damage(w,d)+1e-9 for w in G.values() for d in range(0,100)))
    ok('recoil path is the same every time, so it can be learned',[path(G['ironhorn'],i) for i in range(25)]==[path(G['ironhorn'],i) for i in range(25)])
    ok('every weapon climbs',all(sum(path(w,i)[1] for i in range(w['magazine']))>1.5 for w in G.values()))
