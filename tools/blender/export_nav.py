"""Where bots can walk, and where they are covered: one letter for each half metre of the map, from the tested walkability grid.
Usage: python3 export_nav.py          writes game/assets/nav.json"""
import sys,pathlib,json,math
sys.argv=[sys.argv[0],'-t']; H=pathlib.Path(__file__).parent; src=(H/'rmap.py').read_text(); g={'__file__':str(H/'rmap.py'),'__name__':'m'}
exec(compile(src[:src.index("if '-t' in sys.argv")],'rmap','exec'),g); G,path,s,dg,V=g['G'],g['path'],g['s'],g['dg'],g['V']
st=min(G,key=lambda n:abs(n[0]+54)+abs(n[1])); R=set(path(st,lambda n:True))   # only what can be reached
X0,Y0,W,D=-59,-43,119,87
def blocked(x,y,z,a): return s.ray_cast(dg,V((x,y,z)),V((math.cos(a),math.sin(a),0)),distance=1.15)[0]
walk=[]; high=[]; low=[]
for j in range(D):          # rows from north to south, as z grows in the game
    y=-(Y0+j); row='';
    hs=[]; ls=[]
    for i in range(W):
        n=(X0+i,y); ok=n in R; row+='1' if ok else '0'; h=l=0
        if ok:
            for k in range(8):   # way k: 0 east, 2 south, 4 west, 6 north, as angles in the game (x east, z south)
                a=-k*math.pi/4
                if blocked(n[0]/2,n[1]/2,1.62,a): h|=1<<k
                elif blocked(n[0]/2,n[1]/2,.85,a): l|=1<<k
        hs.append(h); ls.append(l)
    walk.append(row); high.append(bytes(hs).hex()); low.append(bytes(ls).hex())
(H.parents[1]/'game/assets/nav.json').write_text(json.dumps(dict(x0=X0/2,z0=Y0/2,step=.5,width=W,depth=D,walk=walk,high=high,low=low)))
print('cells',len(R),'high cover',sum(int(h[i:i+2],16)>0 for h in high for i in range(0,2*W,2)),'low only',sum(int(l[i:i+2],16)>0 and int(h[i:i+2],16)==0 for h,l in zip(high,low) for i in range(0,2*W,2)))
