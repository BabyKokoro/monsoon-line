import re,sys,json
for f in sys.argv[1:]:
    T={}
    txt=open(f).read(); print(f,'errors',txt.count('SCRIPT'))
    for l in txt.split('\n'):
        m=re.match(r'SHOT (\w+) (\{.*\})',l)
        if m:
            d=json.loads(m[2]); t=T.setdefault(m[1],{'runs':0}); t['runs']+=1
            for k,v in d.items(): t[k]=t.get(k,0)+v
    for lv,t in T.items():
        g=lambda k:t.get(k,0); mn=g('life')/60/9
        s=f"{lv}: {mn:.1f} min | spins/min {g('spin')/mn:.1f} | dead gaze {100*g('gaze_dead')/max(1,g('gaze')):.1f}%"
        s+=" | scope, nobody seen: "+", ".join(f"{c} {100*g('scopen_'+c)/max(1,g('tn_'+c)):.0f}%" for c in ('Rifle','SMG','Shotgun','Sniper'))
        s+=f" | all exits looked {100*g('all_looked')/max(1,g('two_exits')):.0f}% of {g('two_exits'):.0f} ({g('looked'):.0f}/{g('exits'):.0f})"
        s+=f" | throws {g('throws'):.0f} mates hit {g('hit_mate'):.0f}"
        s+=" | lived vs1/2/3 "+"/".join(f"{100*g(f'duel{i}_lived')/max(1,g(f'duel{i}_lived')+g(f'duel{i}_died')):.0f}" for i in (1,2,3))
        print(s); print('    ',{k:round(v) for k,v in t.items() if k.startswith('spin_')})
