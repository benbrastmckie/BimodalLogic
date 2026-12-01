#!/usr/bin/env python3
"""steps.py CI_YML OUTDIR -- write one bash script per check step of the workflow (the 12 ids CI's report reads), verbatim."""
import yaml,sys,os
ids=["library-index","evidence-probes","module-invariants","copyright-headers","header-attribution","readme-lint","metalogic-cycles","typst-sync","paper-definitions","proof-mode-error-coverage","mk-all-check","lint-style"]
w=yaml.safe_load(open(sys.argv[1])); os.makedirs(sys.argv[2],exist_ok=True)
steps={}
for j in w["jobs"].values():
    for s in j.get("steps",[]):
        if s.get("id") in ids: steps[s["id"]]=s["run"]
for i in ids:
    if i in steps: open(os.path.join(sys.argv[2],i+".sh"),"w").write(steps[i])
print(" ".join(i for i in ids if i in steps))
