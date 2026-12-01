import re, json, subprocess, sys, fnmatch, collections
R="/home/benjamin/Projects/BimodalLogic"
def git(*a): return subprocess.run(["git","-C",R,*a],capture_output=True,text=True).stdout
# rename-on name list (what slice-series check sees)
diff=[p for p in git("diff","--name-only","-z","origin/main","HEAD").split("\0") if p and not p.startswith("specs/")]
st={}
for l in git("diff","--no-renames","--name-status","origin/main","HEAD").splitlines():
    s,p=l.split("\t"); 
    if not p.startswith("specs/"): st[p]=s
ren=[]
for l in git("diff","--name-status","origin/main","HEAD").splitlines():
    f=l.split("\t")
    if f[0].startswith("R") and not f[2].startswith("specs/"): ren.append((f[1],f[2]))
ns={}
for l in git("diff","--no-renames","--numstat","origin/main","HEAD").splitlines():
    a,d,p=l.split("\t"); ns[p]=int(a) if a.isdigit() else 0
# ordered rules: (slice id, title, [regex])
TP="FormalSystem/Theorems/ProofMode/"; AP="FormalSystem/Automation/ProofMode/"; TT="Tests/BimodalTest/Automation/"
RULES=json.load(open(sys.argv[1]))
order=[r[0] for r in RULES]; titles={r[0]:r[1] for r in RULES}
assign={}
allp=sorted(st)
for p in allp:
    for sid,_,pats in RULES:
        if any(re.fullmatch(x,p) for x in pats): assign[p]=sid; break
    else: assign[p]="UNASSIGNED"
un=[p for p in allp if assign[p]=="UNASSIGNED"]
if un: print("UNASSIGNED",len(un)); [print("  ",ns[p],p) for p in un]
# sizes
print("%-22s %5s %6s"%("slice","files","added"))
for sid in order:
    ps=[p for p in allp if assign[p]==sid]
    print("%-22s %5d %6d %s"%(sid,len(ps),sum(ns[p] for p in ps), "OVER" if len(ps)>30 or sum(ns[p] for p in ps)>1500 else ""))
# import closure per prefix
def imps(tag):
    m=collections.defaultdict(list)
    for l in open(f"imp_{tag}.txt"):
        f,rest=l.rstrip("\n").split(":",1)
        mod=re.sub(r'^(public |private |meta |all )*import\s+(all\s+)?','',rest).split()[0]
        m[f].append(mod)
    return m
im_main,im_head=imps("origin_main"),imps("HEAD")
main_files=set(open("files_origin_main.txt").read().split())
def modfile(mod,tree):
    rel=mod.replace(".","/")+".lean"
    for pre in ("","Tests/","scripts/"):
        if pre+rel in tree: return pre+rel
    return None
LOCAL=("FormalSystem","BimodalLib","BimodalTools","BimodalTest","BimodalToolsTest","BimodalLibTest","Challenge")
tree=set(main_files); overlay=set()
for sid in order:
    for p in allp:
        if assign[p]!=sid: continue
        if st[p]=="D": tree.discard(p)
        elif p.endswith(".lean"): tree.add(p)
        overlay.add(p)
    bad=[]
    for f in sorted(tree):
        if f.startswith("Boneyard/"): continue
        src=im_head if f in overlay else im_main
        for mod in src.get(f,[]):
            if mod.split(".")[0] in LOCAL and modfile(mod,tree) is None:
                bad.append((f,mod))
    print(f"PREFIX {sid}: unresolved_imports={len(bad)}")
    for f,mod in bad[:int(sys.argv[2]) if len(sys.argv)>2 else 0]: print("     ",f,"->",mod, "(importer: %s)"%assign.get(f,"unchanged-on-main"))
# emit doc
slices=[]
rdest={d:s for s,d in ren}
prev=None
for sid in order:
    ps=[p for p in diff if assign.get(p)==sid]
    out=[]
    for p in ps:
        if p in rdest:
            s=rdest[p]; 
            # glob covering source and dest under git glob semantics: common dir + **/ + *suffix
            a,b=s.split("/"),p.split("/"); i=0
            while a[i]==b[i]: i+=1
            base=b[-1]
            out.append("/".join(b[:i])+"/**/*"+base if a[-1].endswith(base) and a[-1]!=base else "/".join(b[:i])+"/**/"+base)
        else: out.append(p)
    slices.append({"id":sid,"title":titles[sid],"paths":out,"depends_on":[prev] if prev else [],"over_bar_reason":"","state":"proposed"})
    prev=sid
doc={"series_id":"proof-mode","target":{"remote":"origin","branch":"main","commit":""},"work_ref":{"name":"dev/m7-ladder-continuation","commit":""},"bar":{"lines":1500,"files":30,"source":"default"},"not_landing":[".slice-plans/**"],"slices":slices}

import re as _re
for sl in doc["slices"]:
    if sl["id"].startswith("17-"):
        sl["paths"]=[p for p in sl["paths"] if not _re.match(r"docs/user-guide/(proof-mode/|proof-mode-|\*\*)",p)]+["docs/user-guide/proof-mode/**","docs/user-guide/proof-mode-*.md"]
    if sl["id"].startswith("12-"):
        sl["paths"]=[p for p in sl["paths"] if not _re.search(r"(/ProofMode/[A-Za-z]*BooleanTest\.lean|\*)",p)]+["Tests/BimodalTest/Automation/**/*BooleanTest.lean"]
json.dump(doc,open("candidate.json","w"),indent=1)
