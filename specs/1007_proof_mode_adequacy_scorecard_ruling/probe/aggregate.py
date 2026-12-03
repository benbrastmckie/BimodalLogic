#!/usr/bin/env python3
"""Aggregate scorecard-probe output. Usage: aggregate.py PROBE_OUT [--rows]"""
import json, sys, statistics as st, collections
out = sys.argv[1]
rows, schemas = [], []
for l in open(out):
    if l.startswith('SCHEMAS '): schemas = json.loads(l[8:])
    elif l.startswith('ROW '): rows.append(json.loads(l[4:]))
base = json.load(open('scripts/proof-mode-adequacy-baseline.json'))['modules']
tier, gate = {}, {}
for m, v in base.items():
    for s, t in v['tiers'].items(): tier[s] = t; gate[s] = v['gate']
inv = {}; seen = collections.Counter()
for l in open('data/proof-mode-adequacy-sweep.jsonl'):
    r = json.loads(l)
    if r['stage'] != 'compare': continue
    seen[r['statement']] += 1
    if seen[r['statement']] == 1: inv[r['statement']] = (r['script_length'], r['hand_proof_length'])
A = [r for r in rows if '.RunB.' not in r['script'] and '.NegativeControl.' not in r['script'] and r['statement'] in gate]
RULES = ['axiom', 'assumption', 'modus_ponens', 'necessitation', 'temporal_necessitation', 'time_reflection', 'weakening']
def q(xs):
    xs = sorted(xs)
    if len(xs) < 2: return (xs[0], xs[0], xs[0]) if xs else (None,)*3
    qs = st.quantiles(xs, n=4, method='inclusive'); return (round(qs[0], 3), round(st.median(xs), 3), round(qs[2], 3))
