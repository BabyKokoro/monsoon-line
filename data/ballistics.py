"""Reference shooting model for Monsoon Line. The Godot version must give the same results. Run: python3 ballistics.py
Two separate things decide where a bullet goes:
  recoil: the aim itself climbs along a learnable path and settles after firing (the player can pull against it)
  spread: a random cone that grows with movement, jumping, hip fire and long bursts (the player can only avoid it)"""
import json,math,random,pathlib
H=pathlib.Path(__file__).parent; D=json.loads((H/'items.json').read_text()); G={w['id']:w for w in D['weapons'] if 'recoil_up' in w}
SETTLE_DELAY=.2  # seconds after a shot before the aim starts to come back; automatic fire is faster than this
STANCE=dict(crouch=.75,stand=1.0,walk=1.0,run=1.0,air=1.0); MOVE=dict(crouch=0.,stand=0.,walk=.45,run=1.0,air=2.6)
def seed_of(i): return sum((k+1)*ord(c) for k,c in enumerate(i))
def path(w,n):
    """fixed recoil step in degrees for shot n (0 = first): climbs first, then sways left and right"""
    s=w['settle_shots']; k=min(n/s,1.); up=w['recoil_up']*((1.0-.2*k) if n<s else .24); ph=seed_of(w['id'])%7*.9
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
        idle=max(0.,dt-min(60/w['rpm'],SETTLE_DELAY)); ax*=math.exp(-w['recovery']*idle); ay*=math.exp(-w['recovery']*idle); heat*=math.exp(-w['recovery']*idle*1.4)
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
    R=lambda n,d,**k:rate('ironhorn',n,d,**k)
    hip=R(1,25,ads=False); hip5=R(5,25,ads=False); a=R(1,25); far=R(1,45); b=R(5,25); s0=R(20,25); s5=R(20,25,control=.5); s8=R(20,25,control=.85); walk=R(5,25,stance='walk',ads=False); run=R(5,25,stance='run',ads=False); air=R(5,25,stance='air',ads=False); tap=R(10,45,every=.32); sp45=R(20,45)
    print(f'AKM 25 m, standing, not aiming: first shot {p(hip)}, 5 shots {p(hip5)}, walking {p(walk)}, running {p(run)}, jumping {p(air)}'); print(f'AKM 25 m, aiming: first shot {p(a)}, 5 shots {p(b)}, 20 shots without control {p(s0)}, average control {p(s5)}, skilled {p(s8)}'); print(f'AKM 45 m, aiming: first shot {p(far)}, tapping {p(tap)}, 20-shot spray without control {p(sp45)}')
    ok('OWNER RULE standing still with the crosshair on the target hits at 25 m without aiming',hip>=.99); ok('OWNER RULE a five-shot burst from standing mostly hits at 25 m',hip5>=.80 and b>=.85); ok('aimed first shots hit out to 45 m',a>=.99 and far>=.99)
    for i in('swiftlet','tern','barnacle','thresher','petrel'): ok(f'{i}: first standing shot hits at 15 m without aiming',rate(i,1,15,ads=False)>=.98)
    ok('a long spray without control still loses the target',s0<.65 and sp45<.45); ok('pulling against recoil helps',s0+.12<s5<=s8+.02)
    ok('running and jumping cost accuracy',hip5>walk>run>air and run<.6 and air<.25); ok('tapping beats spraying at 45 m',tap>sp45+.3)
    sn,sh=rate('heron',1,45),rate('heron',1,25,ads=False); print(f'REMINGTON 700: scoped at 45 m {p(sn)}, unscoped at 25 m {p(sh)}'); ok('sniper is precise scoped and poor unscoped',sn>.97 and sh<.2); ok('each sniper shot is true again once the bolt is closed',rate('heron',5,38)>=.95)
    m1,m2=[rate(i,6,15,stance='run',ads=False,control=.5) for i in('swiftlet','ironhorn')]; print(f'RUNNING at 15 m, not aiming: MP5 {p(m1)}, AKM {p(m2)}'); ok('SMG is the better weapon on the move',m1>m2+.1)
    def shell(d,n=1500):
        """mean damage of one shell to the chest, and how often it takes someone down"""
        q=[sum(damage(G['bulkhead'],d) for x,y,_ in burst(G['bulkhead'],1,rng=random.Random(k)) if on_target(x,y,d)) for k in range(n)]; return sum(q)/n,sum(v>=100 for v in q)/n
    S_={d:shell(d) for d in(2,3,5,6,8,10,12,15,18,25)}; print('SHOTGUN one shell to the chest:',', '.join(f'{d} m {m:.0f} damage, down {p(k)}' for d,(m,k) in S_.items()))
    ok('OWNER RULE one shell can take someone down up close',S_[2][1]>=.95 and S_[3][1]>=.60); ok('OWNER RULE two shells are enough at 10 m',S_[8][0]>=80 and S_[10][0]>=50); ok('OWNER RULE the pattern opens up, so a shotgun hardly hurts from afar',S_[12][0]<70 and S_[18][0]<30 and S_[25][0]<10)
    ok('damage falls with distance and never rises',all(damage(w,d+1)<=damage(w,d)+1e-9 for w in G.values() for d in range(0,100)))
    ok('recoil path is the same every time, so it can be learned',[path(G['ironhorn'],i) for i in range(25)]==[path(G['ironhorn'],i) for i in range(25)])
    ok('every weapon climbs',all(sum(path(w,i)[1] for i in range(w['magazine']))>1.2 for w in G.values()))
