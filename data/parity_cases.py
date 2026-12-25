import json,random,math
from ballistics import *
r=random.Random(5);o=[]
for w in G.values():
    for _ in range(40):
        n,st,ads,h,d,hd=r.randrange(40),r.choice(list(MOVE)),r.random()<.5,r.random(),r.uniform(1,95),r.random()<.3; x,y=r.uniform(-1.5,1.5),r.uniform(-3,2); dd=r.choice([8,25,45])
        o.append(dict(w=w,n=n,st=st,ads=ads,heat=h,d=d,head=hd,path=path(w,n),spread=spread(w,st,ads,h),damage=damage(w,d,hd),X=math.tan(math.radians(x))*dd,Y=1.25+math.tan(math.radians(y))*dd,part=on_target(x,y,dd)))
print(json.dumps(o))
