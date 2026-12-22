# Proof-mode adequacy, gate two: the linear-time rule set

The second adequacy gate for the derivation proof mode. Gate one
(`proof-mode-adequacy-perpetuity.md`) measured the perpetuity selection and returned RE-PLAN on
brevity. This gate measures the **linear-time** rule set — Until and Since introduction,
contraction and expansion, the linearity case split, the step and invariance rules at integer
time, the two induction families, the `△`/`▽` scope rules and the carrying table — against a
selection of 38 registered statements fixed before any script was written.

## Verdict: SPLIT, and the split is the result

Gate two has no pass/fail clause of its own; it reports. What it reports is that the single
aggregate gate one took is the wrong unit, and that taking it correctly reverses the sign:

| Aggregate | Entries | Script | Hand | Win / tie / loss | Zero-denominator |
|---|--:|--:|--:|---|---|
| **Tier I — independent, adequacy** | 17 | **142** | **160** | 6 / 1 / 10 | 3 of 17 (17.6%) |
| Tier II — ancestor, packaging | 16 | 118 | 89 | 3 / 1 / 12 | 7 of 16 (43.8%) |
| (both folded together — **not a figure to quote**) | 33 | 260 | 249 | 9 / 2 / 22 | 10 of 33 (30.3%) |

The adequacy half is **shorter in aggregate**: 142 invocations against 160. It is also a loss for
a clear majority of its individual rows, 10 of 17. Both are true, and a report that quoted either
alone would be reporting a preference rather than a measurement. The folded figure — 260 against
249, a loss — is the figure gate one would have produced, and it is wrong in the specific way that
matters: the 16 tier-II rows are each a second proof of a statement that a rule its own script
invokes descends from, so their lengths measure how well the mode *packages* a derivation the
library already has, and folding them in reports the library's own factoring as the mode's reach.

The three largest wins in the whole selection are all tier II — `unfoldForward` 7 against 38,
`z1Schema` 6 against 29, `unfoldBackward` 4 against 14 — and every one of them is circular.
Excluding them is what the tier partition is for.

### What the two clauses disagreeing actually means

A rule set can be shorter in total and worse on most statements at once, and the mechanism is
visible in the per-entry table below: the mode's wins are large and few, its losses small and
many. Six tier-I wins save 81 invocations between them; ten tier-I losses cost 63. The mode wins
where the library had to assemble a derivation by hand, and loses where the library composed one
it already had. That is gate one's own structural finding, reproduced on a disjoint selection, and
gate two adds the controlled instance that settles it — see **The same statement, twice** below.

## Provenance

- **Measured surface commit**: `964b900a98100c7138d93865b6fbce2d04ef7977`
- **The pinned commit is not in the history this page is committed to, and the figures are
  that commit's.** It is a commit of the development line the measurement was taken on, and the
  measured surface in this tree differs from the surface there. Every figure in this report is
  what the one command returns at the pinned commit; none is a measurement of this tree. Run
  here, the command's staleness probe exits 3 with "Nothing was measured". The figures describe
  this tree only once the command has been re-run with `--pin` at this surface's head and the
  line above advanced to match.
- **What a later run re-checks.** Per module, the landed entry count and the count closed by
  rules or with leaf automation, against `scripts/proof-mode-adequacy-baseline.json`, and the
  tier column against the computed descent. The script and hand lengths and the win / tie /
  loss counts in the tables below are printed by the run and compared with no committed value.
- **Toolchain**: Lean v4.33.0-rc1 (the `lean-toolchain` pin), Mathlib tag `v4.33.0-rc1`
  (resolved `79d0395a`)
- **Date**: 2026-11-30
- **Machine**: single host, library pre-built to completion, every elaboration run under the
  shared `.lake/build-guard.lock` held to exit
- **Gate one, re-run beside this gate rather than quoted from its own report**: the same command
  measures both gates. At the commit above, gate one run A returns **19 entries, script 148
  against hand 82, 4 wins / 2 ties / 13 losses, 15 closed by rules, 4 with leaf automation, 0
  term-mode escapes, verdict RE-PLAN** — identical to its recorded figures, so this is a
  reproduction and not a re-measurement. Run B returns 146 against 82 with the same 4 / 2 / 13,
  varying 2 of the 19 entries. A divergence would have been reported here as a regression, not
  absorbed as a new baseline.

The pinned commit is the head of the **measured surface** — the mode's elaborators
(`FormalSystem/Automation/ProofMode/`), its tactic-independent rules
(`FormalSystem/Theorems/ProofMode/`), the views tier (`FormalSystem/Tactic/`), the diagnostics
library (`BimodalLib/Diagnostics/`), the pairing command (`BimodalLib/Pairing.lean`), the entry
modules (`BimodalLib/ProofMode/`) and the probe — not of the whole repository. A change to how
these figures are *reported* does not invalidate them; a change to what is *measured* does. The
pin is read from the set of provenance documents, this one and gate one's, and two present
documents that disagree are a refusal: one command measures both gates at one surface commit, so
two reports cannot drift into quoting figures taken against different code.

## Reproduction

```
bash scripts/proof-mode-adequacy-sweep.sh
```

That is the whole command, and it prints both gates' aggregates and the per-module table. Its
**first** action is a staleness re-probe against the pin: if the measured surface has moved it
exits 3 with "Nothing was measured". It then re-elaborates every entry module under
`BimodalLib/ProofMode/`, the probe, and the aggregator `BimodalLib/ProofMode/Complete.lean`,
collecting 108 records into `data/proof-mode-adequacy-sweep.jsonl` with a `_metadata.json`
sidecar whose `fields` array is parsed out of `docs/reference/diagnostics.md`. Both dataset paths
are gitignored; the dataset is regenerated by the command and never committed.

Two further exit statuses belong to this gate:

