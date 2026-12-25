"""Walking routes for the performance test, traced on the tested walkability grid of the map."""
import sys,pathlib,json,math
sys.argv=[sys.argv[0],'-t']; H=pathlib.Path(__file__).parent; src=(H/'rmap.py').read_text(); g={'__file__':str(H/'rmap.py'),'__name__':'m'}
exec(compile(src[:src.index("if '-t' in sys.argv")],'rmap','exec'),g); G,path=g['G'],g['path']; out={}
near=lambda x,y:min(G,key=lambda n:abs(n[0]-x*2)+abs(n[1]-y*2))
for nm,ok in(('warehouse',lambda n:abs(n[0])>46 or n[1]>17),('yard',lambda n:abs(n[0])>46 or -11<n[1]<15),('pier',lambda n:abs(n[0])>46 or n[1]<-17)):
    D=path(near(-27,0),ok); c=near(27,0); r=[c]
    while D[c]>0: c=min(((c[0]+a,c[1]+b) for a in(-1,0,1) for b in(-1,0,1) if (c[0]+a,c[1]+b) in D),key=lambda n:D[n]); r.append(c)
    out[nm]=[[round(x/2,2),0,round(-y/2,2)] for x,y in r[::-1][::2]]; print(nm,len(out[nm]),round(D[near(27,0)],1),'m')
(H.parents[1]/'game/assets/paths.json').write_text(json.dumps(out))
