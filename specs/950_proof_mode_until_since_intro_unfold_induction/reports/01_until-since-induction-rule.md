# Research Report: Task #950

**Task**: 950 - proof_mode_until_since_intro_unfold_induction
**Started**: 2026-11-29T09:51:00Z
**Completed**: 2026-11-29T10:15:00Z
**Effort**: Medium-large. One genuinely new derivation (the Until/Since induction rule and its
Since mirror), one new supporting schema already compiled in full below, two TM-plus transfers,
a rule-level re-route of `linvariant`, and a bounded test/doc sweep. Three to five phases.
**Dependencies**: `proof_mode_linearity_case_tactic` (completed) and
`temporal_rules_followups_fold_names_and_progress_tests` (completed). Both are sequencing-only
for this record; neither blocks.
**Sources/Inputs**:
- Codebase: `FormalSystem/Theorems/ProofMode/`, `FormalSystem/Automation/ProofMode/`,
  `FormalSystem/Theorems/DiscreteUnfolding.lean`, `FormalSystem/ProofSystem/Axioms.lean`,
  `BimodalLib/Registry/Complete.lean`, `Tests/BimodalTest/Automation/ProofMode/`
- Records: `records/proof-mode.md` (M4), `records/proof-mode-architecture.md`
- lean-lsp MCP (`lean_run_code`, `lean_local_search`); `gh` for the collaborator pull requests
- No external search tool was needed: every question resolved against the local tree
**Artifacts**: - `specs/950_proof_mode_until_since_intro_unfold_induction/reports/01_until-since-induction-rule.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **PR #8 has merged** (merge commit `72a375ee`, 2026-11-25) and is an ancestor of `HEAD` on
  `dev/m7-ladder-continuation`, so the dispatch's "SCOPE IF #8 HAS MERGED" branch governs. PRs
  #7, #10 and #11 are also merged ancestors; #9 is closed.
- Of the four items that branch says remain, **(a) general Until/Since introduction and (c)
  refiling are already landed**. (a) is `untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent` in
  both languages, surfaced as `luntil guard|event using h` and `lsince guard|event using h`,
  with acceptance tests. (c) was done by `proof_mode_split_shared_test_and_guide_files`
  (phases 1-7). What remains is **(b) the generalizing induction rule** and **(d) the test
  gaps**.
- **The proposed induction rule's statement is confirmed and its hardest clause is already
  measured.** The statement `records/proof-mode.md` proposes elaborates as written, and
  `forwardInvariantRule`'s *exact* statement compiles from it through a five-lemma chain with
  zero errors. The done-when clause "an induction rule of which `forwardInvariantRule` is an
  instance" is therefore de-risked before planning, not after.
- **The one missing primitive is identified and fully derived.** The recommended route needs the
  one-step duality `¬Xφ → X¬φ` at `ZTime`, which does not exist in the library. A complete,
  zero-sorry derivation from existing pieces is given verbatim in the Appendix and is landable
  as written.
- **The rule needs no linearity case split.** Every piece of the recommended derivation route is
  listed below and none of them is `Axiom.linear_until`, `TemporalLinearity.lean` or
  `llinearity cases`. The plan can state this positively.
- **Recommended tactic surface**: `luntil induction` / `lsince induction`, and `linvariant`'s
  elaborator left untouched, with only the rule beneath it re-routed. That satisfies "`linvariant`
  is expressed through that induction rule" with zero churn in the existing acceptance tests.

## Context & Scope

M4 part 2 of the proof-mode milestone: Until/Since introduction, one-step unfolding at `ZTime`,
and an induction rule generalizing `forwardInvariantRule`, for both time directions and both
languages, with pure rules, tactics, tests and guide pages.

The task record's description was written 2026-11-19, before PR #8 merged, and explicitly
instructs re-deriving external state. That re-derivation is the first finding below. The
`file_scope` recorded for this task is the family-module layout
(`{Plus,}Temporal{,ZTime}.lean` under `Theorems/ProofMode/` and `Automation/ProofMode/`, the two
family test files, the two guide pages, and the two ProofMode READMEs) and does **not** include
`FormalSystem/Theorems/DiscreteUnfolding.lean` or anything under `BimodalLib/`. That boundary
turns out to decide where the new schemata land; see Recommendations.

Constraints honoured throughout: nothing semantic may stand in for a derivation; no `sorry`, no
new axiom; every new `throwError` path gets a `#guard_msgs` test; existing acceptance tests must
keep passing unchanged.

