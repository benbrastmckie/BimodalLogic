# Research Report: Task #966

**Task**: 966 - Proof mode: leaf closers from the decision procedures
**Started**: 2026-11-30T20:15:14Z
**Completed**: 2026-11-30T20:27:00Z
**Effort**: research complete; implementation estimated at one phase of elaborator work plus one of tests/guide
**Dependencies**: Hard: `proof_mode_close_leaves_with_automation` (landed — `lclose` exists). Sequencing: `proof_mode_abstract_frontend_interface` (rewrites this elaborator)
**Sources/Inputs**:
- Codebase: `FormalSystem/Metalogic/Decidability/` (all 128,044 lines), `FormalSystem/Automation/ProofMode/Close.lean`, `FormalSystem/Automation/ProofSearch/Core.lean`, `BimodalTools/LeanSourceEmit.lean`, `BimodalLib/Theorems/Enumerated/Base.lean`, `BimodalLib/Conjectures/Enumerated.lean`
- lean-lsp MCP (`lean_run_code`) on Lean `v4.33.0-rc1`, working tree at `217584d4d9`, for every measurement below
- Compiled gate `scripts/check-proof-mode-error-coverage.sh`
- No literature source is referenced by this task; the literature-extraction protocol does not apply
**Artifacts**: - `specs/966_proof_mode_decision_procedure_leaf_closers/reports/01_decision-procedure-leaf-closers.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The dispatch's starting position is wrong in one load-bearing place, and the measurement
  relocates the usable route one level down.** `findProofCombined` does return
  `Option (DerivationTree .Base [] φ)`, but it is **not reachable from a proof term**: it routes
  through `boundedSearchWithProof`, which is well-founded-recursive, so kernel reduction gets
  stuck and `(findProofCombined φ).get (by rfl)` fails. The same holds for `enhancedSearch`,
  `extractProof` (its `ExpandedTableau` argument comes from the equally WF-recursive
  `buildTableau`), and every `decide*` entry point in `DecisionProcedure.lean`.
- **Exactly one non-propositional procedure is usable, and it is usable today**:
  `buildCompositionalProof` (`ProofExtraction.lean:148`) is structurally recursive and therefore
  kernel-reducible. `(buildCompositionalProof φ fuel).get (by rfl)` closes genuinely modal and
  temporal leaves at **default heartbeats** with axiom profile **`[propext]`** — lighter than
  `lclose`'s own `[propext, Classical.choice, Quot.sound]`, with no `native_decide` and no new
  axiom.
- **A reifier is mandatory, not optional.** The builder gets *stuck* (reduces to neither `true`
  nor `false`) on any formula containing a schema variable, because `DecidableEq Formula` cannot
  reduce on an `fvar` — and every existing proof-mode fixture and every `BimodalLib/ProofMode/`
  caller is schematic. The fix is already a device in this repository: substitute fresh concrete
  atoms for every maximal non-constructor subterm, run the builder on the resulting **ground**
  formula, and transport back with `DerivationTree.substNil`, whose `substF` lands *defeq* on the
  schematic target with no `simp` step. Measured working at an abstract frame class and an
  abstract context.
- **No procedure serves TM⁺, and the finding is mechanical rather than argued**: the identifier
  `PlusDerivationTree` occurs **zero** times anywhere under
  `FormalSystem/Metalogic/Decidability/`. The whole TM⁺ side of that tree
  (`PlusWitnessFamily/`, `PlusSlicedCertificate/`, `RaySummary/`) is refutation-semantic, so the
  existing TM⁺ refusal stands unchanged and for an unchanged reason.
- **Recommended shape**: extend `lclose` with the builder as a *fallback arm entered only after
  the propositional route declines*, re-throwing the existing refusal verbatim when it also
  declines. That adds capability without touching one pinned message, one axiom-audit row, or one
  acceptance fixture.

## Context & Scope

The dispatch asks three questions and sets one gate:

1. For each decision procedure under `FormalSystem/Metalogic/Decidability/`, does it return a
   native derivation or only a validity verdict?
2. Does any procedure serve TM⁺ goals?
3. For each procedure that returns a derivation, how does the leaf closer use it on goals in its
   fragment?

Gate: a table in the guide's closing page classifying each procedure
(derivation / verdict only / fragment / language), and each usable procedure closing at least one
non-propositional leaf in the tests, yielding a native derivation, with no `native_decide` and no
new axiom.

Two constraints shape every answer below. Nothing semantic may stand in for a derivation — so a
`Decidable (ValidZTime φ)` or an `isValid φ fc = true → ⊨ φ` is not a closer, however sound.
And the existing acceptance tests must keep passing unchanged — which, since
`Tests/.../ErrorTest.lean` pins three `lclose` messages byte-for-byte and
`Tests/.../AxiomAuditTest.lean` pins three `lclose` axiom profiles exactly, constrains where a new
arm may be inserted far more tightly than the capability question alone would.

A third question turned out to matter more than either: **returning a derivation and being
reachable from a proof term are different properties**, and the tree divides on the second, not
the first. The classification below therefore carries both columns.

## Findings

### Codebase Patterns

#### The decisive mechanical probe

Only ten files under `FormalSystem/Metalogic/Decidability/` mention `DerivationTree` at all:

```
FMP/TruthPreservation.lean   FMP/ClosureMCS.lean   FMP/FMP.lean        (theorem statements only)
ProofExtraction.lean         Propositional/Kalmar.lean                 (producers)
DecisionProcedure.lean       Closure.lean                              (one carrier each)
Propositional/PropForm.lean  Propositional/Tactic.lean  Correctness.lean  (one mention each)
```

and `PlusDerivationTree` occurs in **none** of them — nor anywhere else in that subtree. Every
other module in those 128,044 lines is semantic: a verdict, a refutation certificate, a
correctness theorem, or engine internals. That single grep bounds the whole search, and the rest
of this section is the per-entry-point reading of it.

#### Measured: structural recursion is the dividing line

| Entry point | `(·).get (by rfl)` | Why |
| --- | --- | --- |
| `buildCompositionalProof φ fuel` | **reduces** | structural recursion on `φ` |
| `tryAxiomProof φ`, `matchAxiom`, `matchDerived`, `matchMirror` | **reduces** | plain pattern matches |
| `findProofCombined φ …` | stuck | strategy 1 is `boundedSearchWithProof` |
| `enhancedSearch φ` | stuck | same |
| `boundedSearchWithProof Γ φ d …` | stuck | `termination_by depth` (Core.lean:1208) |
| `buildTableau φ fuel fc` | stuck | `termination_by` (WF) |
| `extractProof φ tableau fc` | unreachable | its `ExpandedTableau` comes from `buildTableau` |
| `decide`/`decideAuto`/`decideOptimized`/`decideBlocking`/`decideWithTrace` | unreachable | all route through the two above |

A well-founded definition compiles to `WellFounded.fix`, which the kernel does not unfold, so the
`Option` never reduces to a constructor and `rfl`/`decide` cannot see inside it. This is not a
budget problem that a larger `maxHeartbeats` would solve; `decide` reports the reduction as *stuck
at the `Decidable` instance*, not as timed out.

The repository had already reached the same conclusion from the other side, and recorded it:
`BimodalTools/LeanSourceEmit.lean`'s header says a generated body of the shape
`(tryAxiomProof φ).get (by rfl)` "asks the kernel to reduce bounded proof search with no
`native_decide` available — an unmeasured blow-up". The measurement here refines that: the blow-up
is not a cost, it is a hard stop, and it is specific to the *search* strategies. The compositional
builder beneath them is cheap.

#### Measured: what the builder closes, and at what cost

All at default `maxHeartbeats` (200000) unless stated, Lean `v4.33.0-rc1`:

| Goal | Result | Axioms |
| --- | --- | --- |
| `□(p → p)` (necessitation) | closes | `[propext]` |
| `□p → p` (modal T axiom) | closes | `[propext]` |
| `□⊥ → q` (the dedicated modal arm) | closes | `[propext]` |
| `□p → G(□p)` (TF, via `matchDerived`) | closes | `[propext]` |
| `p → □(q → q)` (implication over a modal conclusion) | closes | `[propext]` |
| `□¹⁵(p → p)` at **10%** of the default budget | closes | `[propext]` |
| `□¹⁹(p → p)`, fuel 20 | closes | `[propext]` |
| `□²⁰(p → p)`, fuel 20 | declines (`isSome = false` by `rfl`) | — |
| `□⁵⁰(p → p)`, fuel 60 | closes | `[propext]` |
| 50-link implication chain over `p → p`, fuel 60 | closes | `[propext]` |
| `□p → q`, `Gp` (ground, unprovable) | declines promptly (`= false` by `rfl`) | — |

Two conclusions follow. **The binding limit is fuel, not heartbeats** — depth 50 at fuel 60 fits
inside the default budget, while depth 20 at fuel 20 declines on fuel alone. So the builder arm
needs **no resource-ceiling guard** of the `maxDistinctLeaves` kind that `lclose`'s exponential
`PropForm.isTaut` decision required, and therefore **no new `throwError` site** on that account.
And **a ground decline is a prompt `false`**, so the arm can report a refusal rather than abort.

#### Measured: the schema-variable blocker, and the device that removes it

With a schema variable in the formula, `(buildCompositionalProof (A.imp B) 60).isSome` reduces to
**neither** `true` nor `false` — both `rfl` attempts fail. The cause is `matchAxiom`/the
`if h : a = b` test reaching `DecidableEq Formula` on an `fvar`, which cannot reduce. Since every
`CloseTest.lean` fixture and every `BimodalLib/ProofMode/` caller is schematic in `(A B : Formula)`,
a builder arm that fed the goal formula straight to the procedure would be inapplicable to
essentially all current usage.

The removal is a device this repository already ships. `BimodalLib/Theorems/Enumerated/Base.lean`
is generated by running the tableau at runtime over *concrete* atoms and then generalizing with
`DerivationTree.substNil` plus a per-entry substitution (`enumerated0Concrete` /
`enumerated0Subst` / `enumerated0`). The same two moves work inside an elaborator, and the
measurement confirms the step the generator needed `simp only [substF, …, reduceIte]` for is not
needed at all when the ascription is the goal's own type:

```lean
-- measured: closes, [propext, Quot.sound]
def schemaLeaf (A : Formula) : DerivationTree fc Γ (Formula.box (Formula.imp A A)) :=
  DerivationTree.weakening [] Γ _
    ((DerivationTree.substNil (schemaSubst A) groundProof).lift (FrameClass.base_le _))
    (List.nil_subset Γ)
