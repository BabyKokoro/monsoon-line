"""Weapons, gear and prices for Monsoon Line. Writes items.json and tests the economy. Run: python3 build_items.py"""
import json,math,pathlib,random
H=pathlib.Path(__file__).parent
# Shared base per weapon type. Angles are degrees. Recoil and hip spread were lowered on 25 Dec 2026 after the owner's range test:
# standing still with the crosshair on the target must hit, with or without aiming.
B={
'Rifle':dict(damage=27,head=2.4,rpm=600,magazine=30,reload=2.6,recoil_up=.24,recoil_side=.09,settle_shots=9,spread_ads=.08,spread_hip=.24,spread_move=1.25,bloom=.022,recovery=7.5,range_near=18,range_far=50,damage_far=.72,pellets=1,move_speed=.92),
'SMG':dict(damage=21,head=2.0,rpm=780,magazine=30,reload=2.2,recoil_up=.19,recoil_side=.10,settle_shots=8,spread_ads=.18,spread_hip=.36,spread_move=.55,bloom=.024,recovery=8.5,range_near=9,range_far=30,damage_far=.52,pellets=1,move_speed=1.0),
'Shotgun':dict(damage=15,head=1.4,rpm=68,magazine=6,reload=3.4,recoil_up=2.2,recoil_side=.45,settle_shots=3,spread_ads=2.2,spread_hip=2.7,spread_move=.5,bloom=.18,recovery=4.0,range_near=10,range_far=26,damage_far=.25,pellets=9,move_speed=.95),
'Sniper':dict(damage=88,head=2.5,rpm=42,magazine=5,reload=3.6,recoil_up=2.2,recoil_side=.25,settle_shots=2,spread_ads=.02,spread_hip=3.4,spread_move=3.2,bloom=.25,recovery=3.2,range_near=60,range_far=90,damage_far=.95,pellets=1,move_speed=.85,pierce=.70,pierce_most=2),
'Marksman rifle':dict(damage=50,head=2.4,rpm=190,magazine=12,reload=2.9,recoil_up=.95,recoil_side=.22,settle_shots=5,spread_ads=.03,spread_hip=1.1,spread_move=2.2,bloom=.10,recovery=5.0,range_near=45,range_far=80,damage_far=.90,pellets=1,move_speed=.88),
'LMG':dict(damage=28,head=2.2,rpm=640,magazine=75,reload=5.2,recoil_up=.27,recoil_side=.12,settle_shots=12,spread_ads=.12,spread_hip=.55,spread_move=2.0,bloom=.016,recovery=5.5,range_near=20,range_far=52,damage_far=.74,pellets=1,move_speed=.80),
'Pistol':dict(damage=25,head=2.2,rpm=300,magazine=12,reload=1.8,recoil_up=.52,recoil_side=.14,settle_shots=6,spread_ads=.14,spread_hip=.30,spread_move=.8,bloom=.05,recovery=7.5,range_near=10,range_far=32,damage_far=.60,pellets=1,move_speed=1.02),
'Machine pistol':dict(damage=19,head=1.9,rpm=860,magazine=20,reload=1.9,recoil_up=.32,recoil_side=.20,settle_shots=8,spread_ads=.28,spread_hip=.50,spread_move=.7,bloom=.035,recovery=7.8,range_near=8,range_far=24,damage_far=.50,pellets=1,move_speed=1.01),
'Revolver':dict(damage=54,head=2.2,rpm=120,magazine=6,reload=2.8,recoil_up=1.6,recoil_side=.25,settle_shots=4,spread_ads=.10,spread_hip=.38,spread_move=1.2,bloom=.14,recovery=4.8,range_near=16,range_far=40,damage_far=.70,pellets=1,move_speed=.99)}
# id, name, type, tier, source, price, note, what differs from the base (x_ = multiplied)
S=[
('ironhorn','AKM','Rifle',1,'start',0,'Balanced starter',{}),
('barnacle','Galil','Rifle',2,'shop',2800,'Large magazine, slow reload',dict(magazine=40,reload=3.3,move_speed=.90)),
('cormorant','FN FAL','Rifle',2,'shop',4200,'Slow and hard-hitting',dict(damage=34,rpm=480,magazine=20,x_recoil_up=1.3)),
('razorbill','M4A1','Rifle',2,'shop',5200,'Improved all-rounder',dict(damage=29,rpm=620,magazine=30,reload=2.5)),
('gannet','SG 550','Rifle',2,'title',0,'Steady at range',dict(damage=31,rpm=560,magazine=30,x_recoil_up=.9,range_near=22,range_far=55)),
('tradewind','AUG A3','Rifle',3,'shop',14000,'Very low recoil',dict(damage=29,rpm=640,magazine=30,x_recoil_up=.68,x_recoil_side=.6)),
('fathom','SCAR-H','Rifle',3,'shop',16500,'Longest reach',dict(damage=33,rpm=540,magazine=25,spread_ads=.05,range_near=28,range_far=62,damage_far=.84)),
('skua','HK416','Rifle',3,'shop',18000,'Fast and strong',dict(damage=31,rpm=660,magazine=30,reload=2.4,x_recoil_up=1.05)),
('albacore','AK-103','Rifle',4,'title',0,'Three shots to the body',dict(damage=36,rpm=560,magazine=25,reload=2.8,x_recoil_up=1.3,x_recoil_side=1.15,range_near=25,range_far=58,damage_far=.80,move_speed=.89)),
('typhoon','FAMAS','Rifle',4,'shop',40000,'Highest fire rate',dict(damage=29,rpm=780,magazine=35,x_recoil_up=1.12,x_recoil_side=1.2)),
('thresher','ACR','Rifle',4,'shop',45000,'Best all-rounder',dict(damage=33,rpm=680,magazine=35,reload=2.4,range_near=23,range_far=56)),
('swiftlet','MP5','SMG',1,'start',0,'Accurate on the move',{}),
('minnow','MP9','SMG',2,'shop',2600,'Lightest, fastest feet',dict(rpm=840,magazine=25,reload=1.8,move_speed=1.05)),
('cuttle','P90','SMG',2,'shop',3900,'Fifty rounds',dict(magazine=50,reload=2.9,move_speed=.97)),
('plover','MP7','SMG',2,'shop',4800,'Improved all-rounder',dict(damage=22,rpm=820,magazine=32,reload=2.1)),
('sandpiper','MPX','SMG',2,'title',0,'Calm and precise',dict(damage=24,rpm=740,x_recoil_up=.9,x_recoil_side=.8,spread_ads=.15)),
('wahoo','UMP45','SMG',3,'shop',13500,'Heavy rounds',dict(damage=28,rpm=640,magazine=28,x_recoil_up=1.25,range_near=13)),
('moray','Vector','SMG',3,'shop',16000,'Fast and strong',dict(damage=24,rpm=860,magazine=36,reload=2.1)),
('lantern','MP5SD','SMG',4,'shop',38000,'Quiet shots',dict(damage=26,rpm=840,magazine=36,reload=2.0,x_recoil_up=.85)),
('needlefish','Scorpion EVO','SMG',4,'title',0,'Highest fire rate',dict(damage=25,rpm=920,magazine=40,reload=2.0,move_speed=1.01)),
('bulkhead','Remington 870','Shotgun',1,'start',0,'Pump action',{}),
('keel','Coach Gun','Shotgun',2,'shop',3200,'Two barrels, long reload',dict(damage=17,rpm=170,magazine=2,reload=2.6,x_recoil_up=1.2)),
('bollard','Mossberg 590','Shotgun',2,'shop',4600,'Tighter pattern',dict(damage=15,rpm=74,spread_ads=1.8,spread_hip=2.2,range_near=11,range_far=29)),
('capstan','Ithaca 37','Shotgun',2,'title',0,'Stronger pump action',dict(damage=16,rpm=74,reload=3.2,range_near=11)),
('gangway','Benelli M4','Shotgun',3,'shop',17000,'Semi-automatic',dict(rpm=130,magazine=7,reload=3.1)),
('landfall','Saiga-12','Shotgun',4,'shop',37000,'Ten-shell magazine',dict(rpm=145,magazine=10,reload=3.4)),
('groundswell','SPAS-12','Shotgun',4,'title',0,'Best semi-automatic',dict(damage=16,rpm=150,magazine=8,reload=3.0,range_near=11,range_far=28)),
('heron','Remington 700','Sniper',1,'start',0,'Bolt action',{}),
('lighthouse','SV-98','Sniper',2,'shop',5600,'Quicker bolt',dict(damage=90,rpm=50,reload=3.3)),
('frigatebird','SSG 3000','Sniper',3,'shop',19000,'Light and quick',dict(damage=94,rpm=52,magazine=6,reload=3.2,move_speed=.90)),
('albatross','AX308','Sniper',4,'shop',44000,'Ten rounds, least recoil',dict(damage=98,rpm=56,magazine=10,x_recoil_up=.8,pierce=1.,pierce_most=9)),
('leviathan','CheyTac M200','Sniper',4,'title',0,'One shot to the body',dict(damage=115,rpm=46,x_recoil_up=1.25,move_speed=.82,pierce=1.,pierce_most=9)),
('sextant','SVD','Marksman rifle',2,'shop',5400,'Semi-automatic',{}),
('kittiwake','M14 EBR','Marksman rifle',2,'title',0,'Two shots to the body',dict(damage=52,rpm=200)),
('plumbline','SR-25','Marksman rifle',3,'shop',17500,'Low recoil, bigger magazine',dict(damage=52,rpm=220,magazine=18,x_recoil_up=.8)),
('ballast','RPK','LMG',2,'shop',6000,'Seventy-five rounds',{}),
('capsize','M249','LMG',3,'shop',20000,'Hundred rounds, heavy',dict(damage=31,rpm=680,magazine=100,reload=5.8,move_speed=.78)),
('tern','Glock 17','Pistol',1,'start',0,'Reliable sidearm',{}),
('knot','Five-seveN','Pistol',2,'shop',2500,'Quick trigger',dict(damage=22,rpm=380,magazine=16)),
('petrel','P226','Pistol',2,'shop',3000,'Improved sidearm',dict(damage=28,rpm=310,magazine=15,reload=1.7)),
('curlew','Desert Eagle','Pistol',3,'shop',8500,'Heavy pistol',dict(damage=38,rpm=240,magazine=9,x_recoil_up=1.4)),
('dunlin','Micro Uzi','Machine pistol',3,'shop',9000,'Automatic sidearm',{}),
('turnstone','vz. 61 Skorpion','Machine pistol',4,'shop',22000,'Automatic, bigger magazine',dict(damage=21,rpm=900,magazine=28)),
('pelican','Colt Python','Revolver',3,'title',0,'Two shots to the body',{})]
# Spare rounds carried besides the full magazine, counted in magazines. The knocked-off helmet: chance that it stops one hit to the head.
SPARE={'Rifle':3,'SMG':3,'Shotgun':4,'Sniper':5,'Marksman rifle':4,'LMG':2,'Pistol':2,'Machine pistol':3,'Revolver':4}
HELMET={'Rifle':.35,'SMG':.50,'Shotgun':.60,'Sniper':0.,'Marksman rifle':.10,'LMG':.35,'Pistol':.50,'Machine pistol':.60,'Revolver':.20}
def rating(w):
    """What the player sees, 0 to 100. Worked out from the real numbers, so the card can never disagree with the weapon."""
    sc=lambda v,a,b:int(round(max(1,min(100,1+99*(v-a)/(b-a)))))
    shot=w['damage']*w['pellets']; steady=w['spread_ads'] if w['class'] in('Sniper','Marksman rifle') else (w['spread_ads']+w['spread_hip'])/2
    return dict(damage=sc(shot**.5,1.5,10.8),accuracy=sc(-math.log(steady+.03),-1.45,3.1),fire_rate=sc(w['rpm']**.5,5.5,30.5),range=sc(math.log(w['range_near']+w['range_far']*w['damage_far']),1.9,5.05),control=sc(-math.log(w['recoil_up']+w['recoil_side']),-1.15,1.75),mobility=sc(w['move_speed'],.74,1.06))
