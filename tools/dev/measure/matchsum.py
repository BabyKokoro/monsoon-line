import re,sys
for f in sys.argv[1:]:
    t=open(f).read(); r={}
    print(f, 'errors', t.count('SCRIPT'))
    cur=[]
    L=[l for l in t.split('\n') if 'SHOT' in l]
    heads=[l for l in L if re.search(r'SHOT \w+ seed',l)]; harm=[l for l in L if 'harm to' in l]; by=[l for l in L if 'shot by the player' in l]
    for i,l in enumerate(heads):
        m=re.search(r'SHOT (\w+) seed (\d+), (\d+) min: player (\d+) kills (\d+) deaths.*?sides \{ "ember": (\d+), "reef": (\d+).*?\| ([\d.]+) grenades.*?, (\d+)% within.*?near (\d+)%, looks back at home (\d+)% \| (.*)',l)
        g=m.groups(); d=r.setdefault(g[0],[0]*10+[{}]); mi=int(g[2])
        for k,v in enumerate([mi,int(g[3]),int(g[4]),int(g[5]),int(g[6]),float(g[7])*mi,int(g[8])*mi,int(g[9])*mi,int(g[10])*mi]): d[k]+=v
        for a,b in re.findall(r'"(\w+)": "(\d+)%"',g[11]): d[10][a]=d[10].get(a,0)+int(b)*mi
        if i<len(harm): d[9]+=int(re.search(r'player (\d+) a',harm[i]).group(1))*mi
    for k,d in r.items():
        n=d[0]; print(f"{k:7} {n} min: player {d[1]}/{d[2]} = {d[1]/max(1,d[2]):.2f}, per min {d[1]/n:.2f}/{d[2]/n:.2f}, harm {d[9]/n:.0f}, sides {d[3]}/{d[4]}, nades {d[5]/n:.1f} ({d[6]/n:.0f}% together), blocked {d[7]/n:.0f}%, back {d[8]/n:.0f}%", {a:round(b/n) for a,b in d[10].items()})
    w={};un=st=0
    for l in by:
        for a,b in re.findall(r'"(\w+)": (\d+)',l): w[a]=w.get(a,0)+int(b)
        x=re.search(r'(\d+) of them without seeing him, (\d+)',l); un+=int(x[1]); st+=int(x[2])
    if by: print('   shot while',w,'unseeing',un,'standing',st)