## Findings

### Codebase Patterns

**What PR #8 actually landed (all verified against the working tree, not the record).**

| Capability | Rule (TM / TM-plus) | Tactic |
| --- | --- | --- |
| Until/Since introduction from `G g` + `F e` | `untilIntro`, `sinceIntro` | `luntil intro`, `lsince intro` |
| Guard and event monotonicity | `untilGuard`, `untilEvent`, `sinceGuard`, `sinceEvent` | `luntil guard\|event using h`, `lsince …` |
| One-step contraction (every class) | `untilContract`, `sinceContract` | `luntil contract`, `lsince contract` |
| One-step expansion (ZTime-gated) | `untilExpandCases`, `sinceExpandCases` | `luntil expand h as he hc`, `lsince expand …` |
| Backward induction Z1 | `futureBackwardInduction`, `pastBackwardInduction` | `linduction future\|past` |
| Ordinary invariance | `forwardInvariantRule`/`forwardInvariant`, past mirrors | `linvariant future\|past` |
| Carrying G/H across a step | `nextKeep`, `prevKeep`, `nextOfAllFuture`, `prevOfAllPast` | `lstep … keeping [..]` |
| Whole-judgment time reflection | `reflectContext`, `reflectGoal` | `ltime_reflect [using h] [as ..]` |

`untilGuard` is the dispatch's item (a) verbatim up to variable renaming: it takes
`G(φ → χ)` and `untl φ ψ` to `untl χ ψ`, which is `Axiom.left_mono_until_G` wrapped
contextually. `Tests/.../TemporalTest.lean` already exercises it
(`[(A.imp B).allFuture, untl A C] ⊢ untl B C` closed by `luntil guard using hMap`).

**The generalizing induction rule is absent.** No declaration of that shape exists in either
language; `linduction` exposes Z1 only, and `records/proof-mode.md` M4 records the statement as
"proposed … argued by hand on ℤ and … not derived or machine-checked".

**The existing `forwardInvariantRule` proof is the template for the new one.** Its four moves
are: `Axiom.prior_UZ` selects a first future failure; `Axiom.enrichment_until` records the
initialized prefix at that failure as a Since fact; `DiscreteUnfolding.unfoldBackwardSince`
exposes the failure's immediate predecessor; the one-step guarantee there contradicts the
failure through `prevNext` and `untlBotFalse`. The private helper
`invariantFailureEvent` packages moves 2-4 and is the shape the new rule's refutable event
should copy.

**TM-plus rules are transfers, not re-proofs.** `PlusTemporalZTime.lean` obtains every ZTime
schema as `.ofTMSubst (TemporalSchema.assign4 …) (TM source at fresh atoms)`, and the contextual
wrappers then `ctxMp` through `.lift hFrame`. A three-parameter schema (`g`, `e`, `C`) fits
`assign4` with atoms 0, 1, 2. The module docstring records why these transferred schemata may
sit inside the TM-plus proof-mode module: a transferred schema depends only on its TM source,
which lies below the proof-mode tree, so it adds no edge inside the tree.

**Past mirrors are time reflections, not second proofs.** `pastInvariantRule` is
`DerivationTree.time_reflection` applied to `forwardInvariantRule` at `A.reflectTime`, with a
`simpa only [Formula.reflect_time_*]` to land the statement. `DiscreteUnfolding.lean` records
each such image once as a `reflect_time_*_eq` lemma when the `simpa` is non-trivial.

**Test coverage gaps (item (d)), counted over `Tests/BimodalTest/`.**