def rating_other(w):
    sc=lambda v,b:int(round(max(1,min(100,100*v/b)))); c=w['class']
    if c in('Knife','Hatchet'): return dict(damage=sc(w['damage'],50),from_behind=sc(w['from_behind'],75),stab=sc(w['stab'],110),stab_behind=sc(w['stab_behind'],150),reach=sc(w['reach'],2.0))
    r={}
    if 'damage' in w: r['damage']=sc(w['damage'],165)
    if 'damage_per_second' in w: r['damage']=sc(w['damage_per_second'],40)
    if 'radius' in w: r['area']=sc(w['radius'],12)
    if 'seconds' in w: r['duration']=sc(w['seconds'],16)
    return r
SECOND={'Pistol','Machine pistol','Revolver'}; REL={1:'R1',2:'R2',3:'R3',4:'R3'}
weapons=[]
for i,n,c,t,src,pr,note,ch in S:
    v=dict(B[c]); 
    for k,x in ch.items(): 
        if k.startswith('x_'): v[k[2:]]=round(v[k[2:]]*x,4)
        else: v[k]=x
    weapons.append(dict(id=i,name=n,**{'class':c},slot='Second' if c in SECOND else 'Main',tier=t,source=src,release=REL[t],price=pr,note=note,**v)); w=weapons[-1]; w['reserve']=w['magazine']*SPARE[c]; w['helmet_stops']=HELMET[c]; w['rating']=rating(w)