- **Exit 4, coverage regression.** Every module's landed entry count and closed-entry count are
  committed in `scripts/proof-mode-adequacy-baseline.json`, and a fall in either names the
  module, the baseline figure and the measured one. A fragment already swept cannot lose coverage
  silently. The check compares landed against landed; `entries_planned` is reported and never
  compared, because a planned entry that cannot land is a measured fact about the rule set rather
  than a regression in it.
- **Exit 5, the tier column disagreeing with the computed descent.** The tier of every row is
  parsed from `report_reference_descent`'s own output and cross-checked against the baseline's
  column on every run. The column is a measurement, not a maintained opinion.

An ordinary run never writes the baseline. Enlarging it is `--update-baseline` and nothing else.

## The 33 entries that landed

Columns are gate one's own. **Script** is the script's tactic-invocation count and **Hand** the
reference proof's; a bold figure is the shorter of the pair. `esc` is the term-mode escape size,
0 throughout. **Tier** is computed, not asserted.

### `TemporalBoolean/Base.lean` — the linearity and rule-home block, 13 entries

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| T1 | `DerivedAxioms.linearUntilLegacy` | I | `llinearity cases`, Until shape; CN re-associated left | 12 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `llinearity`, `lleft`, `lright`, `lexact` |
| T2 | `DerivedAxioms.linearSince` | II | `llinearity cases`, Since shape — the one rule shape research found with no measured home | 12 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `llinearity`, `lleft`, `lright`, `lexact` |
| T3 | `LinearityDerived.tempLinearity` | II | mandated by the record; a direct `Axiom.self_accum_until` (UF) user | 12 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `llinearity`, `lright`, `lleft`, `lexact` |
| T4 | `LinearityDerived.tempLinearityLegacy` | II | T3's disjunct rotation: whether the rule's output order survives it | 12 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `llinearity`, `lleft`, `lright`, `lexact` |
| T5 | `LinearityDerived.tempLinearityPast` | II | the Since-side mirror the record requires | 12 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `llinearity`, `lleft`, `lright`, `lexact` |
| T6 | `TemporalDerived.untilIntroRule` | II | `luntil intro`'s own registered shape | 6 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lexact` |
| T7 | `TemporalDerived.sinceIntroRule` | II | `lsince intro`, T6's mirror | 6 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lsince`, `lexact` |
| T8 | `DiscreteUnfolding.untilContractRule` | II | `luntil contract`'s own registered shape | 4 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lexact` |
| T9 | `DiscreteUnfolding.sinceContractRule` | II | `lsince contract`, T8's mirror | 4 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lsince`, `lexact` |
| T10 | `TemporalDerived.prevOfAllPastRule` | I | selected for `lstep past`, the only registered home it has — **and `lstep past` cannot close it** | 9 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lhave`, `ltemporal_intro`, `lsince`, `lexact` |
| T11 | `TemporalDerived.leadsToTransRule` | II | `lprogress trans` — budgeted for a refusal that **no longer reproduces** | 5 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lprogress`, `lexact` |
| T12 | `TemporalDerived.sometimesToOr` | II | `lsometimes cases`, the only registered statement on which it fires | 11 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lsometimes`, `lleft`, `lright`, `lexact` |
| T13 | `DiscreteUnfolding.unfoldBackward` | II | the backward unfolding half at `Base`, with the frame class fixed in the statement | **4** | 14 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lexact` |

**T10 is the most informative row in the module.** It was selected to exercise `lstep past` and
does not. `lstep past using [hH] as h` is refused — *"selected guarantee must have the matching Y
scope"* — because the `using` list instantiates a `Y`- or `X`-scoped guarantee and an `H`-scoped
fact is not one. `lstep past using [hY] keeping [hH] as hy hk` is accepted and leaves the body
goal `φ` with `hk : H φ`, the strict scope carried through temporal 4 rather than its instance at
the body point, so the body is unclosable. The entry nevertheless closes by a route that owes the
step rule nothing: `Y φ` is `S(⊥, φ)`, so `lsince event using` maps the Since event with a
past-scoped implication built by `ltemporal_intro past using [...]`. The record reads
`closed_by_rules` with no failure class, and correctly — the script did close by the mode's rules.
**A coverage figure read off the records alone would show `lstep past` as exercised. It is not.**
The row's tier is the same fact seen twice: because the script closed through `lsince event`, its
closure never reaches `prevOfAllPastRule`, so the computed partition files it tier I where a
hand-maintained column would have filed it under the rule it was selected for.

**T11 is a measurement that was taken twice and changed.** The research sweep measured
`lprogress trans` refusing this shape with *"the supplied first step has a different leads-to form
than the goal"*, and this gate's own risk table expected the family to stay unexercised. The
refusal does not reproduce: `lprogress trans using h1` is accepted and leaves exactly the
persistent second step. The `lprogress` family is **exercised**, and the earlier refusal is
recorded as superseded rather than carried forward.