| Tactic form | Occurrences | Gap |
| --- | --- | --- |
| `lsince contract` | 0 | no test at all |
| `lsince expand` | 0 | no test at all |
| `luntil event`, `lsince guard`, `lsince event` | 1 each | single positive example, no TM-plus |
| `linduction past` | 0 | only `linduction future` is exercised |
| TM-plus anywhere in `TemporalZTimeTest.lean` | 0 | the whole file is TM-only |

`TemporalTest.lean` does carry TM-plus examples, but only for `ltemporal_use`,
`ltemporal_intro`, `lsometimes` and the linearity cases — none for the Until/Since family.

**Registry gate boundary.** `BimodalLib/Theorems/Complete.lean` runs `assert_registry_complete`,
whose elaborator defaults to prefix `FormalSystem.Theorems` *excluding*
`FormalSystem.Theorems.ProofMode`. A closed derivation (empty context, no derivation premise)
outside that exclusion needs a `register_theorem` row or the library fails to build. The new
induction rule is a closed schema, so where it lands decides whether a `BimodalLib/` row is
owed — and `BimodalLib/` is outside this task's `file_scope`. Measured result under
Recommendations.

### External Resources

No external search was required. Relevant in-tree primitives the derivation route draws on, all
verified present by name:

- `FormalSystem.ProofSystem.Axiom.prior_UZ` — `Fφ → U(¬φ, φ)`, `.ZTime`
- `Axiom.enrichment_until` — `p ∧ U(φ,ψ) → U(φ, ψ ∧ S(φ,p))`, Base
- `Axiom.left_mono_until_G`, `Axiom.right_mono_until` — guard and event monotonicity, Base
- `DiscreteUnfolding.untilExpandRule` / `sinceExpandRule` — `.ZTime`-gated one-step expansion
- `DiscreteUnfolding.unfoldBackwardSince`, `nextConj`, `prevConj`, `succIndicatorAt`,
  `prevIndicatorAt`, `nextAllFuture`
- `ProofMode.prevNext` — `Y(Xφ) → φ`, frame-polymorphic
- `ConnectDerived.untlBotFalseThm`, `fHImp`; `DerivedAxioms.eventMonoThm`, `guardMonoThm`
- `Theorems.Propositional.em`, `doubleNegation`, `lceImp`, `rceImp`;
  `LinearityDerived.orElimThm`; `Combinators.theoremFlip`, `impTrans`, `ctxMp`, `thmIn`
- `TemporalDerived.gDistribution`; `DerivationTree.temporal_necessitation`

`Axiom.linear_until` is deliberately **not** in that list.

### Recommendations

- **File the new closed schemata in `FormalSystem/Theorems/ProofMode/TemporalZTime.lean` (TM) and
  `PlusTemporalZTime.lean` (TM-plus), not in `DiscreteUnfolding.lean`.** This keeps every edit
  inside `file_scope` and owes no `BimodalLib/` registry row.
  [VERIFIED: PASS -- `assert_registry_complete` run live via `lean_run_code` over
  `FormalSystem` plus every `BimodalLib.Theorems.*` registration module. Default invocation:
  "modules under FormalSystem.Theorems, excluding FormalSystem.Theorems.ProofMode: 221 closed
  derivations, 221 of them registered" and no error — green. Same gate with the exclusion
  lifted: 233 closed derivations, 221 registered, and it fails naming the 12 unregistered
  schemata under `ProofMode`, `FormalSystem.Theorems.ProofMode.forwardInvariantRule`,
  `nextK`, `prevK`, `prevNext`, `pastInvariantRule` among them. A new closed schema beside those
  twelve therefore keeps the gate green; the same schema in `DiscreteUnfolding.lean` would be
  demanded a row.]
