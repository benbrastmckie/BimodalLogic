# Research Report: Task #951

**Task**: 951 - Proof mode: dense and real-time rules
**Started**: 2026-11-29T00:00:00Z
**Completed**: 2026-11-29T00:00:00Z
**Effort**: Full scoped research, with rule shapes established by compilation rather than argument
**Dependencies**: 947 (`proof_mode_reprove_perpetuity`, `completed`, verdict RE-PLAN — admitted under the settled route in `.decisions.json`), 950 (`proof_mode_split_shared_test_and_guide_files`, `completed`)
**Sources/Inputs**: - `records/proof-mode-architecture.md`; `docs/development/proof-mode-adequacy-perpetuity.md`; `specs/state.json`; `FormalSystem/Theorems/LinearityDerived.lean`, `DedekindDerived.lean`; `FormalSystem/ProofSystem/Axioms.lean`, `DerivedAxioms.lean`, `Derivation.lean`; `FormalSystem/Automation/ProofMode/{Meta,Temporal,TemporalZTime,Rewriting,RuleRegistry}.lean`; `FormalSystem/Theorems/ProofMode/{TemporalZTime,PlusTemporalZTime,PlusRules,Boolean}.lean`; `Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean`; `docs/user-guide/proof-mode/temporal-ztime.md`; `scripts/check-proof-mode-error-coverage.sh` + its manifest; `scripts/check-module-invariants.sh`; four `lean_run_code` probes
**Artifacts**: - `specs/951_proof_mode_dense_and_real_time_rules/reports/02_dense-real-time-rules-coverage.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Every rule this task needs compiles today.** Ten declarations — four TM rules (DN at Dense;
  PU, SEP, CO at RTime), their four TM⁺ copies, and two polarity mirrors — were written out and
  elaborated through `lean_run_code`, all with **zero diagnostics**. Feasibility is measured, not
  argued, and the plan can take the signatures verbatim.
- **One of those ten is new to the repository.** Past density (`H H φ → H φ` at Dense) does not
  exist in the tree and is derivable in three lines by time reflection from the existing
  `LinearityDerived.density`. The architecture's polarity-completeness rule ("a family module
  with a box rule and no diamond rule is incomplete") makes it owed, and PU's past mirror is
  already in the tree as `DerivedAxioms.priorSGap`, so the RTime module owes that rule too. The
  task description names four rules; the architecture implies **six**.
- **The coverage criterion the settled route installs is satisfiable and measurable here.** The
  derivation proof mode carries frame-specific rules at `ZTime` only; **zero** at Dense and
  **zero** at RTime. Seven Dense/RTime-gated statements exist in the tree and not one is
  reachable by any current script. That is the coverage denominator, and it is a strictly
  stronger measure than the brevity clause it replaces.
- **The frame gate generalizes for free, but its diagnostic rows do not.** `resolveRuleParameters`
  is already frame-class-generic, so `integerTimeGate` becomes one `frameGate` with no new
  decision machinery. Measured in a scratch copy: moving its three `throwError` sites out of the
  declaration named `integerTimeGate` turns `check-proof-mode-error-coverage.sh` red with six
  findings. The manifest rows must migrate in the same phase.
- **One scope gap and one filing tension, both for plan time.** `frameGate` cannot live in
  `Meta.lean` (which this task's `file_scope` declares) because `Meta.lean` is upstream of
  `resolveRuleParameters`; and the architecture files PU and SEP at `TemporalRTime` while its own
  purity rule, read on conclusions, would send them to an interaction module.

## Context & Scope

The task asks for a pure rule plus a tactic for each of DN at `Dense` and PU, SEP and CO at
`RTime`, each tactic's frame certificate (`Dense ≤ fc` / `RTime ≤ fc`) solved when reflexive and
otherwise surfaced as an ordinary Lean goal, with tests at a concrete and at an abstract frame
class, in both TM and TM⁺.

**The dependency gate was settled before this dispatch, not re-opened by it.**
`.decisions.json` records the route: restate the record's benefit as coverage rather than
brevity, then re-dispatch research. This report executes that route and specifies what coverage
means operationally for these rules (see `## Decisions`). The named obligation is discharged —
the coverage criterion the adequacy document prescribes for this record by name is both
satisfiable and measurable against live code, as the findings below establish — so no blocking
decision is returned.

