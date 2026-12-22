# Closing leaves

## What `lclose` does

`lclose` closes a leaf of a native TM derivation. It is not a family tactic: it introduces
nothing and decomposes nothing, so it comes last, after the mode has built the structure.

| Command | Effect |
| --- | --- |
| `lclose` | Close the current leaf, trying the propositional arm first and the compositional-builder arm only if that one declines; refuse if neither applies |

It runs in four steps, in this order:

1. **Discharge.** The goal's explicit object assumptions `e₀, …, eₙ` are folded into one
   implication `e₀ → ⋯ → eₙ → φ`, so a leaf like `[A, A → B] ⊢ B` becomes a closed claim.
2. **Decide, through one of two arms in a fixed order.** The **propositional arm** reifies the
   implication's `→`/`⊥` skeleton into a closed `PropForm` and lets the kernel decide whether it
   is a tautology. Derived connectives unfold first, so `∧`, `∨` and `¬` need no rule of their
   own. Only when that verdict is not `true` does the **compositional-builder arm** run: it
   re-reifies the implication over fresh reserved atoms, through all six primitive constructors
   rather than stopping at `→`/`⊥`, runs `buildCompositionalProof` on the resulting closed
   formula, and transports the derivation back along `DerivationTree.substNil`.
3. **Weaken back in.** The resulting closed derivation is weakened into the goal's own object
   context through `DerivationTree.weakening`.
4. **Re-apply the assumptions.** One `DerivationTree.modus_ponens` per discharged assumption
   consumes the implication chain back down to `φ`.

Both arms share steps 1, 3 and 4; they differ only inside step 2. Every step of either assembles
native derivation data: `DerivationTree` constructors, the two structural rules above, and a
proved theorem behind the decision — `tautologyDerivableFc'` for the propositional arm,
`buildCompositionalProof`'s own derivation-valued result plus `DerivationTree.substNil` and
`DerivationTree.lift` for the builder arm. Nothing semantic stands in for a derivation, and
neither verdict is read by a compiled evaluator.

**The order is forced rather than preferred.** The builder arm does not route through
`tautologyDerivableFc'` and reaches a lighter axiom profile, so running it first would reroute
the propositional arm's pinned profiles in `AxiomAuditTest.lean` off that transfer and change
what they measure.

```lean
open FormalSystem.Syntax FormalSystem.ProofSystem

noncomputable example (A B : Formula) : [A, A.imp B] ⊢ B := by lclose

noncomputable example (A B : Formula) : ⊢ A.imp ((A.imp B).imp B) := by
  lintro hA
  lintro hAB
  lclose
```

## Modal and temporal subformulas are opaque — to the first arm

`□`, `Until` and `Since` subformulas — and free formula variables — are reified as opaque
variables **by the propositional arm**. That arm therefore decides validity *treating them as
atoms*, which is why the fixture below closes on it: it is a propositional modus ponens whose
premises happen to be modal, not a modal step.

```lean
-- Closes on the first arm: a propositional modus ponens whose premises happen to be modal.
noncomputable example (A B : Formula) :
    [A.box, A.box.imp (A.untl B)] ⊢ A.untl B := by lclose
```

The opacity is a property of that arm and not of the tactic. A leaf whose proof needs a genuine
modal or temporal step is **no longer refused outright**: the propositional arm declines it, and
the compositional-builder arm then gets its turn on the same chain, recursing through all six
primitive constructors.

```lean
-- Closes on the SECOND arm: necessitation of a provable body. The propositional skeleton here is
-- the single opaque variable `var 0`, which is not a tautology, so the first arm declines.
example (A : Formula) : ⊢ (A.imp A).box := by lclose

-- Also the second arm: `□A → G(□A)` is the TF derived theorem.
example (A : Formula) : ⊢ A.box.imp (A.box.allFuture) := by lclose

-- Also the second arm, and a genuine modal step: `□A → A` is the modal T axiom instance, which
-- the builder matches directly. Under a context it is the same route plus the shared tail.
example (A : Formula) : ⊢ A.box.imp A := by lclose
example (A : Formula) : [A.box] ⊢ A := by lclose
```