- **Adopt the statement `records/proof-mode.md` M4 proposes, unchanged**, as
  `untilInductionRule (g e C : Formula) : ⊢[FrameClass.ZTime] ((X(e ∨ (g ∧ C))) → C) → (G((X(e ∨ (g ∧ C))) → C) → ((g U e) → C))`.
  [VERIFIED: PASS -- statement elaborated via `lean_run_code` importing
  `FormalSystem.Theorems.ProofMode.TemporalZTime`; the four definitional identities the recovery
  needs (`someFuture = untl ⊤ ·`, `allFuture φ = (untl ⊤ ¬φ) → ⊥`, `next = untl ⊥ ·`,
  `neg φ = φ → ⊥`) each closed by `rfl`; and the `g := ⊤, e := ¬A, C := ¬A` instance the record
  names typechecks against the specialized statement exactly.]
- **Discharge the "`forwardInvariantRule` is an instance" clause by the five-lemma chain in
  Appendix A.2, and add it as a named declaration (`forwardInvariantOfInduction`) rather than
  leaving the claim in prose.**
  [VERIFIED: PASS -- the whole chain compiled via `lean_run_code` with zero errors and the only
  `sorry` on the assumed `untilInductionRule` itself: `contradiction`, `bodyCollapse`,
  `nextCollapse`, `stepContra`, `closeStep`, then `forwardInvariantOfInduction` producing
  `forwardInvariantRule`'s statement verbatim. No linearity, no new axiom; only `stepContra`'s
  use of `nextConj` and `untlBotFalseThm`, both Base-valid, so four of the five helpers are
  frame-polymorphic.]
- **Land the one-step duality `nextDual : ⊢[fc] ¬Xφ → X¬φ` (given `FrameClass.ZTime ≤ fc`) as a
  new rule in `TemporalZTime.lean`, using the derivation in Appendix A.1 as written.** It is the
  only primitive the recommended route needs that the library lacks: a grep over
  `FormalSystem/Theorems/` and `FormalSystem/ProofSystem/` for `next.prev`, `prev.next`,
  `next.neg`, `neg.next` and the `nextDual`/`nextTotal`/`nextDet` name family returns nothing
  but `prevNext` itself.
  [VERIFIED: PASS -- derivation compiled via `lean_run_code`: zero errors, zero sorries, zero
  warnings. It splits on `Propositional.em φ.someFuture`, uses `Axiom.prior_UZ` plus
  `untilExpandRule` on the `Fφ` branch and `nextOfAllFuture` plus `succIndicatorAt` on the
  `¬Fφ` branch.]
- **Derive the rule itself by the route in Appendix A.3**: the invariant
  `p := ¬C ∧ (g U e) ∧ P ∧ GP` (with `P` the step-premise formula), `p → Xp` as a closed
  theorem, `forwardInvariantRule p` for `p → Gp`, then the `enrichment_until` /
  `unfoldBackwardSince` / `prevNext` refutation of the enriched event, exactly as
  `invariantFailureEvent` does it. Two pieces of that route are already compiled (`premContra`
  and the branch-refutation lemmas); the assembly is phase work. Stated plainly: the full
  assembly was **not** compiled in this dispatch and this route is not a verified result. The
  `lean_run_code` probes closed `premContra`, `clash`, `eventClash`, `continueCore` and the
  duality of A.1, and left the top-level assembly unattempted, so the plan should treat
  Appendix A.3 as its stated derivation route and make its first phase "compile `nextDual` and
  `p → Xp`", with the escalation rule that a failure there is a `[BLOCKED]` report naming the
  goal state, never a `sorry` and never a new axiom.
  [No compiled gate applicable]
- **Name the new tactics `luntil induction` and `lsince induction`.** `linduction future|past` is
  already bound to Z1 backward induction and must keep that meaning (it has a pinned
  `#guard_msgs` negative test). The `luntil`/`lsince` family already parses keyword heads
  (`intro`, `contract`, `expand`), so this adds no new top-level tactic name and no new
  direction ident.
  [No compiled gate applicable]
