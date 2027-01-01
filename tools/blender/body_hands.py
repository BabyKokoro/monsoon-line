"""Grips of the bodies that everybody sees. The player's own hands (hands.py) are laid for his eyes; with a stock at the cheek such a hand would
have to bend at the wrist. Here each hand lies on the gun the way its forearm comes, and stays so whether the gun is carried, ready or aimed.
Usage: python3 body_hands.py [names] [hold|fore]        writes them as "body" into grips.json; run it after hands.py"""
from hands import *
from multiprocessing import Pool
import itertools
import hands as hands_module
# where the fingers point, in the frame of the weapon: x to the left, -y ahead, z up
WAY=dict(   # the right hand can only turn as far as its index finger still reaches the trigger: about 10 degrees
 ironhorn=((.18,-.98,.0),(-.84,-.47,.22)),
 swiftlet=((.18,-.98,-.03),(-.84,-.47,.22)),
 bulkhead=((.18,-.98,-.05),(-.84,-.47,.22)),
 heron=((.20,-.97,.05),(-.84,-.47,.22)),
 tern=((-.12,-.90,.42),(-.66,-.72,.12)))
REACH=.075       # from the wrist to the middle of the palm: around it the hand turns
class Firm(Solid):
    """the other hand as a solid thing: a hull round each bone, with the hard guards of the glove on it"""
    def __init__(s,H,out,side='r'):
        from scipy.spatial import ConvexHull
        P={b:[H.pts[b][:,:3]] for b in out if b in H.pts}; B=H.arm.data.bones; at=lambda n:B[n+'_'+side]; y=(at('middle_01').head_local-at('hand').head_local).normalized(); ac=(at('index_01').head_local-at('pinky_01').head_local).normalized(); n=ac.cross(y) if side=='r' else y.cross(ac); up=-n.normalized(); s.t=[]
        def add(bone,X,size):   # the same guards as knuckles() in export_hands.py
            c=np.array([[*(X@V([size[k]*q[k]/2 for k in range(3)])),1.] for q in itertools.product((-1,1),repeat=3)]); guard.append((bone,(c@np.linalg.inv(H.rest[bone]).T)[:,:3]))
        guard=[]; hand='hand_'+side
        for f,w in(('index',.0165),('middle',.0170),('ring',.0160),('pinky',.0140)):
            p=at(f+'_01').head_local.copy(); d=(at(f+'_01').tail_local-p).normalized(); X=frame3(d,up); X.translation=p+up*.0112-d*.004; add(hand,X,(w,.024,.0085))
            q=at(f+'_02'); d=(q.tail_local-q.head_local).normalized(); X=frame3(d,up); X.translation=q.head_local.lerp(q.tail_local,.42)+up*(.0088 if f!='pinky' else .0078); add(f+'_02_'+side,X,(w*.70,.0135,.0045))
        X=frame3(y,up); X.translation=at('hand').head_local*.45+at('middle_01').head_local*.55+up*.0165; add(hand,X,(.044,.040,.005))
        for b,p in [(b,q) for b,l in P.items() for q in l]+guard:
            w=(np.c_[p,np.ones(len(p))]@out[b].T)[:,:3]; h=ConvexHull(w); m=w.mean(0); fs=[]
            for tri,e in zip(h.simplices,h.equations): a_,b_,c_=w[tri]; fs.append(tuple(int(v) for v in(tri if np.cross(b_-a_,c_-a_)@e[:3]>0 else tri[::-1])))
            s.t.append((BVHTree.FromPolygons([V(q) for q in w],fs),w.min(0),w.max(0)))
hands_module.Firm=Firm
def turned(g,way):
    f0=V(g['f']).normalized(); f1=V(way).normalized(); q=f0.rotation_difference(f1); w=V(g['w']); return {**g,'f':tuple(f1),'n':tuple(q@V(g['n'])),'w':tuple(w+f0*REACH-f1*REACH),'hard':4,'spread':15,'quiet':1}
def deepest(H,out,S): return min(float(np.min(S(tf(out[b],H.pts[b])))) for b in out if b in H.pts)*1000
def score(g,deep):
    t=g['told']; c=max(0,-deep-1.6)*4+max(0,abs(t.get('thumb gap',0))-1)*1.2
    if 'trigger mm' in t: c+=t['trigger mm']*5
    for f in FING:
        a=t[f]; c+=max(0,abs(a[3])-3.5)*(.5 if f!='index' or not g.get('trigger') else 0)+.10*sum(max(0,-4-x) for x in a[:3])+(.05*max(0,30-a[1]) if f!='index' else 0)
    return c