### `TemporalBoolean/Connect.lean` — the independent Base block, 3 entries

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| C1 | `TemporalDerived.orToSometimes` | I | all three `lsometimes` introduction directions in one script | 7 | **2** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lcases`, `lsometimes` |
| C2 | `TemporalDerived.pastCollapse` | I | `ladvance` — the only entry that exercises it | 4 | **1** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `ladvance`, `lexact` |
| C3 | `DiscreteUnfolding.unfoldTableBackward` | I | the unfolding table's backward half — a predicted win that is a loss, and why | 25 | **14** | 0 | `closed_with_leaf_automation` | `missing_rule` | `intro`, `lintro`, `luntil`, `lcases`, `lleft`, `lright`, `llinearity`, `lrewrite`, `lhave`, `ltemporal_intro`, `lclose`, `lexact` |

**C3's 25 against 14 is explained by one missing rule.** T13's near-identical statement closes in
four invocations because its antecedent is literally what `luntil contract` reduces an Until goal
to. This statement's antecedent distributes the `X` over the conjunction — `X g ∧ X(U g e)` — and
**the mode has no rule for that distribution as a fact**. `lstep future`, which would shift both
`X` guarantees to the adjacent point, refuses at this frame class: *"integer-time reasoning
requires FrameClass.ZTime ≤ FrameClass.Base"*, and the statement is fixed at `Base`. What closes
it instead is `llinearity cases` on the two `X` facts read as the Until facts they are, which
yields the conjoined event plus two degenerate cases carrying a `⊥` conjunct. Three findings come
out of it: the `X`-over-conjunction distribution is missing; `lstep`'s integer-time gate is
stricter than the statements the library proves at `Base` require; and `llinearity cases` is
usable as a general Until-conjunction combiner, which is more than it was built for.

C1 also settles a watched question negatively. It was the candidate for `lleft`/`lright`'s
in-fragment registered home, and it is not one: its disjunction is in the *antecedent*, so the
script reads it with `lcases` and never introduces one. The pair's only registered home anywhere
is L1/L2 below.

### `TemporalBoolean/ZTime.lean` — the discrete-unfolding block, 7 of 8 entries

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| D1 | `DiscreteUnfolding.unfoldForward` | II | `luntil expand` — **the largest win in either gate**, and circular | **7** | 38 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lleft`, `lright`, `lexact` |
| D2 | `DiscreteUnfolding.z1Schema` | II | `linduction future`, the Z1 backward-induction schema | **6** | 29 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `linduction`, `lexact` |
| D3 | `DiscreteUnfolding.untilExpandRule` | II | D1's shape frame-parametrically, with the certificate as an explicit hypothesis | 7 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lleft`, `lright`, `lexact` |
| D4 | `DiscreteUnfolding.sinceExpandRule` | II | `lsince expand`, D3's mirror | 7 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lsince`, `lleft`, `lright`, `lexact` |
| D5 | `DiscreteUnfolding.succIndicatorAt` | II | `lstep future` into a tautologous leaf; the one entry needing `noncomputable reprove` | 3 | 3 | 0 | `closed_with_leaf_automation` | `missing_rule` | `intro`, `lstep`, `lclose` |
| D6 | `DiscreteUnfolding.noBlockingTriple` | I | selected for `luntil induction`, the only registered statement it applies to — **and the rule cannot close it** | **13** | 15 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lleft`, `lright`, `lstep`, `lcases`, `lexact` |
| D7 | `DiscreteUnfolding.unfoldTableForward` | I | the `X`/`∧` distribution in the **goal** direction, against C3's fact direction | **13** | 16 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `luntil`, `lleft`, `lright`, `lsplit`, `lstep`, `lcases`, `lexact` |

**D1 and D2 are the two largest wins in the selection and both are tier II.** Fifteen proof-mode
rules descend from `unfoldForward`, `untilExpandCases` among them, and
`futureBackwardInduction` — the rule `linduction future` emits — is proved from `z1Schema`. The
scripts that beat their reference proofs 7 to 38 and 6 to 29 are those derivations repackaged.
These two rows are the clearest case in the gate for why the tiers are reported apart.

**D6 shows that `luntil induction` has no registered home it can close.** The rule is accepted and
assembles cleanly: the goal supplies the conclusion `C = U(r,p) ∨ U(s,q)`, the fact its guard and
event, and two obligations come back — the one-step premise `X(p ∨ (q ∧ C)) → C` now, and the same
premise under strict `G`. Neither is dischargeable. The premise needs the disjunction **split under
the `X`**: `lcases hX as h₁ h₂` → *"lcases expected an object conjunction or disjunction"*;
`ltemporal_cases hX using [] as hb` → *"expected a strict future or past eventuality goal"*. The
missing rule is exactly `X(A ∨ B) → (X A ∨ X B)`, valid on integer time where `X` is a function.
The strict-`G` obligation is worse: the surviving Until fact cannot enter the scope at all —
`ltemporal_intro future using [] keeping [h]` → *"`keeping` carries only G, □-scoped facts into the
G scope; q.untl p needs its own preservation rule"*, the same missing plain-fact preservation row
the `ConnectDerived` rows below are refused on, met here from the other direction. The entry closes
by one-step expansion instead. So the rule has exactly one applicable registered statement in the
whole in-scope pool and refuses it, and the gate therefore cannot measure it at all.

**D7 beside C3 isolates the shape of the `X`/`∧` gap.** With the conjunction in the *goal*,
`lstep future using [hContinue]` is exactly the rule for it: the goal `X g` becomes `g` at the
adjacent point with the `X`-stripped `hContinue : g ∧ U g e` available. One direction of the
distribution is a two-line consequence of generalized Next K; the other has no rule at all.
Either row alone would have read as a property of its statement.

### `TemporalBoolean/Perpetuity.lean` — gate one's inheritance, 5 entries

Gate one's report assigned these rows here by name. All five are independent **and** have tactic
reference proofs, which is rare in this pool — the densest source of honest brevity rows in it.

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| P1 | `Perpetuity.alwaysDne` | I | double negation elimination under `△`, through `ltemporal_intro always` | **4** | 23 | 0 | `closed_with_leaf_automation` | `missing_rule` | `intro`, `lintro`, `ltemporal_intro`, `lclose` |
| P2 | `Perpetuity.alwaysDni` | I | P1's dual — whether the mode's `△` symmetry matches the library's | **4** | 23 | 0 | `closed_with_leaf_automation` | `missing_rule` | `intro`, `lintro`, `ltemporal_intro`, `lclose` |
| P3 | `Perpetuity.futureKDist` | I | generalized K on the future side, as a rule rather than an axiom | **6** | 20 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `ltemporal_intro`, `lapply`, `lexact` |
| P4 | `Perpetuity.pastKDistFromFuture` | I | P3's past mirror, **verbatim** under `future ↦ past` | 6 | **4** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `ltemporal_intro`, `lapply`, `lexact` |
| P5 | `Perpetuity.temporalDualityNeg` | I | the duality step the scope chain must rebuild without citing it | 8 | **2** | 0 | `closed_with_leaf_automation` | `missing_rule` | `intro`, `lintro`, `lhave`, `ltemporal_intro`, `lclose`, `lapply`, `lexact` |

**The two pairs answer differently, and that is what this module measured.** The `△` pair is
symmetric on both sides — 4 against 23 twice, the same ratio to three places — although the
library's two proofs are independent of each other. The K pair is not: P3 wins 6 to 20 and P4
loses 6 to 4, with **identical scripts** bar the direction keyword. The loss therefore measures
the reference proof, not the mode. `pastKDistFromFuture` is four tactics because reflecting the
future row the library already has is the cheapest proof in the module.

It would be easy to read `pastCollapse` (C2), `sinceExpandRule` (D4) and P4 together as "the
mode's past side is primitive, so past-side rows are its best wins". P4 says they are not, and
names the actual variable: **primitiveness on the mode's side decides the script; factoring on
the library's side decides the ratio.** Where the library's future row was proved from scratch,
reflecting it is a large saving the mode cannot match; where that row was already cheap,
reflection is pure overhead and the mode draws level.

Note also that P1, P2 and P5 are all carried by `lclose` rather than by a temporal rule. Their
wins are split between the scope rule and the leaf closer, and neither should be read as the scope
rule's own.

### `ModalTemporalBoolean/Base.lean` — the rows gate one left out, 3 entries

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| M1 | `Perpetuity.persistence` | I | the scope chain's carrying form on the longest independent tactic reference proof in the pool | **7** | 31 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lhave`, `lmodal_intro`, `ltemporal_intro`, `lmodal_use`, `lexact` |
| M2 | `Perpetuity.boxToPast` | I | the past-side modal-temporal bridge, beside the `boxToFuture` gate one measured | 4 | 4 | 0 | `closed_by_rules` | — | `intro`, `lintro`, `ltemporal_intro`, `lmodal_use` |
| M3 | `Perpetuity.bridge2` | I | the second bridge row, rebuilt rather than composed | 12 | **4** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lapply`, `ltemporal_intro`, `lmodal_intro`, `lmodal_use`, `lexact` |

**M1 is the single best test in either gate.** Every other candidate for the longest reference
proof is either an ancestor of a rule its script would invoke or has a term reference proof. This
one is neither, so its 7 against 31 cannot be explained away as packaging or as a zero
denominator.

**M2 against gate one's own figure gives the directional comparison cleanly.** Gate one measured
`boxToFuture` at 4 against 3; this is 4 against 4. The mode's two directions cost *identically*,
while the library's past proof costs one tactic more than its future proof — the `simp only`
normalization its reflection needs. The mode is very slightly better on the past side, by exactly
the normalization it does not pay.

### `Boolean/Linearity.lean` — the fragment crossing, 2 entries

| # | Entry | Tier | What it tests | Script | Hand | esc | Outcome | Class | Derivation tier |
|---|---|---|---|--:|--:|--:|---|---|---|
| L1 | `LinearityDerived.orInlThm` | I | `lleft`'s only registered home anywhere | 4 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lleft`, `lexact` |
| L2 | `LinearityDerived.orInrThm` | I | `lright`'s only registered home anywhere | 4 | **0** | 0 | `closed_by_rules` | — | `intro`, `lintro`, `lright`, `lexact` |

