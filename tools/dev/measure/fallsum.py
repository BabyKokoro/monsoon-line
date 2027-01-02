import sys,re,json,collections
for f in sys.argv[1:]:
    text=open(f).read(); L=[json.loads(m) for m in re.findall(r'SHOT FALL (\{.*\})',text)]; n=max(1,len(L))
    kd=re.findall(r'kills (\d+) deaths (\d+)',text); k=sum(int(a) for a,_ in kd); d=sum(int(b) for _,b in kd)
    print(f,'errors',text.count('SCRIPT'),f'kills {k} deaths {d} = {k/max(1,d):.2f}')
    for key in ('main','doing','sees','saw_first','target','loading','waits','where'):
        print('  ',key,dict(collections.Counter(str(l[key]) for l in L).most_common(9)))
    print('   hurt by others before',sum(l['others']>0 for l in L),'of',len(L),', by more than 40:',sum(l['others']>40 for l in L))
    far=sorted(l['far'] for l in L); took=sorted(l['took'] for l in L)
    if L: print('   metres',far[len(L)//4],far[len(L)//2],far[3*len(L)//4],' seconds from the first hit to the last',took[len(L)//4],took[len(L)//2],took[3*len(L)//4])