What neither arm closes is a leaf whose proof needs a modal step the builder's own strategy set
does not reach — for instance distributing `□` across a conjunction, which is a theorem the
proof mode can prove but not one the builder can find:

```lean
-- Refused by both arms: the skeleton is two unrelated opaque variables implying a third, and
-- `□`-over-`∧` distribution is outside the builder's reachable set.
example (A B : Formula) : [A.box, B.box] ⊢ (A.and B).box := by lclose
```

Use the modal tactics for that, then `lclose` on what remains:

```lean
noncomputable example (A B : Formula) : [A.box, B.box] ⊢ (A.and B).box := by
  lstart hA hB
  lmodal_intro necessity using [] keeping [hA, hB] as hA hB
  lsplit
  · lmodal_use hA
  · lmodal_use hB
```

## A named derivation does not enter the object context

`lclose`'s discharge step (step 1 above) reads only the formulas already listed in the goal's
own object context. A derivation named by a scoped tactic's `as` clause — `lmodal_use hk as
hphi`, for instance — is a Lean local holding a derivation, not an entry appended to that
context list, so `lclose` never sees it.

```lean
-- Refused: `hA` names a derivation of `A`, but the object context stays `[A.box]`. The
-- discharged skeleton is `□A → ¬¬A`, two unrelated opaque atoms, not a tautology.
example (A : Formula) : [A.box] ⊢ A.neg.neg := by
  lstart hBox
  lmodal_use hBox as hA
  lclose
```

Reaching a leaf like this needs the context itself to carry the fact `lclose` must discharge,
not merely a named local holding it.

## An abstract context degrades rather than refusing

When the object context cannot be enumerated — an abstract `Γ`, or a concrete head over an
abstract tail — nothing is discharged, and the closer takes the plain weakening path. The leaf
still closes whenever its own conclusion is a tautology.

```lean
noncomputable example (Γ : Context) (A B : Formula) :
    Γ ⊢ A.imp (B.imp A) := by lclose

noncomputable example (Γ : Context) (A : Formula) :
    (A :: Γ) ⊢ A.imp A := by lclose
```

## The compositional-builder arm

The second arm runs `FormalSystem.Metalogic.Decidability.buildCompositionalProof`, the one
derivation-returning procedure in the tree a proof term can consume (the table below says why).
Four things are worth knowing about it before relying on it.

**The fragment is a union of strategies, not a characterised class.** The builder succeeds on a
closed formula exactly when one of five strategies does: a direct axiom instance match
(`matchAxiom`, which covers 18 of the 20 axiom schemata), a derived-theorem head shape
(`matchDerived` — TF, `□φ → Gφ`, `□φ → Hφ`, `φ → φ`, `φ → ¬¬φ`, plus the mirror cases),
necessitation of a body the builder itself reaches, the dedicated `□⊥ → X` arm, and `A → B`
whenever `B` is itself reachable. That union is stated as a union deliberately: it is not known to
coincide with any natural syntactic fragment, and a goal just outside it fails with the ordinary
refusal rather than with anything more informative.

**Fuel 60, measured and not assumed.** Fuel rather than the heartbeat budget is the binding
limit. Measured on the pinned toolchain under default options: `□⁵⁰(p → p)` closes at fuel 60, a
50-link implication chain over `p → p` closes at fuel 60, and `□²⁰(p → p)` *declines* at fuel 20
while `□¹⁹(p → p)` closes there. Because the limit is fuel, the arm needs no resource-ceiling
guard and adds no fourth refusal: a decline reduces promptly to `false` in the kernel.

**A lighter axiom profile.** This arm reaches `tautologyDerivableFc'` on no path, so it measures
`[propext, Quot.sound]` — strictly lighter than the propositional arm's
`[propext, Classical.choice, Quot.sound]`. The row `closeBuilderBox` in
`Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` pins it.

**The 15-leaf ceiling fires before either arm, and that is a real limitation.** The
`maxDistinctLeaves` guard is checked on the propositional reification, before any arm runs, so a
goal with 16 or more distinct opaque subformulas is refused with the ceiling message **even where
the builder could have closed it**. The ceiling keeps its position deliberately: moving the
builder attempt in front of it would change the message such a goal receives. The limitation is
recorded here rather than engineered around.