```

`substF σ (□(x₀ → x₀))` is *definitionally* `□(A → A)` for the concrete `σ`, because `σ` is an
`if`-chain over concrete atoms and `Atom`'s `DecidableEq` reduces on them. So the arm needs no
rewriting step, only a type ascription — the same shape `lclose` already uses via
`mkExpectedTypeHint`.

Two further facts make the arm fully general:

- `FrameClass.base_le : ∀ (fc : FrameClass), FrameClass.Base ≤ fc` exists, so the `Base`-only
  output of the whole extraction pipeline lifts to an **abstract** frame-class variable. `by decide`
  would not serve here; `base_le` does. (`FrameClass.Base ≤ _` is `True` by the `LE` instance at
  `ProofSystem/Axioms.lean:511`.)
- The full closer tail composes: `[A] ⊢[fc] □(B → B)` closes end to end — ground build, `substNil`,
  `lift`, `weakening` into the goal's context, `modus_ponens` discharging the assumption —
  measured at `[propext, Quot.sound]`.

#### Measured: the capability gain is real

The current `lclose` refuses all three of `[A] ⊢[fc] □(B → B)`, `⊢[fc] □(B → B)` and
`⊢[fc] □B → G(□B)` with the pinned message *"its propositional skeleton is not a tautology, so no
propositional closer applies"* — confirmed by three `#guard_msgs` probes. All three close by the
builder route. The arm therefore adds capability exactly where the existing refusal fires, which
is also why re-throwing that message when the builder declines is not a compromise: it is already
the message those goals get.

