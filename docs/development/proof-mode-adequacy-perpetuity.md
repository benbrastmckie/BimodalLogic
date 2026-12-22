# Proof-mode adequacy, gate one

[Back to Development](README.md)

## Verdict: RE-PLAN

Gate one asked whether the derivation proof mode's scripts are shorter than the hand proofs they
replace. Over a fixed selection of 19 registered statements, measured in one unit on both sides:

| GO clause | Required | Measured | Verdict |
|---|---|---|---|
| Shorter in aggregate | script < hand | **148 against 82** (1.80× loss) | **fails** |
| Shorter for a clear majority | more than half of 19 | **4 wins** (2 ties, 13 losses) | **fails** |
| No escape longer than its original | escape ≤ original | **no entry needs an escape** | satisfied |

Two of the three clauses fail, so the verdict is **RE-PLAN**. It rests on the two length clauses
and **not** on the escape clause, which is satisfied: every one of the 19 entries closed, 15 by
the mode's rules alone and 4 with leaf automation, none with a term-mode escape and none left
open. A reader should not take RE-PLAN to mean the mode could not prove these statements. It
proved all of them. It proved them long.

A RE-PLAN verdict calls for review before any of the five records a GO would have opened is
started on an unrevised plan. The concrete recommendation per downstream record is at
[What each downstream record should change](#what-each-downstream-record-should-change).

### The rule set the verdict rests on, and the one admission

The gate measures the rules of the **scope chain**, the **leaf closer** and the **views tier**.
Neither the logical-rewriting tactics (`lrewrite`, `lsimp`) nor the contributed temporal rules
count toward the verdict: a richer rule set shortens scripts almost mechanically, and the
milestone that owns the contributed temporal rules hard-depends on a GO here, so admitting them
would let GO be earned using the rules GO authorizes. Each is measured instead on a **second run
of the same selection**, reported beside the first and counting toward nothing.

| Run | Rule set | Script | Hand | Wins | Ties | Losses |
|---|---|--:|--:|--:|--:|--:|
| **A** — the verdict | scope chain + leaf closer + views | **148** | **82** | 4 | 2 | 13 |
| B — reported only | A, plus the excluded rewriting and temporal rules | 146 | 82 | 4 | 2 | 13 |

Run B varies 2 of the 19 entries and takes run A's own script for the other 17, so the two
aggregates are over the same selection. It changes neither failing clause: two invocations saved
across nineteen entries, and not one win, tie or loss moved.

**One declaration from the excluded merge was admitted to run A: `ltemporalIntroKeeping`**, the
`ltemporal_intro … keeping` form, together with the carrying table in
`FormalSystem/Automation/ProofMode/Carrying.lean` it consults. This is stated here, beside the
ruling, so that no verdict is read as earned on an unqualified rule set.

The admission was necessary to make the gate measurable at all. The description mandates the six
principles P1–P6, and the plain core `ltemporalIntro` cannot open the scope any of them needs:
it accepts no `always` scope kind, and in the one scope kind it does accept it carries no `□`
premise. Both halves are asserted, with their exact messages, in
`specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean`:

- `ltemporal_intro always using [hb] as hk` is refused with ``expected `future` or `past` ``.
- `ltemporal_intro future using [hb] as hk`, with `hb : □φ`, is refused with
  `selected guarantee must have the matching G scope` — `using` selects only facts already headed
  by the scope's own operator.
- The same goal closes with `ltemporal_intro future using [] keeping [hb] as hk`.

Seven of the eight Perpetuity entries rest on the `keeping` form. Without it P1, P3, P4 and P7
would record `not_closed` — four of the eight Perpetuity rows, including three of the four
mandated principles in that group. **Every other declaration from that merge stays in run B.**

**The views tier is in scope and the rewriting tactics in neighbouring modules are not**, which
is an entanglement worth stating rather than discovering: `FormalSystem/Tactic/FormulaViews.lean`,
which hosts the views tier this gate does measure, arrived with the logical-rewriting contribution
and was extended by the temporal one.

## Provenance

- **Measured surface commit**: `964b900a98100c7138d93865b6fbce2d04ef7977`
- **The pinned commit is not in the history this page is committed to, and the figures are
  that commit's.** It
  is a commit of the development line the measurement was taken on. Every figure in this report
  — 19 entries, 15 closed by the rules, 4 with leaf automation, no term-mode escape, script 148
  against hand 82, 4 wins / 2 ties / 13 losses — is what the one command returns at that commit.
  The measured surface in this tree differs from the surface there, so none of them is a
  measurement of this tree. Run here, the command's staleness probe finds the pin and the
  surface's head different and exits 3 with "Nothing was measured". The figures describe this
  tree only once the command has been re-run with `--pin` at this surface's head and the line
  above advanced to match.
- **What a later run re-checks, and what it does not.** Against
  `scripts/proof-mode-adequacy-baseline.json` a run compares, per module, the landed entry count
  and the count closed by rules or with leaf automation, and exits 4 on a fall in either. The
  script and hand lengths and the win / tie / loss counts are printed by the run and compared
  with nothing: they are in no committed file, so a change in them shows only to a reader who
  sets the run's output beside this page.
- **The pin is shared with gate two.** `proof-mode-adequacy-temporal.md` carries the same
  `- **Measured surface commit**:` line, the one command reads the pin from the set of provenance
  documents, and two present documents that disagree are a refusal rather than a silent
  first-wins — so the two reports cannot drift into quoting figures taken against different code.
- **Toolchain**: Lean v4.33.0-rc1 (the `lean-toolchain` pin), Mathlib tag `v4.33.0-rc1`
  (resolved `79d0395a`)
- **Date**: 2026-11-29
- **Machine**: single host, library pre-built to completion, every elaboration run under the
  shared `.lake/build-guard.lock` held to exit

The pinned commit is the head of the **measured surface** — the mode's elaborators
(`FormalSystem/Automation/ProofMode/`), its tactic-independent rules
(`FormalSystem/Theorems/ProofMode/`), the views tier (`FormalSystem/Tactic/`), the diagnostics
library (`BimodalLib/Diagnostics/`), the pairing command (`BimodalLib/Pairing.lean`), the entry
modules (`BimodalLib/ProofMode/`) and the probe — not of the whole repository. A change to how
these figures are *reported* does not invalidate them; a change to what is *measured* does.

## Reproduction

```
bash scripts/proof-mode-adequacy-sweep.sh
```

That is the whole command, and at the pinned commit it prints the verdict table above. Its
**first** action is a staleness re-probe against the pin: if the measured surface's head is not
the pinned commit it exits 3 with "Nothing was measured", because a figure taken against
different code is worse than no figure. That is its result in this tree, for the reason under
[Provenance](#provenance).

**It measures two gates, and this one's coverage is a ratchet.** The same command measures the
linear-time selection reported at `proof-mode-adequacy-temporal.md` and reports the two gates'
aggregates separately, because their figures are not comparable; the pin is read from the set of
provenance documents, so two reports cannot drift into quoting figures taken against different
code. Every module's committed coverage lives in `scripts/proof-mode-adequacy-baseline.json`, and
a fall in this gate's own landed or closed entry count is a **reported regression** — exit 4,
naming the module, the baseline figure and the measured one — rather than a silently smaller
number in a later run. The ratchet covers those two counts and nothing else: the length figures
and the win / tie / loss counts above are re-printed by every run that gets past the staleness
probe, and no run compares them with a committed value.

It re-elaborates each entry module under `BimodalLib/ProofMode/`, plus the probe and the
aggregator `BimodalLib/ProofMode/Complete.lean` (whose `report_reference_descent` output the
baseline's tier column is cross-checked against on every run), and collects both gates' records —
one `reprove` and one `compare` per script, of which this gate's share is 19 run-A entries and 2
run-B variants — into
`data/proof-mode-adequacy-sweep.jsonl` with a `_metadata.json` sidecar whose `fields` array is
parsed out of `docs/reference/diagnostics.md`, so page and sidecar cannot drift. Both dataset
paths are **gitignored** (`/data` in `.gitignore`), exactly as the cost baseline's own dataset is:
the dataset is regenerated by the command, never committed, and nobody should look for a committed
copy.

Three things about the command are worth knowing before reading a figure off it.

**A plain `lake build` is not this command.** The emitters are `logInfo`, so their output appears
only when the module carrying them is itself elaborated. A cached build reports nothing, which
makes a green sweep indistinguishable from a skipped one.

**It elaborates the entry modules rather than a mirrored probe.** The precedent,
`scripts/proof-mode-cost-baseline.sh`, points one elaboration at one probe holding mirrored copies
of what it measures, because a heartbeat count can only be taken of an elaboration the counter
performs itself. That obstruction is real here too — `script_length` and `hand_proof_length` are
derived from the enclosed command's own syntax, which no import carries — but the mirroring is
not: the scripts this gate measures are themselves library modules carrying their own emitters.
Mirroring them would put the verdict on a second copy that can drift from the scripts the verdict
is about.

**Run membership is positional, not a field.** A run-B variant proves the same registered
statement as its run-A entry, so the two records agree on `statement` and `stage`, and the record
schema has no field naming the script; adding one would diverge from
`docs/reference/diagnostics.md`, which the sweep checks in both directions. Records are collected
in (module order, source order), and within a `(stage, statement)` group the first is run A. The
sweep refuses a group of three or more rather than guessing, and refuses an entry missing either
of its two records.

Two `--json` runs from the same commit are byte-identical; `cmp` on their output is the
determinism contract rather than a restatement of it.

## How length is measured, and why the unit decides the verdict

**One unit, both sides: tactic invocations, derived from syntax.** The script side is counted
inside `#reprove_record` from the wrapped command's own `Syntax`; the hand side by re-parsing the
reference declaration's own source range with `Lean.Parser.runParserCategory` and traversing the
same `tactic` syntax category. Neither figure is supplied by a caller, and that is load-bearing:
a caller-supplied pair can count tactic invocations on the script side and *constructor
applications* on the hand side and still divide one by the other, which is a unit error rather
than a measurement error and so invisible to any check on the arithmetic. See
[proof-mode-cost-baseline.md](proof-mode-cost-baseline.md)'s `## Script against hand proof` for
the one row where exactly that happened and what it cost.

**Hand-proof length is the declaration's own body. The closure is reported beside it, labelled.**
Counting a reference's closure while not counting the mode's own rule closure on the script side
would be incoherent, so body-only is the symmetric choice. The verdict is sensitive to it, and the
sensitivity is concentrated in one entry:

| Entry | Hand, body-only (the verdict's measure) | Hand, closure | Script |
|---|--:|--:|--:|
| P5 `perpetuity5` | **0** | 176 lines | 15 |
| P6 `perpetuity6` | **7** | 86 lines | 34 |
| B5 `classicalMerge` | **1** | 24 lines | 10 |
| M2 `diamond4` | **16** | 68 lines | 8 |

On body-only, P5 is a loss against a denominator of zero. On closure-inclusive it would be a large
win. The verdict takes body-only, and says so here rather than leaving the choice implicit.

**Three entries have a hand body of 0 and so are losses whatever the script does**: B2
`lceImpThm`, M1 `boxToPresent`, P5 `perpetuity5`. Their reference proofs are terms with no tactic
invocation. The majority clause is computed from `script_length` against `hand_proof_length`
**directly**, never from `length_ratio`, so these three count as the losses they are instead of
dropping out of the denominator as null-ratio rows. Their records carry `length_ratio: null` with
`reference_kind: "hand"`, which is how a zero denominator is told apart from an unmeasured row.

## The 19 entries: what each tests, and how it came out

`views` is the views tier (`lunfold`, `lfold`); every other tactic listed is the derivation tier.
`esc` is the escape size in elaborated nodes.

### Boolean fragment — 34 against 11, one win

| # | Entry | What it tests | Script | Hand | esc | Outcome | Class | Views | Derivation tier |
|---|---|---|--:|--:|--:|---|---|---|---|
| B1 | `Combinators.identity` | the minimal `lintro`/`lexact` pair — the floor every longer script is read against | **3** | 5 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lexact` |
| B2 | `ConnectDerived.lceImpThm` | `lcases` on a conjunction; also a zero-denominator row | 4 | **0** | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lcases`, `lexact` |
| B3 | `Combinators.pairing` | `lsplit` — conjunction introduction, the only entry that exercises it | 6 | 2 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lsplit`, `lexact` |
| B4 | `Propositional.casesRule` | `lcases` on a disjunction plus `lapply`; disjunction elimination is a result people need to write | 9 | 1 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lcases`, `lapply`, `lexact` |
| B5 | `ModalS5.classicalMerge` | `lhave` — the only entry that exercises it | 10 | 1 | 0 | `closed_with_leaf_automation` | `missing_rule` | — | `intro`, `lintro`, `lhave`, `lclose`, `lcases`, `lapply`, `lexact` |
| B6 | `Propositional.em` | `lclose` alone — the leaf closer's own row, the one entry whose reason *is* the closer | 2 | 2 | 0 | `closed_with_leaf_automation` | `missing_rule` | — | `intro`, `lclose` |

### ModalBoolean fragment — 28 against 39, three wins, the one fragment the mode wins

| # | Entry | What it tests | Script | Hand | esc | Outcome | Class | Views | Derivation tier |
|---|---|---|--:|--:|--:|---|---|---|---|
| M1 | `Perpetuity.boxToPresent` | `lmodal_use` alone — modal T, the minimal modal row; also a zero-denominator row | 3 | **0** | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lmodal_use` |
| M2 | `Perpetuity.diamond4` | opening a possible alternative, against the largest hand proof in the selection | **8** | 16 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lapply`, `lmodal_intro`, `lexact` |
| M3 | `Perpetuity.modal5` | `lmodal_intro … keeping`: carrying a `◇` fact through 5 into a `□` body | **4** | 6 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lmodal_intro`, `lexact` |
| M4 | `ModalS5.tBoxToDiamond` | `lmodal_intro possibility` — the plain path, which takes no scoped list | **4** | 12 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lmodal_intro`, `lmodal_use` |
| M5 | `Perpetuity.modalDualityNeg` | `lunfold`/`lfold` on `◇` as `¬□¬` — the views tier in a purely modal setting | 9 | 5 | 0 | `closed_by_rules` | — | `lunfold` | `intro`, `lintro`, `lapply`, `lmodal_intro`, `lexact` |

### ModalTemporalBoolean, Perpetuity section — 86 against 32, no win

| # | Entry | What it tests | Script | Hand | esc | Outcome | Class | Views | Derivation tier |
|---|---|---|--:|--:|--:|---|---|---|---|
| P1 | `Perpetuity.perpetuity1` | required; `ltemporal_intro always … keeping` over the `(□, △)` carrying row | 4 | 4 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `ltemporal_intro`, `lmodal_use` |
| P2 | `Perpetuity.perpetuity2` | required; selected for the three-way `▽` elimination | 6 | 2 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lapply`, `ltemporal_intro`, `lmodal_use` |
| P3 | `Perpetuity.perpetuity3` | required; the scope chain composing — modal `keeping` then temporal `keeping` | 5 | 4 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lmodal_intro`, `ltemporal_intro`, `lmodal_use` |
| P4 | `Perpetuity.perpetuity4` | required; selected for a `▽` elimination nested inside a modal scope | 9 | 8 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lapply`, `lmodal_intro`, `ltemporal_intro`, `lmodal_use` |
| P5 | `Perpetuity.perpetuity5` | required; the decisive zero-denominator row | 15 | **0** | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `lhave`, `lapply`, `lmodal_intro`, `ltemporal_intro`, `lmodal_use`, `lexact` |
| P6 | `Perpetuity.perpetuity6` | required; the longest script in the selection against the largest hand proof | 34 | 7 | 0 | `closed_with_leaf_automation` | `missing_rule` | — | `intro`, `lintro`, `lhave`, `lapply`, `lmodal_intro`, `lclose`, `ltemporal_intro`, `lmodal_use`, `lexact` |
| P7 | `Perpetuity.boxToFuture` | the `G` scope rather than the `△` scope; selected for the plain core `ltemporal_intro` | 4 | 3 | 0 | `closed_by_rules` | — | — | `intro`, `lintro`, `ltemporal_intro`, `lmodal_use` |
| P8 | `Perpetuity.bridge1` | selected for the only `▽` *introduction* in the selection | 9 | 4 | 0 | `closed_with_leaf_automation` | `missing_rule` | — | `intro`, `lintro`, `lapply`, `lmodal_intro`, `lhave`, `lclose`, `ltemporal_intro` |

Run B's two variants: P6 at 33 (one `lsimp only` in place of an `lhave`/`lclose` pair at the first
bridge) and P8 at 8 (the same substitution). Nothing else in the selection changes.

**The views tier earns one invocation across all 19 entries**, M5's `lunfold`, and `lfold` earns
none. `lintro` and `lapply` see through `Formula.diamond` and `Formula.neg` unaided, so M5 closes
in 8 without the tier and in 9 with the mandated `lunfold`; both figures are recorded in the entry
module, and the sweep reports the mandated 9. P8, the other entry the coverage survey assigned
`lunfold`/`lfold` to, uses neither.

### P6's escape variant, and why the escape clause is reported the way it is

A variant of P6 built from the acceptance script verbatim carries three raw term-mode escapes,
elaborating to 271, 339 and 161 — **771** in total, against a reference proof whose entire
elaborated value is **230**. Read as the measurement it is: on that script the gate fails all
three clauses, and even its largest single escape exceeds the whole reference.

All three escapes are unnecessary. Each falls to one pattern applied three times: take
the scope operator off the fact with `ltemporal_intro … using`, then hand the propositional leaf
to `lclose`. The escape-free script is 34 invocations with `escape_size` 0.

**Run A reports the escape-free script**, because an escape is by definition outside the rule set
the gate measures. The escape variant's figures are kept beside it in the entry module so the
clause is answerable in both directions, and they are the reason this report states the verdict as
resting on the two length clauses and does not claim the escape clause among its grounds.

## The structural cause, stated plainly

The hand proofs are short in this unit **because the library has already factored its own work.**
`perpetuity2`'s body is two invocations because it is `perpetuity1` contraposed. `perpetuity5`'s is
zero because it is one composition of `perpetuity4` with `persistence`. `classicalMerge` is one
invocation over a term-level combinator. A gate-one script may cite none of them — that is what
makes it a second proof rather than a restatement — so it rebuilds the composed structure every
time.

The comparison is therefore **a factored library against an unfactored script**, and the fragment
figures say so: the mode wins the one fragment where the hand proofs are themselves unfactored
tactic proofs (ModalBoolean, 28 against 39) and loses the two where they compose (Boolean 34
against 11, Perpetuity 86 against 32). This is the single most important thing the gate measured,
and it is also the obvious shape of any revision: **let scripts cite one another.**

The mechanical no-citation check that makes this honest is
`assert_no_reference_citation` in `BimodalLib/ProofMode/Complete.lean`. It reads each script's
elaborated value with `Lean.Expr.getUsedConstants` and rejects a citation of the script's own
paired statement — read off its `ReproofEntry` row rather than matched by name, so a rename cannot
slip past — or of anything under `FormalSystem.Theorems.Perpetuity`, where the statements of this
gate's largest fragment and the supporting lemmas that restate them both live. Its negative
control, `assert_reference_citation`, asserts that a deliberately citing declaration is *rejected*,
so a check that silently stopped firing would fail rather than pass as green. A forced build logs
`checked 21 proof-mode script(s) for reference citation` with no violation.

## What the cost baseline supplies, and the three clauses it cannot answer

[proof-mode-cost-baseline.md](proof-mode-cost-baseline.md), re-pinned for this gate, is the source
of every cost figure quoted about the mode: elaborated term size, heartbeats, wall clock, axiom
sets, and how the four grow with script length. Its headline results are that `lintro` nesting is
exactly quadratic in term size and exactly linear in heartbeats, and that nested logical rewriting
is exactly linear in both — so a long script is cheap to write and expensive to verify. Nothing in
this gate's measurement disturbs any of that, and all 19 entries rest on the same axiom set,
`[propext, Classical.choice, Quot.sound]`.

**It cannot answer one of this gate's three clauses, and that page says so in its own words.** The
three gaps, restated here so nobody reads a green figure there as a green gate:

- **Aggregate and majority**: the baseline carries exactly **one** script-against-hand-proof
  comparison. One row supports no aggregate and no majority-of-entries claim; 47 of its 48
  measured scripts have no reference proof recorded at all.
- **The escapes**: its corpus contains three scripts closed with a term-mode escape, of sizes 1, 3
  and 1 nodes, and records **no hand-proof length for any of them** — so "longer than its hand
  proof" is not a comparison that page can make for a single one of the three.
- **Coverage**: its 48 measured scripts are 48 of 109 positive acceptance scripts, so even a
  complete majority among them would be a majority of 44% of that corpus.

**This gate inherits none of those gaps**, because it does not take a single length comparison
from that page. It produces its own dataset, at its own path, from its own selection of registered
statements with a reference proof each, and the sweep's collector is deliberately separate: the
baseline's own collector asserts its key set against `docs/reference/diagnostics.md` in both
directions and would fail on foreign records.

## What a clean run is **not** evidence of

**No TM⁺ goal arose in this sweep, and that is a fact about the type rather than about the mode.**
`BimodalLib.TheoremEntry`'s statement field is `Formula`-only, so no registered entry can carry a
TM⁺ (`PlusFormula`) statement, and no script in this selection could have exercised the TM⁺
propositional closer however it was written. A clean run here is therefore **not** evidence that
the TM⁺ propositional closer gap has closed. That gap is untouched and unmeasured by this gate.

## Missing-rule list

Eight run-A rules the selection does not exercise, each with the measurement that falsified its
assigned home, plus two tactic-shape items. Every assignment came from the plan's
`### Rule coverage check`, and **the meta-finding behind the list is that every home there was
assigned from the shape of a rule's name against the shape of an entry, never from an attempted
script — and seven of the guesses were wrong.** A coverage survey done that way cannot tell a rule
the selection exercises from one it merely sounds applicable to. That is a finding about how to
choose a selection, and it should change how gate two's selection is fixed.

1. **`lstart`** — unusable against a closed registered statement, and the only item the plan
   predicted. There is no context hypothesis for it to name, so `linter.unusedTactic` emits
   `'lstart' tactic does nothing`, and `BimodalLib` is built under `--wfail`. Failure class
   `script_too_awkward`. **Proposed description**: a form of `lstart` that is a no-op *without*
   lint on a closed goal, so one script shape serves both the deduction form and the registered
   closed form. Pinned as an assertion in
   `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean`, so a later script cannot
   reintroduce the failure with a message nobody connects to this gate.
2. **`lleft` / `lright`** — assigned to B5. They introduce a disjunction *goal*, and the only
   selected entry with one is B6 `em`, which is not provable by choosing a side. **Proposed
   description**: no rule is missing; the *selection* is. Gate two needs a constructively provable
   disjunction goal.
3. **`lmodalCases`** — assigned to M2. It strips the goal's own `◇`, leaving `[◇φ] ⊢ φ` on a `◇`
   collapse, which is not what M2 needs. **Proposed description**: a `◇`-elimination that opens an
   alternative *without* consuming the goal's own modality.
4. **The plain core `ltemporalIntro`** — assigned to P7. Two measurements, the second sharper:
   `ltemporal_intro future using []` leaves `⊢[fc] φ` with an **empty** context, and the `△`/`▽`
   scope kinds do not exist in the core form at all. **Proposed description**: the core form should
   accept every scope kind the scope chain names, and should carry a `□` premise into a `G` scope
   without a separate `keeping` clause — i.e. `keeping` should be the default rather than an
   extension.
5. **`lsometimesCases`** — assigned to P2 and P4. The three branches do open and the present one
   closes in two invocations, but the past and future branches hand back `φ.somePast` /
   `φ.someFuture`, and `Formula.somePast φ` is `⊤ S φ` — a *since* formula, not an implication — so
   `lapply` is refused. Every `snce`/`untl` elimination is run B. This is not a selection with no
   entry of the right shape: it is a run-A rule two of whose three branches run A cannot read.
   **Proposed description**: a `▽` elimination whose branches hand back an implication the measured
   rule set can discharge, or the promotion of one `snce`/`untl` elimination into the in-scope set.
6. **`lsometimesIntro`** — assigned to P8. `bridge1`'s conclusion comes from *refuting* `□△φ`, so
   no time holds a witness for `▽¬φ`, and a `▽` introduction is exactly a witness rule. **Proposed
   description**: a `▽` introduction from a refutation rather than from a witness.
7. **`lfold`** — assigned jointly with `lunfold` to M5 and P8. M5 closed with `lunfold` alone and
   P8 used neither, so `lfold` has **no home in the selection at all**. **Proposed description**: a
   named-label form of `lunfold`/`lfold`, so a fold can name the view it is folding to instead of
   being inferred from the goal.
8. **Nine argument-linear view rows with no registered positions.**
   `FormalSystem/Tactic/FormulaPositions.lean`'s `positionNames` carries 16 rows — `imp`, `and`,
   `or`, `neg`, `box`, `stab`, `diamond`, `dstab`, `allFuture`, `allPast`, `someFuture`,
   `somePast`, `next`, `prev`, `untl`, `snce` — and falls through to `#[]` for every other
   operator. Nine of those others are argument-linear, so a positional transfer is well defined for
   each and simply absent: `kPlus`, `kMinus`, `sometimes`, `release`, `trigger`, and TM⁺'s `Will`,
   `will`, `Could`, `could`. **Proposed description**: a `positionNames` row and a `viewOperators`
   entry per operator. Confirmed by reading `positionNames` directly, which is a stronger check
   than the sweep could give: the sweep can only show that no script reached for one of the nine.

   **`always` is deliberately not a tenth.** It is not argument-linear — `always φ` expands to
   `allPast φ ∧ (φ ∧ allFuture φ)`, three occurrences of `φ` — so a single-position transfer is not
   well defined for it, and `positionChildren`'s own comment requires explicit unfolding rather
   than exposing an invisible primitive tree. That design decision has a measured consequence for
   run B, below.

## Run B's own finding: the rewriting comparison cannot be settled on this selection

**The excluded rewriting tactics save two invocations across all 19 entries**, and the reason is
structural rather than a shortfall in any one script. Two measurements fix it:

1. `lsimp only [doubleNegationIff]` does collapse `¬▽¬φ` to `△¬¬φ` in one invocation, where run A
   needs an `lhave` and an `lclose`. That is the whole of what the rewriting tier buys here, and it
   is bought twice — at P6's first bridge and at P8's.
2. **Neither `lrewrite` nor `lsimp` can reach inside an `△` scope at all.** `positionNames`
   registers no argument position for `always` or `sometimes`, and the refusal is direct:
   `lsimp only [doubleNegationIff] at h` against `h : △¬¬φ` is rejected with
   `lsimp made no decreasing change with the supplied rules`. Every remaining bridge in the
   Perpetuity fragment is a step *inside* an `△` scope, which is exactly where the tier cannot go.

So the comparison that was meant to establish the rewriting tactics' worth **cannot establish it
on this selection**, because the selection is about the one operator pair their position table does
not cover. That is a fact about the comparison, not a verdict on the tactics, and it is owed to the
record that owns the rewriting tier as well as to this report.

**The excluded temporal rules shorten nothing here.** The selection contains no `untl`, `snce`,
`next` or `prev` statement for them to act on. The one place they are reachable is the pair of
branches a `▽` elimination leaves behind, which hand back `⊤ S φ` and need a `snce`/`untl`
elimination — but that whole route is 13 invocations or more against P2's 6, so it cannot shorten
the script it would be used in. Recorded as attempted and reasoned from measured branch states, not
as untried.

## A gap in the failure-class list

The six failure classes — missing rule, missing tactic for an existing rule, automation too weak,
script too awkward, too slow, defect in the mode — have **no member for "the mode has no rule for
this leaf, and automation is the right answer"**. `missing_rule` is carried as the closest fit by
B5, B6, P6 and P8, and it reads as a defect where the measurement is a design boundary: a
propositional leaf inside a modal or temporal scope is exactly what a leaf closer is for. Four of
the 19 entries are mislabelled by the vocabulary rather than by the measurement. **Proposed
addition**: a seventh class, "closed at the intended boundary", for an entry whose leaf automation
is the designed route rather than a shortfall.

## What this gate did not cover

### The ten Perpetuity supporting lemmas filed at `TemporalBoolean`

`alwaysDne`, `alwaysDni`, `alwaysToFuture`, `alwaysToPast`, `alwaysToPresent`, `futureKDist`,
`pastKDistFromFuture`, `pastPresentFutureToAlways`, `temporalDualityNeg`, `temporalDualityNegRev`.

Each is a supporting lemma of the Perpetuity principles, and each is **outside this gate's three
declared fragments** for a reason that is about the statement rather than about the lemma's role:
their statements name no modal operator, so the fragment profiler files them at `TemporalBoolean`,
and this gate declares Boolean, ModalBoolean and the Perpetuity section of ModalTemporalBoolean.
All ten are **gate two's inheritance** — the temporal-slice sweep — and belong in its selection,
not in an enlargement of this one.

### The five deliberately excluded in-scope Perpetuity rows — the first candidates for enlargement

`bridge2`, `boxToBoxPast`, `boxDiamondToFutureBoxDiamond`, `boxDiamondToPastBoxDiamond`,
`persistence`. Each exercises a rule a selected entry already covers, and `persistence` is the
composition of M3 and P1 and would repeat both — so each would have repeated a measurement already
taken, which the method forbids. They are **in** the declared fragments, and they are the first
place to enlarge the selection when a later sweep shows something unexercised.

`boxToPast` is excluded on a different ground: it would repeat P7's measurement with the temporal
direction mirrored. Recorded as covered-by-symmetry rather than as a gap.

## What each downstream record should change

RE-PLAN holds five records until each is revised. The recommendation is the same shape in every
case, because they all rest on the same falsified premise — that a richer rule set is what stands
between the mode and a shorter script. The measurement says the rule set is not the binding
constraint: **composition is.**

- **The record that would let the mode be adopted after this verdict.** Revise first, and revise
  its criterion: adoption cannot rest on brevity against a factored library. Either let scripts
  cite one another — which makes a script a second proof of a *composition* rather than of a
  statement in isolation, and needs its own no-citation rule — or change the criterion to one the
  measurement supports: coverage, axiom profile, and the derivation actually built.
- **The linearity case-analysis record** and **the dense and real-time rules record.** Both add
  rules. Neither should be dispatched expecting a length improvement: the excluded rules that
  already exist bought two invocations across nineteen entries. Revise the claimed benefit to
  coverage of statements run A cannot reach at all, which is a real and measured gap (items 5 and
  6 of the missing-rule list).
- **The nested intro-patterns record.** This is the one whose premise the measurement *supports*,
  and it should be strengthened rather than weakened. Its strengthening is Boolean-family:
  conjunction and disjunction destructuring to any depth, an anonymous form, and a correct refusal
  where a derived operator's disjunctive reading is degenerate. Item 4 above is **not** its brief
  — a pattern layer filed under the Boolean family does not reach modal or temporal operators —
  and is filed separately as `proof_mode_core_temporal_intro_scope_kinds` under the bimodal scope
  core milestone, carrying item 4's own terms: `keeping` should be the default and the core form
  should accept every scope kind the chain names. The P6 escape story bears on the pattern layer,
  showing that one intro pattern applied three times replaces three term-mode escapes.
- **The stability-entries record**, which a GO would have opened. It stays closed. Nothing measured
  here speaks to it either way, and it should not be dispatched on this gate's evidence.

One further item, for the repository that owns the agent-system source store rather than for a
record here: a task that adds `register_theorem` or `reprove` rows owes a `library-index.sh` run
in the same phase, because `BimodalLib/INDEX.md`'s `## Second proofs` count is generated from those
rows. This plan honored the condition by declaring the index in every row-adding phase; the
condition itself belongs in the lean extension's own plan-authoring guidance, filed in the
repository whose filesystem holds that source directory.

## Related

- [proof-mode-cost-baseline.md](proof-mode-cost-baseline.md) — what the mode's scripts cost, and
  the three clauses that page cannot answer
- [../reference/diagnostics.md](../reference/diagnostics.md) — the record schema every figure here
  is emitted in, and the source the sweep's sidecar `fields` array is parsed from
- [../user-guide/derivation-proof-mode.md](../user-guide/derivation-proof-mode.md) — the mode's
  user guide
- `BimodalLib/ProofMode/` — the 19 run-A scripts, the 2 run-B variants, and the no-citation check
- `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean` — the two obstructions this verdict
  rests on, as assertions rather than as prose