## Fixtures must be `noncomputable` — on the first arm only

Every `DerivationTree`-valued declaration built through the **propositional** arm needs the
`noncomputable` keyword. A plain `example` on that arm fails to compile with

> failed to compile definition, consider marking it as 'noncomputable' because it depends on
> 'FormalSystem.Metalogic.Decidability.Propositional.tautologyDerivableFc'', which is
> 'noncomputable'

The keyword is not a weakening of the result. The tautology *check* stays computable and
kernel-reduced — `FormalSystem/Metalogic/Decidability/Propositional/PropForm.lean`'s own
noncomputability note records that the checker is unaffected — and only the soundness theorem
that converts a check into a derivation is noncomputable, because its Kalmar construction reaches
`Classical.propDecidable`. The closer's axiom profile is pinned at
`[propext, Classical.choice, Quot.sound]`, with no dependency on a compiler-evaluated decision
procedure.

The **builder** arm's fixtures do not need the keyword and should not carry it: that route
reaches `tautologyDerivableFc'` nowhere, `buildCompositionalProof` is computable, and
`matchDerived` beneath it admits only computable derived theorems. The three fixtures in
`CloseTest.lean`'s `## Non-propositional leaves` section are plain `example`s for that reason, and
their lack of the keyword is itself the evidence that they do not route through the first arm.

## The three refusals

`lclose` fails with one of exactly three messages, quoted here as the source states them.

**A calculus with no reflective closer.** The reflective transfer behind `lclose` — a single
schema from a kernel-checked tautology verdict to a closed derivation — is stated for TM only, so
a calculus that does not have it is refused rather than approximated. The refusal is reached by
instance absence: only TM declares the leaf-closer capability, synthesis fails for anything else,
and the elaborator catches that failure. The calculus named in the message is read off the goal
itself, so a further calculus reaches the same refusal and names itself. At a
`PlusDerivationTree` goal it reads:

> lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer
> yet

**Too many distinct opaque subformulas.** The kernel decision is exponential in the number of
distinct reified leaves, and the ceiling is 15:

> lclose refuses a leaf with 16 distinct opaque subformulas: the kernel decision is exponential
> and the limit is 15

The ceiling is a measurement on the pinned toolchain under default options, not a theorem: 13
leaves take about 5s, 14 about 10s, 15 about 17s, and at 16 the elaborator aborts with
`(deterministic) timeout at whnf, maximum number of heartbeats (200000)`. The guard exists so
that the failure is a message a reader can act on rather than a kernel abort, and it fires before
any decision is attempted, so refusing is cheap. Raising `maxHeartbeats` to buy a larger budget
is deliberately not offered.

**Neither arm applies.** This is the ordinary case of asking the closer to close a leaf that is
neither propositionally valid nor within the builder's reachable set. Its wording names the
propositional skeleton because that is the first arm's verdict, and the same message is reused
verbatim when the builder declines too — reused deliberately, so the closer stays at exactly
three refusals with no new diagnostic site:

> lclose cannot close this leaf: its propositional skeleton is not a tautology, so no
> propositional closer applies

## Which decision procedures can close a leaf

The repository carries many decision procedures. Only some of them can ever close a proof-mode
leaf, and the dividing line is not the one a reader expects.

**Returning a derivation is necessary but not sufficient. Term-reachability is the real test.** A
`def` returning `Option Data` is consumable from a proof term by `(·).get (by rfl)` **iff its
recursion is structural**. A definition with a `termination_by` clause compiles to
`WellFounded.fix`, which the kernel does not unfold, so its `Option` never reduces to a
constructor and no `rfl` can see inside it. The diagnostic that distinguishes this from a
heartbeat-budget problem is specific and worth knowing: `decide` reports such a goal as **stuck
at the `Decidable` instance**, not as a `(deterministic) timeout`. That is why the two columns
below are kept separate. Folding them would make the table assert that `findProofCombined` is
usable, which is measured false.

A verdict-only procedure cannot stand in for either. Its soundness is semantic — of the shape
`isValid φ = true → ⊨ φ` — and nothing semantic may stand in for a derivation in this proof
mode, so a validity verdict closes nothing however trustworthy it is.

