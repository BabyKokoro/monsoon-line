"""Builds progression.json for Monsoon Line and tests it. Run: python3 build_progression.py"""
import json,random,pathlib
H=pathlib.Path(__file__).parent
TIERS=['Drifter','Deckhand','Lookout','Boatswain','Navigator','Captain','Commodore','Stormwarden']; RN=['I','II','III','IV','V']
cost=lambda n:round((300+40*n**1.85)/50)*50      # EXP to go from rank n to n+1
ranks=[];tot=0
for i in range(40):
    ranks.append(dict(id=i+1,name=f'{TIERS[i//5]} {RN[i%5]}',tier=i//5+1,step=i%5+1,total_exp=tot,to_next=cost(i+1) if i<39 else None)); tot+=cost(i+1)
EXP=dict(finish=100,elimination=8,assist=4,win=60,objective=0,skill_multiplier=dict(easy=.8,normal=1.0,hard=1.25),leave_early=0)
GATE=[3,10,18,27,36]; NEED=[30,180,600,1500,3000]; SKILL=[0,40,150,400,900]
# path: weapon type, beret colour, main bonus, second bonus, constant drawback, skill mission, [(title, weapon reward)]
P=[('Vanguard','Rifle','#8A8F92','recoil_control','reload_speed',('move_speed',-1),'Rifle headshots',[('Deck Guard',None),('Steady Swell','gannet'),('Line Holder',None),('Gale Front','albacore'),('Vanguard',None)]),
('Riptide','SMG','#1F7F78','moving_accuracy','move_speed',('recoil_control',-1),'SMG eliminations while moving',[('Quick Current',None),('Side Door','sandpiper'),('Rip Runner',None),('Whirlpool','needlefish'),('Riptide',None)]),
('Breakwater','Shotgun','#D9921A','reload_speed','swap_speed',('moving_accuracy',-1),'Two shotgun eliminations within 6 seconds',[('Door Knock',None),('Low Ceiling','capstan'),('Hull Breaker',None),('Shock Front','groundswell'),('Breakwater',None)]),
('Farsight','Sniper','#33486B','aim_speed','recoil_control',('move_speed',-1),'Sniper eliminations beyond 25 m',[('Clear Morning',None),('Long Glass','kittiwake'),('Still Water',None),('High Perch','leviathan'),('Farsight',None)]),
('Undertow','Pistol and melee','#4A3558','swap_speed','quiet_steps',('reload_speed',-1),'Eliminations from behind',[('Quiet Step',None),('Short Reach','barb'),('Cold Water',None),('Last Breath','pelican'),('Undertow',None)]),
('Stormcaller','Utility','#56684A','throw_speed','utility_duration',('swap_speed',-1),'Assists through smoke, flash or fire',[('Kindling',None),('Thick Air','whiteout'),('Bad Weather',None),('Pressure Drop','cinder'),('Stormcaller',None)])]
titles=[]
for p,cl,col,a,b,(dk,dv),sk,ts in P:
    for i,(n,w) in enumerate(ts):
        e={a:i+1}; 
        if i: e[b]=i
        e[dk]=dv
        titles.append(dict(id=n.lower().replace(' ','_'),name=n,path=p,weapon_type=cl,order=i+1,requires=dict(rank=GATE[i],previous=titles[-1]['id'] if i else None,missions=[dict(text=f'{cl} score',count=NEED[i])]+([dict(text=sk,count=SKILL[i])] if i else [])),effects_percent=e,reward=dict(type='beret',colour=col) if i==4 else dict(type='weapon',id=w) if w else None))
W=json.loads((H/'items.json').read_text())['weapons']
def title_state(rank,title,missions_done,previous_unlocked):
    """rank is always required: finished missions alone never open a title"""
    if missions_done and previous_unlocked and rank>=title['requires']['rank']: return 'unlocked'
    return 'waiting_for_rank' if missions_done and previous_unlocked else 'locked'
def active_effects(unlocked,weapon_type):
    """only the highest unlocked title of the weapon type in hand counts; nothing stacks"""
    c=[t for t in titles if t['id'] in unlocked and t['weapon_type']==weapon_type]; return max(c,key=lambda t:t['order'])['effects_percent'] if c else {}
data=dict(version='0.2',ranks=ranks,apex=dict(name='Eye of the Storm',rule='Highest total EXP among all players at Stormwarden V. Decided when each clan season ends.',slots=1),exp=EXP,title_rule='Rank and missions are both required. Only the highest unlocked title of the weapon type in hand is active. Effects never stack.',titles=titles)
(H/'progression.json').write_text(json.dumps(data,indent=1))
# ---------------- tests ----------------
def ok(n,c): print(('PASS ' if c else 'FAIL ')+n); assert c,n
c=[r['to_next'] for r in ranks[:-1]]; ok('every rank costs more than or the same as the one before',all(b>=a for a,b in zip(c,c[1:]))); ok('last step costs over 30x the first',c[-1]>30*c[0])
ids={w['id'] for w in W}; ok('30 titles, unique ids',len({t['id'] for t in titles})==30); rw=[t['reward']['id'] for t in titles if t['reward'] and t['reward']['type']=='weapon']
ok('12 title weapons exist, none doubled',len(rw)==len(set(rw))==12 and set(rw)<=ids); ok('title weapons are not sold',{w['id'] for w in W if w['source']=='title'}==set(rw)); ok('last title of each path gives a beret',all(t['reward']['type']=='beret' for t in titles if t['order']==5))
ok('every title has a drawback',all(min(t['effects_percent'].values())<0 for t in titles)); ok('no effect passes 5 percent',all(abs(v)<=5 for t in titles for v in t['effects_percent'].values()))
ok('a higher title is never worse than the one it replaces',all(a['path']!=b['path'] or all(b['effects_percent'].get(k,0)>=v for k,v in a['effects_percent'].items()) for a,b in zip(titles,titles[1:])))
T0=titles[16]; ok('missions done but rank too low stays shut',title_state(T0['requires']['rank']-1,T0,True,True)=='waiting_for_rank'); ok('rank reached but missions open stays shut',title_state(40,T0,False,True)=='locked'); ok('rank and missions together open it',title_state(T0['requires']['rank'],T0,True,True)=='unlocked')
ok('only the highest title of a type is active',active_effects({t['id'] for t in titles[:3]},'Rifle')==titles[2]['effects_percent']); ok('a rifle title does nothing for an SMG',active_effects({titles[0]['id']},'SMG')=={})
random.seed(1)
def run(skill='normal'):
    e=0;cls=[0]*6;m=0;out={};tt={};f=0;wait=0
    while (len(tt)<30 or e<ranks[-1]['total_exp']) and m<20000:
        m+=1; k=max(0,round(random.gauss(12,4))); a=max(0,round(random.gauss(4,2))); e+=(EXP['finish']+k*EXP['elimination']+a*EXP['assist']+(EXP['win'] if random.random()<.5 else 0))*EXP['skill_multiplier'][skill]
        while f<5 and cls[f]>=NEED[4]: f+=1
        cls[f]+=k; r=sum(1 for x in ranks if e>=x['total_exp']); out.setdefault(r,m)
        for q in range(6):
            for i in range(5):
                if (q,i) not in tt and r>=GATE[i] and cls[q]>=NEED[i]: tt[q,i]=m
    return out,tt,m
R=[run() for _ in range(30)]; av=lambda f:sum(map(f,R))/len(R); print('TOTAL EXP to rank 40:',ranks[-1]['total_exp'])
for r in(2,6,10,11,16,18,20,21,26,27,31,36,40): m=av(lambda q:min(v for k,v in q[0].items() if k>=r)); print(f'SIM rank {r:2} {ranks[r-1]["name"]:15} after {m:6.0f} matches, {m*10/60:5.1f} h at 10 min each')
print('SIM first title after',round(av(lambda q:min(q[1].values()))),'matches; first weapon',round(av(lambda q:q[1][0,1])),'; first beret',round(av(lambda q:q[1][0,4])),'; all 30 titles',round(av(lambda q:max(q[1].values()))))
ok('all titles can be finished',all(len(q[1])==30 for q in R))
