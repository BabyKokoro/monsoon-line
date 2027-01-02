import sys,re,json
for f in sys.argv[1:]:
    t={}; text=open(f).read(); n=0
    for m in re.finditer(r'SHOT (\{.*\})',text):
        n+=1
        for k,v in json.loads(m[1]).items(): t[k]=t.get(k,0)+v
    print(f,'errors',text.count('SCRIPT'),'matches',n)
    met=max(1,t.get('met',0)); print('   met',round(met),{k[4:]:f"{v/met:.1f} m" if k=='met_far' else f"{100*v/met:.0f}%" for k,v in sorted(t.items()) if k.startswith('met_')})
    died=max(1,t.get('died',0)); print('   died',round(died),{k:round(v) for k,v in sorted(t.items()) if k.startswith('died_')})