- **Leave `linvariant`'s elaborator untouched; re-route only the rule beneath it.** Point
  `forwardInvariant`/`pastInvariant` at `forwardInvariantOfInduction` and its past mirror. The
  tactic then keeps its three obligations and goal order, so every existing `linvariant`
  acceptance test passes unchanged while the rule layer genuinely runs through the induction
  rule.
  [No compiled gate applicable]
- **State in the plan that the induction rule uses no linearity case split.** The recommended
  route's premises are `prior_UZ`, `enrichment_until`, `untilExpandRule`,
  `unfoldBackwardSince`, `prevNext`, `nextConj`, `succIndicatorAt`, `nextOfAllFuture`,
  `em`, `eventMono`, `untlBotFalse` and `forwardInvariantRule` — no `Axiom.linear_until`, no
  `TemporalLinearity.lean` import, no `llinearity cases`.
  [No compiled gate applicable]
- **Close item (d) with six additions**: `lsince contract` and `lsince expand` positive tests;
  `linduction past`; one TM-plus example per Until/Since family tactic in `TemporalTest.lean`;
  a TM-plus block in `TemporalZTimeTest.lean`, which currently has none; and positive plus
  negative tests for the two new tactics. Every new `throwError` path in the new elaborator gets
  a `#guard_msgs` fixture pinning its message.
  [No compiled gate applicable]
- **Derive the Since mirror by time reflection, not by a second proof**, following
  `pastInvariantRule`: `DerivationTree.time_reflection` on `untilInductionRule A.reflectTime`
  with a `reflect_time_*_eq` lemma recorded once if the `simpa only [Formula.reflect_time_*]`
  does not close the statement directly.
  [No compiled gate applicable]
- **Obtain both TM-plus copies by `.ofTMSubst`**, with `TemporalSchema.assign4 g e C g` over
  `TemporalSchema.atom 0/1/2`, then the contextual wrapper by `ctxMp … (thmIn (rule.lift hFrame))`.
  [No compiled gate applicable]

## Decisions

- **Scope follows the merged tree, not the record's "SCOPE IF NOT MERGED" branch.** PR #8's merge
  commit is an ancestor of `HEAD`, re-derived with `git merge-base --is-ancestor`, so items (a)
  and (c) are closed and the remaining work is (b) and (d).
- **The architecture's "a closed theorem schema is not proof-mode content" rule is read against
  its own precedent here.** Twelve closed schemata already sit under
  `FormalSystem/Theorems/ProofMode/`, including `forwardInvariantRule`, which the new rule
  generalizes and must sit beside. Siting the new schemata there is consistent with that
  precedent, keeps the registry gate green, and stays inside `file_scope`; moving them to
  `DiscreteUnfolding.lean` would be a separate refiling decision touching two files this task
  does not own.
- **The induction rule's derivation may reuse `forwardInvariantRule`.** The resulting chain is
  `forwardInvariantRule` (direct, UZ-based) → `untilInductionRule` →
  `forwardInvariantOfInduction` → `forwardInvariant` → `linvariant`, which has no cycle: each
  declaration uses only earlier ones. The done-when's "`linvariant` is expressed through that
  induction rule" is met literally. The alternative — proving `untilInductionRule` independently
  by duplicating the UZ/enrichment skeleton for `p` — is cleaner to read and roughly a hundred
  lines dearer. Recommendation: take the reuse, and say so in the module docstring, so a reader
  is told that the generalization derives the special case's *statement* without replacing its
  *proof*.
- **The dispatch's cross-reference to "open decision 1 of `records/proof-mode.md`" is stale.**
  That record's `## Decisions` section 1 is now about what "default" means for M12, and
  `## Open decisions` in `records/proof-mode-architecture.md` reads "None". M4's own
  sequencing-only paragraph already settles the linearity edge, "This holds whatever the rule's
  formula is". The substantive obligation stands and is answered above; no decision record needs
  reversing.
- **`expand`/`contract` is the settled naming and is not revisited.** The dispatch's prose says
  "unfolding"; M4 and the architecture record both fix `expand`/`contract` for this family, with
  `lunfold`/`lfold` reserved for the unrelated views pair.