#### The gate that prices a new diagnostic

`scripts/check-proof-mode-error-coverage.sh` is **green at this commit**: 201 in-scope sites, 131
COVERED, 69 UNREACHABLE, 1 DYNAMIC, 0 uncovered, `RESULT: PASS`, exit 0. Every `throwError` under
`FormalSystem/Automation/ProofMode/` needs a reviewed row in
`scripts/proof-mode-error-coverage-manifest.txt` *and* a tagged `#guard_msgs` fixture whose pinned
`error:` text fullmatches the site's template. A new refusal message is therefore not free, and the
recommendation below is shaped to need none.

#### Layering and import cost

`Close.lean` already carries an intra-layer `Automation → Metalogic` edge
(`Metalogic.Decidability.Propositional.Tactic`), and its own docstring records why that edge is
legitimate where the same import from `Theorems/` would not be. Adding
`import FormalSystem.Metalogic.Decidability.ProofExtraction` adds a second edge of the same kind,
with no cycle: `ProofExtraction → Saturation → Closure → {Tableau, Automation.ProofSearch.Core}`,
and `ProofSearch/Core.lean` imports only `Std`, `ProofSystem/` and `Theorems/` — never
`Automation/ProofMode`. The added import closure is six `Decidability` modules plus
`Syntax.SubformulaClosure.Closure`; it does not reach `Metalogic/Soundness` or
`Metalogic/Completeness`.

### External Resources