**Evidence tier, stated rather than implied.** Rule feasibility is established by elaboration:
four `lean_run_code` probes, each reported with its diagnostic list. Gate behaviour is
established by running the gates — `check-proof-mode-error-coverage.sh` (baseline and two
negative variants, the negatives against scratch copies so no tracked file was written) and
`check-module-invariants.sh --emit-inventory --check`. The `lean-lsp` index was used only through
`lean_run_code`; no `lean_local_search` result is relied on as proof of absence. No full
`lake build` was run: the probes compile against the existing `.olean`s, which establishes that
each declaration elaborates, not that the project builds with the files added.

## Findings

### Codebase Patterns

**The frame-coverage gap, measured.** `TemporalZTime` (plus `PlusTemporalZTime` on the rules
side) is the only frame-class-suffixed family in either `FormalSystem/Theorems/ProofMode/` or
`FormalSystem/Automation/ProofMode/`. The Dense/RTime-gated statements that exist in the tree,
every one of them unreachable from the proof mode today:

| Statement | Location | Gate |
|---|---|---|
| `Axiom.dense_indicator` | `FormalSystem/ProofSystem/Axioms.lean` (`minFrameClass = .Dense`) | Dense |
| `LinearityDerived.density` (DN) | `FormalSystem/Theorems/LinearityDerived.lean:140` | `Dense ≤ fc` |
| past density (`H H φ → H φ`) | **does not exist**; derived in this report | `Dense ≤ fc` |
| `Axiom.prior_U_gap` (PU) | `FormalSystem/ProofSystem/Axioms.lean:410` (`minFrameClass = .RTime`) | RTime |
| `DerivedAxioms.priorSGap` (PS, PU's past mirror) | `FormalSystem/ProofSystem/DerivedAxioms.lean:261` | `RTime ≤ fc` |
| `Axiom.sep` (SEP) | `FormalSystem/ProofSystem/Axioms.lean:421` (`minFrameClass = .RTime`) | RTime |
| `DedekindDerived.coDerived` (CO) | `FormalSystem/Theorems/DedekindDerived.lean:374` | `RTime ≤ fc` |

**The rule shapes, as compiled.** The architecture's purity rule is *conclusion-keyed* — "purity
is a property of a rule's conclusion, and a foreign connective may appear freely in its
premises" — so an object-language implication moves to the Lean metalevel arrow, exactly as
`generalizedNextK` and `futureBackwardInduction` already do in the ZTime family. All four TM
rules elaborated with zero diagnostics in one probe:

```lean
def denseAllFuture (hFrame : FrameClass.Dense ≤ fc) {φ : Formula}
    (h : Γ ⊢[fc] φ.allFuture.allFuture) : Γ ⊢[fc] φ.allFuture

def continuity (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hStep : Γ ⊢[fc] (φ.allPast.imp φ.allPast.someFuture).always)
    (hPast : Γ ⊢[fc] φ.allPast) : Γ ⊢[fc] φ.allFuture

def priorUGap (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hUntil : Γ ⊢[fc] Formula.untl φ Formula.top)
    (hGap : Γ ⊢[fc] φ.neg.someFuture) :
    Γ ⊢[fc] Formula.untl φ (Formula.or φ.neg (Formula.kPlus φ.neg))

def separation (hFrame : FrameClass.RTime ≤ fc) {φ : Formula}
    (hNow : Γ ⊢[fc] φ.kPlus)
    (hNoLast : Γ ⊢[fc] (Formula.kPlus (Formula.and φ (Formula.untl φ.neg φ))).neg) :
    Γ ⊢[fc] Formula.kPlus (Formula.and φ.kPlus φ.kMinus)
```

Each body is a single `ctxMp (thmIn …)` over the anchor — `LinearityDerived.density hFrame φ`,
`DedekindDerived.coDerived hFrame φ`, and `DerivationTree.axiom [] _ (Axiom.prior_U_gap φ) hFrame`
/ `(Axiom.sep φ) hFrame` with `andIntro` pairing the two premises. Because
`Axiom.prior_U_gap.minFrameClass = .RTime`, the `RTime ≤ fc` certificate is accepted at the axiom
site directly, with no lift.

**The TM⁺ copies are mechanical and were compiled as such.** `PlusTemporalZTime.lean`'s pattern —
state the TM rule on fresh atoms, then `substContext (.ofTMSubst σ d)` with
`consContextProofs`/`nilContextProofs` — carried all four rules with zero diagnostics. The probe
confirms `substPlus σ` commutes definitionally with `allFuture`, `allPast`, `someFuture`,
`always`, `imp`, `untl`, `or`, `and`, `neg`, `kPlus`, `kMinus` and `top`: no new commutation lemma
is needed for any of them, including the two Reynolds operators.

**Both polarity mirrors compiled, and one is new.** PU's past mirror is already available as
`DerivedAxioms.priorSGap`, so its rule is the same one-line shape. Past density is not in the
tree at all; it is the time reflection of DN and compiled clean:

```lean
def densityPast (hFrame : FrameClass.Dense ≤ fc) (φ : Formula) :
    ⊢[fc] φ.allPast.allPast.imp φ.allPast :=
  DerivedAxioms.ofReflect (LinearityDerived.density hFrame φ.reflectTime)
    (by simp [Formula.reflectTime, Formula.allFuture, Formula.allPast, Formula.neg,
      Formula.reflect_time_involution])
```

(The first attempt carried `Formula.top` in the `simp` list and drew an `unusedSimpArgs` warning;
since `BimodalLib` builds under `--wfail`, the four-lemma list above is the one to land.) SEP
needs no mirror: its conclusion already names both `K⁺` and `K⁻`.

**The frame gate needs one parameter, not new machinery.** `integerTimeGate`
(`FormalSystem/Automation/ProofMode/Temporal.lean:121`) builds `LE.le FrameClass.ZTime
judgment.frame`, rejects an undetermined frame class, then hands the metavariable to
`resolveRuleParameters` (`Rewriting.lean:302`). That function is already frame-class-generic: it
reuses an exact local hypothesis by `isDefEq` over the local context, decides a concrete `LE.le`
over `FrameClass` via `mkDecide` (rejecting a `false` one), and leaves an abstract tag pending.
`FrameClass` has a `DecidableRel` for `≤` (`Axioms.lean:521`), and the six order facts the new
classes need were compiled by `decide`: `Dense ≤ Dense`, `Dense ≤ RTime`, `RTime ≤ RTime` hold;
`Dense ≤ ZTime`, `RTime ≤ ZTime`, `RTime ≤ Dense` are refuted. So `ZTime` is the natural
incompatible-tag witness for the refusal fixtures in both new families, and a Dense rule is
usable at a concrete `RTime` goal.

**The test matrix pattern is already written, in four shapes.**
`Tests/BimodalTest/Automation/ProofMode/TemporalZTimeTest.lean` exercises: a concrete decided tag
(`⊢[FrameClass.ZTime] …`); an abstract tag with an exact local certificate
(`(hZ : FrameClass.ZTime ≤ fc)`, goal at `fc`); an abstract tag left as an ordinary goal
(`(hEq : fc = FrameClass.ZTime)`, then `guard_target =ₛ FrameClass.ZTime ≤ fc`); and a refusal on
an incompatible concrete tag, both as `fail_if_success` and as a `#guard_msgs` message pin. The
same four shapes transpose directly, with `FrameClass.ZTime` as the refusing tag.

**No rewrite-registry obligation.** `RuleRegistry.lean` registers `lsimp` rewrite orientations
and requires an empty logical context; these contextual rules are not registry content.

### External Resources

No external search was performed and none was needed: every anchor, pattern and gate is internal.
`lean_leansearch`, `lean_loogle`, `lean_leanfinder`, `lean_state_search` and `lean_hammer_premise`
were not queried, so no rate limit was approached. The relevant external provenance is already
recorded in the tree — Reynolds 1992 p.168 for PU and SEP, with the `prior_UZ`/`prior_U_gap`
name-collision warning and the `kPlus`/`kplusFormula` warning both in the source docstrings.

### Recommendations

- **Land the four TM rules and their four TM⁺ copies in the signatures quoted above**, each body
  a single `ctxMp (thmIn …)` over its anchor. [VERIFIED: PASS -- all four TM declarations
  elaborated in one `lean_run_code` probe with `diagnostics: []`, and all four TM⁺ copies in two
  further probes, likewise `diagnostics: []`]
- **Add the two polarity mirrors the architecture's completeness rule requires**: `priorSGapRule`
  over the existing `DerivedAxioms.priorSGap`, and `densityPast`/`densePast` for Dense, which do
  not exist in the tree yet. Land `densityPast`'s `simp` list without `Formula.top`.
  [VERIFIED: PASS -- both compiled with `diagnostics: []`; the `Formula.top`-bearing variant
  produced exactly one `unusedSimpArgs` warning, which `--wfail` would turn red]
- **Generalize `integerTimeGate` into one `frameGate` taking the frame-class constant and a
  diagnostic label, and migrate its three manifest rows in the same phase.**
  [VERIFIED: FAIL -- renaming the declaration in a scratch copy produced
  `RESULT: FAIL (6 finding(s))`: three `STALE ROW` findings (manifest lines 365, 366, 368, each
  "resolves to no enumerated site") and three `UNREVIEWED DIAGNOSTIC SITE` findings for the same
  messages under their new enclosing declaration. Revised to: generalize the helper, and in the
  same phase retarget manifest lines 365/366/368 onto the new declaration name, re-pinning
  line 366's template for the interpolated label — or, if the rows are to stay untouched, leave
  the three `throwError` sites textually inside a declaration still named `integerTimeGate` and
  have it call `frameGate` for the certificate only]
- **Budget a manifest row plus a Tier-A tagged fixture for every new gate message, and an
  aggregator import for every new family test file, inside the phase that adds them.**
  [VERIFIED: FAIL -- a new `throwError` site in a new `Automation/ProofMode/` module and a new
  `Tests/BimodalTest/Automation/ProofMode/` file produced `RESULT: FAIL (2 finding(s))`: one
  `UNREVIEWED DIAGNOSTIC SITE ... Add a reviewed row and a tagged #guard_msgs fixture`, and one
  "is not imported by Tests/BimodalTest/Automation/ProofModeTest.lean (so it is never compiled)".
  Revised to: each new-module phase lands its module, its manifest rows, its `ErrorTest.lean`
  `-- @site:` fixtures and the one `ProofModeTest.lean` import line together, never across
  phases. Baseline for comparison, measured on the live tree: `RESULT: PASS (174 site(s): 118
  COVERED, 55 UNREACHABLE, 1 DYNAMIC)`]
- **Regenerate the two ProofMode README inventory blocks with `--emit-inventory` in the phase that
  adds modules.** Both `FormalSystem/Theorems/ProofMode/README.md` and
  `FormalSystem/Automation/ProofMode/README.md` carry
  `<!-- BEGIN GENERATED: inventory -->` blocks listing every file with its line count.
  [VERIFIED: PASS -- `check-module-invariants.sh --emit-inventory --check` returned
  `PASS INV every generated inventory block is current, every hand-maintained one is exhaustive`,
  exit 0, so any staleness introduced by this task is attributable to this task]
- **Put `frameGate` in a new `FormalSystem/Automation/ProofMode/Frame.lean` importing
  `Rewriting`, not in `Meta.lean`.** `Meta.lean` imports only `FormulaSyntax` and two `Theorems`
  modules; `resolveRuleParameters` lives in `Rewriting.lean`, which is downstream. `Meta.lean`
  owns `Judgment` and cannot reach the resolver. This means the description's expected
  `Frame.lean` is right on this point and the `file_scope` entry `Meta.lean` is not, and that
  `Temporal.lean` — in neither list — needs one import plus one call-through line.
  [No compiled gate applicable]
- **Follow `file_scope` for the module and page names** — `TemporalDense.lean`,
  `TemporalRTime.lean` and their Plus copies, `TemporalDenseTest.lean`/`TemporalRTimeTest.lean`,
  `temporal-dense.md`/`temporal-rtime.md` — against the description's outlying "Dense.lean,
  Real.lean" and "frames.md". `file_scope` agrees with the architecture's frame-class table and
  with the existing `TemporalZTime` precedent, and the binding file layout requires one test file
  and one guide page per tactic family rather than one shared `FrameTest.lean`/`frames.md`.
  [No compiled gate applicable]
- **File PU and SEP at `TemporalRTime` as the architecture's frame-class table says, and record
  the purity exception in the module docstring rather than silently.** Their conclusions name
  Boolean connectives (`or`/`neg` for PU, `and` for SEP), which the conclusion-keyed purity rule
  would push to an interaction module; DN, CO and both mirrors are genuinely pure. Do not widen
  `check-module-invariants.sh`'s C38 root list to these files. [No compiled gate applicable --
  C38's `SCOPE` names exactly `ModalTemporalBoolean.lean` and `PlusModalTemporalBoolean.lean`,
  read from the script, so no gate decides purity for `TemporalDense`/`TemporalRTime` today]