## Risks & Mitigations

- **The rule's own derivation is the one real risk.** Mitigation: the two unknowns that would
  have made it open-ended are now closed by compiled probes (the duality exists and is derived;
  the recovery direction compiles), and the route reuses an existing proof skeleton rather than
  inventing one. Phase the work so `nextDual` and `p → Xp` land first and independently; a
  failure there is a `[BLOCKED]` report with the goal state, never a `sorry` and never a new
  axiom.
- **`p → Xp` needs the step premise at the successor, which no closed theorem supplies.**
  Mitigation: fold `P` *and* `GP` into the invariant `p`, so `XP` comes from `GP` by
  `nextOfAllFuture` against the expansion's own next-witness and `X(GP)` comes from `nextKeep`.
  That is why the invariant has four conjuncts rather than two.
- **Siting drift.** If the plan sites `nextDual` in `DiscreteUnfolding.lean` (where `nextConj`
  lives and where the architecture's closed-schema rule points), it leaves `file_scope` *and*
  owes a `BimodalLib/` registry row, which is a second out-of-scope file. Mitigation: the
  measured recommendation above; if a reviewer insists on the architectural siting, that is a
  `file_scope` extension to request explicitly, not a silent edit.
- **Guide and README drift.** `docs/user-guide/proof-mode/temporal-ztime.md` is a single command
  table and both ProofMode READMEs carry inventory lines naming `linvariant`/`linduction`.
  Mitigation: one row and two inventory lines per new tactic; the file-layout record binds new
  work to the family files and permits touching the shared aggregators only for the one import
  or inventory line a change needs.
- **Existing-test regression from re-routing `linvariant`.** Mitigation: the re-route changes the
  rule, not the elaborator or its goal order, so `TemporalZTimeTest.lean`'s four `linvariant`
  examples are the regression check; run that file before and after.

## Tactic Survey Results

Not applicable in the LeanHammer sense: no `simp`/`omega`/`aesop` candidate was surveyed,
because every obligation in this task is a `DerivationTree` construction, where leaf automation
cannot apply and the architecture forbids anything semantic standing in for a derivation. What
was surveyed instead, by compiled probe, is the library's own rule stock against the three
obligations this task creates:

| Goal | Route tried | Result | Pieces used |
| --- | --- | --- | --- |
| `¬Xφ → X¬φ` at `ZTime` | case split on `F φ` | success | `em`, `prior_UZ`, `untilExpandRule`, `eventMono`, `lceImp`, `nextOfAllFuture`, `succIndicatorAt`, `doubleNegation` |
| `forwardInvariantRule` from the induction rule | contraposed step premise plus `X`-duality | success | `orElimThm`, `eventMonoThm`, `nextConj`, `untlBotFalseThm`, `gDistribution`, `temporal_necessitation`, `theoremFlip` |
| `untilInductionRule` itself | invariant `p` plus `forwardInvariantRule` plus enriched-event refutation | parts only | `premContra`, `eventClash`, `continueCore` compiled; assembly not attempted |

## Context Extension Recommendations

- **Topic**: the `.ofTMSubst` + `TemporalSchema.assign4` transfer idiom for TM-plus copies of a
  TM closed schema.
  **Gap**: the idiom is discoverable only by reading `PlusTemporalZTime.lean`; no context file
  states the atom-numbering convention or that the transferred schema may sit inside the
  TM-plus proof-mode module.
  **Recommendation**: a short section in `context/project/lean4/patterns/` (or an addition to
  `FormalSystem/Theorems/ProofMode/README.md`) recording the idiom, the `assign4` slot order,
  and the no-new-edge argument the module docstring already carries.
- **Topic**: the registry gate's `ProofMode` exclusion.
  **Gap**: the exclusion is stated in `BimodalLib/Registry/Complete.lean`'s docstring and in its
  elaborator defaults, but nothing tells a rule author that siting a closed schema under
  `Theorems/ProofMode/` versus elsewhere under `Theorems/` changes whether a `BimodalLib/` row is
  owed.
  **Recommendation**: add the boundary and the measured counts to
  `context/project/lean4/patterns/plan-authoring-gate-collisions.md`, which already exists for
  exactly this class of collision.

## Appendix

### A.1 The missing primitive, compiled

Verified by `lean_run_code`: zero errors, zero sorries. `fc` is implicit; the helper names are
unqualified under the `open`s of `TemporalZTime.lean` plus `Propositional`.

```lean
/-- `⊢[ZTime] ¬Xφ → X¬φ`: the one-step duality. -/
def nextDual (hFrame : FrameClass.ZTime ≤ fc) (φ : Formula) :
    ⊢[fc] (Formula.next φ).neg.imp (Formula.next φ.neg) := by
  refine deductionTheorem [] (Formula.next φ).neg _ ?_
  refine orCases (thmIn (Propositional.em φ.someFuture)) ?_ ?_
  · -- F φ: UZ selects the first φ-point; one-step expansion lands on it or inside the guard
    have hF : [φ.someFuture, (Formula.next φ).neg] ⊢[fc] φ.someFuture := .assumption _ _ (by simp)
    have hUZ := ctxMp (DerivationTree.axiom _ _ (Axiom.prior_UZ φ) hFrame) hF
    have hSplit := ctxMp (thmIn (DiscreteUnfolding.untilExpandRule hFrame φ.neg φ)) hUZ
    refine orCases hSplit ?_ ?_
    · have hX : [Formula.next φ, φ.someFuture, (Formula.next φ).neg] ⊢[fc] Formula.next φ :=
        .assumption _ _ (by simp)
      have hNo' : [Formula.next φ, φ.someFuture, (Formula.next φ).neg] ⊢[fc]
          (Formula.next φ).neg := .assumption _ _ (by simp)
      exact ctxMp (thmIn (Propositional.efqAxiom _)) (ctxMp hNo' hX)
    · have hX : [Formula.next (φ.neg.and (Formula.untl φ.neg φ)), φ.someFuture,
          (Formula.next φ).neg] ⊢[fc] Formula.next (φ.neg.and (Formula.untl φ.neg φ)) :=
        .assumption _ _ (by simp)
      exact eventMono _ _ _ Formula.bot
        (Propositional.lceImp φ.neg (Formula.untl φ.neg φ)) hX
  · -- ¬F φ: a successor exists and ¬φ holds throughout the strict future
    have hNF : [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc] φ.someFuture.neg :=
      .assumption _ _ (by simp)
    have hG : [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc] φ.neg.allFuture := by
      refine deductionTheorem _ φ.neg.neg.someFuture Formula.bot ?_
      have h : φ.neg.neg.someFuture :: [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc]
          φ.neg.neg.someFuture := .assumption _ _ (by simp)
      have hNF' : φ.neg.neg.someFuture :: [φ.someFuture.neg, (Formula.next φ).neg] ⊢[fc]
          φ.someFuture.neg := .assumption _ _ (by simp)
      exact ctxMp hNF' (eventMono _ _ _ Formula.top (Propositional.doubleNegation φ) h)
    exact nextOfAllFuture hG (thmIn (DiscreteUnfolding.succIndicatorAt hFrame))
```

### A.2 `forwardInvariantRule` as an instance, compiled

Verified by `lean_run_code` with `untilInductionRule` assumed (its `sorry` is the only one).
`Body g e C := X(e ∨ (g ∧ C))`.

1. `contradiction A : ⊢ (A ∧ ¬A) → ⊥` — `deductionTheorem` plus `andFst`/`andSnd`.
2. `bodyCollapse A : ⊢ (¬A ∨ (⊤ ∧ ¬A)) → ¬A` — `LinearityDerived.orElimThm (identity _) (rceImp _ _)`.
3. `nextCollapse A : ⊢ Body ⊤ ¬A ¬A → X¬A` — `DerivedAxioms.eventMonoThm _ _ _ (bodyCollapse A)`.
4. `stepContra A : ⊢ (A → XA) → (X¬A → ¬A)` — three `deductionTheorem`s, then
   `nextConj A A.neg` on `XA ∧ X¬A`, `eventMonoThm (A ∧ ¬A) ⊥ ⊥ (contradiction A)`, and
   `ConnectDerived.untlBotFalseThm Formula.bot`.
5. `closeStep A : ⊢ (A → XA) → (Body ⊤ ¬A ¬A → ¬A)` — compose 3 and 4.
6. `forwardInvariantOfInduction A` — three `deductionTheorem`s into
   `[(A → XA).allFuture, A → XA, A]`; `closeStep` gives the present premise; `gDistribution`
   against `temporal_necessitation (closeStep A)` gives the `G` premise; the induction rule at
   `g := ⊤, e := ¬A, C := ¬A` gives `(untl ⊤ ¬A) → ¬A`; and `Combinators.theoremFlip` with the
   initialization closes `A.allFuture`, which is `(untl ⊤ ¬A) → ⊥` by `rfl`.

### A.3 Derivation route for the rule itself (stated, not verified)

With `Ψ := e ∨ (g ∧ C)`, `P := XΨ → C` and the invariant
`p := ¬C ∧ ((g U e) ∧ (P ∧ GP))`:

1. `premContra : ⊢ P → (¬C → ¬XΨ)` — plain contraposition. *(compiled)*
2. `p → Xp` at `ZTime`, as a closed theorem: `premContra` plus `nextDual` give `X¬Ψ`;
   `untilExpandRule g e` splits `g U e`; the `Xe` branch dies against `X¬Ψ` by `nextConj` and
   `eventClash` *(compiled)*; the `X(g ∧ g U e)` branch gives `X(¬C ∧ g U e)` by `continueCore`
   *(compiled)*; `XP` comes from `GP` by `nextOfAllFuture` against that same next-witness and
   `X(GP)` from `nextKeep`; `nextConj` conjoins the four.
3. `p → Gp` — `forwardInvariantRule p` with the two step premises supplied by 2 and
   `temporal_necessitation` of 2.
4. `untl p e` — guard monotonicity (`untilGuard`) against `G(g → p)`, itself `gDistribution`
   applied to `Gp`.
5. `enrichment_until p e p` gives `untl p (e ∧ snce p p)`; `unfoldBackwardSince p p` reduces the
   Since to `Y p` in both branches (the continuation branch drops by `snceEventMono` and
   `lceImp`, exactly as `invariantFailureEvent` does); `p → X¬e` (from 1 and `nextDual`) under
   the `Y` plus `prevNext` gives `¬e` at the witness, contradicting `e` there.
6. `untl p ⊥` then `untlBotFalse` gives `⊥` from `p`, so `¬C ∧ … → ⊥`; `doubleNegation`
   rearranges to the rule.

The semantic warrant on ℤ, for the record: fix a strict Until witness `s = t + n`. The step
premise at `t + n - 1` proves `C` there from `e` at `s`. For `k` descending, the guard holds at
`t + k + 1` (inside the open interval) and `C` there by the previous step, so
`X(e ∨ (g ∧ C))` holds at `t + k` and the premise yields `C`. At `k = 0` the present premise is
the one that applies, which is why both a present and a `G` premise are needed.

### A.4 Searches and probes run

- `gh pr list --state all`; `gh pr view 7|8|10|11 --json mergeCommit,mergedAt`;
  `git merge-base --is-ancestor <sha> HEAD` for all four merge commits
- `lean_local_search forwardInvariantRule` (index `warming`, both languages found)
- `lean_run_code` x5: statement elaboration and `rfl` identities; the A.2 chain; the A.1
  duality; the A.3 fragments; and the two `assert_registry_complete` invocations
- Greps: tactic-occurrence counts over `Tests/BimodalTest/`; `next.prev`/`prev.next`/`next.neg`
  name sweep for an existing duality; `register_theorem` sweep for `forwardInvariantRule`;
  `git log` per file for the refiling provenance