O=[
('kelp_knife','KA-BAR','Knife','Melee',1,'start',0,'Standard blade',dict(damage=25,from_behind=40,stab=75,stab_behind=100,reach=1.6)),
('oyster','Karambit','Knife','Melee',2,'shop',2500,'Short and quick',dict(damage=22,from_behind=36,stab=66,stab_behind=90,reach=1.4)),
('gaff','Kukri','Knife','Melee',2,'shop',3600,'Hooked, longer reach',dict(damage=25,from_behind=40,stab=75,stab_behind=100,reach=1.9)),
('barb','M9 bayonet','Knife','Melee',2,'title',0,'Sharper blade',dict(damage=28,from_behind=44,stab=80,stab_behind=110,reach=1.7)),
('fluke','Bowie knife','Knife','Melee',3,'shop',8000,'Heavy blade',dict(damage=32,from_behind=50,stab=88,stab_behind=125,reach=1.7)),
('cleat','Tomahawk','Hatchet','Melee',3,'shop',9500,'Slow, one strong hit',dict(damage=40,from_behind=60,stab=95,stab_behind=140,reach=1.7)),
('squall','M67','Grenade','Utility',1,'start',0,'Standard grenade',dict(damage=140,radius=5.0,fuse=1.8)),
('fogbank','M18 smoke','Smoke','Utility',1,'start',0,'Standard smoke',dict(radius=5.0,seconds=14)),
('skipper','V40 Mini','Grenade','Utility',2,'shop',2600,'Small, bounces far',dict(damage=105,radius=4.0,fuse=1.5)),
('sea_fret','AN-M8 smoke','Smoke','Utility',2,'shop',3400,'Wide smoke, fades sooner',dict(radius=7.0,seconds=10)),
('parrot','Decoy grenade','Decoy','Utility',2,'shop',3000,'Imitates gunfire and footsteps',dict(seconds=12)),
('whiteout','M84 flash','Flashbang','Utility',2,'title',0,'Blinds for a moment',dict(radius=9.0,seconds=2.4)),
('daybreak','Zarya-2 flash','Flashbang','Utility',3,'shop',7500,'Shorter blind, wide burst',dict(radius=12.0,seconds=1.8)),
('deluge','F-1','Grenade','Utility',3,'shop',8000,'Larger blast',dict(damage=165,radius=5.8,fuse=1.7)),
('cinder','AN-M14 incendiary','Incendiary','Utility',3,'title',0,'Burns an area',dict(damage_per_second=22,radius=3.2,seconds=7)),
('c4','C4','Mission charge','Mission',1,'mode',0,'Training and Bomb mode',dict(fuse=45,plant=3.2))]
# Left button cuts, right button stabs. Each has its own damage from the front and from behind; after a stab the arm rests.
for o in O:
    if o[2] in('Knife','Hatchet'): o[8].update(stab_delay=1.0)