- **Write each new family's tests in the four shapes the ZTime tests already use**, with
  `FrameClass.ZTime` as the refusing concrete tag for both. [VERIFIED: PASS -- the six order facts
  the matrix depends on compiled by `decide` with `diagnostics: []`]

## Decisions

- **Proceeded under the settled route rather than re-asking the dependency-gate question**, as the
  dispatch directs. The record text in `specs/state.json` still carries the un-revised
  "GO verdict only … on RE-PLAN stop and report" clause, so the `/revise` the route names as its
  first step has not been applied. That is reported as an owed edit, not as a second blocker: the
  route's substance — brevity out, coverage in — is what admission turns on, and this report
  supplies the coverage measurement the revised clause needs.
- **Read "coverage of statements run A cannot reach at all" as frame coverage, and said so
  explicitly.** The adequacy document's parenthetical cites missing-rule items 5 and 6 as evidence
  that the gap class is real and measured. Those two items are about `lsometimesCases` and
  `lsometimesIntro` — `▽`-shaped, `somePast`/`someFuture`-branching rules — and none of DN, PU,
  SEP or CO produces a `▽` elimination branch of implication shape or a `▽` introduction from a
  refutation. Targeting items 5 and 6 literally would mis-scope this record; they belong to the
  linearity case-analysis record, which the same section holds under the same revision. The
  coverage this record delivers is the seven Dense/RTime statements tabulated above, against a
  current reach of zero. A plan that writes the DONE WHEN benefit as "closes items 5 and 6" would
  be unsatisfiable by construction.
