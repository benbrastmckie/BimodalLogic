import re,sys,glob,os
# classify each top-level `#eval` command: block = from `#eval` line to next line starting a new command at col 0
# (#, /--, /-!, def, theorem, example, end, namespace, section, open, --) ; preceded-by-#guard_msgs -> pinned
cmd=re.compile(r'^(#|/--|/-!|def |theorem |example|end |namespace |section |open |private |noncomputable |instance |lemma |abbrev |structure |inductive |set_option |@\[)')
tot={}
for f in sorted(glob.glob('Tests/**/*.lean',recursive=True)):
    L=open(f,encoding='utf-8').read().split('\n')
    incom=0
    i=0;res=[]
    while i<len(L):
        s=L[i]
        if incom==0 and re.match(r'^#eval\b',s):
            j=i+1
            while j<len(L) and not cmd.match(L[j]): j+=1
            body='\n'.join(L[i:j])
            # previous non-blank line
            k=i-1
            while k>=0 and L[k].strip()=='' : k-=1
            pinned = k>=0 and ('#guard_msgs' in L[k] or L[k].rstrip().endswith('in'))
            # also guard_msgs docstring form: scan back for '#guard_msgs' before a blank
            k2=i-1
            while k2>=0 and L[k2].strip()!='' and not pinned:
                if '#guard_msgs' in L[k2]: pinned=True
                k2-=1
            if 'Testable.check' in body: kind='property'
            elif pinned: kind='pinned'
            elif re.search(r'\bthrow\b|IO\.userError|assert!|panic!|throwError|guard\b',body): kind='throws'
            else: kind='printonly'
            res.append((i+1,kind))
            i=j;continue
        incom+=s.count('/-')-s.count('-/')
        if incom<0: incom=0
        i+=1
    if res:
        c={}
        for _,k in res: c[k]=c.get(k,0)+1
        tot[f]=(c,[l for l,k in res if k=='printonly'])
agg={}
for f,(c,lines) in tot.items():
    for k,v in c.items(): agg[k]=agg.get(k,0)+v
    if c.get('printonly'): print(f, c, lines if len(lines)<=12 else lines[:12]+['...'])
print('TOTAL',agg)