for i,n,c,s,t,src,pr,note,x in O: weapons.append(dict(id=i,name=n,**{'class':c},slot=s,tier=t,source=src,release='Bomb' if i=='c4' else REL[t],price=pr,note=note,**x)); weapons[-1].update({} if i=='c4' else dict(rating=rating_other(weapons[-1])))
gear=[dict(zip(('id','name','slot','rank','price','effect','release'),g)) for g in[
('dock_vest','Dock vest','Body',6,3500,'Body damage -4%','R2'),('harbor_plate','Harbor plate','Body',16,12000,'Body damage -8%, movement -1%','R3'),('storm_plate','Storm plate','Body',28,30000,'Body damage -12%, movement -3%','R3'),
('brim_liner','Brim liner','Head',10,5000,'Headshot damage -6%','R3'),('gale_liner','Gale liner','Head',24,20000,'Headshot damage -12%','R3'),
('ammo_pouch','Ammo pouch','Pouch',4,2000,'One spare magazine','R2'),('dressing','Field dressing','Pouch',8,4000,'Restore 25 health once per life','R3'),
('angled_grip','Angled grip','Attachment',12,6000,'Vertical recoil -8%, aim speed -3%','R3'),('muzzle_brake','Muzzle brake','Attachment',14,6500,'Sideways recoil -10%, louder shots','R3'),('long_barrel','Long barrel','Attachment',18,8000,'Range +10%, weapon swap -5%','R3'),
('paint','Weapon paint','Look',1,900,'Appearance only','R2'),('outfit','Character outfit','Look',11,10000,'Appearance only','R3')]]
RANK={1:1,2:6,3:16,4:28}
POINTS=dict(finish=60,elimination=3,assist=1,win=40,rank_up_per_tier=200,skill_multiplier=dict(easy=.8,normal=1.0,hard=1.25),clan_war_multiplier=1.5)
# How fast everybody moves, player and bots alike, in metres per second. The weapon in the hands multiplies it (move_speed).
# Steps above loud_from are heard from far away. It lies below the slowest run to the side (M249: 4.8 x .78 x .9 = 3.37) and above the fastest run while aiming (4.8 x .62 x 1.05 = 3.12).
MOVE=dict(run=4.8,walk=2.4,crouch=2.0,sideways=.90,aiming=.62,loud_from=3.25)
# How good bots are. reaction: seconds until they know whom they see. control: share of the recoil they hold down. error: degrees the aim
# wanders. turn: how quickly the aim follows. pause: seconds between bursts. throw: degrees a throw may miss by. Never their health or damage.
# head: how many fights he begins with his sights on the head, without a shotgun. craft: 0 to 1, how often he does what people do who have played
# this for years: a new corner for every look, a shoulder to draw a shot, a jump back into cover, one enemy at a time, no side left open.
# hunch: the chance to feel somebody right behind, once for each time he comes near.
# wits: 0 to about 1, how often they do the clever thing: stop to shoot, go round, rush whoever reloads, remember where somebody likes to be.
BOTS=dict(easy=dict(reaction=.42,control=.25,error=2.3,turn=8.,pause=.62,throw=6.,wits=.15,hunch=.05,head=.12,craft=.0),normal=dict(reaction=.30,control=.50,error=1.20,turn=12.,pause=.32,throw=3.5,wits=.60,hunch=.08,head=.20,craft=.10),
  hard=dict(reaction=.22,control=.75,error=.75,turn=14.5,pause=.21,throw=1.8,wits=.82,hunch=.12,head=.29,craft=.35),expert=dict(reaction=.18,control=.87,error=.56,turn=16.,pause=.17,throw=1.2,wits=.94,hunch=.16,head=.34,craft=.60),
  legend=dict(reaction=.155,control=.94,error=.42,turn=17.5,pause=.145,throw=.7,wits=1.,hunch=.20,head=.40,craft=.80),unreal=dict(reaction=.145,control=.97,error=.25,turn=21.,pause=.09,throw=.5,wits=1.03,hunch=.22,head=.66,craft=1.))