- **Established the rule shapes by compilation, not by reading the anchors.** Four probes, ten
  declarations, every diagnostic list reported. This is what lets the plan treat the signatures as
  fixed rather than provisional.
- **Ran the diagnostic-coverage gate's negative tests against scratch copies of the in-scope
  trees** rather than seeding the tracked tree, because a concurrent sibling dispatch is active on
  this working tree this cycle. The scratch baseline reproduced the live tree's
  `PASS (174 site(s))` exactly before either injection, so the negatives are measured against a
  faithful copy. `git status --porcelain` was checked afterwards: no `FormalSystem/` or `Tests/`
  path was modified.
- **Did not revise the task description or write any Lean file.** Research grounds and specifies;
  `/revise` owns the description and the implementation phase owns the modules.

## Risks & Mitigations

- **Risk**: the plan takes the description's four rules and omits the two mirrors, landing an
  incomplete family the architecture's own completeness rule rejects. **Mitigation**: both mirrors
  are compiled above with their bodies, so including them costs the plan one objective each, and
  `densityPast` is the only one of the ten that adds a new theorem rather than wrapping an
  existing one.
- **Risk**: the gate helper is generalized and the three manifest rows are left behind, turning
  the diagnostic gate red for a reason that reads as unrelated to the task. **Mitigation**: the
  exact failure is measured and quoted, with the two acceptable resolutions named.