**No procedure serves a TM⁺ goal, and that is a measurement.** `PlusDerivationTree` occurs **zero**
times under `FormalSystem/Metalogic/Decidability/`, and the three TM⁺ subtrees there are
refutation-semantic by their own READMEs' accounts. So the TM⁺ refusal stands for an unchanged
reason, by instance absence, and the builder arm is TM-only for a second independent reason: it
consumes `DerivationTree` over `Formula`.

Every name in the left column is read inside `FormalSystem/Metalogic/Decidability/`: a
namespace-qualified declaration where one is named (`Propositional.tautologyDerivableFc'`,
`ProofExtraction.buildCompositionalProof`), a subtree of that directory where a whole family is
meant (`WitnessFamily/`, `Verified/`), and a namespace in `FormalSystem/Automation/ProofSearch/`
for the two `Automation.ProofSearch.*` rows. Rows are one per entry point, not one per module.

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
| `Automation.ProofSearch.matchAxiom` / `matchDerived` / `matchMirror` | **derivation** at `.Base`, `[]` | yes | axiom and computable-derived-theorem head shapes | TM |
| `DecisionProcedure.decide` and siblings (`decideAuto`, `decideOptimized`, `decideBlocking`, `decideWithTrace`) | `DecisionResult`, carrying `⊢ φ` on `.valid` | no — routes through tableau and WF search | full tableau, fuel-bounded; `extractionFailed` is a real outcome | TM |
| `DecisionProcedure.isValid` / `isSatisfiable` / `isTautology` / `isContradiction` | **verdict only** (`Bool`); soundness is semantic (`sound_of_isValid : … → ⊨ φ`) | no — semantic | tableau | TM |
| `CountermodelExtraction` | countermodel (refutation) | not applicable — never closes a goal | open saturated branch | TM |
| `Closure.ClosureReason.axiomNeg` | carries a derivation, inside a tableau node | no — only obtainable from a built tableau | branch closure by an axiom's negation | TM |
| `Compression.decidableValidZTime` | **verdict only** (`Decidable (ValidZTime φ)`), semantic, not choice-free | no — semantic, **and not reachable by `decide` at any size**: the instance exhausts the recursion depth on `p → ⊥`, the smallest interesting formula, measured both at the default `maxRecDepth` and at `maxRecDepth 100000` | `FrameClass.ZTime`; `Compression.decidableSemanticConsequenceZTime` is the premise-bearing form, at arbitrary finite `Γ` | TM |
| `WitnessFamily/` (`decidableCertifies` and the four condition deciders) | **verdict only** — refutation certificate; `joint_countermodel` is semantic | no — semantic | ℤ-time refutation | TM |
| `BiLasso/` (`check`, `Assembly.decidableValidZTime`) | **verdict only**; the validity route is conditional on an `fmp` hypothesis the repository's own probe refutes | no — semantic, and the condition fails | satisfiability at a state of one *presented* ℤ-frame | TM |
| `PlusWitnessFamily/` (`decidablePlus*`, `plusRefutes_of_certifies`) | **verdict only** — refutation; the compression theorem is withdrawn | no — semantic | ℤ-time refutation with stability | **TM⁺** |
| `PlusSlicedCertificate/` (`Check.Certifies`, `decidableCertifies`) | **verdict only** — refutation (`Sound.plusRefutes_of_certifies`) | no — semantic | time-sliced ℤ × `Fin n` presentations | **TM⁺** |
| `RaySummary/StabCheck` (`stabCheckSig`, `decidableStabOfPresented`) | **verdict only** — a `⨀` check, conditional on `Presented`, which is refuted as a completeness carrier | no — semantic and vacuous on the probed model | one seam, `box`/`stab`-free fragment | **TM⁺** |
| `FrameLassoCertificate.presentsWindow` | **verdict only** (`Bool`) — a frame-presentation check, not a validity decision | no — semantic | bounded convex histories over a ℤ-frame | neither |
| `Verified/` (21 files, incl. `Verified/Decidable.lean`) | no procedure — correctness theory (termination bounds, satisfiability preservation, truth lemmas) | not applicable | — | TM |
| `FMP/` (6 files) | no procedure — finite model property | not applicable | — | TM |
| `IntPresentation`, `EffectiveOrbit`, `EffectivePeriodicExtension` | data and constructions, not deciders | not applicable | — | TM |
| `CancellableExpansion` | `IO`-valued mirror of `decide` | no — an `IO` action cannot appear in a term | same as `decide` | TM |
| `Tableau`, `Saturation`, `SignedFormula`, `TraceCertificate` | engine internals | not applicable | — | TM |

