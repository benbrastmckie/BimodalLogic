# Proof-mode cost baseline

[Back to Development](README.md)

What the derivation proof mode's scripts cost: the elaborated size of the term each builds, the
heartbeats and wall-clock milliseconds each takes, the axiom set each rests on, and how all four
grow with the length of a script.

**Audience**: anyone deciding whether the mode is usable on long scripts, or quoting a cost figure
in a report.

## Provenance

- **Measured surface commit**: `ae5f0158af33ee2b69b1053140bec203dcd2d667`
- **The pinned commit is not in the history this page is committed to, and the figures are
  that commit's.** It is a commit of the development line the measurement was taken on, and the
  measured surface in this tree differs from the surface there. Run here,
  `scripts/proof-mode-cost-baseline.sh` reports a stale baseline and exits 3 without measuring.
  The figures describe this tree only once the script has been re-run with `--pin` at this
  surface's head and the line above advanced to match.
- **Toolchain**: Lean v4.33.0-rc1 (the `lean-toolchain` pin), Mathlib tag `v4.33.0-rc1`
  (resolved `79d0395a`)
- **Date**: 2026-11-28
- **Machine**: single host, library pre-built to completion, probe run under the shared
  `.lake/build-guard.lock` held to exit

The pinned commit is the head of the **measured surface** — the mode's elaborators
(`FormalSystem/Automation/ProofMode/`), its tactic-independent rules
(`FormalSystem/Theorems/ProofMode/`), the diagnostics library (`BimodalLib/Diagnostics/`) and the
probe itself — not of the whole repository. A change to how these figures are *reported* does not
invalidate them; a change to what is *measured* does.

## Reproduction

```
bash scripts/proof-mode-cost-baseline.sh
```

That is the whole command. Its **first** action is a staleness re-probe against the pin above: if
the measured surface has moved, it reports a stale baseline and exits non-zero without measuring
anything, because a figure taken against different code is worse than no figure.

**Re-measuring after a deliberate surface change**, concretely, because getting this wrong
produces figures attributed to a commit nobody measured:

```
# 1. COMMIT the surface change first. The gate compares committed states only, so a
#    measurement over an uncommitted surface is stamped with a commit whose code is not
#    the code that was measured -- the one hole the gate structurally cannot see.
git log -1 --format=%H -- FormalSystem/Automation/ProofMode FormalSystem/Theorems/ProofMode \
                          BimodalLib/Diagnostics \
                          specs/evidence/proof-mode-cost-baseline/cost-probe.lean

# 2. Measure with all three flags, the sha from step 1 in both commit positions.
bash scripts/proof-mode-cost-baseline.sh --pin <surface head> \
                                         --stamp-commit <the same sha> \
                                         --stamp-date <YYYY-MM-DD>

# 3. Update this document's provenance block to that sha and that date.
```

`--stamp-commit` **must** be the measured-surface head from step 1, not the repository HEAD.
`git rev-parse --short HEAD` is the script's own default and will happily stamp an unrelated
commit — one that says nothing about whether the measured surface moved. `--pin` is needed only
while the provenance block above still carries the previous pin; once step 3 is done, the no-flag
command reproduces.

The expiry is real rather than theoretical: this pin goes stale the next time anything under the
measured surface is committed, and several not-started records downstream edit exactly that
surface. A stale pin is a refusal to measure, not a wrong figure — which is the intended
behaviour — but it does mean re-measuring is recurring maintenance, not a one-off.

`bash scripts/proof-mode-cost-baseline.sh --json` is build-free, zeroes the stamp fields and the
two timing fields, and sorts the records by key. Two such runs from the same commit on the same
UTC day are byte-identical; `cmp` on their output is the determinism contract rather than a
restatement of it.

The script writes `data/proof-mode-diagnostics.jsonl` (75 records) and
`data/proof-mode-diagnostics_metadata.json`. **Neither is tracked**: this repository ignores
`/data` outright, and nothing under it is in git. The dataset is generated data whose provenance
is the tracked script plus the tracked schema, which is why one command reproduces it rather than
a checked-in file being consulted.

Measurement conditions in full: `specs/evidence/proof-mode-cost-baseline/README.md`. The schema
every field belongs to: [diagnostics.md](../reference/diagnostics.md).