- **Risk**: `file_scope` does not declare `Temporal.lean` or a `Frame.lean`, so the gate work has
  no declared home. **Mitigation**: stated as a finding with the import-order evidence that
  forces it; the plan should either extend `file_scope` or confine the edit to the one import and
  one call-through line the shared-file allowance covers.
- **Risk**: the probes compile against existing `.olean`s, so they establish elaboration rather
  than a green project build. The new modules also add import edges (`TemporalDense` /
  `TemporalRTime` into the `ProofMode.lean` aggregators) that no probe exercised.
  **Mitigation**: honest limit, stated. Each module-adding phase should end with a guarded scoped
  build before its commit.
- **Risk**: concurrent sibling #948 is planning against `BimodalLib/ProofMode/TemporalBoolean/`,
  `BimodalLib.lean` and `docs/development/proof-mode-adequacy-temporal.md` this same cycle.
  **Mitigation**: no path outside this task's own `specs/` directory was written by this dispatch,
  and the two gate runs are read-only. There is no territory overlap with #948's declared scope.
- **Risk**: the adequacy figures this record's revised criterion rests beside are stale. The
  document pins a measured surface commit and `scripts/proof-mode-adequacy-sweep.sh` exits 3 if
  the surface moved. **Mitigation / honest limit**: that sweep was not run here, so the gate
  figures are quoted as filed. The coverage measurement in this report does not depend on them —
  it is re-derived from the live tree.

## Tactic Survey Results

No proof-search survey was performed, and the reason is specific rather than an omission: every
declaration this task needs is a *rule assembly*, not a goal to be closed by automation. Each of
the ten bodies is a fixed `ctxMp (thmIn …)` term over a named anchor, and the task's own standard
forbids anything semantic standing in for a derivation, so `simp`/`omega`/`aesop` have no
admissible role in them. The one place automation does appear is the frame certificate, and it is
`decide` through `mkDecide` inside `resolveRuleParameters`, measured below rather than surveyed.