def supp(p): return {schemas[i] for i in range(len(schemas)) if p[7+i] > 0}
def rsupp(p): return {RULES[i] for i in range(7) if p[i] > 0}
def group(name, sel):
    print(f'\n=== {name}: n={len(sel)} ===')
    ok = [r for r in sel if 'script_tok' in r and 'ref_tok' in r]
    ratios = [r['script_tok']/r['ref_tok'] for r in ok]
    w = sum(x < 1 for x in ratios); t = sum(x == 1 for x in ratios); l = sum(x > 1 for x in ratios)
    print(f' BREVITY tokens: measured {len(ok)}; per-entry ratio Q1/median/Q3 = {q(ratios)}; win/tie/loss = {w}/{t}/{l}; '
          f'sums script {sum(r["script_tok"] for r in ok)} vs ref {sum(r["ref_tok"] for r in ok)} (aggregate {sum(r["script_tok"] for r in ok)/sum(r["ref_tok"] for r in ok):.3f})')
    v = [((r['script_tok']-r['script_ident']+r['script_identc']), (r['ref_tok']-r['ref_ident']+r['ref_identc'])) for r in ok]
    vr = [a/b for a, b in v]
    print(f' BREVITY variant (dotted identifier counted per component): ratio Q1/median/Q3 = {q(vr)}; win/tie/loss = {sum(x<1 for x in vr)}/{sum(x==1 for x in vr)}/{sum(x>1 for x in vr)}; sums {sum(a for a,b in v)} vs {sum(b for a,b in v)} (aggregate {sum(a for a,b in v)/sum(b for a,b in v):.3f}); non-wins {[r["statement"].split(".")[-1] for r,x in zip(ok,vr) if x>=1]}')
    iv = [inv[r['statement']] for r in sel]
    nz = [(a, b) for a, b in iv if b > 0]
    print(f' INVOCATIONS: sums {sum(a for a,b in iv)} vs {sum(b for a,b in iv)}; zero-denominator rows {len(iv)-len(nz)}; '
          f'win/tie/loss {sum(a<b for a,b in iv)}/{sum(a==b for a,b in iv)}/{sum(a>b for a,b in iv)}; ratio Q1/med/Q3 over nonzero = {q([a/b for a,b in nz])}')
    cs = [(r['script_ident']+r['script_lit'])/r['script_tok'] for r in ok]
    cr = [(r['ref_ident']+r['ref_lit'])/r['ref_tok'] for r in ok]
    print(f' CONTENT SHARE (ident+literal / tokens): script Q1/med/Q3 = {q(cs)}; reference = {q(cr)}; '
          f'pooled script {sum(r["script_ident"]+r["script_lit"] for r in ok)/sum(r["script_tok"] for r in ok):.3f} ref {sum(r["ref_ident"]+r["ref_lit"] for r in ok)/sum(r["ref_tok"] for r in ok):.3f}; '
          f'script content share >= reference in {sum(a>=b for a,b in zip(cs,cr))} of {len(ok)}')
    sp = [r for r in sel if 'script_prof' in r]; both = [r for r in sp if 'ref_prof' in r]
    errs = collections.Counter(r.get('script_prof_err') for r in sel if 'script_prof' not in r)
    rerrs = collections.Counter(r.get('ref_prof_err') for r in sel if 'ref_prof' not in r)
    print(f' PROFILE: script evaluable {len(sp)}, both sides {len(both)}; script failures {dict(errs)}; ref failures {dict(rerrs)}')
    if both:
        eq = sum(supp(r['script_prof']) == supp(r['ref_prof']) for r in both)
        sub = sum(supp(r['ref_prof']) <= supp(r['script_prof']) for r in both)
        jac = [len(supp(r['script_prof']) & supp(r['ref_prof']))/max(1, len(supp(r['script_prof']) | supp(r['ref_prof']))) for r in both]
        req = sum(rsupp(r['script_prof']) == rsupp(r['ref_prof']) for r in both)
        nr = [sum(r['script_prof'][:7])/sum(r['ref_prof'][:7]) for r in both]
        print(f'  axiom-schema support equal {eq}/{len(both)}; reference support contained in script support {sub}/{len(both)}; Jaccard Q1/med/Q3 {q(jac)}; rule-kind support equal {req}/{len(both)}')
        print(f'  built/reference node ratio Q1/med/Q3 {q(nr)}; built <= reference in {sum(x<=1 for x in nr)}/{len(both)}')
    if sp:
        npt = [sum(r['script_prof'][:7])/r['script_tok'] for r in sp]
        print(f'  UTILITY built nodes per script token Q1/med/Q3 {q(npt)} (n={len(sp)})')
    rp = [r for r in ok if 'ref_prof' in r]
    if rp: print(f'  reference nodes per reference token Q1/med/Q3 {q([sum(r["ref_prof"][:7])/r["ref_tok"] for r in rp])} (n={len(rp)})')
    nonwin = [r for r in ok if r['script_tok'] >= r['ref_tok']]
    for r in nonwin:
        print(f'  NON-WIN {r["statement"].split(".")[-1]}: {r["script_tok"]} vs {r["ref_tok"]}; ref cites {[c.replace("FormalSystem.","") for c in r["ref_lib_cites"] if "._" not in c]}; banned {len(r["ref_banned_cites"])}')
    if '--rows' in sys.argv:
        for r in sorted(ok, key=lambda r: r['script_tok']/r['ref_tok']):
            a, b = inv[r['statement']]
            sn = sum(r['script_prof'][:7]) if 'script_prof' in r else '-'; rn = sum(r['ref_prof'][:7]) if 'ref_prof' in r else '-'
            print(f'  | {r["statement"].split(".")[-1]} | {tier[r["statement"]]} | {r["script_tok"]} | {r["ref_tok"]} | {r["script_tok"]/r["ref_tok"]:.2f} | {a} | {b} | {(r["script_ident"]+r["script_lit"])/r["script_tok"]:.2f} | {sn} | {rn} |')
    bad = [r for r in sel if r not in ok]
    for r in bad: print('  TOKEN-UNMEASURED', r['statement'], r.get('script_tok_err'), r.get('ref_tok_err'))
print('rows', len(rows), 'run-A in baseline', len(A), 'schemas', len(schemas))
group('gate one', [r for r in A if gate[r['statement']] == 'one'])
group('gate two tier I', [r for r in A if gate[r['statement']] == 'two' and tier[r['statement']] == 'I'])
group('gate two tier II', [r for r in A if gate[r['statement']] == 'two' and tier[r['statement']] == 'II'])
group('gate one + gate two tier I', [r for r in A if gate[r['statement']] == 'one' or tier[r['statement']] == 'I'])
group('all 52', A)
regs = [json.loads(l[4:]) for l in open(out) if l.startswith('REG ')]
print('\n=== REGISTRY: base-language rows', len(regs), 'paired', sum(r['paired'] for r in regs), '===')
c = collections.Counter(); cp = collections.Counter()
for r in regs:
    k = ('.'.join(r['module'].split('.')[2:]), r['frame_class']); c[k] += 1; cp[k] += r['paired']
for k in sorted(c): print(f'  | {k[0]} | {k[1]} | {c[k]} | {cp[k]} | {c[k]-cp[k]} |')