## The headline: a long script is cheap to write and expensive to verify

`lintro` discharges through the deduction theorem, which transforms a whole derivation, so each
nested `lintro` re-walks what the previous ones built. Whether that makes a long script expensive
to *elaborate*, expensive to *check*, or both, was the open question. The answer is both parts,
and they differ:

| nesting `n` | term size | `5n² + 17n + 41` | residual | heartbeats |
|---:|---:|---:|---:|---:|
| 1 | 33 | (63) | (-30) | 21 |
| 2 | 95 | 95 | 0 | 38 |
| 3 | 137 | 137 | 0 | 49 |
| 4 | 189 | 189 | 0 | 59 |
| 5 | 251 | 251 | 0 | 69 |
| 6 | 323 | 323 | 0 | 80 |
| 7 | 405 | 405 | 0 | 90 |
| 8 | 497 | 497 | 0 | 101 |
| 9 | 599 | 599 | 0 | 111 |
| 10 | 711 | 711 | 0 | 122 |
| 11 | 833 | 833 | 0 | 132 |
| 12 | 965 | 965 | 0 | 143 |
| 13 | 1107 | 1107 | 0 | 153 |
| 14 | 1259 | 1259 | 0 | 164 |
| 15 | 1421 | 1421 | 0 | 175 |
| 16 | 1593 | 1593 | 0 | 185 |

**Term size is exactly `5n² + 17n + 41` for every `n` from 2 to 16, with residual zero at every
depth.** The `n = 1` row sits off the curve at 33 rather than 63, because a single `lintro` needs
no re-transform of an already-transformed derivation; the closed form describes the repeated case,
and the first step is the base case rather than a member of it.

**Heartbeats are linear**: 21 at depth 1 to 185 at depth 16, about 10.9 per level, with no
curvature.

The two together are the finding, and it is a two-part answer. The quadratic growth is in the term
the **kernel** must check; the **elaborator** pays only linearly, because the deduction theorem's
transform is structural rather than a re-elaboration. A long script is therefore cheap to write
and increasingly expensive to verify — the opposite of the usual tactic-cost shape, where a tactic
searches harder as the goal grows and the term it emits stays proportionate.

At the five-step threshold the question was originally posed at, the absolute cost is small: 251
term nodes and 69 heartbeats. Extrapolating the fit, a 50-deep script would be about 13,400 nodes
and a 100-deep one about 51,700 — large but not prohibitive. **On cost grounds the mode is usable
on long scripts and no rule change is called for.** That is the figure an adequacy gate can quote,
and the quadratic is the figure to quote with it: the cost is in checking, so a script that is
merely long is fine while a script that is long *and* re-elaborated often is not.

## The nested logical rewrite

The merged congruence kit (`lrewrite` / `lsimp`) promised a cost baseline and recorded none. This
is it: one implication transported through `d` nested scopes, the scope stack read outside-in.

| nested scopes `d` | scope stack | term size | Δ | heartbeats | axioms |
|---:|---|---:|---:|---:|---|
| 0 | (current point) | 1543 | — | 108 | `[propext]` |
| 1 | `□` | 1889 | +346 | 121 | `[propext]` |
| 2 | `□ G` | 2235 | +346 | 135 | `[propext]` |
| 3 | `□ G H` | 2581 | +346 | 152 | `[propext]` |
| 4 | `□ G H □` | 2927 | +346 | 162 | `[propext]` |

**Exactly +346 term nodes per nested scope level, linear, zero residual over `d = 0..4`.** That
is a law. Heartbeats rise with it, but not uniformly: the per-level steps are +13, +14, +17 and
+10, a **mean of 13.5 per level** rather than a fixed increment. The mean is the figure to quote,
and it is a mean, not a law — the term-node law is exact and the heartbeat figure is not.

Both halves of the finding matter, and the contribution's intuition was half right.

A single congruence certificate **is** large in absolute terms: 1543 nodes at depth 0, against 87
for a three-tactic modus-ponens script and 33 for a single `lintro`. That is roughly 18× a basic
script before any nesting at all, and it is the cost of assembling a certificate from proved
scope-transport rules rather than from a reflection principle.

