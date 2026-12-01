#!/usr/bin/env python3
"""unrooted.py -- run in the scratch tree. Prints lake module targets for .lean files that differ from origin/main,
exist in the final tree (work ref), and are not reachable from any library or executable root at this prefix."""
import re,os,subprocess,sys
R="/home/benjamin/Projects/BimodalLogic"
final=set(subprocess.run(["git","-C",R,"ls-tree","-r","--name-only","HEAD"],capture_output=True,text=True).stdout.split("\n"))
changed=[p for p in subprocess.run(["git","diff","--name-only","f0ea79bbcfad5721447d1e084e700d9619eec62c","HEAD"],capture_output=True,text=True).stdout.split("\n") if p.endswith(".lean")]
def mod2file(m):
    rel=m.replace(".","/")+".lean"
    for pre in ("","Tests/"):
        if os.path.exists(pre+rel): return pre+rel
def imports(f):
    out=[]
    for l in open(f,encoding="utf-8",errors="replace"):
        m=re.match(r'^(?:public |private |meta )*import\s+(?:all\s+)?([A-Za-z0-9_.]+)',l)
        if m: out.append(m.group(1))
    return out
roots=["FormalSystem.lean","Tests/BimodalTest.lean","BimodalLib.lean","BimodalTools.lean","Tests/BimodalToolsTest.lean","Tests/BimodalLibTest.lean","Challenge.lean"]
try:
    ex=subprocess.run(["python3","scripts/lake_targets.py","exe-roots"],capture_output=True,text=True).stdout.split()
    roots+= [f for f in (mod2file(e) for e in ex) if f]
except Exception: pass
seen=set(); st=[r for r in roots if os.path.exists(r)]; unresolved=[]
while st:
    f=st.pop()
    if f in seen: continue
    seen.add(f)
    for m in imports(f):
        if m.split(".")[0] in ("FormalSystem","BimodalLib","BimodalTools","BimodalTest","BimodalToolsTest","BimodalLibTest","Challenge"):
            g=mod2file(m)
            if g: st.append(g)
            else: unresolved.append((f,m))
for f,m in unresolved: print("UNRESOLVED",f,m,file=sys.stderr)
for p in changed:
    if os.path.exists(p) and p in final and p not in seen and p.split("/")[0] in ("FormalSystem","Tests","BimodalLib","BimodalTools"):
        m=p[:-5]; m=m[6:] if m.startswith("Tests/") else m
        print("+"+m.replace("/","."))