No Mathlib search was needed: every declaration this work consumes is local
(`DerivationTree.substNil`, `DerivationTree.lift`, `FrameClass.base_le`, `Option.get`,
`buildCompositionalProof`). `leansearch`/`loogle`/`leanfinder` were deliberately not called — the
question was never "does a lemma exist upstream" but "what does this tree's own kernel reduce",
and the compiled probe answers that directly and better. No rate limit was hit and no MCP fallback
was exercised.

#### The classification table

This is the table the guide's closing page is to carry. "Returns" is about the declared result
type; "term-reachable" is about whether a proof term can consume it with no compiled-evaluation
oracle and no new axiom. The two columns are independent, and the second is what decides
usability.

| Procedure (entry point) | Returns | Term-reachable | Fragment | Language |
| --- | --- | --- | --- | --- |
| `Propositional.tautologyDerivableFc'` | **derivation**, any `fc`, `[]` | yes (kernel-decided `isTaut`) | implication/`⊥` skeleton, maximal non-`imp`/`bot` subterms opaque | TM |
| `Propositional.instDecidableDerivable` | verdict (`Decidable (|-! p)`), `noncomputable` | no — `Prop`-valued, so no term escapes | syntactically propositional `φ` | TM |
| `ProofExtraction.buildCompositionalProof` | **derivation** at `.Base`, `[]` | **yes** (structural recursion) | matchable axiom instances, `matchDerived` patterns, necessitation, `□⊥ → X`, `φ → φ`, and `A → B` whenever `B` is itself reachable; fuel-bounded | TM |
| `ProofExtraction.tryAxiomProof` | **derivation** at `.Base`, `[]` | yes | 18 of 20 axiom schemata (`matchAxiom` omits `prior_U_gap`, `sep`) | TM |
| `ProofExtraction.enhancedSearch` | **derivation** at `.Base`, `[]` | no — WF recursion | bounded search, depths 10–50 | TM |
| `ProofExtraction.findProofCombined` | **derivation** at `.Base`, `[]` | no — WF recursion | search ∪ builder ∪ tableau-gated search | TM |
| `ProofExtraction.extractProof` | **derivation** at `.Base`, `[]` (or `.incomplete`) | no — needs an `ExpandedTableau` from WF `buildTableau`; also ignores its `fc` argument | five strategies over a closed tableau | TM |
| `Automation.ProofSearch.boundedSearchWithProof` | **derivation** at `.Base`, any `Γ` | no — `termination_by depth` | axiom / assumption / modus ponens, visit-capped | TM |
| `Automation.ProofSearch.matchAxiom`/`matchDerived`/`matchMirror` | **derivation** at `.Base`, `[]` | yes | axiom and computable-derived-theorem head shapes | TM |
| `DecisionProcedure.decide` and siblings (`decideAuto`, `decideOptimized`, `decideBlocking`, `decideWithTrace`) | `DecisionResult`, carrying `⊢ φ` on `.valid` | no — routes through tableau and WF search | full tableau, fuel-bounded; `extractionFailed` is a real outcome | TM |
| `DecisionProcedure.isValid` / `isSatisfiable` / `isTautology` / `isContradiction` | **verdict only** (`Bool`); soundness is semantic (`sound_of_isValid : … → ⊨ φ`) | no — semantic | tableau | TM |
| `CountermodelExtraction` | countermodel (refutation) | not applicable — never closes a goal | open saturated branch | TM |
| `Closure.ClosureReason.axiomNeg` | carries a derivation, inside a tableau node | no — only obtainable from a built tableau | branch closure by an axiom's negation | TM |
| `Compression.decidableValidZTime` | **verdict only** (`Decidable (ValidZTime φ)`), semantic, not choice-free | no — semantic | `FrameClass.ZTime`, empty premises | TM |
| `WitnessFamily/` (`decidableCertifies` and the four condition deciders) | **verdict only** — refutation certificate; `joint_countermodel` is semantic | no — semantic | ℤ-time refutation | TM |
| `BiLasso/` (`check`, `Assembly.decidableValidZTime`) | **verdict only**; the validity route is conditional on an `fmp` hypothesis the repository's own probe refutes | no — semantic, and the condition fails | satisfiability at a state of one *presented* ℤ-frame | TM |
| `PlusWitnessFamily/` (`decidablePlus*`, `plusRefutes_of_certifies`) | **verdict only** — refutation; the compression theorem is withdrawn | no — semantic | ℤ-time refutation with stability | **TM⁺** |
| `PlusSlicedCertificate/` (`Check.Certifies`, `decidableCertifies`) | **verdict only** — refutation (`Sound.plusRefutes_of_certifies`) | no — semantic | time-sliced ℤ × `Fin n` presentations | **TM⁺** |
| `RaySummary/StabCheck` (`stabCheckSig`, `decidableStabOfPresented`) | **verdict only** — a `⊡` check, conditional on `Presented`, which is refuted as a completeness carrier | no — semantic and vacuous on the probed model | one seam, `box`/`stab`-free fragment | **TM⁺** |
| `FrameLassoCertificate.presentsWindow` | **verdict only** (`Bool`) — a frame-presentation check, not a validity decision | no — semantic | bounded convex histories over a ℤ-frame | neither |
| `Verified/` (21 files, incl. `Verified/Decidable.lean`) | no procedure — correctness theory (termination bounds, satisfiability preservation, truth lemmas) | not applicable | — | TM |
| `FMP/` (6 files) | no procedure — finite model property | not applicable | — | TM |
| `IntPresentation`, `EffectiveOrbit`, `EffectivePeriodicExtension` | data and constructions, not deciders | not applicable | — | TM |
| `CancellableExpansion` | `IO`-valued mirror of `decide` | no — an `IO` action cannot appear in a term | same as `decide` | TM |
| `Tableau`, `Saturation`, `SignedFormula`, `TraceCertificate` | engine internals | not applicable | — | TM |