But composition is **linear, not compounding**, so the certificates do not blow up. Each scope
adds a fixed 346 nodes regardless of how many are already there. Taking the two laws together,
`lintro`'s quadratic overtakes a nested rewrite at around depth 70, where `5n² + 17n + 41`
crosses `1543 + 346d`: below that, nesting a rewrite
is the more expensive thing to do; above it, nesting introductions is.

The kit is also **foundation-light where its rules are**: every row rests on `[propext]` alone.
The certificate is built from constructors and proved rules, and nothing in the transport reaches
a classical principle.

## The simplifier

| row | term size | heartbeats | axioms |
|---|---:|---:|---|
| `lsimp only` with 1 rule, 1 reduction | 1061 | 129 | `[propext, Classical.choice, Quot.sound]` |
| `lsimp only` with 2 rules, 2 reductions | 2413 | 299 | `[propext, Classical.choice, Quot.sound]` |

`lsimp` is the most expensive single step measured, which matches its bounded-search design: it
roughly doubles in both size and heartbeats between one rule and two.

Its classical axioms come from the **rule list**, not from the simplifier. `doubleNegationIff`
reaches classical machinery on its own, while `lrewrite` through four nested scopes — the same
congruence engine, driven by a user-supplied map instead of a rule set — stays at `[propext]`.
That attribution is checkable rather than asserted, because
`Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` pins both rows.

## Cost per tier

The architecture record asserts a separation between the views tier, which produces the same
judgment up to definitional equality or a cast, and the derivation tier, which builds a
derivation. The separation is measurable.

| tier | representative | term size | heartbeats | axioms |
|---|---|---:|---:|---|
| Views | `lfold diamond at provider` | 55 | 33 | `[propext]` |
| Views | `lfold diamond at provider; lunfold diamond` | 89 | 46 | `[propext]` |
| Derivation | `lstart; lapply; lexact` | 87 | 45 | `[propext]` |
| Derivation | `lintro; lexact` | 33 | 20 | `[propext, Classical.choice, Quot.sound]` |
| Derivation | `lrewrite` at depth 0 | 1543 | 108 | `[propext]` |
| Derivation | `lsimp only` with 1 rule | 1061 | 129 | `[propext, Classical.choice, Quot.sound]` |
| Derivation | `lsimp only` with 2 rules | 2413 | 299 | `[propext, Classical.choice, Quot.sound]` |

A views-tier step costs 55 to 89 nodes and stays at `[propext]`, because it changes how a formula
is presented rather than what has been derived. A derivation-tier step costs 33 to 2413 nodes at a
family-dependent axiom set. The ratio between the cheapest views step and the most expensive
derivation step measured is about 44×.

The one row that looks out of place is instructive: `lintro; lexact` is **smaller** than either
views row at 33 nodes, and it is the only cheap row that is not `[propext]`. Size and foundation
are independent axes. A step can be tiny and still reach the deduction theorem, and a step can be
large and reach nothing beyond `propext`.

## The acceptance corpus

48 positive acceptance scripts, measured as a corpus — **48 of the 109 positive acceptance
scripts that exist at the measured surface**, not all of them. The probe mirrors five modules
(`ProofModeTest` as it stood before the test-suite split, plus `ProofMode/BooleanTest.lean`,
`ProofMode/ModalBooleanTest.lean`, `ProofMode/TemporalBooleanTest.lean` and
`ProofMode/ModalTemporalBooleanTest.lean`). It does **not** mirror
`ProofMode/CarryingTest.lean` (13 positive scripts), `ProofMode/ModalTest.lean` (14),
`ProofMode/TemporalBooleanProgressTest.lean` (15), `ProofMode/TemporalTest.lean` (22) or
`ProofMode/TemporalZTimeTest.lean` (12) — 76 positive scripts that carry no cost figure here.
Every figure in this section is a figure about the 48, and a claim about "the corpus" made from
this table is a claim about 44% of it.

| | |
|---|---|
| Scripts | 48 |
| Term size, min / median / max | 15 / 335 / 4437 |
| Heartbeats, min / median / max | 25 / 80 / 674 |
| Total wall-clock elaboration | 371 ms |
| Closed by the mode's rules alone | 45 |
| Closed with a term-mode escape | 3 |