Both are zero-denominator rows and were known to be before they were written; their value is that
`lleft` and `lright` are now exercised against registered statements rather than only inside a
larger script's branch. Note what the citation ban must permit for them to count at all:
`lleft` emits `FormalSystem.Theorems.Propositional.orIntroL` into the script's own value, which is
why `Propositional` is a deliberate omission from `bannedNamespaces`.

The library's two proofs are *not* mirrors — `orInlThm` is a three-constant composition and
`orInrThm` a single `Axiom.prop_s` instance, because the disjunction is `¬A → B` — and the mode is
blind to the asymmetry, with two identical scripts. That asymmetry is invisible in the ratio
column, because both denominators are 0; it is a small argument for carrying the
zero-denominator share in the summary rather than in a footnote, which this report does.

## The 5 selected entries that did not land

The selection fixed 38 entries. 33 landed; these 5 did not, and **each one is here with the
tactic that refused it and that tactic's message verbatim**, because a gate that quietly reduced
its selection to what measured would be unreadable.

| # | Entry | Refusing tactic | Message |
|---|---|---|---|
| 14 | `ConnectDerived.connectPast` (`φ → HFφ`) | `ltemporal_intro past using [] keeping [hp]` | *"`keeping` carries only G, □-scoped facts into the G scope; φ needs its own preservation rule"* |
| 15 | `ConnectDerived.connectFuture` (`φ → GPφ`) | `ltemporal_intro future using [] keeping [hp]` | the same refusal, future scope |
| 16 | `ConnectDerived.fHImp` (`F(Hψ) → ψ`) | `ltemporal_cases h using [] as hb` | *"expected a strict future or past eventuality goal"* — the goal `ψ` is not eventual |
| 17 | `ConnectDerived.untlBotFalseThm` (`U(X,⊥) → ⊥`) | `lclose`; then `ltemporal_cases`; then `luntil expand` | *"lclose cannot close this leaf: its propositional skeleton is not a tautology"*; *"expected a strict future or past eventuality goal"*; and `luntil expand` refused on its `FrameClass.ZTime ≤ fc` side condition, which this schematic statement cannot supply |
| 27 | `DiscreteUnfolding.dfSchema` (`(Hφ ∧ φ ∧ F⊤) → F(Hφ)`) | `luntil contract`, `lleft`, `lstep future using [] keeping [hH] as hk` | *"`keeping` carries only G-scoped facts into the X scope; φ.allPast needs its own preservation rule"* |