Of the whole table, exactly four rows are both derivation-returning and term-reachable:
`tautologyDerivableFc'`, which the propositional arm already uses, and
`buildCompositionalProof` together with the two it calls (`tryAxiomProof`, and
`matchAxiom`/`matchDerived`/`matchMirror`), which the builder arm uses as one unit. There is no
third capability to add, and reaching a search- or tableau-backed closer would need a
compiled-evaluation oracle over a non-dependent mirror of `DerivationTree`, with a `ToExpr`
instance and a rebuilder — none of which exists, and all of which would introduce exactly the
compiled-evaluation dependency this proof mode refuses.

Completeness of proof extraction is a separate, open question and not a prerequisite here: a
closer needs soundness-by-construction and a clear failure message, not completeness.

## Answering a leaf no closer proves: the countermodel round trip

A leaf `lclose` refuses is not thereby false, and a countermodel is not thereby a proof that it
is. Both halves of that sentence matter, and the tactics below keep them apart: everything here
is a **diagnostic**. Nothing it reports discharges a goal, assigns a proof term or enters the
trust base, and running a diagnostic and then closing the leaf by hand behaves exactly as if the
diagnostic had not run.

### The precedence

A leaf is answered in three steps, cheapest and most trustworthy first.

1. **The countermodel library.** `lcountermodel` looks the leaf's inference up in the registered
   rows of `BimodalLib/Countermodels/`, to a renaming of its atoms, and reports a hit with the
   row's frame class, grade, model and note. A hit is a kernel-checked refutation of an inference
   that is a renaming of the leaf's — which is why it comes first. A row counts as a hit only
   where its frame class reaches the goal's: a row refutes its inference at the class it is
   filed at and at every class below it, so the `ZTime` row for `GGp → Gp` answers a `Base` or a
   `ZTime` goal and is not a hit at `Dense`, where that formula is an axiom. A row of the right
   shape filed out of reach is named in the miss report, and the tableau then runs as on any
   miss. Against a goal stated at a frame-class variable, a row is reported as refuting one
   instance.
2. **The in-repository tableau.** On a lookup miss, the same tactic folds the leaf
   (`γ₁ → ⋯ → γₙ → σ`) and runs the tableau at the goal's own frame class. When the branch passes
   the gate bundle it reports at the **gated tableau** grade, which is the claim that
   `BimodalLib.not_genericConsequenceIn_of_gatesOK` applies to the branch. When the bundle does
   not hold, the `invalid` verdict is reported as **explicitly heuristic**: it is the decision
   procedure's own, backed by no theorem, and the failing gates are named.
3. **The ModelChecker.** `lexport` prints the folded leaf in the form the companion repository's
   oracle CLI accepts, and `lake exe leaf_export` re-verifies the certificate that comes back.

Step (3)'s trigger is read as **"a leaf the tableau cannot grade"**, and `lexport` is additionally
invocable on any TM leaf so that the bytes can be inspected without first provoking an ungradable
one. `records/proof-mode.md`'s M14b block states a narrower trigger — a leaf outside the tableau's
language. The wider reading above is the operative one and the record's owner should ratify or
reverse it; the narrow reading is unimplementable as stated, because the tableau accepts all four
frame classes, so no out-of-language leaf exists for which a wire tag also exists.

### Why the two deciders are complementary rather than redundant

They are measured to divide the four frame classes exactly between them.

| Frame class | The tableau's gate bundle | The oracle |
| --- | --- | --- |
| `Base` | holds — a gated verdict | refuses the class |
| `Dense` | holds — a gated verdict | refuses the class |
| `RTime` | holds — a gated verdict | refuses the class |
| `ZTime` | **fails** — a heuristic verdict only | **the one class it serves** |