Axiom sets across the corpus:

| axiom set | scripts |
|---|---:|
| `[propext]` | 18 |
| `[propext, Classical.choice, Quot.sound]` | 26 |
| `[propext, Quot.sound]` | 4 |

The `[propext]`-only scripts are the ones built from `lstart`/`lapply`/`lexact`/`lsplit` and the
congruence kit; the classical ones are those that pass through `lintro`, `lcases` on a
disjunction, or a scope introduction. The four lighter `[propext, Quot.sound]` scripts are the TM⁺
ones, which measure *lighter* than their TM counterparts. Every one of these sets is pinned by a
`#guard_msgs` row in `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`, so this table cannot go
stale silently.

The spread is wide — 15 nodes to 4437, a factor of about 300 — and the top of it is entirely
rewriting across modal and temporal scopes: the three largest scripts are all from
`ProofMode/ModalTemporalBooleanTest.lean`, at 4437, 3917 and 3127 nodes. That is the nested
congruence certificate again, several at once in one fixture. The smallest, at 15 nodes, is a
single `lrewrite` with an explicit path and nothing else.

Size and heartbeats **decouple at the top of the corpus**, and this is where to read that off.
The heartbeat maximum, 674, belongs to the *3127*-node script — the third largest by term size —
while the 4437-node largest costs 208 heartbeats, under a third as much. The two columns rank the
corpus differently at the top, so neither is a proxy for the other: term size is what the kernel
must check, heartbeats are what the elaborator spent getting there, and a certificate can be big
and cheap to assemble or smaller and expensive.

**Why 48, and what 48 is 48 of.** A `#guard_msgs`-guarded negative fixture has no cost worth
recording — a script asserted to fail is not a script whose expense means anything — so only
positive scripts are measured. The count at the pinned surface:

```
grep -c '^example' Tests/BimodalTest/Automation/ProofModeTest.lean \
                   Tests/BimodalTest/Automation/ProofMode/*.lean
```

reports **213** `^example` declarations across those paths, of which **109 are positive** and
**104 are `#guard_msgs`-guarded**. The probe measures 48 of the 109. In this tree the same
command reports 423, the test suite having grown past the pinned surface; the 48 and the 109 are
figures about the pinned surface and say nothing about how much of this tree's suite the probe
mirrors. The per-module breakdown,
and which modules the probe does not mirror, are in
`specs/evidence/proof-mode-cost-baseline/README.md`.

One attribution caveat, recorded because it is not visible from the figures: 31 of the 48 mirrors
carry the probe's own source comment naming `Tests/BimodalTest/Automation/ProofModeTest.lean`,
and that module is now a pure import aggregator with zero `^example` declarations — the
test-suite split redistributed its fixtures into the `ProofMode/` subdirectory. The 48 measured
scripts are the probe's own copies and still elaborate, so no figure above is affected; but for
31 of them the source attribution no longer resolves to a live fixture location.

## Script against hand proof

One COMPARE record, for the only judgment in the corpus with both a proof-mode script and a
hand-built derivation of the same statement:

| | |
|---|---|
| Script length | 3 tactic invocations |
| Hand-proof length | 2 tactic invocations |
| Length ratio | 1.5 |
| Derivation built by the script | 3 nodes, height 1 |
| Reference derivation | 3 nodes, height 1 |

The script and the hand proof build the **same derivation**, node for node — which is what the
mode's own constraint requires: every tactic assembles native constructors and proved rules, and
nothing semantic stands in for a derivation. At this size the mode costs nothing in the
derivation it produces; the 87-node elaborated term against the hand proof's smaller one is the
cost of the elaboration machinery, not of the derivation. In brevity it costs **half again**: one
row, but a loss rather than the parity an earlier version of this page reported.

**Why that figure moved, since a changed number with no account is worse than no number.** Both
lengths are now derived by one traversal of the `tactic` syntax category over each declaration's
own re-parsed source range, where both were previously supplied by the caller as
`lengths 3 3`. The supplied pair was not a measurement error but a **unit** error: it counted
tactic invocations on the script side and *constructor applications* on the hand side, as this
page's own row label said, and divided one by the other. In a single unit the hand proof measures
2 — its two `by simp` membership obligations — against the script's 3.