Entry 27's two further routes also refuse, and one of them refuses **correctly**:
`ltemporal_cases hF using [] keeping [hH] as hb hk` on the `F⊤` conjunct gives *"`keeping` carries
only G, □-scoped facts into the G scope; φ.allPast needs its own preservation rule"* — and it
should, because the `F⊤` witness is not the immediate successor and `Hφ` genuinely does not
survive to an arbitrary future point without `Gφ`. DF is about discreteness, and an eventuality
rule cannot see it. `luntil intro` on the eventual goal is a measured no-op loop, leaving `G ⊤`
beside the unchanged original goal.

So entry 27's gap is specific and nameable, and it is **not** the one entries 14-17 fail on. The
carrying table (`FormalSystem/Automation/ProofMode/Carrying.lean`) has rows `G → G`, `G → X`,
`H → H`, `H → Y`, `□ → □`, `◇ → □`, `□ → G`, `□ → H`, `□ → △` and two TM⁺ stability rows. It has
no `H → X` row, and it could not soundly have one: `Hφ` at the successor needs `φ` at the present
as well, so the rule is the conjunction `(Hφ ∧ φ) → X(Hφ)` — `prevAllPast` composed with
`Axiom.enrichment_until` — which is not a carrying rule at all. **The mode has every strict
temporal transport and no discrete one-step past transport.**

## The `ConnectDerived` floor: not met, and the seven rows that establish it

The record requires at least four entries registered from each of `TemporalDerived.lean`,
`ConnectDerived.lean` and `LinearityDerived.lean`. **The `ConnectDerived` floor of four was not
met, and 0 entries from that module landed.** Every one of the seven in-scope `ConnectDerived`
rows is refused by the mode. Four of the seven were selected; the other three were tested as
substitutes, which is what makes "there was no easier entry to substitute" checkable rather than
asserted.

| In-scope `ConnectDerived` row | Selected? | Refusing tactic | Message |
|---|---|---|---|
| `connectPast` (`φ → HFφ`) | entry 14 | `ltemporal_intro past … keeping [hp]` | *"`keeping` carries only G, □-scoped facts into the G scope; φ needs its own preservation rule"* |
| `connectFuture` (`φ → GPφ`) | entry 15 | `ltemporal_intro future … keeping [hp]` | the same refusal, future scope |
| `fHImp` (`F(Hψ) → ψ`) | entry 16 | `ltemporal_cases h using [] as hb` | *"expected a strict future or past eventuality goal"* |
| `untlBotFalseThm` (`U(X,⊥) → ⊥`) | entry 17 | `lclose` / `ltemporal_cases` / `luntil expand` | *"lclose cannot close this leaf: its propositional skeleton is not a tautology"*; *"expected a strict future or past eventuality goal"*; frame-class side condition unsatisfiable at a schematic statement |
| `discretePropagateBwd` (`X⊤' → H X⊤'`) | no — substitute | `ltemporal_intro past … keeping` | the plain-fact preservation refusal again |
| `discreteSymmFwd` | no — substitute | `luntil intro` | reduces the Until goal to `G ⊥` plus `F ⊤'`, and `G ⊥` is unprovable |
| `discreteSymmBwd` | no — substitute | `luntil intro` | the same reduction, mirrored |

The refusals fall into exactly two groups, and both are rule-set gaps rather than accidents of
these statements:

1. **No carrying row admits a plain, unscoped fact into a `G` or `H` scope.** The carrying table
   has rows for `G`- and `□`-scoped sources and none for an unscoped formula — which is precisely
   the connection principle (US/NP) that `connectPast`, `connectFuture` and
   `discretePropagateBwd` *are*. The mode cannot state them.
2. **Nothing eliminates an Until at an arbitrary frame class.** `untlBotFalseThm` needs the
   eventuality an Until fact carries, and the leaf closer refuses a non-tautologous skeleton, the
   eventuality rule refuses a non-eventual goal, and the expansion rule requires
   `FrameClass.ZTime ≤ fc`. `fHImp` is refused on the goal shape for the same reason.

The floor was broken deliberately and on a recorded decision, with the refusals taken as the
gate's result for the fragment in place of four more closing scripts. Nothing in this report
treats it as met. Note what the refusals are *not*: they are not evidence against the US axiom,
which the library derives these rows from; they are evidence that the mode cannot reach a
statement whose content is the axiom itself.

## The apparatus finding: a coverage figure counts only what closed

This is a finding about the gate, not about the rule set, and it reaches every future measurement
gate in this repository.

**The `not_closed` outcome is structurally unreachable from an entry module.** Three mechanisms
force it jointly:

1. `BimodalLib/Pairing.lean` elaborates a script against the **type of its registered statement**
   and rejects an unresolved metavariable, so an entry with no proof is not a declaration at all
   and has no `ReproofEntry` pairing row.
2. `BimodalLib/Diagnostics/Emit.lean`'s `#reprove_record … in <command>` form requires an
   **enclosed command that elaborates** before it emits anything.
3. The zero-sorry gate (C3) forecloses the only remaining route.

So `not_closed` exists in the record schema (`BimodalLib/Diagnostics/Record.lean`) and cannot be
produced by the only thing that writes records. The consequence is sharp: **a coverage figure read
off `data/proof-mode-adequacy-sweep.jsonl` counts only the entries that closed.** The dataset
reports `not_closed: 0` on every module in both gates, and that 0 is a property of the apparatus,
not a result.

Two things follow, and both are implemented rather than merely noted. The sweep prints the
structural-zero statement in its own output beside the column, and it reports
**planned-against-landed** per gate from `entries_planned` in
`scripts/proof-mode-adequacy-baseline.json` — gate two planned 38, landed 33, difference 5 — which
is the only place in the measurement where an excluded entry appears at all.

**The general lesson**: give the record emitter a declaration-free path *before* selecting entries
you expect to fail. This gate selected five entries it could not record and had to carry them in
prose, in the plan's exclusion tables, and in the entry modules' own docstrings instead.

## The circularity finding