At `ZTime` the bundle's `region_label_check` and `temporal_witness_check` come back `false` on an
open branch even for a trivially invalid formula, so a heuristic verdict there is the expected
outcome rather than a failure of the leaf. That is a fact about today's `.ZTime` tableau rules and
not a theorem about them; `Tests/BimodalLibTest/DiagnoseTest.lean` pins the flags, so a change in
those rules reddens the build rather than silently changing what a verdict means.

### The round trip, concretely

The outward half sends one formula. The oracle's CLI takes a single positional `formula_json` and
has no premises input — the `target.premises` and `target.conclusions` fields appear only on the
certificate it *returns* — so the leaf is folded before it is sent. The fold is forced by that
input surface and not by the Lean side: `Compression.decidableSemanticConsequenceZTime` covers
`SemanticConsequenceIn FrameClass.ZTime Γ σ` at arbitrary finite `Γ`.

The inward half takes the oracle's `countermodel.certificate` field, **re-serialized with compact
separators**, and pipes it to `lake exe leaf_export`. A stronger verdict reads

> {"round_trip":"leaf-export","status":"countermodel","time":-2,"acceptance":"entailment","echo":…}

where `"acceptance":"entailment"` means Lean constructed a term of `WitnessFamily.Refutes` rather
than merely deciding four conditions.

**The compaction is required, not cosmetic, and it is a property of the bytes rather than of the
object.** The canonical parser admits no interior whitespace at all, so the same certificate under
a default serializer — Python's `json.dumps` defaults are `", "` and `": "` — is answered

> {"round_trip":"leaf-export","status":"error","message":"expected a decimal numeral"}

which reads like a malformed-number bug and is not one. Both halves of that asymmetry are stored
in `Tests/fixtures/leaf-export-certificate.jsonl` and asserted in
`Tests/BimodalToolsTest/LeafExportTest.lean`, so the requirement is a tested fact rather than a
documented caveat.

### The stability modal is refused rather than exported

A TM⁺ leaf naming `⊡` gets a stated refusal from both tactics, and the refusal names the gap on
both sides: `BimodalTools.CanonicalWire` encodes `Formula` and carries no `PlusFormula` encoder or
decoder, and the oracle's own tag vocabulary has no `stab` tag to decode into. The gap is exactly
one tag wide on each side, and closing it is a two-sided change that cannot be landed from this
repository. The one step that does serve such a leaf is the library lookup:
`BimodalLib.Countermodels.ModalBoolean.Base.cmStabBox` is the demonstration that it can.

### Two honest limits

- **The live-oracle run is a documented manual step and not a test.** Nothing in this repository's
  test suite invokes the oracle: the certificate under `Tests/fixtures/` is stored, so the inward
  half is reproducible without the companion checkout, and the outward half is pinned as the bytes
  the oracle was actually sent. Refreshing the fixture needs the companion repository.
- **`BimodalLib` and `BimodalTools` are absent from `defaultTargets`.** A plain `lake build`
  compiles neither, so neither `lcountermodel` nor `lexport` is available to someone who has only
  run that. `lake build BimodalLib` and `lake build BimodalTools` are what bring them into scope.

### Where the diagnostics live

- Library lookup and tableau arms: `BimodalLib/Countermodel/Diagnose.lean`
- Their pins: `Tests/BimodalLibTest/DiagnoseTest.lean`
- Export and round trip: `BimodalTools/LeafExport.lean`, `BimodalTools/LeafExportMain.lean`
- Their pins and the certificate fixture: `Tests/BimodalToolsTest/LeafExportTest.lean`,
  `Tests/fixtures/leaf-export-certificate.jsonl`
- The division of labour between the two repositories:
  `../../development/proof-mode-transition-systems.md`

`scripts/check-proof-mode-error-coverage.sh` does **not** reach either module: it enumerates its
sites from `FormalSystem/Automation/ProofMode/` and `FormalSystem/Tactic/` only. The diagnostics
above are therefore pinned by hand in the two test modules named, and are neither counted by nor
creditable to that gate.

## Where to look

- Elaborator: `FormalSystem/Automation/ProofMode/Close.lean`
- Acceptance fixtures: `Tests/BimodalTest/Automation/ProofMode/CloseTest.lean`
- Refusal pins: `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`
- Axiom pins: `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean`