def trigger(X,objs):   # the middle of the trigger, seen from the eyes, for the test of the game
    o=next(o for o in objs if o.name.endswith('_guard_t')); c=np.mean([np.array(o.matrix_world@v.co) for v in o.data.vertices],0)-np.array(EYE); return [round(float(x),5) for x in(C[:3,:3]@c)]
def work(name):
    rscene(); H=Hands(); X,objs=weapon(name); every=Solid([o for o in objs if not any(k in o.name for k in('_guard_t','_mark','Loose'))]); iron=every; found={}
    for key,base,way,tries in(('hold','hold',WAY[name][0],[(0,y,z) for y in(-.015,0) for z in(-.048,-.036,-.024,-.012)]),('fore','fore',WAY[name][1],[(x,0,z) for x in((-.048,-.036,-.024,-.012) if name!='tern' else (-.024,-.012,0)) for z in((0,) if name!='tern' else (-.006,.006,.018,.030))])):
        if key not in KEYS and 'over' not in GRIPS[name]['fore']: continue
        best=None
        for d in tries:
            g=turned(GRIPS[name][base],way); g['w']=tuple(np.array(g['w'])+np.array(d)+np.array((0,BACK.get(name,0) if key=='fore' else 0,0))); g.update(MORE.get((name,key),{}))
            if key=='fore' and name=='tern': g.update(firm_hand=1,press=.0015,spread=5,firm={f:(.02,(30,38,28)) for f in FING}); every=Both(iron,Firm(H,found['hold']))
            if key=='fore' and name!='tern': g['firm']={f:(.012,(14,44,32)) for f in FING}
            out=solve(H,X,g,objs,name+'.'+key,found.get('hold') if 'over' in g else None); deep=deepest(H,out,every); c=score(g,deep)
            if name=='tern' and key=='fore': print('   ',d,'%.1f'%c,round(deep,1),[t for t in g['told'].values()],flush=True)
            if best is None or c<best[0]: best=(c,d,round(deep,1),g,out)
        low=9e9
        for v in THUMB[name] if key=='hold' else []:
            g={**best[3],**v}; out=solve(H,X,g,objs,name,None); t=g['told']; deep=deepest(H,{b:m for b,m in out.items() if b.startswith('thumb')},every); c=t['thumb to mm']+(8 if v.get('thumb_to',(0,))[0]<0 else 0)+2.5*max(0,-deep-2.5) if v else 99
            print('  thumb',v.get('thumb_to'),t.get('thumb to mm'),round(deep,1),t['thumb'],flush=True)
            if v and c<low: low=c; best=(c,best[1],round(deepest(H,out,every),1),g,out)
        found[key]=best[4]; print(name,key,'score %.1f'%best[0],'moved',best[1],'deepest mm',best[2],best[3]['told'],flush=True); found[key+'_']=dict(side=best[3]['side'],**export(H,best[4],best[3]['side']))
    return name,{**{k[:-1]:v for k,v in found.items() if k.endswith('_')},'trigger':trigger(X,objs)}
# the thumb closes the grip from the other side: under the receiver of a pistol grip, over the neck of a stock or along it
FLAT=dict(pad=True,thumb0=(0,0,8,8))
THUMB=dict(
 ironhorn=[dict(thumb_to=(.0185,y,z),thumb_along=(-.1,-1,-.15),**FLAT) for y in(-.004,.010) for z in(-.012,-.022)],
 swiftlet=[dict(thumb_to=(.0185,y,z),thumb_along=(-.1,-1,-.15),**FLAT) for y in(-.004,.010) for z in(-.006,-.016)],
 heron=[dict(thumb_to=(x,y,z),thumb_along=(.8,-.5,-.1),**FLAT) for x in(.004,.014) for y in(.095,.110) for z in(.054,.062)]+[dict(thumb_to=(-.022,.050,.022),thumb_along=(0,-.95,.25),**FLAT)],
 bulkhead=[dict(thumb_to=(.016,.085,.046),thumb_along=(.75,-.2,-.65),**FLAT)],
 tern=[{}])
MORE={('swiftlet','fore'):dict(thumb_to=(.0225,-.275,.052),thumb_along=(0,-1,.15),**FLAT)}      # below the charging handle
BACK=dict(swiftlet=.004)      # metres that the left hand lies further back
KEYS=[a for a in sys.argv[1:] if a in('hold','fore')] or ['hold','fore']      # one hand alone, if asked for
if __name__=='__main__':
    want=[a for a in sys.argv[1:] if a in WAY] or list(WAY); p=GAME+'grips.json'
    with Pool(2) as pool:
        for name,got in pool.imap_unordered(work,want,chunksize=1):
            data=json.load(open(p)); data[name].setdefault('body',{}).update(got); json.dump(data,open(p,'w'),indent=0)