43% of the candidate pool is circular: **66 of the 154 in-scope registered entries are ancestors
of some proof-mode rule**, meaning the rule a script would invoke descends from the registered
statement the script is a second proof of. Every natural home for a linear-time rule is in this
class. That is why the selection is two-tiered and why the tiers are reported apart.

Measured on what actually landed: **16 of gate two's 33 entries are tier II**, and over both
gates' 54 paired scripts the partition is 18 ancestor to 36 independent, 0 exhausted.

`assert_no_reference_citation` does **not** catch this, and that is not a defect in it. It reads
**direct** constants only, so a script whose tactic emits a proof-mode rule that itself descends
from the registered statement cites nothing, passes green, and is nevertheless a repackaging of
the derivation it is measured against. A green citation check certifies exactly one thing: that
the author cited nothing banned.

The partition is therefore **computed**, by `report_reference_descent` in
`BimodalLib/ProofMode/Complete.lean`, over each script's whole transitive constant closure, and
it logs rather than throws — an ancestor entry is deliberate, and a `throwError` there would make
the deliberate half of a selection unlandable. Its walk is bounded by an explicit `descentFuel`
and exhaustion is a **third reported outcome**, never a collapse into "did not reach", because a
silent `false` from an exhausted walk would read as independence and so as adequacy. The sweep
cross-checks the baseline's tier column against this output on every run and exits 5 on a
disagreement, so the column cannot drift into a maintained opinion.

Two rows show the value of computing it. T10 was filed by the selection under the step rule it
was meant to exercise and is independent, because it closed through a different route entirely.
T1 (`linearUntilLegacy`) is independent while its Since mirror T2 (`linearSince`) is an ancestor:
`llinearity cases` on the Until shape emits a rule built from `Axiom.linear_until` directly, while
`linearSince` is itself the `ofReflect` route the rule takes. A hand-maintained column would have
got both wrong.

## The `LinearityDerived` floor: met by crossing the fragment clause

Only **three** `LinearityDerived` rows are registered in the stated scope — `tempLinearity`,
`tempLinearityLegacy`, `tempLinearityPast` — against a floor of four. `orInlThm` and `orInrThm`
are declared in the same module and registered at `Boolean/Base`, bringing the count to five by
**crossing the fragment clause**. The crossing is stated rather than passed off as in-fragment.

The alternative candidate, `density` at `Dense`, crosses the *frame-class* clause instead, and the
dense-time rules belong to a record still in research — a worse crossing, not a better one. The
crossing also discharged a recorded gate-one gap: `lleft` and `lright` had no registered home
anywhere, and these two statements are the only one in the whole registry.

## The same statement, twice: the comparison's own zero-sum

The gate's sharpest single result is a pair of rows, not an aggregate.

`alwaysDni` (P2) is a **0.173 win**: 4 invocations against 23. `temporalDualityNeg` (P5) is a
**4.0 loss**: 8 against 2. P5 *is* P2 contraposed — its reference proof is `alwaysDni` plus a
contraposition, two tactics — and `alwaysDni` is in `bannedNamespaces`, so the script must rebuild
inside the `△` scope exactly what the library composes. `bridge2` (M3) is the same effect at 12
against 4, where the reference proof cites four lemmas every one of which is banned.

Nothing about the mode changed between those rows. **A length comparison between a factored
library and an unfactored script measures the factoring**, and the citation ban is what makes that
unavoidable rather than a choice: a second proof that may cite the library's own intermediate
results is not a second proof. This is gate one's structural finding with a controlled instance
attached, and it belongs in the headline of any future adequacy gate rather than in its tail.

The honest consequence for reading the tier-I aggregate: 142 against 160 is a comparison against
a library that has factored its own work, and the mode comes out ahead anyway.

## Zero denominators, as a headline

**10 of the 33 landed entries (30.3%) have a reference proof with no tactic block at all**, so
`hand_proof_length` is 0 and the row is an automatic loss whatever the script does. Within the
tiers: 3 of 17 tier I (17.6%), 7 of 16 tier II (43.8%).

The share is reported here rather than in a footnote because it bounds what the brevity figures
can mean. Across the whole in-scope pool the share is far worse — **98 of 154 entries (64%)** have
a term reference proof — which is why the selection deliberately over-weighted the rows with
tactic bodies and why the five `TemporalBoolean/Perpetuity.lean` rows were worth a module of their
own.

Length is counted in tactic invocations on both sides. A term reference proof has none, and
counting its constants instead would compare two different units; reporting 0 and saying so is
the honest option.

## The measured absence of tableau-admitted temporal entries

The description asked for entries admitted by the theorem-library tableau pipeline to be included
where they exercise something the hand proofs do not. **None is in scope, and that is measured
rather than worked around.** The six admitted rows in `BimodalLib/Theorems/Enumerated/Base.lean`
were generated with `--fragment Boolean --max-complexity 5 --atoms 2`, and all six are stated at
`DerivationTree FrameClass.Base []` over Boolean connectives only — not one of their statements
carries a temporal operator. A pipeline run at a temporal fragment is named as a follow-up below.

## Missing-rule and missing-selection list

Every item is either resolved in this gate or carries a proposed follow-up. Items are ordered by
what the measurement says they cost.

### Missing rules

1. **No carrying row admits a plain, unscoped fact into a `G` or `H` scope.** The highest-value
   item on this list: it refuses three `ConnectDerived` rows outright
   (`connectPast`, `connectFuture`, `discretePropagateBwd`) and blocks `luntil induction`'s
   strict-`G` obligation at D6. The row is the US/NP connection principle itself, so it is not a
   small addition. **Follow-up**: *Add a plain-fact preservation row to
   `FormalSystem/Automation/ProofMode/Carrying.lean`'s `carryRules`, with its proved rule in
   `FormalSystem/Theorems/ProofMode/`, admitting an unscoped formula into the `G` and `H` scopes
   under the US/NP connection principle; then re-prove `ConnectDerived.connectPast`,
   `connectFuture` and `discretePropagateBwd` in `BimodalLib/ProofMode/TemporalBoolean/Connect.lean`
   and raise that module's `entries` in `scripts/proof-mode-adequacy-baseline.json`.*
