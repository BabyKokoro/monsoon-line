import json,math,pathlib,re
exec(open(pathlib.Path(__file__).parent/'build.py').read().split("page('01_loading'")[0])
D=json.loads((U.parents[1]/'data/progression.json').read_text()); R=D['ranks']; T=D['titles']; WN={w['id']:w for w in json.loads((U.parents[1]/'data/items.json').read_text())['weapons']}
TC=['#8d9a98','#a98a5c','#c97a45','#d9a227','#4fa58f','#3f8fb5','#7d78c9','#e5e2d6']
def ico(t,c):  # one original emblem per tier, 48x48 box
    s=f'fill="none" stroke="{c}" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"'
    return ['<path %s d="M24 9C31 19 35 24 35 30a11 11 0 0 1-22 0C13 24 17 19 24 9Z"/>'%s,
     '<path %s d="M12 17c8-9 16 23 24 14M12 31c8 9 16-23 24-14"/>'%s,
     '<path %s d="M17 18h14l3 18H14ZM20 18v-5a4 4 0 0 1 8 0v5M24 24v6"/>'%s,
     '<path %s d="M24 15v24M16 21h16M11 28c1 8 6 11 13 11s12-3 13-11"/><circle %s cx="24" cy="11" r="3.6"/>'%(s,s),
     '<circle %s cx="24" cy="24" r="8"/><path %s d="M24 6v10M24 32v10M6 24h10M32 24h10M12 12l6 6M30 30l6 6M36 12l-6 6M18 30l-6 6"/>'%(s,s),
     '<path %s d="M24 7l5 12 12 5-12 5-5 12-5-12-12-5 12-5Z"/>'%s,
     '<path %s d="M19 40l2-20h6l2 20ZM19 20h10l-5-8ZM8 12l7 4M8 24l7-2M40 12l-7 4M40 24l-7-2"/>'%s,
     '<circle %s cx="24" cy="24" r="4.5"/><path %s d="M24 13c9-3 17 3 16 12M33.500 29.500c-2 9-11 13-19 8M14.500 29.500c-7-6-6-16 2-20"/>'%(s,s)][t]
def badge(rank,h=64):
    """pennant: tier emblem above, rain strokes for the step, waterline below"""
    r=R[rank-1]; c=TC[r['tier']-1]; n=r['step']; x0=30-(n*7-2)/2+1.5
    st=''.join(f'<path d="M{x0+i*7+2.6:.1f} 54l-2.600 11" stroke="#f4f1e8" stroke-width="3.2"/>' for i in range(n))
    return f'<svg viewBox="0 0 60 84" height="{h}" style="display:block;flex:none"><path d="M3 3h54v64L30 81 3 67Z" fill="#101d21" stroke="{c}" stroke-width="3"/><g transform="translate(6 3)">{ico(r["tier"]-1,c)}</g>{st}</svg>'
me=18; exp=R[me-1]['total_exp']+2150; nx=R[me]; need=nx['total_exp']-exp; pc=round(100*2150/R[me-1]['to_next'])
def nav2(on): return re.sub(r'Kestrel_07 · Deckhand II',f'Kestrel_07 · {R[me-1]["name"]}',nav(on))
f=lambda n:f'{n:,}'
tiers=[]
for t in range(8):
    a=R[t*5]; cur=R[me-1]['tier']==t+1; done=R[me-1]['tier']>t+1
    tiers.append(f'<div style="flex:1;opacity:{1 if cur or done else .62};padding:0 0 0 2px">{badge(me if cur else t*5+(5 if done else 1),84)}<h2 style="font-size:23px;margin:12px 0 3px;color:{"#f2a81d" if cur else "#ece7da"}">{a["name"][:-2]}</h2><span class=mut style="font-size:13.5px">{"Reached" if done else "You are here" if cur else "from "+f(a["total_exp"])+" EXP"}</span></div>')