**Answer to question 2, stated as the measurement rather than as a judgment**: no procedure serves
TM⁺ goals. `PlusDerivationTree` occurs zero times under `FormalSystem/Metalogic/Decidability/`,
and the three TM⁺ subtrees are refutation-semantic by their own READMEs' accounts
(`PlusSlicedCertificate`'s finite-carrier finite model property is refuted and the sliced one is
open; `RaySummary`'s own README states "it does not decide `PlusValidZTime φ`, and the
presentation cannot"). The existing TM⁺ refusal in `lclose` therefore stands, unchanged and for an
unchanged reason: the message's *"no propositional closer yet"* remains literally true, and the
new arm is TM-only for a second, independent reason — it consumes `DerivationTree` over
`Formula`.

### Recommendations

- **Extend `lclose` with one new arm: reify the discharged chain to concrete atoms, run
  `buildCompositionalProof` on the ground formula, transport back with `DerivationTree.substNil`,
  then `lift` by `FrameClass.base_le` and reuse the existing `weakening` + `modus_ponens` tail.**
  [VERIFIED: PASS — every component elaborated through `lean_run_code` at Lean v4.33.0-rc1,
  working tree `217584d4d9`: `(buildCompositionalProof φ fuel).get (by rfl)` on four
  non-propositional ground goals (`[propext]`); the schema-variable transport
  `DerivationTree.substNil` + `FrameClass.base_le` at abstract `fc` and abstract `Γ`
  (`[propext, Quot.sound]`); and the full tail `[A] ⊢[fc] □(B → B)` end to end
  (`[propext, Quot.sound]`). No `native_decide`, no `Lean.ofReduceBool`, no new axiom — both
  profiles are subsets of the project's existing three.]

- **Enter the new arm only *after* the propositional route declines, and re-throw the existing
  "its propositional skeleton is not a tautology" message verbatim when the builder declines
  too.** [VERIFIED: PASS — `scripts/check-proof-mode-error-coverage.sh` run at this commit:
  `RESULT: PASS`, 201 sites, 0 uncovered, exit 0. Reusing the existing site keeps that gate green
  with no new manifest row and no new fixture. Separately confirmed by `#guard_msgs` probe that
  this is already the message the three newly-closable leaves receive, and that `[A] ⊢[fc] B` —
  the message's pinned fixture — is declined by the builder as well, so the fixture still refuses.]

- **Do not reorder the arms.** Putting the builder first would reroute the three `AxiomAuditTest`
  rows (`closeTheorem`, `closeLeafMP`, `introThenClose`) off `tautologyDerivableFc'`, dropping
  their profile from `[propext, Classical.choice, Quot.sound]` to `[propext, Quot.sound]` and
  breaking pins that the audit test's own docstring says a future reader should treat as findings
  rather than stale expectations. [VERIFIED: PASS — the two profiles were measured separately
  (`[propext]`/`[propext, Quot.sound]` for the builder route; the classical triple is what
  `AxiomAuditTest.lean:406` pins), so the divergence is measured, not predicted.]

- **Ship no resource-ceiling guard and no new `throwError` for the builder arm; pass fuel 60.**
  [VERIFIED: PASS — `□⁵⁰(p → p)` and a 50-link implication chain both close at fuel 60 under the
  default heartbeat budget; `□¹⁵(p → p)` closes at 10% of that budget; fuel, not heartbeats, is
  the binding limit (`□²⁰` declines at fuel 20); and ground declines reduce to `false` by `rfl`,
  so the arm reports rather than aborts.]

- **Reify *every* maximal non-constructor subterm, including `Formula.atom` applications, to a
  fresh `Atom.mk "…" (some i)`.** Abstracting the atoms too is what makes collision impossible:
  no original atom survives into the ground formula, so the substitution cannot rewrite one by
  accident. Recurse through all six primitive constructors (`atom`, `bot`, `imp`, `box`, `untl`,
  `snce`) after `whnf`, which is also what unfolds the derived connectives (`neg`, `and`, `or`,
  `allFuture`, `allPast`) that `matchAxiom` needs in primitive form. This is `PropDecide.reify`'s
  structure with `box`/`untl`/`snce` moved from the opaque case into the recursive case.
  [No compiled gate applicable — this is the shape of a function to be written, not an artifact an
  existing gate accepts or rejects.]

- **Add new test rows rather than editing existing ones**: at least one modal and one temporal
  non-propositional leaf in `CloseTest.lean` (neither needs `noncomputable` — measured, since
  `buildCompositionalProof` is computable and `matchDerived` admits only computable derived
  theorems), and one new `AxiomAuditTest.lean` row pinning the builder route's lighter
  `[propext, Quot.sound]` beside the three classical rows. [VERIFIED: PASS — the fixtures compile
  without `noncomputable` and the profile is measured; see the cost table above.]

- **Do not attempt a tableau-backed or search-backed closer in this task.** Reaching
  `findProofCombined`, `extractProof` or `decide` from a tactic requires a compiled-evaluation
  oracle (`evalExpr` over a non-dependent mirror of `DerivationTree`, then reification), because
  no kernel reduction can enter `WellFounded.fix`. That is a coherent design — the compiled run
  would be an untrusted hint and the rebuilt term still kernel-checked, so the axiom profile would
  not change — but it needs a skeleton type, a `ToExpr` instance and a rebuilder that do not exist
  yet, and `BimodalTools/LeanSourceEmit.lean` is the evidence that the project has already chosen
  the printing route for the one consumer that needed it. File it as its own milestone if wanted.
  [VERIFIED: FAIL — `(findProofCombined φ).get (by rfl)` and `(findProofCombined φ).get (by decide)`
  were both run and both failed, `decide` reporting the reduction as stuck at the `Decidable`
  instance rather than timed out; `buildTableau` and `enhancedSearch` were probed separately and
  are stuck the same way. Revised to: close non-propositional leaves through
  `buildCompositionalProof`, which is the measured-reachable subset of the same pipeline, and
  leave the search strategies out of the closer.]

- **Guide page `docs/user-guide/proof-mode/closing.md` needs more than the new table.** Its title
  ("Closing propositional leaves"), its `lclose` effect row, and one sentence in "The three
  refusals" — *"including every leaf that needs a modal or temporal step"* — all become false once
  the arm lands. The refusal count stays three. [No compiled gate applicable — prose accuracy,
  not an artifact a gate accepts.]

## Decisions

- **Classification granularity: one row per entry point, not per module.** The dispatch asks for a
  table over "each procedure", and `ProofExtraction.lean` alone holds four procedures that fall on
  three different sides of the reachability line. A per-module table would have hidden exactly the
  distinction the task turns on.
- **"Term-reachable" is carried as a column rather than folded into "returns a derivation".**
  Folding them would have made the table assert that `findProofCombined` is usable, which is the
  dispatch's own starting position and is false. Keeping them apart lets the table be honest about
  both facts at once.
- **`Automation.ProofSearch` entry points are included although they sit outside
  `FormalSystem/Metalogic/Decidability/`.** `boundedSearchWithProof` is the engine every
  non-reachable row bottoms out in, and `matchAxiom`/`matchDerived` are two of the builder's five
  strategies; a table that omitted them would leave each verdict unexplained.
- **The fallback-arm ordering is treated as forced, not preferred.** Two independent pins
  (`ErrorTest.lean`'s three messages, `AxiomAuditTest.lean`'s three profiles) and the dispatch's
  own "existing acceptance tests must keep passing unchanged" each rule out putting the builder
  first.
- **No new diagnostic site is recommended.** The measured absence of a heartbeat ceiling removes
  the only candidate, and the existing message is already correct for the declining case.

## Risks & Mitigations

- **`proof_mode_abstract_frontend_interface` rewrites this elaborator.** The new arm is
  intrinsically TM-specific — it consumes `Formula`-typed `Metalogic` functions, so its transfer
  cannot be stated signature-generically the way `PropositionalClosure.tautology` is. *Mitigation*:
  gate the arm on the **existing** `Judgment.propositionalClosure?` instance test, which already
  functions as "this goal is TM" and already fires first. That adds no second capability class for
  the frontend rewrite to carry, and it keeps the TM⁺ refusal on its current mechanism. State the
  TM-specificity in the arm's docstring rather than engineering around it.
- **Import weight reaches every proof-mode user.** `FormalSystem/Automation/ProofMode.lean`
  aggregates `Close.lean`, so the tableau engine's import closure lands on every consumer of the
  mode. *Mitigation*: the added closure is six `Decidability` modules plus one `Syntax` module and
  reaches neither `Soundness` nor `Completeness`; if it still proves too heavy, the builder arm can
  live in its own `Close`-adjacent module that only the aggregator pulls in.
- **`scripts/proof-mode-cost-baseline.sh` pins the commit of the measured surface and fails
  staleness-first.** Editing `Close.lean` will make it report a stale baseline until the pin is
  refreshed. *Mitigation*: expect it, and refresh the pin as part of the implementing phase rather
  than treating the red as a regression.
- **Concurrent sibling territory.** Sibling 953 declares `FormalSystem/Automation/ProofMode.lean`,
  `FormalSystem/Automation/ProofMode/README.md`, `Tests/.../ProofModeTest.lean`,
  `Tests/.../ProofMode/InstancesTest.lean` and two other guide pages. This work needs none of
  those: its file scope is `FormalSystem/Automation/ProofMode/Close.lean`,
  `Tests/BimodalTest/Automation/ProofMode/{CloseTest,ErrorTest,AxiomAuditTest}.lean` and
  `docs/user-guide/proof-mode/closing.md` — disjoint from both 953 and 968. *Mitigation*: no new
  test **file** should be created, since adding one would require editing
  `Tests/.../ProofModeTest.lean` (953's territory) to satisfy the error-coverage gate's
  import-closure assertion. Add rows to the three existing files instead.
- **Fuel 60 is a measurement on this toolchain, not a theorem.** *Mitigation*: record it the way
  `maxDistinctLeaves` records its own ceiling — as a measured figure with the measurements beside
  it — so a later reader can re-derive rather than trust it.
- **The builder's fragment is narrow and irregular**: it is the union of five strategies, not a
  characterized class. A leaf one step outside it is refused with no indication of why.
  *Mitigation*: the guide's table states the fragment as the union it is, and the refusal stays
  the existing honest one. Widening the fragment is the search-backed-closer question above, filed
  separately.

## Tactic Survey Results

The surveyed object here is a kernel reduction, not a tactic portfolio, so the survey is of the
reduction routes rather than of `simp`/`omega`/`aesop` (none of which can close a
`DerivationTree` goal — the goal is `Type`-valued data, not a `Prop`). `lean_multi_attempt` and
`lean_hammer_premise` were therefore not applicable and were not called; `lean_run_code` was the
instrument throughout.

| Goal | Route | Result | Config / note |
| --- | --- | --- | --- |
| `(findProofCombined φ).isSome = true`, φ ground | `rfl` | fail | stuck: `WellFounded.fix` |
| same | `decide` | fail | stuck at the `Decidable` instance, not a timeout |
| `(buildCompositionalProof φ 20).isSome = true`, φ ground modal | `rfl` | **success** | default heartbeats |
| `(buildCompositionalProof φ 20).isSome = true`, φ ground temporal (TF) | `rfl` | **success** | via `matchDerived` |
| `(buildCompositionalProof φ 60).isSome = true`, depth 50 | `rfl` | **success** | default heartbeats |
| `(buildCompositionalProof φ 20).isSome = false`, φ ground unprovable | `rfl` | **success** | prompt decline |
| `(buildCompositionalProof (A.imp B) 60).isSome = true` / `= false`, `A B` fvars | `rfl` | fail both | stuck on `DecidableEq Formula` |
| `(buildTableau φ 50).isSome = true` | `rfl` | fail | WF recursion |
| `(enhancedSearch φ).isSome = true` | `rfl` | fail | WF recursion |
| `FrameClass.Base ≤ fc`, `fc` a variable | `FrameClass.base_le _` | **success** | `by decide` is not available here |
| `FrameClass.Base ≤ FrameClass.ZTime` | `decide` | **success** | concrete classes only |
| `substF σ φ₀` vs. the schematic target | type ascription alone | **success** | no `simp only [substF, reduceIte]` needed |
| `[A] ⊢[fc] □(B → B)` (full tail) | `substNil` + `lift` + `weakening` + `modus_ponens` | **success** | `[propext, Quot.sound]` |

## Context Extension Recommendations

- **Topic**: which of this repository's computed results are reachable from a proof term, and why
  well-founded recursion is the dividing line.
- **Gap**: `.claude/context/project/lean4/` has `patterns/dependency-tracing.md` and
  `tools/comparator-guide.md` but nothing on the distinction this task turned on — that a
  `def` returning `Option Data` is consumable by `(·).get (by rfl)` iff its recursion is
  structural, and that `decide`'s "stuck at the `Decidable` instance" message is the diagnostic
  that distinguishes this from a heartbeat budget problem. The same trap is waiting in every
  future task that proposes to "just use the decision procedure".
- **Recommendation**: add
  `.claude/context/project/lean4/patterns/kernel-reachability-of-computed-results.md`, carrying
  the three-way split (structural → reduces; `termination_by` → stuck; `IO` → unreachable), the
  `rfl`-vs-`decide` diagnostic distinction, the `fvar`-blocks-`DecidableEq` corollary, and the
  concrete-atoms + `substNil` transport as the standard removal. Cite
  `BimodalTools/LeanSourceEmit.lean`'s header as the prior recording of the same finding from the
  code-generation side.

## Appendix

### Probes run (all via `lean_run_code`, Lean v4.33.0-rc1, tree `217584d4d9`)

1. `(findProofCombined (p → p)).get (by rfl)` — failed (stuck); `#eval` of the same expression's
   `.isSome` returned `true`, which is what distinguishes "stuck" from "`none`".
2. `(findProofCombined …).get (by decide)` — failed, reporting the stuck `Decidable` instance.
3. `(buildCompositionalProof …).get (by rfl)` on `□(p → p)`, `□p → p`, `□⊥ → q`, `□p → G(□p)`,
   `p → □(q → q)` — all succeeded, `#print axioms` = `[propext]`.
4. `DerivationTree.lift` to `FrameClass.ZTime` via `by decide`, and to an abstract `fc` via
   `FrameClass.base_le _` — both succeeded.
5. Schema-variable probe: `buildCompositionalProof (□(A → A))` — stuck; the same goal via
   concrete atoms + `substNil` — succeeded, `[propext, Quot.sound]`.
6. Schematic TF (`□A → G(□A)`) and schematic `□⊥ → B` through the same transport — both succeeded.
7. Full tail `[A] ⊢[fc] □(B → B)` — succeeded, `[propext, Quot.sound]`.
8. Cost sweep: `□¹⁵` at `maxHeartbeats 20000`; `□¹⁹`/fuel 20; `□²⁰`/fuel 20 (declines);
   `□⁵⁰`/fuel 60; 30- and 50-link chains at fuel 20 (declines) and 40/60 (close).
9. Decline probes: ground `□p → q` and `Gp` reduce to `false` by `rfl`.
10. Three `#guard_msgs` probes confirming the current `lclose` refuses the three newly-closable
    leaves with the pinned message.
11. `scripts/check-proof-mode-error-coverage.sh` — `RESULT: PASS`, exit 0, 0 uncovered.

### Greps of record

- `grep -rn "PlusDerivationTree" FormalSystem/Metalogic/Decidability/` → zero hits.
- `grep -rlc "DerivationTree" --include=*.lean FormalSystem/Metalogic/Decidability/` → ten files.
- `grep -n "termination_by" FormalSystem/Automation/ProofSearch/Core.lean` → lines 1029, 1208, 1260.
- Import-cycle check: `ProofSearch/Core.lean` imports `Std.Data.{HashMap,HashSet}`,
  `ProofSystem/{Derivation,DerivedAxioms}`, `Automation/SuccessPatterns`,
  `Theorems/{Combinators,Perpetuity.Helpers,ConnectDerived,LinearityDerived}` — no
  `Automation/ProofMode`.

### Files that would be touched by the implementation

- `FormalSystem/Automation/ProofMode/Close.lean` — the new arm and its reifier.
- `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean` — new acceptance rows.
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — one new profile row.
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` — unchanged if the existing message is
  reused; listed because it must be re-run.
- `docs/user-guide/proof-mode/closing.md` — the classification table plus the three corrections
  named above.

### Reference notes

- `records/proof-mode.md` § M14a — the milestone's own statement of the gate, and the sequencing
  note that the research half depends on neither M2 nor M8.
- `FormalSystem/Metalogic/Decidability/Propositional/Tactic.lean` header — already carries the
  dispatch-ordering guidance this report's recommendation follows: propositional route first,
  then the modal/temporal fallback.
- `BimodalLib/Conjectures/Enumerated.lean` header — the independent record that proof extraction
  is `Base`-only and that `extractProof` ignores its frame-class argument.