2. **Nothing eliminates an Until at an arbitrary frame class.** Refuses `untlBotFalseThm` and
   `fHImp`. `luntil expand` requires `FrameClass.ZTime ≤ fc`, `ltemporal_cases` requires an
   eventual goal, and `lclose` requires a tautologous skeleton. **Follow-up**: *Add a
   frame-class-free Until elimination rule to `FormalSystem/Automation/ProofMode/Temporal.lean`,
   opening the eventuality an `U(g,e)` fact carries against a non-eventual goal, with its proved
   rule beside the existing `untilExpandCases`; re-prove `ConnectDerived.untlBotFalseThm` and
   `fHImp`.*
3. **No discrete one-step past transport `(Hφ ∧ φ) → X(Hφ)`.** Refuses `dfSchema` (entry 27).
   Distinct from item 1: the sound rule is a conjunction, not a carrying row, and the `H → X`
   carrying row it would be mistaken for does not exist because it would be unsound.
   **Follow-up**: *Add a one-step past-transport rule to
   `FormalSystem/Automation/ProofMode/TemporalZTime.lean`, taking `Hφ ∧ φ` to `X(Hφ)` at
   `FrameClass.ZTime ≤ fc` — the composition `DiscreteUnfolding.prevAllPast` with
   `Axiom.enrichment_until` — and re-prove `DiscreteUnfolding.dfSchema` in
   `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean`.*
4. **No rule splits `X` over a disjunction, `X(A ∨ B) → (X A ∨ X B)`.** This is what blocks
   `luntil induction`'s one-step obligation at D6, and it is valid on integer time where `X` is a
   function. **Follow-up**: *Add an `X`-over-disjunction splitting rule at `FrameClass.ZTime ≤ fc`
   to `FormalSystem/Automation/ProofMode/TemporalZTime.lean`, and re-attempt
   `DiscreteUnfolding.noBlockingTriple` through `luntil induction` so the induction rule gets a
   measured home.*
5. **No rule distributes `X` over a conjunction as a fact, `X A ∧ X B → X(A ∧ B)`.** Measured at
   C3, where it is the whole of the 25-against-14 gap. The goal direction is already covered by
   `lstep future` (D7). **Follow-up**: *Add an `X`-conjunction merge rule, usable at
   `FrameClass.Base` rather than only at `ZTime`, and re-prove
   `DiscreteUnfolding.unfoldTableBackward` in `BimodalLib/ProofMode/TemporalBoolean/Connect.lean`
   expecting its script to fall from 25 invocations toward T13's 4.*
6. **No way to instantiate a strict `G`/`H` fact at the adjacent point from inside an `lstep`
   body.** Measured at T10: `lstep past using [hY] keeping [hH]` carries `H φ` intact through
   temporal 4 rather than supplying its instance, so the body is unclosable and `lstep past` is
   left unexercised by its own registered statement. **Follow-up**: *Give `lstep`'s `keeping`
   clause an instantiating variant that supplies a strict `G`/`H` fact's value at the adjacent
   point, and re-prove `TemporalDerived.prevOfAllPastRule` through `lstep past` so the past step
   rule is measured by the statement selected for it.*
7. **`lstep`'s integer-time gate is stricter than the statements the library proves at `Base`
   require.** Measured at C3: `lstep future` refuses with *"integer-time reasoning requires
   FrameClass.ZTime ≤ FrameClass.Base"* on a statement the library proves at `Base`.
   **Follow-up**: *Determine whether the `generalizedNextK` rule `lstep` emits needs the
   integer-time certificate at all, and if not, relax `integerTimeGate` for the `using`-only path
   in `FormalSystem/Automation/ProofMode/TemporalZTime.lean`.*
8. **No registered home for the invariance rule.** `linvariant future`/`past` is exercised by the
   acceptance tests in `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` and by no
   registered statement, because the forward-invariance rule itself is unregistered.
   **Follow-up**: *Register `FormalSystem.Theorems.ProofMode.forwardInvariant`'s statement shape
   in `BimodalLib/Theorems/TemporalBoolean/ZTime.lean` and add the entry to
   `BimodalLib/ProofMode/TemporalBoolean/ZTime.lean`, so the invariance rule has a measured home.*
9. **`lsince induction` has no registered home at all**, and `luntil induction`'s only applicable
   one refuses it (D6). Both halves of the generalizing Until/Since induction family are therefore
   unmeasured by the gate. **Follow-up**: *Resolve item 4 first, then register a Since-side
   statement the induction rule applies to and add both entries, so the family is measured rather
   than named.*

### Mode defects that are not rule gaps

10. **`ltemporal_intro always` is reachable only through the `keeping` form.** The plain
    `using`-only form (`FormalSystem/Automation/ProofMode/Modal.lean`) routes through a direction
    parser accepting `future` and `past` only and refuses `always` with *"expected `future` or
    `past`"*; the `keeping` form (`FormalSystem/Automation/ProofMode/Temporal.lean`) routes through
    a second parser that accepts it. Every `△` introduction in
    `BimodalLib/ProofMode/TemporalBoolean/Perpetuity.lean` therefore carries a vacuous
    `keeping []`, and the user guide's own example happens to pass a non-empty list and so never
    exhibits the restriction. **Follow-up**: *Make the `using`-only `ltemporal_intro` accept
    `always` by routing it through `Temporal.lean`'s own direction parser, add an acceptance test
    for the bare form, and drop the vacuous `keeping []` from every script that carries one.*