The same change falsified 31 of the probe's 57 supplied tactic lists, the whole
`lintro`/`lexact` ladder among them: `i02` through `i16` each declared a count of 2, where the
derived counts run 3, 4, 5, …, 17. Those are the rows whose growth the ladder exists to exhibit,
and the figure that was supposed to exhibit it was a constant. Every count on this page is now
derived; see `docs/reference/diagnostics.md`'s **The length unit is derived, not supplied**.

One row is not a distribution of length ratios, and this document does not claim it is. A real
distribution needs a reference proof per statement, which is what the tableau pipeline's Extract
stage will supply.

**What this section does not supply to an adequacy gate.** A gate asking whether proof-mode
scripts are shorter than hand proofs *in aggregate* and *for a clear majority of entries*, with
*no entry needing a term-mode escape longer than its hand proof*, cannot be settled from this
page. Three specific gaps, named so nobody reads past them:

- **Aggregate and majority**: there is exactly **one** script-against-hand-proof comparison in
  the whole dataset, the row above. One row supports no aggregate and no majority-of-entries
  claim. 47 of the 48 measured scripts have no reference proof recorded at all.
- **The escapes**: the corpus contains **three** scripts closed with a term-mode escape, of
  escape sizes 1, 3 and 1 nodes. The dataset records each escape's own size and **no hand-proof
  length for any of them**, so "longer than its hand proof" is not a comparison this page can
  make for a single one of the three.
- **Coverage**: the 48 measured scripts are 48 of 109 positive acceptance scripts, so even a
  complete majority among the 48 would be a majority of 44% of the corpus.

A gate that needs those three things needs a reference proof per statement, which this baseline
does not carry. Quoting the cost figures above is sound; reading an adequacy verdict off them is
not.

**And the gate's own dataset inherits none of it.** The first-fragment adequacy sweep produces
its own dataset, at its own path, from its own selection of registered statements with a
reference proof each. It quotes this page for what this page measures — term size, heartbeats,
wall clock, axiom sets, and how the four grow with script length — and takes not one length
comparison from it. The three gaps above are therefore gaps in *this* page's reach, not debts the
sweep carries forward: a green figure here is not, and cannot be read as, a green gate.

## What this document does not claim

- **No semantic-tier figure.** A semantic mode is not in merged state, and the task this baseline
  answers names exactly the views and derivation tiers. There is nothing measured to report.
- **No cross-machine timing comparison, and no run-to-run one either.** `elab_ms` is wall clock
  on one host. It is reported so the figures are legible, never so two machines' numbers are
  compared. The spread is wide enough to matter *on the same host*: the corpus total above is
  371 ms from the provenance run, and an immediately following re-run of the same command on the
  same machine at the same commit measured 478 ms — about 29% higher, with every heartbeat and
  every term size identical between the two. So a reader reproducing this page should expect the
  wall-clock row to differ and should not read that as drift. `heartbeats` is the reproducible
  figure, and the `--json` route's two-run `cmp` contract is a contract precisely because it
  zeroes the timing fields.
- **No cross-instrument heartbeat comparison.** A heartbeat figure taken by `#reprove_record`
  includes the wrapper's own record assembly, and runs consistently larger than the same script
  measured by Mathlib's `#count_heartbeats in` — roughly twice as large on the `lintro` ladder.
  What is instrument-independent is the *shape* of the growth, and the shape is what every claim
  above rests on: exactly quadratic in term size for `lintro`, exactly linear in term size for
  nested rewriting, linear in heartbeats for both.
- **No pinned number.** Not one figure on this page is asserted by a `#guard_msgs` anywhere.
  Neither term sizes nor heartbeats are stable across a Lean or Mathlib bump, and a pinned timing
  figure is a brittle test dressed up as a measurement. Only the axiom sets are pinned, in the
  test library. This page is regenerated, not guarded.

## Related

- [diagnostics.md](../reference/diagnostics.md) — the record schema every figure here is carried
  in, field for field
- `specs/evidence/proof-mode-cost-baseline/README.md` — measurement conditions and the probe
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — the pinned axiom sets

---

[Back to Development](README.md)
