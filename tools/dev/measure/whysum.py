import sys,re,json,glob
for o in sys.argv[1:]:
    t={}
    for f in glob.glob(o+'.*'):
        m=re.search(r'SHOT (\{.*\})',open(f).read())
        if not m: print('no',f, open(f).read()[-300:]); continue
        for k,v in json.loads(m[1]).items(): t[k]=t.get(k,0)+v
    print(o, {k:(round(v) if not k.startswith('met_') else f"{100*v/t['met']:.0f}%") for k,v in sorted(t.items())})