11. **`lclose` cannot use a derivation named by `lmodal_use … as h`.** Measured at M3: with the
    goal `[□φ] ⊢ ¬¬φ` and `hphi : φ` named, `lclose` refuses — *"lclose cannot close this leaf: its
    propositional skeleton is not a tautology, so no propositional closer applies"* — because it
    reads the **object context's** skeleton and a named derivation is not a context entry. The
    refusal is correct; the asymmetry is undocumented. **Follow-up**: *Either let `lclose` admit
    named derivations as additional leaf premises, or document the named-derivation/context-entry
    distinction in `docs/user-guide/proof-mode/closing.md`, with a fixture pinning the refusal.*
12. **The citation ban does not cover `FormalSystem.Theorems.ContextualProofs`.** That module holds
    `connectFutureCtx` and `untilFCtx`, which restate two of the excluded statements and would
    close entries 15 and 17 as raw term escapes while passing the direct-constant check. **No
    script in either gate takes that route**, verified mechanically: `grep -n 'ContextualProofs'`
    returns nothing in any of gate two's six entry modules. It is a follow-up rather than an edit
    here because widening the list in `BimodalLib/ProofMode/Complete.lean` re-elaborates all 54
    existing scripts against it. **Follow-up**: *Add `FormalSystem.Theorems.ContextualProofs` to
    `bannedNamespaces` in `BimodalLib/ProofMode/Complete.lean` and re-elaborate every entry
    module, repairing any script the widened list rejects for what its tactics emit rather than for
    what its author wrote — the `Propositional` omission is the precedent for that distinction.*
13. **The record apparatus has no declaration-free emitter**, so a refusal cannot be recorded as
    data (see the apparatus finding above). **Follow-up**: *Add a declaration-free record form to
    `BimodalLib/Diagnostics/Emit.lean` that emits a `not_closed` record from a statement name plus
    a failure class and message, with no enclosed command; extend the bidirectional field
    assertion in `scripts/proof-mode-adequacy-sweep.sh` to cover it; and re-record this gate's five
    unlanded entries as data rather than prose.*

### Missing selection

14. **No temporal tableau-admitted entries exist to include.** All six rows in
    `BimodalLib/Theorems/Enumerated/Base.lean` were generated at `--fragment Boolean` and none of
    their statements carries a temporal operator. **Follow-up**: *Run the theorem-library tableau
    pipeline at a temporal fragment, register the admitted entries, and add to
    `BimodalLib/ProofMode/TemporalBoolean/` those that exercise a rule the hand-proof selection
    does not — the pipeline's generated-entry admission rule must compare against the whole
    existing registry, not only against what the run has admitted.*
15. **Whole-judgment time reflection (`ltime_reflect`) is not forced by any registered statement**
    in this selection; it appears in no landed script's `distinct_tactics`. It is exercised by the
    acceptance tests alone. **Follow-up**: *Identify or register a statement whose only proof-mode
    route is `ltime_reflect` and add the entry, so the tactic has a measured home rather than a
    test-only one.*
16. **`lleft`/`lright` still have no *in-fragment* registered home.** The watched candidate
    `orToSometimes` (C1) is not one — its disjunction is in the antecedent — so the pair's only
    home anywhere is the Boolean-fragment crossing at L1/L2. **Follow-up**: *Register a temporal
    statement whose goal is a disjunction the mode must introduce, so the pair is exercised
    in-fragment and the `LinearityDerived` floor can be met without crossing.*

### Resolved in this gate rather than carried

- **`lprogress trans`'s refusal does not reproduce** (T11). The family is exercised; the earlier
  measurement is superseded, not carried forward as a gap.
- **`lsometimes cases` has a registered home**: T12, and it is the only one.
- **`ladvance` has a registered home**: C2.
- **`lleft`/`lright` have a registered home**: L1 and L2, out of fragment.

## Follow-ups

Sixteen proposed task descriptions are given inline above, one per numbered item, each citing
durable anchors — a declaration name, a module path, a record heading — and no task number. The
four highest-value, in the order the measurement ranks them:

1. The plain-fact `G`/`H` preservation row (item 1): three refused `ConnectDerived` rows plus
   `luntil induction`'s strict-`G` obligation.
2. The frame-class-free Until elimination (item 2): two more refused rows.
3. The `X`-over-disjunction split (item 4): the only thing standing between `luntil induction` and
   its single applicable registered statement.
4. The declaration-free record emitter (item 13): without it, no future gate can record a
   refusal as data, and every one will carry its failures in prose as this one does.

Items 1 and 2 land in `FormalSystem/{Theorems,Automation}/ProofMode/`, which a concurrent record
on the dense and real-time rules holds; they are sequenced after it rather than beside it.

## What this gate did not cover

- **The dense and real-time fragments.** `FrameClass.Dense` and `FrameClass.RTime` statements are
  out of scope by the selection's own frame-class clause, and their rules belong to a record still
  in research.
- **The `TM⁺` language.** Every entry here is a `DerivationTree` over `Formula`; this gate
  measures no stability rule (`⊡`, `⟐`) and no `PlusDerivationTree` path. Nine TM⁺ entries are
  measured separately, outside this command and its baseline, in `proof-mode-sweep-stability.md`.
- **Run B.** Gate one ran a second variant set to report the excluded rule set beside the admitted
  one. That merge has landed, so there is one rule set to measure and a second namespaced run would
  measure nothing. No `RunB` namespace is introduced here.
- **The remaining 121 in-scope registered entries.** The selection is 38 of 154, over-weighted
  toward rows with tactic reference proofs; the other 116 are mostly zero-denominator rows whose
  brevity comparison cannot say anything.

## Related

- `proof-mode-adequacy-perpetuity.md` — gate one, the perpetuity selection, verdict RE-PLAN
- `docs/reference/diagnostics.md` — the record schema both gates emit, asserted in both directions
- `docs/user-guide/derivation-proof-mode.md` — the mode's own user guide
- `BimodalLib/ProofMode/README.md` — what each build invariant certifies and what it does not
- `scripts/proof-mode-adequacy-sweep.sh` — the one command, and
  `scripts/proof-mode-adequacy-baseline.json` — the committed coverage ratchet
