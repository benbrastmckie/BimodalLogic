#!/usr/bin/env python3
"""prefix.py PLAN.json OUT.tsv -- mirror slice-series.sh's overlay: per slice, the same git diff call and the
same pair parse; write one tree per prefix (private index). Asserts no rename record and that bash-style
assignment equals the git-glob set (apart from rename sources)."""
import json,sys,subprocess,os,fnmatch,tempfile
R="/home/benjamin/Projects/BimodalLogic"
T=sys.argv[3] if len(sys.argv)>3 else "origin/main"; W=sys.argv[4] if len(sys.argv)>4 else "HEAD"
def git(*a,env=None,inp=None):
    r=subprocess.run(["git","-C",R,*a],capture_output=True,env=env,input=inp); 
    if r.returncode: sys.exit("git %s failed: %s"%(a,r.stderr.decode()))
    return r.stdout
doc=json.load(open(sys.argv[1]))
vis=[p for p in git("diff","--name-only","-z",T,W).decode().split("\0") if p]
ren_src=set(); 
toks=git("diff","--name-status","-z",T,W).decode().split("\0"); i=0
while i<len(toks) and toks[i]:
    if toks[i][0] in "RC": ren_src.add(toks[i+1]); i+=3
    else: i+=2
idx=tempfile.mktemp(); env=dict(os.environ,GIT_INDEX_FILE=idx)
git("read-tree",T,env=env)
out=[]; seen={}; ok=True
for s in doc["slices"]:
    ps=[":(glob)"+g for g in s["paths"]]
    toks=git("diff","--name-status","-z",T,W,"--",*ps).decode().split("\0")
    toks=[t for t in toks]; 
    if toks and toks[-1]=="": toks.pop()
    ents=[]; 
    for k in range(0,len(toks)-1,2): ents.append((toks[k],toks[k+1]))
    if any(st[0] in "RC" for st,_ in ents) or len(toks)%2:
        print("RENAME RECORD in slice",s["id"],[e for e in ents if e[0][0] in "RC"]); ok=False
    gitset={p for _,p in ents}
    bashset={p for p in vis if any(fnmatch.fnmatchcase(p,g) for g in s["paths"])}
    if gitset-ren_src!=bashset: print("MISMATCH",s["id"],"git-only",sorted(gitset-ren_src-bashset),"bash-only",sorted(bashset-gitset)); ok=False
    for st,p in ents:
        if p in seen: print("TWICE",p,seen[p],s["id"]); ok=False
        seen[p]=s["id"]
        if st=="D": git("update-index","--force-remove","--",p,env=env)
        else:
            l=git("ls-tree",W,"--",p).decode().split()
            if l: git("update-index","--add","--cacheinfo","%s,%s,%s"%(l[0],l[2],p),env=env)
    tree=git("write-tree",env=env).decode().strip()
    lean=sum(1 for _,p in ents if p.endswith(".lean"))
    out.append((s["id"],tree,len(ents),lean))
os.remove(idx)
missing=[p for p in ren_src if p not in seen and not p.startswith("specs/")]
if missing: print("RENAME SOURCES NOT REMOVED BY ANY SLICE:",missing); ok=False
# final tree vs work ref, outside specs/ and .slice-plans/
d=git("diff","--name-only",out[-1][1],W).decode().split("\n")
d=[p for p in d if p and not p.startswith("specs/") and not p.startswith(".slice-plans/")]
print("final-prefix vs work ref, paths differing outside specs/ and .slice-plans/:",len(d),d[:5])
open(sys.argv[2],"w").write("".join("%s\t%s\t%d\t%d\n"%o for o in out))
print("OK" if ok and not d else "NOT OK"); sys.exit(0 if ok and not d else 1)