steps=''.join(f'<div class=row style="grid-template-columns:36px 1fr auto;height:46px;gap:12px;{"background:rgba(242,168,29,.13)" if r["id"]==me else ""};padding:0 14px">{badge(r["id"],36)}<b>{r["name"]}</b><span class="{"t" if r["id"]<me else "mut"}">{"Reached" if r["id"]<me else f(r["total_exp"])+" EXP"}</span></div>' for r in R[15:20])
page('10_ranks','<div class=bg style="filter:brightness(.5) blur(3px);inset:-10px"></div>'+sh('linear-gradient(90deg,rgba(7,14,16,.92),rgba(7,14,16,.72))')+nav2('Profile')+f'''<div class=a style="left:48px;top:98px;display:flex;gap:30px;align-items:center">{badge(me,226)}<div style="width:420px"><h1 style="font-size:74px">{R[me-1]["name"]}</h1><div style="font-size:18px;margin:12px 0 16px"><b>{f(exp)}</b> <span class=mut>EXP in total</span></div><div style="height:12px;background:rgba(236,231,218,.16);transform:skewX(-12deg)"><i style="display:block;height:12px;width:{pc}%;background:#f2a81d"></i></div><div style="margin-top:12px"><b class=y>{f(need)} EXP</b> to {nx["name"]}</div></div></div>
<div class="a p" style="right:48px;top:98px;width:440px;padding:8px 6px">{steps}</div>
<div class=a style="left:48px;right:48px;bottom:128px;display:flex;border-top:3px solid #2fb5a8;padding-top:22px">{"".join(tiers)}</div>
<div class="a" style="left:48px;right:48px;bottom:34px;padding:16px 0 0;border-top:1px solid rgba(236,231,218,.18);display:flex;justify-content:space-between;align-items:center"><div><b style="font-size:18px" class=y>Eye of the Storm</b><br><span class=mut>One player only. Goes to the highest EXP at Stormwarden V when a clan season ends.</span></div><span class=mut>Currently unclaimed</span></div>''')
# titles: compass chart, six bearings, five rings
cx,cy=424,392; rad=[74,120,166,212,258]; paths=[]; [paths.append(t['path']) for t in T if t['path'] not in paths]
PC=['#aab2b4','#2fb5a8','#f2a81d','#6f8fc4','#a285b8','#8fa77a']; prog=[2,1,0,3,0,1]; sel=T[15+1]  # Farsight path
g=''.join(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#ece7da" stroke-opacity=".13" stroke-width="1.5"/>' for r in rad)
for i in range(72): a=i*math.pi/36; r2=280 if i%6 else 288; g+=f'<path d="M{cx+274*math.sin(a):.1f} {cy-274*math.cos(a):.1f}L{cx+r2*math.sin(a):.1f} {cy-r2*math.cos(a):.1f}" stroke="#ece7da" stroke-opacity=".3" stroke-width="1.5"/>'
sel=T[3*5+2]
for p,n in enumerate(paths):
    a=math.radians(30+60*p); pt=lambda r:(cx+r*math.sin(a),cy-r*math.cos(a)); x1,y1=pt(40); x2,y2=pt(rad[4]); g+=f'<path d="M{x1:.1f} {y1:.1f}L{x2:.1f} {y2:.1f}" stroke="{PC[p]}" stroke-opacity=".35" stroke-width="3"/>'
    if prog[p]: x3,y3=pt(rad[prog[p]-1]); g+=f'<path d="M{x1:.1f} {y1:.1f}L{x3:.1f} {y3:.1f}" stroke="{PC[p]}" stroke-width="4"/>'
    for i in range(5):
        t=T[p*5+i]; x,y=pt(rad[i]); got=i<prog[p]; s=t is sel; k=t['reward']['type'] if t['reward'] else ''; fill=PC[p] if got else '#13252a'; ink='#0c181b' if got else PC[p]
        if k=='beret': g+=f'<path transform="translate({x:.1f} {y:.1f})" d="M-19 7C-24-3-12-15 4-14 17-13 21-4 17 7Z" fill="{fill}" stroke="{PC[p]}" stroke-width="2.5"/><path transform="translate({x:.1f} {y:.1f})" d="M-17 11H17" stroke="{PC[p]}" stroke-width="4"/>'
        elif k: g+=f'<rect x="-15" y="-15" width="30" height="30" transform="translate({x:.1f} {y:.1f}) rotate(45)" fill="{fill}" stroke="{PC[p]}" stroke-width="2.500"/><path transform="translate({x:.1f} {y:.1f})" d="M-10-3H11M-10-3V4H-5L-3-1H1L3 5" stroke="{ink}" stroke-width="3" fill="none"/>'
        else: g+=f'<circle cx="{x:.1f}" cy="{y:.1f}" r="14" fill="{fill}" stroke="{PC[p]}" stroke-width="2.500"/>'
        if s: g+=f'<circle cx="{x:.1f}" cy="{y:.1f}" r="22" fill="none" stroke="#fff" stroke-width="2.500"/>'
g+=f'<circle cx="{cx}" cy="{cy}" r="36" fill="#0b1518" stroke="#ece7da" stroke-opacity=".5" stroke-width="2"/>'
lbl=''
for p,n in enumerate(paths):
    a=math.radians(30+60*p); cl=T[p*5]['weapon_type']; x=cx+296*math.sin(a); y=cy-276*math.cos(a)
    lbl+=f'<div class=a style="{f"left:{x+6:.0f}px" if p<3 else f"right:{1280-x+6:.0f}px;text-align:right"};top:{y-20:.0f}px;white-space:nowrap"><h2 style="font-size:25px;color:{PC[p]}">{n}</h2><span class=mut style="font-size:13.5px">{cl}</span></div>'
lbl2=f'<div class=a style="left:{cx-36}px;top:{cy-19}px;width:72px;display:grid;place-items:center">{badge(me,40)}</div>'
NM=dict(recoil_control='Recoil control',move_speed='Movement speed',reload_speed='Reload speed',swap_speed='Weapon swap',moving_accuracy='Accuracy on the move',aim_speed='Aim speed',quiet_steps='Quieter footsteps',throw_speed='Throw speed',utility_duration='Utility duration')
eff=''.join(f'<div style="display:flex;justify-content:space-between;padding:5px 0"><span>{NM[k]}</span><b class="{"t" if v>0 else "r"}">{v:+d}%</b></div>' for k,v in sel['effects_percent'].items()); nxT=T[3*5+3]
page('11_titles','<div class=sh style="background:radial-gradient(760px 620px at 33% 54%,#1d3a40,#0b1518 80%)"></div>'+f'<svg class=a style="inset:0" width=1280 height=720 viewBox="0 0 1280 720">{g}</svg>'.replace('stroke-width="2.500"','stroke-width="2.5"')+f'<div class=a style="inset:0">{lbl}{lbl2}</div>'.replace('top:','top:')+nav2('Profile')+f'''<div class="a" style="right:44px;top:96px;width:392px"><span style="color:{PC[3]};font-weight:600">Farsight, title 3 of 5</span><h1 style="font-size:66px;margin:6px 0 16px">{sel["name"]}</h1>{eff}
<div style="border-top:1px solid rgba(236,231,218,.2);margin:14px 0 0;padding-top:12px"><span class=t>Active while you hold a sniper rifle</span><br><span class=mut>Replaces Long Glass. Only your highest title for each weapon type counts.</span></div></div>
<div class="a p" style="right:44px;bottom:30px;width:392px;padding:16px 22px"><span class=mut>Next on this path</span><h2 style="font-size:34px;margin:4px 0 10px">{nxT["name"]}</h2>
<div style="display:flex;justify-content:space-between"><span>{nxT["requires"]["missions"][0]["text"]}</span><b class=t>1,500 / 1,500</b></div><div class=bar style="margin:5px 0 10px"><i style="width:100%"></i></div><div style="display:flex;justify-content:space-between"><span>Eliminations beyond 25 m</span><b class=t>400 / 400</b></div><div class=bar style="margin:5px 0 10px"><i style="width:100%"></i></div><div style="display:flex;justify-content:space-between"><span>Rank</span><b class=r>Captain II</b></div><div class=bar style="margin:5px 0 12px"><i style="width:{round(100*exp/R[26]["total_exp"])}%;background:#e2714a"></i></div><b class=y>Missions done, waiting for your rank</b><br><span class=mut>Reward: {WN[nxT["reward"]["id"]]["name"]}, {WN[nxT["reward"]["id"]]["class"].lower()}</span></div>''')
page('12_berets','<div class=bg style="filter:brightness(.45) blur(4px);inset:-10px"></div>'+sh('linear-gradient(0deg,rgba(7,14,16,.95) 8%,rgba(7,14,16,.1) 60%)')+'''<img class=ch src=../art/r_beret_ember.webp style="left:70px;top:84px;height:600px"><img class=ch src=../art/r_beret_reef.webp style="right:70px;top:84px;height:600px">'''+sh('linear-gradient(0deg,rgba(7,14,16,1) 14%,rgba(7,14,16,0) 46%)')+'''<div class=a style="left:0;right:0;top:34px;text-align:center"><h1 style="font-size:58px;text-shadow:0 2px 18px #000">The last title earns a beret</h1></div><div class=a style="left:48px;right:48px;bottom:36px;display:flex;gap:14px">'''+''.join(f'<div style="flex:1;border-top:7px solid {next(t["reward"]["colour"] for t in T if t["path"]==n and t["order"]==5)};padding-top:11px"><h2 style="font-size:28px">{n}</h2><span class=mut>{T[p*5]["weapon_type"]}</span></div>' for p,n in enumerate(paths))+'</div>')
# replace the old level system on earlier screens
def small(r): return f'<span style="display:inline-block;vertical-align:middle;margin:0 7px">{badge(r,24)}</span>'