| Goal | Tactic | Result | Premises/Config |
|---|---|---|---|
| the ten rule bodies | `ctxMp (thmIn …)` term assembly | success, `diagnostics: []` | anchors: `LinearityDerived.density`, `DedekindDerived.coDerived`, `DerivedAxioms.priorSGap`, `DerivationTree.axiom … (Axiom.prior_U_gap φ)`, `… (Axiom.sep φ)` |
| `FrameClass.Dense ≤ FrameClass.Dense` / `… ≤ RTime`, `RTime ≤ RTime` | `decide` | success | `FrameClass` `DecidableRel` (`Axioms.lean:521`) |
| `¬(Dense ≤ ZTime)`, `¬(RTime ≤ ZTime)`, `¬(RTime ≤ Dense)` | `decide` | success (refuted, as required for the refusal fixtures) | same instance |
| `densityPast`'s reflection side condition | `simp [Formula.reflectTime, allFuture, allPast, neg, reflect_time_involution]` | success | adding `Formula.top` draws `unusedSimpArgs`; omit it |

## Context Extension Recommendations

- **Topic**: a research dispatch's own compile-verify loop for rule-assembly work.
- **Gap**: the lean research contract's Compile-Verify-Before-Recommend clause fires on "an
  existing compiled gate decides acceptance", which here meant two *script* gates. What actually
  carried this report was something the contract does not name: writing the proposed declarations
  out in full and elaborating them through `lean_run_code` before recommending them. That turned
  four plausible signatures into ten measured ones and surfaced a theorem missing from the tree.
- **Recommendation**: a short pattern note under the lean extension's own context directory —
  "elaborate the proposed declaration before recommending it" — with the `lean_run_code`
  namespace-collision traps this dispatch hit (a Plus-namespace probe silently resolves `ctxMp`
  and `thmIn` to the Plus copies; the Plus context helpers live in `PlusRules.lean`, not the TM
  `Boolean.lean`). This belongs in the agent-system source store, filed as its own task in the
  repository whose filesystem holds that `source_dir`, not hand-authored under `.claude/**` here.

## Appendix

### The four probes and their results

1. Four TM rules (`denseAllFuture`, `continuity`, `priorUGap`, `separation`) —
   `success: true, diagnostics: []`.
2. Two TM⁺ rules (`denseAllFuture`, `continuity`) via `substPlus`/`.ofTMSubst` transfer —
   `success: true, diagnostics: []` after two namespace-resolution corrections (the Plus context
   helpers are `FormalSystem.PlusLanguage.ProofMode.{substContext, consContextProofs,
   nilContextProofs}` from `PlusRules.lean`, and the TM combinators must be fully qualified inside
   the Plus namespace or they resolve to the Plus copies).
3. Two TM⁺ rules (`priorUGap`, `separation`) — `success: true, diagnostics: []`, which is what
   establishes that `substPlus` commutes with `untl`, `or`, `and`, `neg`, `kPlus`, `kMinus` and
   `top` without a new lemma.
4. `priorSGapRule`, `densityPast`, `densePast` — `success: true, diagnostics: []` on the
   four-lemma `simp` list; one `unusedSimpArgs` warning on the five-lemma variant.

### The gate runs

- `bash scripts/check-proof-mode-error-coverage.sh` on the live tree: exit 0,
  `RESULT: PASS (174 site(s): 118 COVERED, 55 UNREACHABLE, 1 DYNAMIC)`.
- Same, on a scratch copy of `scripts/`, `FormalSystem/Automation/ProofMode/`,
  `FormalSystem/Tactic/` and `Tests/BimodalTest/{Automation,Syntax}/`: exit 0, identical summary.
- Scratch copy with `integerTimeGate` renamed: exit 1, `RESULT: FAIL (6 finding(s))` — manifest
  lines 365/366/368 `STALE ROW`, plus three `UNREVIEWED DIAGNOSTIC SITE` findings.
- Scratch copy with a new `Automation/ProofMode/` module carrying one `throwError` and a new
  unimported family test file: exit 1, `RESULT: FAIL (2 finding(s))`.
- `bash scripts/check-module-invariants.sh --emit-inventory --check`: exit 0, `PASS INV`.

### Searches not performed

No Mathlib search tool was queried. These rules are assembled from this repository's own axioms
and derived theorems; Mathlib supplies none of the content, and `lean_local_search` was not used
as a negative-evidence source anywhere in this report.