# What kinds of people bots are. near: metres they like to fight at. care: how soon they look for cover. patience: how long they wait for someone.
# throws: how gladly they throw. quiet: how often they walk softly.
# likes: the gun they would rather have, and pick up when nobody is near.
TEMPERS=dict(rusher=dict(near=6,care=.25,patience=.2,throws=.35,quiet=.1,likes='bulkhead'),flanker=dict(near=10,care=.5,patience=.4,throws=.4,quiet=.5,likes='swiftlet'),anchor=dict(near=16,care=.65,patience=.9,throws=.4,quiet=.35,likes='ironhorn'),support=dict(near=12,care=.5,patience=.5,throws=.8,quiet=.25,likes='ironhorn'),
  marksman=dict(near=26,care=.7,patience=1.,throws=.15,quiet=.45,likes='heron'))
# respawn: seconds between going down and the next life. safe: seconds after it in which nobody can be hurt, also when they shoot.
# throw, lob: metres per second of a throw with the left and with the right button, for player and bots alike.
# How far everybody is noticed, the player and bots alike. Metres; a wall in between leaves hear_walled of it. How wide they see is the picture of the camera: Weapons.width_of_view().
RULES=dict(respawn=5.,safe=1.5,throw=16.,lob=7.,hear_run=25.,hear_quiet=3.5,hear_reload=14.,hear_hands=12.,hear_shot=200.,hear_walled=.6,view_reach=130.)
HAND_SPEED={'Knife':1.06,'Hatchet':1.03,'Grenade':1.02,'Smoke':1.02,'Decoy':1.02,'Flashbang':1.02,'Incendiary':1.02,'Mission charge':.95}
for w in weapons: w.setdefault('move_speed',HAND_SPEED.get(w['class'],1.))
data=dict(version='0.2',currency='Points',health=100,move=MOVE,bots=BOTS,tempers=TEMPERS,rules=RULES,helmet=dict(damage_share=.5),points=POINTS,shop_rank_by_tier=RANK,weapons=weapons,gear=gear)
(H/'items.json').write_text(json.dumps(data,indent=1))
if __name__=='__main__':
    def ok(n,c): print(('PASS ' if c else 'FAIL ')+n); assert c,n
    allp=[w['price'] for w in weapons if w['source']=='shop']+[g['price'] for g in gear]; g={w['id']:w for w in weapons}
    ok('unique item ids',len({x['id'] for x in weapons+gear})==len(weapons+gear)); ok('shop items cost Points, others are free',all((w['price']>0)==(w['source']=='shop') for w in weapons))
    ok('every basic weapon is owned from the start, and nothing else is',all((w['tier']==1)==(w['source']=='start') for w in weapons if w['id']!='c4')); ok('start kit fills every slot',{w['slot'] for w in weapons if w['source']=='start'}=={'Main','Second','Melee','Utility'}); shop=[w for w in weapons if w['source']=='shop']; ok(f'shop has at least 35 weapons ({len(shop)})',len(shop)>=35)
    def ttk(w): 
        n=-(-100//(w['damage']*w['pellets'])); return (n-1)*60/w['rpm']
    dps=lambda w:w['damage']*w['pellets']*w['rpm']/60
    for c in('Rifle','SMG','Shotgun','Sniper'):
        x=sorted([w for w in weapons if w['class']==c],key=lambda w:w['tier']); ok(f'{c}: top tier has 10 to 145% more damage per second than basic',1.10*dps(x[0])<=dps(x[-1])<=2.45*dps(x[0]))
    r=[w for w in weapons if w['class']=='Rifle']; ok('basic rifle needs 4 body shots, best rifles 3 or 4',ttk(r[0])==.3 and min(map(ttk,r))>=.2)
    ok('within a type, higher tiers cost more',all(a['price']<b['price'] for a in shop for b in shop if a['class']==b['class'] and a['tier']<b['tier'])); ok('no two weapons of a type have the same numbers',len({tuple(v for k,v in w.items() if k not in('id','name','note','price','source','rating')) for w in weapons})==len(weapons))
    start={w['id']:(w['magazine'],w['reserve']) for w in weapons if w['source']=='start' and 'magazine' in w}; ok(f'OWNER RULE starting ammunition {start}',start==dict(ironhorn=(30,90),swiftlet=(30,90),bulkhead=(6,24),heron=(5,25),tern=(12,24)))
    sn={w['id']:(w['pierce'],w['pierce_most']) for w in weapons if w['class']=='Sniper'}; ok(f'OWNER RULE sniper rounds go through people {sn}',sn['heron']==(.70,2) and any(v[0]==1. and v[1]>2 for v in sn.values()))
    ok(f"OWNER RULE everybody runs {MOVE['run']}, walks {MOVE['walk']} and crouches {MOVE['crouch']} m/s, {MOVE['sideways']:.0%} of it to the side",(MOVE['run'],MOVE['walk'],MOVE['crouch'],MOVE['sideways'])==(4.8,2.4,2.0,.90)); ms=[w['move_speed'] for w in weapons if 'rpm' in w]
    ok('OWNER RULE bots react after 420, 300 and 220 ms and hold down 25, 50 and 75 percent of the recoil',[(BOTS[k]['reaction'],BOTS[k]['control']) for k in ('easy','normal','hard')]==[(.42,.25),(.30,.50),(.22,.75)])
    ok('OWNER RULE nobody can be hurt in the first second and a half of a life',RULES['safe']==1.5)
    b=[BOTS[k] for k in ('easy','normal','hard','expert','legend','unreal')]; ok('every level of bots is better than the one before',all(x['reaction']>y['reaction'] and x['control']<y['control'] and x['error']>y['error'] and x['wits']<y['wits'] and x['pause']>y['pause'] and x['head']<y['head'] and x['craft']<y['craft'] for x,y in zip(b,b[1:])))
    ok('OWNER RULE Unreal goes for the head in two fights of three, its aim wanders a quarter of a degree, and nobody reacts quicker than 140 ms',abs(BOTS['unreal']['head']-2/3)<.04 and BOTS['unreal']['error']==.25 and min(x['reaction'] for x in BOTS.values())>=.14)
    ok('a run is always heard and a walk or a run while aiming never is',MOVE['run']*min(ms)*MOVE['sideways']>MOVE['loud_from']>max(MOVE['run']*max(ms)*MOVE['aiming'],MOVE['walk']*1.06))
    guns=[w for w in weapons if 'rpm' in w]; ok('every rating is between 1 and 100',all(1<=v<=100 for w in weapons for v in w.get('rating',{}).values()))
    best=lambda k:max(guns,key=lambda w:w['rating'][k])['class']; ok('ratings match what each type is for',best('accuracy')=='Sniper' and best('range')=='Sniper' and best('fire_rate') in('SMG','Machine pistol') and min(guns,key=lambda w:w['rating']['range'])['class']=='Shotgun')
    for w in guns:
        if w['source']=='start': print('INFO',w['name'],w['rating'])
    prog=json.loads((H/'progression.json').read_text())['ranks'] if (H/'progression.json').exists() else None
    random.seed(2); print('INFO shop total',sum(allp),'Points')
    if prog:
        def life():
            m=pts=e=0;rk=1;log={}
            while rk<40:
                m+=1;k=max(0,round(random.gauss(12,4)));a=max(0,round(random.gauss(4,2)));w=random.random()<.5; e+=100+8*k+4*a+60*w; pts+=60+3*k+a+40*w
                n=sum(e>=x['total_exp'] for x in prog)
                for q in range(rk+1,n+1): pts+=200*prog[q-1]['tier']
                rk=n
                for key,cond in(('first shop weapon (cheapest)',pts>=2500 and rk>=6),('one tier 2 rifle',pts>=5200 and rk>=6),('plus one tier 3 rifle',pts>=5200+18000 and rk>=16),('plus one tier 4 rifle',pts>=5200+18000+45000 and rk>=28)):
                    if cond and key not in log: log[key]=m
            log['income by the top rank']=pts; return log
        L=[life() for _ in range(20)]
        for k in L[0]: v=sum(x[k] for x in L)/20; print(f'SIM {k}: '+(f'{v:.0f} matches, {v/6:.0f} h' if 'income' not in k else f'{v:.0f} Points'))
        inc=sum(x['income by the top rank'] for x in L)/20; ok(f'one career buys roughly half of the shop ({100*inc/sum(allp):.0f}%), so choices matter',.35<inc/sum(allp)<.75)
