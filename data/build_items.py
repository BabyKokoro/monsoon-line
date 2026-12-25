"""Weapons, gear and prices for Monsoon Line. Writes items.json and tests the economy. Run: python3 build_items.py"""
import json,pathlib,random
H=pathlib.Path(__file__).parent
# id,name,class,slot,tier,source,release,price, dmg,head,rpm,mag,reload, up,side,climb_shots, ads,hip,move,bloom,recover, near,far,min, pellets,speed
F='id name class slot tier source release price damage head rpm magazine reload recoil_up recoil_side settle_shots spread_ads spread_hip spread_move bloom recovery range_near range_far damage_far pellets move_speed'.split()
S=[
('ironhorn','Ironhorn','Rifle','Main',1,'start','R1',0,       27,2.4,600,25,2.6, .62,.26, 9, .10,1.7,2.2,.075,6.0, 18,50,.72,1,.92),
('razorbill','Razorbill','Rifle','Main',2,'shop','R2',6000,   29,2.4,620,30,2.5, .60,.25, 9, .10,1.7,2.2,.072,6.2, 20,52,.74,1,.92),
('gannet','Gannet','Rifle','Main',2,'title','R2',0,           31,2.4,560,30,2.6, .58,.22, 8, .08,1.8,2.3,.070,6.4, 22,55,.76,1,.91),
('skua','Skua','Rifle','Main',3,'shop','R3',18000,            31,2.5,660,30,2.4, .66,.28, 9, .09,1.7,2.1,.074,6.4, 21,54,.76,1,.92),
('albacore','Albacore','Rifle','Main',4,'title','R3',0,       36,2.5,560,25,2.8, .82,.30, 7, .08,1.9,2.4,.085,6.0, 25,58,.80,1,.89),
('thresher','Thresher','Rifle','Main',4,'shop','R3',45000,    33,2.5,680,35,2.4, .66,.27,10, .08,1.6,2.0,.070,6.6, 23,56,.78,1,.92),
('swiftlet','Swiftlet','SMG','Main',1,'shop','R1',1500,       21,2.0,780,30,2.2, .42,.30, 8, .22,1.3,1.1,.060,7.5, 9,30,.52,1,1.0),
('plover','Plover','SMG','Main',2,'shop','R2',5500,           22,2.0,820,32,2.1, .42,.30, 8, .21,1.3,1.0,.058,7.6, 10,31,.54,1,1.0),
('sandpiper','Sandpiper','SMG','Main',2,'title','R2',0,       24,2.0,740,30,2.1, .40,.26, 8, .20,1.2,1.0,.056,7.8, 11,32,.56,1,1.0),
('moray','Moray','SMG','Main',3,'shop','R3',16000,            24,2.1,860,36,2.1, .45,.32, 9, .20,1.2, .95,.058,7.8, 11,33,.56,1,1.0),
('needlefish','Needlefish','SMG','Main',4,'title','R3',0,     25,2.1,920,40,2.0, .46,.33,10, .19,1.2, .90,.056,8.0, 12,34,.58,1,1.01),
('bulkhead','Bulkhead','Shotgun','Main',1,'shop','R2',1800,   12,1.4, 68, 6,3.4,3.4,.70, 3,1.90,2.6, .8,.30,3.2, 6,20,.25,9,.95),
('capstan','Capstan','Shotgun','Main',2,'title','R2',0,       13,1.4, 74, 6,3.2,3.3,.70, 3,1.80,2.5, .8,.30,3.3, 7,21,.27,9,.95),
('gangway','Gangway','Shotgun','Main',3,'shop','R3',17000,    12,1.4,130, 7,3.1,3.0,.80, 3,1.90,2.6, .8,.35,3.4, 7,21,.27,9,.95),
('groundswell','Groundswell','Shotgun','Main',4,'title','R3',0,13,1.4,150,8,3.0,2.9,.80, 3,1.80,2.5, .7,.35,3.6, 8,22,.30,9,.95),
('heron','Heron','Sniper','Main',1,'shop','R1',2000,          88,2.5, 42, 5,3.6,3.2,.35, 2, .02,5.5,4.0,.40,2.6, 60,90,.95,1,.85),
('kittiwake','Kittiwake','Marksman rifle','Main',2,'title','R2',0, 52,2.4,200,12,2.9,1.5,.35,5, .04,4.0,3.4,.22,4.2, 45,80,.90,1,.88),
('frigatebird','Frigatebird','Sniper','Main',3,'shop','R3',19000,  96,2.5, 48, 6,3.3,3.1,.32,2, .02,5.3,3.8,.38,2.8, 60,90,.95,1,.86),
('leviathan','Leviathan','Sniper','Main',4,'title','R3',0,   115,2.5, 38, 5,3.6,3.8,.35, 2, .015,5.8,4.4,.40,2.5, 60,90,.98,1,.82),
('tern','Tern','Pistol','Second',1,'start','R1',0,            25,2.2,300,12,1.8, .95,.28, 6, .20,1.4,1.3,.120,6.5, 10,32,.60,1,1.02),
('petrel','Petrel','Pistol','Second',2,'shop','R2',3000,      28,2.2,310,15,1.7, .92,.27, 6, .18,1.3,1.2,.115,6.6, 12,34,.62,1,1.02),
('dunlin','Dunlin','Machine pistol','Second',3,'shop','R3',9000, 19,1.9,860,20,1.9, .60,.42,8, .32,1.6,1.2,.085,7.0, 8,24,.50,1,1.01),
('pelican','Pelican','Revolver','Second',3,'title','R3',0,    54,2.2,120, 6,2.8,2.6,.40, 4, .14,1.9,1.8,.280,4.0, 16,40,.70,1,.99)]
weapons=[dict(zip(F,s)) for s in S]
O=[('kelp_knife','Kelp knife','Knife','Melee',1,'start','R1',0,dict(damage=50,from_behind=130,reach=1.6)),('barb','Barb','Knife','Melee',2,'title','R2',0,dict(damage=55,from_behind=140,reach=1.7)),('fluke','Fluke','Knife','Melee',3,'shop','R3',8000,dict(damage=65,from_behind=150,reach=1.7)),
('squall','Squall','Grenade','Utility',1,'start','R1',0,dict(damage=95,radius=5.0,fuse=2.8)),('deluge','Deluge','Grenade','Utility',3,'shop','R3',7000,dict(damage=110,radius=5.8,fuse=2.6)),('fogbank','Fogbank','Smoke','Utility',1,'shop','R2',700,dict(radius=5.0,seconds=14)),('whiteout','Whiteout','Flashbang','Utility',2,'title','R2',0,dict(radius=9.0,seconds=2.4)),('cinder','Cinder','Incendiary','Utility',3,'title','R3',0,dict(damage_per_second=22,radius=3.2,seconds=7)),('c4','C4','Mission charge','Mission',1,'mode','Bomb',0,dict(fuse=45))]
for i,n,c,s,t,src,rel,pr,x in O: weapons.append(dict(id=i,name=n,**{'class':c},slot=s,tier=t,source=src,release=rel,price=pr,**x))
gear=[dict(zip(('id','name','slot','rank','price','effect','release'),g)) for g in[
('dock_vest','Dock vest','Body',6,3500,'Body damage -4%','R2'),('harbor_plate','Harbor plate','Body',16,12000,'Body damage -8%, movement -1%','R3'),('storm_plate','Storm plate','Body',28,30000,'Body damage -12%, movement -3%','R3'),
('brim_liner','Brim liner','Head',10,5000,'Headshot damage -6%','R3'),('gale_liner','Gale liner','Head',24,20000,'Headshot damage -12%','R3'),
('ammo_pouch','Ammo pouch','Pouch',4,2000,'One spare magazine','R2'),('dressing','Field dressing','Pouch',8,4000,'Restore 25 health once per life','R3'),
('angled_grip','Angled grip','Attachment',12,6000,'Vertical recoil -8%, aim speed -3%','R3'),('muzzle_brake','Muzzle brake','Attachment',14,6500,'Sideways recoil -10%, louder shots','R3'),('long_barrel','Long barrel','Attachment',18,8000,'Range +10%, weapon swap -5%','R3'),
('paint','Weapon paint','Look',1,900,'Appearance only','R2'),('outfit','Character outfit','Look',11,10000,'Appearance only','R3')]]
RANK={1:1,2:6,3:16,4:28}
POINTS=dict(finish=60,elimination=3,assist=1,win=40,rank_up_per_tier=200,skill_multiplier=dict(easy=.8,normal=1.0,hard=1.25),clan_war_multiplier=1.5)
data=dict(version='0.1',currency='Points',health=100,points=POINTS,shop_rank_by_tier=RANK,weapons=weapons,gear=gear)
(H/'items.json').write_text(json.dumps(data,indent=1))
if __name__=='__main__':
    def ok(n,c): print(('PASS ' if c else 'FAIL ')+n); assert c,n
    allp=[w['price'] for w in weapons if w['source']=='shop']+[g['price'] for g in gear]; g={w['id']:w for w in weapons}
    ok('unique item ids',len({x['id'] for x in weapons+gear})==len(weapons+gear)); ok('shop items cost Points, others are free',all((w['price']>0)==(w['source']=='shop') for w in weapons))
    ok('start kit fills every slot',{w['slot'] for w in weapons if w['source']=='start'}=={'Main','Second','Melee','Utility'})
    def ttk(w): 
        n=-(-100//(w['damage']*w['pellets'])); return (n-1)*60/w['rpm']
    dps=lambda w:w['damage']*w['pellets']*w['rpm']/60
    for c in('Rifle','SMG','Shotgun','Sniper'):
        x=sorted([w for w in weapons if w['class']==c],key=lambda w:w['tier']); ok(f'{c}: top tier has 10 to 145% more damage per second than basic',1.10*dps(x[0])<=dps(x[-1])<=2.45*dps(x[0]))
    r=[w for w in weapons if w['class']=='Rifle']; ok('basic rifle needs 4 body shots, best rifles 3 or 4',ttk(r[0])==.3 and min(map(ttk,r))>=.2)
    ok('prices rise with tier inside each class',all(a['price']<b['price'] for a in weapons for b in weapons if a['source']==b['source']=='shop' and a['class']==b['class'] and a['tier']<b['tier']))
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
                for key,cond in(('Swiftlet',pts>=1500),('first tier 2 rifle',pts>=1500+6000 and rk>=6),('first tier 3 rifle',pts>=1500+6000+18000 and rk>=16),('first tier 4 rifle',pts>=1500+6000+18000+45000 and rk>=28)):
                    if cond and key not in log: log[key]=m
            log['income by the top rank']=pts; return log
        L=[life() for _ in range(20)]
        for k in L[0]: v=sum(x[k] for x in L)/20; print(f'SIM {k}: '+(f'{v:.0f} matches, {v/6:.0f} h' if 'income' not in k else f'{v:.0f} Points'))
        inc=sum(x['income by the top rank'] for x in L)/20; ok('one career can afford most, not all, of the shop',.7<inc/sum(allp)<1.6)
