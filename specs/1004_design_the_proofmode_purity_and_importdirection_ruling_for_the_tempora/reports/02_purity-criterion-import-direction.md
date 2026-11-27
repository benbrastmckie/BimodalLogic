# Research Report: Task #1004

**Task**: 1004 - Design the proofmode purity and importdirection ruling for the tempora
**Started**: 2026-11-27T00:00:00Z
**Completed**: 2026-11-27T00:00:00Z
**Effort**: medium
**Dependencies**: parent record `960` (`proof_mode_split_shared_test_and_guide_files`), Phase 2
**Sources/Inputs**:
- Codebase: the five Lean modules named in the dispatch, plus `ProofMode/Modal.lean`,
  `ProofMode/ModalBoolean.lean`, `ProofMode/Boolean.lean`, `ProofMode/PlusRules.lean`,
  `ProofMode/PlusTemporal.lean`, `ProofMode/ModalTemporalBoolean.lean`,
  `Theorems/TemporalDerived.lean`, `Theorems/Combinators.lean`, `Theorems/DeductionTheorem.lean`,
  `Theorems/Propositional/Core.lean`, `Theorems/DiscreteUnfolding.lean`
- `records/proof-mode-architecture.md` (read in full, 311 lines)
- lean-lsp MCP: `lean_references`, `lean_run_code` (four compiled probes)
- No literature source referenced by this task; the Literature Extraction Protocol does not apply
**Artifacts**:
- `specs/1004_design_the_proofmode_purity_and_importdirection_ruling_for_the_tempora/reports/02_purity-criterion-import-direction.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The purity criterion is conclusion-keyed, not statement-wide.** A rule belongs to a pure
  family module iff the formula it *derives* names no connective of another family; a foreign
  connective may appear freely in its premises. The decisive evidence is in the tree already:
  the landed, reviewed **pure** module `ProofMode/Modal.lean` holds
  `diamondConsequence (hMap : Γ ⊢ (A.imp B).box) (hA : Γ ⊢ A.diamond) : Γ ⊢ B.diamond` — an
  implication in a hypothesis, under a scope, in a pure family module.
- **A closed implication schema is not proof-mode content at all**, so the question "where in
  the proof-mode tree does a proof device go?" has the answer "nowhere". A declaration stated as
  `⊢[fc] A` is a theorem of the calculus and belongs in the derived-theorem layer *below*
  `FormalSystem/Theorems/ProofMode/`. `Modal.lean` already does exactly this: it reaches **down**
  to `Theorems.ModalS5` for `kDistDiamond` rather than sideways to `ModalBoolean.lean`.
- **This makes acyclicity structural, not inspected.** Once the schemata are below, every
  remaining edge inside the proof-mode tree runs from a larger family index to a smaller one,
  and family-index inclusion is a partial order. The cycle cannot recur for a future interaction
  module — which was the stated reason for rejecting candidate (b).
- **`gWeaken`: yes, a misfiling — but the layout plan named the wrong destination.** It is a
  closed schema and belongs in `Theorems/TemporalDerived.lean`, beside `gDistribution`,
  `gTransitivity`, `gImpTrans` and `gAndIntro` — and decisively beside `gImpliesGId`
  (`TemporalDerived.lean:331`), which is literally `gWeaken a a`.
- **`records/proof-mode-architecture.md:140` needs amending; line 213 does not.** Line 140 is not
  merely silent on proof devices — it already contradicts the record's own filing tables at
  lines 135, 136, 228 and 294, independently of this flattening. Exact replacement text is given
  in [Decisions](#decisions).
- **The import line at `Temporal.lean:7` flips direction**: `TemporalBoolean.lean` imports
  `Temporal.lean`, matching the interface-class extension order the record already fixes at
  line 200.

## Context & Scope

Researched: the correct purity criterion and proof-device placement rule for the whole
proof-mode tree, and the resulting import DAG over the six destination files of the parent
record's blocked Phase 2 flattening.

Constraints honoured: no Lean source file was edited; no declaration moved; no import line
changed; no `private` removed; no `sorry`, `def X := True` or other placeholder was written. The
four compiled probes were run as standalone snippets through `lean_run_code`, which does not
touch the working tree. Candidate resolutions (a) and (b) as originally stated are not re-adopted
— see [Risks & Mitigations](#risks--mitigations) for why each remains rejected, including a
fourth ground against (a) that the parent spawn analysis did not name.

### Carried-Figure Discipline: premise re-validation

The dispatch's `## Description` was checked against live state, not trusted. Results stated
explicitly, including where they only confirm the description:

| Carried claim | Verdict |
|---|---|
| `Temporal.lean` 80 lines, `TemporalBoolean.lean` 118, `TemporalComposition/Temporal.lean` 169, `.../TemporalBoolean.lean` 229, `.../TemporalZTime.lean` 210 | **Confirmed**, all five exact (`wc -l`) |
| `Temporal.lean:7` imports `TemporalBoolean` | **Confirmed** on disk, verbatim |
| `records/proof-mode-architecture.md:140` carries the bolded purity principle | **Confirmed**; the sentence spans lines 140–141 |
| `records/proof-mode-architecture.md:213` is the `TemporalBoolean` Interactions row | **Confirmed**, exact |
| Internal import chain: `TemporalComposition/{TemporalBoolean,TemporalZTime}.lean` both import `TemporalComposition/Temporal.lean`, which imports `Boolean`, `PlusTemporalZTime`, `Congruence`, `ModalTemporalBoolean` | **Confirmed**, all five import lines exact |
| `futureConsequence`/`futureBind`/`futureKeep`/`reflectThm` are the four `Temporal.lean`-filed declarations that the flattened `TemporalBoolean.lean` content applies | **Confirmed** as to the dependency; one correction — `reflectThm` is a closed schema, not a contextual rule, and under this ruling it leaves the proof-mode tree, so only three of the four remain a ProofMode-internal edge |
| "nine declarations are `private` and referenced across the TM/TM⁺ namespaces of the same file" | **Corrected in both directions.** `casesRule` is referenced only inside the TM namespace (`TemporalBoolean.lean:114,139`), so it is not cross-namespace; and `nextOfAllFutureRule`/`prevOfAllPastRule` *are* `private` and *are* referenced from the TM⁺ namespace (`TemporalZTime.lean:189,194`) but go unnamed. The correct cross-namespace set is **ten**, not nine. Under the adopted design the figure changes character entirely — see [Decisions](#decisions). |
| `gWeaken` is applied by `untilIntroRule` | **Confirmed, and incomplete.** `lean_references` returns exactly **two** consumers, in two *different* destination files: `untilIntroRule` (`TemporalComposition/Temporal.lean:59`) and `nextOfAllFutureRule` (`TemporalComposition/TemporalZTime.lean:84`). |
| `lake build` / `lake test` green for the five landed phases | **Not re-measured.** No build was run; this task edits no source, so the parent's green status is neither confirmed nor disturbed here. Stated as unverified rather than carried as fact. |

## Findings

### Codebase Patterns

**1. Every proof-mode module has the same two-layer internal shape.** Each file holds *closed
theorem schemata* stated `⊢[fc] A` (conventionally suffixed `...Rule`) and *contextual rules*
stated `Γ ⊢[fc] … → Γ ⊢[fc] …`. The contextual rules are the proof-mode interface a user
applies; nearly all have the body `ctxMp (ctxMp (thmIn SCHEMA) h₁) h₂` — apply a closed schema to
the hypotheses.

**2. The schemata the committed `Temporal.lean` applies are already below the proof-mode tree,
and that is why it has no cycle today.** `futureConsequence` applies `fMono`; `untilGuard`
applies `untilMonoGuard`; `futureKeep` applies `gTransitivity`. All of these are closed
implication schemata, and all live in `FormalSystem.Theorems.TemporalDerived` — outside
`ProofMode/`. The *only* schemata `Temporal.lean` reaches sideways for are `futureBindRule` and
`pastBindRule`, and those are the only reason `Temporal.lean:7` exists. The cycle is caused by
two declarations having been placed one layer too high, not by a classification disagreement.

**3. `ProofMode/Modal.lean` is the landed precedent, and it settles both sub-questions.**

```lean
-- FormalSystem/Theorems/ProofMode/Modal.lean:37  (a PURE family module)
def diamondConsequence {fc : FrameClass} {Γ : Context} {A B : Formula}
    (hMap : Γ ⊢[fc] (A.imp B).box) (hA : Γ ⊢[fc] A.diamond) :
    Γ ⊢[fc] B.diamond :=
  ctxMp (ctxMp (thmIn (ModalS5.kDistDiamond A B)) hMap) hA
```

Its imports are `ProofMode.Boolean` and `Theorems.ModalS5` — **not** `ProofMode.ModalBoolean`.
So the Modal family already (i) tolerates a foreign connective in a hypothesis inside a scope,
and (ii) reaches *down* for the closed schema. The Temporal family needs no new principle, only
the same one.

**4. `TemporalDerived.lean` is the natural home, and already holds `gWeaken`'s own instance.**
It imports nothing from `ProofMode/` and holds `gDistribution`, `hDistribution`,
`gTransitivity`, `hTransitivity`, `gMono`, `fMono`, `pMono`, `untilMonoGuard`, `untilMonoEvent`,
`sinceMonoGuard`, `sinceMonoEvent`, `gImpTrans`, `hImpTrans`, `gAndIntro`, `gContrapose`,
`contrapositive`. Line 331 holds:

```lean
def gImpliesGId {fc : FrameClass} (a : Formula) : ⊢[fc] a.allFuture.imp (a.imp a).allFuture
```

which is exactly `gWeaken a a`. A generalisation of an existing `TemporalDerived` theorem was
filed in the proof-mode tree; that is the whole of the `gWeaken` question.

**5. Three declarations in the flattened `TemporalBoolean.lean` name no temporal operator at
all.** `closed2` and `closed3` (`⊢ A.imp (B.imp C)` closure combinators over `deductionTheorem`)
and `casesRule` (`⊢ (φ₁→χ) → ((φ₂→χ) → (φ₁∨φ₂ → χ))`) are family-neutral or purely Boolean.
Filing them under *Temporal* with Boolean violates principle 4 ("a rule's statement names only
the operators it is about") as it stands, with no amendment needed. Note also that
`LinearityDerived.lean:76` already holds `orElimThm`, the hypothetical-premise form of
`casesRule` — a possible de-duplication, flagged not asserted.

**6. `TemporalZTime.lean` is the existing counterexample to line 140 read literally.**
`untilContractRule`'s statement is
`⊢ ((X e) ∨ (X (g ∧ U g e))).imp (U g e)` — naming `∨`, `∧` and `→` — and the record's own
frame-class table (line 228) and "Where the work sits" row (line 294) file one-step Until/Since
unfolding under `TemporalZTime`, a module name carrying no Boolean. This is a *pre-existing*
inconsistency, not one Phase 2 introduces.

**7. `PlusTemporal.lean` already uses a better TM⁺ transfer idiom than the incoming one.** Its
private `transferBinary` transfers a TM *contextual* rule with its premises in a two-element
context (`DerivationTree fc [A, B] C`), whereas the incoming `TemporalSchema.apply2` transfers a
*closed implication schema* (`DerivationTree fc [] (A.imp (B.imp C))`). The `transferBinary`
route never needs the schema, so the cross-namespace `private` pressure is an artifact of the
`apply2` idiom, not of flattening. Measured — see Recommendation R5.

**8. Two Plus temporal schemata are misfiled in the largest interaction module.**
`futureIteration` and `pastIteration` (`ModalTemporalBoolean.lean:41,46`) are pure `.ofTMSubst`
transfers of `TemporalDerived.gTransitivity`/`hTransitivity` — closed *temporal* schemata sitting
in Modal-with-Temporal-with-Boolean. TM⁺ `futureKeep`/`pastKeep` consume them, so without this
being addressed `PlusTemporal.lean` would have to import `ModalTemporalBoolean.lean`: a
family module importing the largest interaction. Flagged as a follow-up, not a Phase 2
requirement (see R8).

**9. There is no derived-theorem layer for TM⁺ schemata.** On the TM side every closed schema has
a home below `ProofMode/`; on the TM⁺ side there is no `Theorems/PlusTemporalDerived.lean`, which
is why finding 8 happened. This asymmetry does not threaten acyclicity (see
[Decisions](#decisions), D6) but it is the structural cause of finding 8.

### External Resources

No Mathlib declaration or external documentation was required: the question is one of this
repository's own module layout, and every input was in-repo. No rate-limited search tool was
called, so no fallback or rate-limit handling arose. `lean_local_search` was not needed because
`lean_references` answered the one existence/usage question directly, at the
`consulted`-equivalent evidence tier of a live LSP (the dispatch's
`<lean-readiness-context>` reported the server registered and reachable, and all four
`lean_run_code` probes returned structured results, confirming responsiveness rather than a
live-but-hung server).

### Recommendations

**R1 — Adopt the two-question filing criterion** stated in full as D1/D2 below: first ask whether
the declaration is a closed schema or a contextual rule (which decides *layer*), then, for a
contextual rule, read its *conclusion* to get its family index (which decides *module*).
*[No compiled gate applicable — a filing principle, naming no landable artifact.]*

**R2 — Move all 23 TM closed schemata out of the proof-mode tree** to the destinations in the
classification table below (`TemporalDerived.lean`, `DiscreteUnfolding.lean`,
`DeductionTheorem.lean`, `Propositional/Core.lean`).
*[VERIFIED: PASS — 16 of the 23 re-elaborated verbatim via `lean_run_code` against imports
strictly below `ProofMode/` (`TemporalDerived`, `DeductionTheorem`, `Propositional.Core`,
`DiscreteUnfolding`), zero diagnostics across two probes. The 7 not probed directly:
`pastCollapse`, `futureConjunction`, `pastConjunction`, `pastBindRule` already compile today in
the flat `TemporalBoolean.lean`, whose sole import is `TemporalDerived`, so the live build
already demonstrates them; `sinceContractRule`, `untilExpandRule`, `sinceExpandRule` are
`DiscreteUnfolding….lift` wrappers structurally identical to the measured `untilContractRule`.]*

**R3 — File `gWeaken` in `FormalSystem/Theorems/TemporalDerived.lean`**, not in either
`ProofMode/Temporal.lean` (its current site) or `ProofMode/TemporalBoolean.lean` (the layout
plan's correction).
*[VERIFIED: PASS — `gWeaken` elaborated with `TemporalDerived` plus sub-`ProofMode` imports only,
zero diagnostics; and `example (a : Formula) : ⊢[fc] a.allFuture.imp (a.imp a).allFuture :=
gWeaken a a` compiled, confirming it generalises the `gImpliesGId` already in that file.]*

**R4 — Flip `Temporal.lean:7`**: delete `import FormalSystem.Theorems.ProofMode.TemporalBoolean`
from `Temporal.lean` and add `import FormalSystem.Theorems.ProofMode.Temporal` to
`TemporalBoolean.lean`.
*[VERIFIED: PASS, scoped — what was measured is that every schema `Temporal.lean` currently
reaches sideways for (`futureBindRule`, `pastBindRule`, `untilIntroRule`, `sinceIntroRule`)
elaborates below `ProofMode/`, which is the sole dependency the deletion requires, and that the
three surviving upward consumers (`progressConsequence`→`futureKeep`,
`pastProgressConsequence`→`pastKeep`, `leadsTo*Rule`→`futureConsequence`/`futureBind`) all point
from `TemporalBoolean` to `Temporal`. What was NOT measured is a full build of the rearranged
tree: that requires editing source, which this task's non-goals forbid. Phase 2 must run the
guarded `lake build` itself.]*

**R5 — Write the TM⁺ mirrors through `transferBinary`, not `TemporalSchema.apply2`**, so the TM⁺
side consumes TM *contextual rules* rather than TM closed schemata.
*[VERIFIED: PASS — TM⁺ `untilIntro` and `sinceIntro` compiled via `transferBinary` over the TM
contextual `ProofMode.untilIntro`/`sinceIntro`, with zero diagnostics and no reference to
`untilIntroRule`/`sinceIntroRule` anywhere in the snippet.]*

**R6 — Amend `records/proof-mode-architecture.md` lines 138–142**, replacement text in D5.
*[No compiled gate applicable — a prose record, not a Lean artifact.]*

**R7 — Leave line 213 unamended**, with the optional four-word clarification in D5.
*[No compiled gate applicable.]*

**R8 — Do not absorb the TM⁺ schema-layer gap into Phase 2.** File `futureIteration`/
`pastIteration`'s relocation and a `Theorems/PlusTemporalDerived.lean` as their own record. Phase
2 should instead keep the Plus mirror schemata in their Plus `ProofMode` modules, which is sound
because an `.ofTMSubst`-transferred schema depends only on its TM source (now below) and so
cannot create a ProofMode→ProofMode edge wherever it is filed.
*[No compiled gate applicable — a scoping recommendation; no relocation was compiled, and this
report does not claim one was.]*

## Decisions

### D1 — The criterion, question 1 (layer): schema vs. rule

> A declaration whose statement is `⊢[fc] A` — a single object-language formula over the empty
> context — is a **closed theorem schema**: a theorem of the calculus. It is filed in the
> derived-theorem layer below `FormalSystem/Theorems/ProofMode/`, by the families *its own
> statement* names.
>
> A declaration whose statement transforms derivations under an arbitrary context —
> `Γ ⊢[fc] … → Γ ⊢[fc] …`, including context-extending premises such as `A :: Γ ⊢[fc] C` — is a
> **contextual rule**: proof-mode content. It is filed in the proof-mode tree by question 2.

This is the answer to sub-question (2), and it is deliberately *not* keyed on "proof device"
status. "Proof device" is not a stable property: `untilContractRule` is simultaneously an
exported capability (it is public, and its TM⁺ mirror is re-exported by name) and the proof
device for `untilContract`. Statement shape is stable, mechanically checkable, and already the
de facto practice — `fMono`, `gDistribution`, `kDistDiamond` and three dozen siblings are all
below `ProofMode/` today.

### D2 — The criterion, question 2 (module): purity is conclusion-keyed

> A contextual rule's **family index** is the set of operator families named by the formula it
> derives — its conclusion. Foreign connectives in its premises do not enter the index. The rule
> is filed in the module for that index, with a frame-class suffix if it carries a frame
> certificate.
>
> So: **a pure family module derives no formula naming a connective of another family.** Purity
> is a property of a rule's conclusion.

This criterion was *derived from the corpus, not invented for this case*. It agrees with every
committed placement and every record row checked, across both already-landed families and the
frame-class axis:

| Declaration | Conclusion | Index | Current/record filing | Agrees? |
|---|---|---|---|---|
| `diamondConsequence` | `Γ ⊢ B.diamond` | Modal | `Modal.lean` (landed) | yes |
| `futureConsequence`, `futureBind` | `Γ ⊢ ψ.someFuture` | Temporal | `Temporal.lean` (landed); record line 136 "bind" | yes |
| `untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent` | `Γ ⊢ untl χ ψ` | Temporal | `Temporal.lean` (landed); line 136 "guard and event monotonicity" | yes |
| `untilIntro`/`sinceIntro` | `Γ ⊢ untl guard event` | Temporal | line 136 "Until and Since introduction" | yes |
| `futureKeep`/`pastKeep` | `Γ ⊢ P.allFuture.allFuture` | Temporal | line 136 "temporal 4" | yes |
| `futureAnd`/`pastAnd` | `Γ ⊢ (φ.and ψ).someFuture` | Temporal+Boolean | `TemporalBoolean.lean` (landed) | yes |
| `progressTrans`/`pastProgressTrans` | `Γ ⊢ (φ.imp χ.someFuture).allFuture` | Temporal+Boolean | `TemporalBoolean.lean` (landed) | yes |
| `boxConjIff`/`diamondDisjIff` | `… .iff …` | Modal+Boolean | `ModalBoolean.lean` (landed); line 212 | yes |
| `untilContract`/`sinceContract` | `Γ ⊢ untl guard event` | Temporal @ ZTime | record lines 228, 294 | yes |
| `nextOfAllFuture`/`nextKeep` | `Γ ⊢ φ.next` | Temporal @ ZTime | line 228 "Next and Previous" | yes |
| `leadsToConsequence`/`leadsToTrans` | `Γ ⊢ φ'.imp ψ'.someFuture` | Temporal+Boolean | line 213 | yes |

The literal reading of line 140 ("no implication in **any** statement") agrees with none of rows
2–5, 9 or 10. That is the measure of the defect it replaces.

**Why this is the right line and not an arbitrary one.** It is the statement-level reflection of
the record's own Principle 1 — "A script shows what it builds" (line 33). A rule is filed by
what it *builds*, not by what it *consumes*. Monotonicity and consequence rules are irreducibly
about an implication they consume; forbidding them from a family module would empty the Temporal
family of the content line 136 names as its defining core, and would equally evict
`diamondConsequence` from the landed `Modal.lean`.

### D3 — Acyclicity by construction

With D1 and D2 in force the import graph is acyclic **by construction**, which is what
sub-question (4)'s focus asks for and what candidate (b) could not deliver:

1. A contextual rule's proof draws on (i) closed schemata, which by D1 are all in the layer
   below and so can never point back into the tree, and (ii) other contextual rules.
2. A rule whose conclusion is purely family-shaped never needs a rule of larger index: any
   foreign connective it must handle arrives in a *premise* and is consumed by a schema from the
   layer below (D2). It has no foreign-shaped formula to build, so nothing of larger index to
   build it with.
3. Therefore every intra-tree edge runs from larger family index to smaller (or from a
   frame-class-suffixed module to its unsuffixed base). Family-index inclusion is a partial
   order, so the graph embeds in a partial order and has no cycle.

The two halves interlock: without D1, step 2's "consumed by a schema from the layer below" fails
and the upward edge reappears immediately. This is also why the ruling generalises — the next
interaction module inherits the argument rather than re-litigating it, which was the operator's
stated reason for rejecting (b).

Note that the resulting direction is not a new convention: the record already fixes it at line
200 ("every class other than `Boolean` itself extends `Boolean`") and lines 241–243 (interaction
classes extend the classes of the families they join). The import order now *equals* the
interface-class extension order.

### D4 — `gWeaken`: definite yes/no

**Yes — `gWeaken`'s current placement is a misfiling, and so is the layout plan's planned
correction.** It is a closed schema (D1), so it belongs in neither `ProofMode/Temporal.lean` nor
`ProofMode/TemporalBoolean.lean`; it belongs in `FormalSystem/Theorems/TemporalDerived.lean`.
Reasoning, in order of force:

1. Its statement is `⊢[fc] φ.allFuture.imp (ψ.imp φ).allFuture` — empty context, one formula.
   By D1 it is not proof-mode content.
2. `TemporalDerived.lean:331` already holds `gImpliesGId a : ⊢ a.allFuture.imp (a.imp a).allFuture`,
   which is `gWeaken a a`. A generalisation of a `TemporalDerived` theorem was filed upward.
3. Its siblings by statement shape — `gDistribution`, `gTransitivity`, `gImpTrans`, `gAndIntro`,
   `gContrapose` — are all in that file.
4. It compiles there: measured, zero diagnostics (R3).

So the layout plan was *right that the present site is wrong* and *wrong about the destination*;
and candidate (a), which would have kept it in `Temporal.lean`, is additionally
**underdetermined** for this very declaration — `lean_references` shows two consumers in two
different destination files, so "follow your pure consumer" does not name a unique home.

### D5 — Record amendment: line 140 yes, line 213 no

**Amend lines 138–142.** The current paragraph reads:

```
A pure rule is stated at the level of judgments, so it needs no connective from another family:
scope introduction takes a context of `□`-facts to a `□`-conclusion and mentions no implication,
where the axiom K mentions both. **A pure family module contains no implication in any
statement.** Purity is a property of the statement. The proof of a pure rule uses whatever the
calculus provides.
```

Exact replacement text:

```
A pure rule is stated at the level of judgments: it derives a formula built from its own
family's operators, whatever its premises mention. Scope introduction takes a context of
`□`-facts to a `□`-conclusion; possibility consequence consumes a boxed implication and still
concludes `◇B`. Both are Modal. **A pure family module derives no formula naming a connective of
another family: purity is a property of a rule's conclusion, and a foreign connective may appear
freely in its premises.** The axiom K is filed under Modal with Boolean because it *is* the
implication, not because it mentions one. A rule is filed by what it builds, which is principle
1 read at the level of statements.

**A closed theorem schema is not proof-mode content.** A declaration stated `⊢[fc] A`, a single
object-language formula over the empty context, is a theorem of the calculus and is filed in the
derived-theorem layer below `FormalSystem/Theorems/ProofMode/`, by the families its own statement
names: `gWeaken` beside `gDistribution` and `gTransitivity` in `TemporalDerived`, the one-step
Until and Since schemata in `DiscreteUnfolding`, the closure combinators beside
`deductionTheorem`, a schema naming only `→` and `∨` with the propositional rules. A proof-mode
module holds contextual rules, of the form `Γ ⊢[fc] … → Γ ⊢[fc] …`, and reaches *down* for the
schemata they apply, never sideways to an interaction module.

Together these keep the import graph acyclic by construction and not by inspection. A pure rule
has no foreign-shaped formula to build, so it needs no rule of larger index; the foreign
connectives it must handle arrive in its premises and are consumed by schemata from the layer
below. Every edge inside the tree therefore runs from a larger family index to a smaller one,
and family-index inclusion is a partial order. The import order is the order in which the
interface classes extend one another.
```

**Do not amend line 213.** After this ruling the proof-mode `TemporalBoolean.lean` holds
`leadsToConsequence`, `leadsToTrans`, `progressConsequence`, `progressCases` and their four past
mirrors — "leads-to consequence, transitivity and cases", in both polarities, exactly as the row
says. The row's other item, "distribution of `G` and `H`", is read in parallel with line 212's
"distribution of `□` over `∧` and of `◇` over `∨`": it is distribution over a Boolean connective,
satisfied by `futureAnd`/`pastAnd` and the `futureConjunction`/`pastConjunction` schemata of the
`TemporalBoolean` fragment. Recording that reading here is what keeps it from being
re-litigated; the K-shaped `G(A→B) → (GA→GB)` is `gDistribution`, a schema, and its contextual
form `futureMp` is pure by D2.

*Optional* clarification, if the ambiguity is judged worth closing in the record itself — replace
`distribution of `G` and `H`` with `distribution of `G` and `H` over `∧`` in the line 213 cell.
Offered, not recommended: the parallel with line 212 already fixes the reading.

**Lines 135, 136, 228 and 294 stand unamended** — and this is a result, not an omission. The
criterion in D2 was chosen so that the record's family and frame-class tables come out *true*;
the literal line 140 made four of them false.

### D6 — Scope boundary for Phase 2

Phase 2 must relocate the **TM** closed schemata (R2) and flip the import (R4). It must **not**
also build the TM⁺ derived-theorem layer. The Plus mirror schemata stay in their Plus
`ProofMode` modules for now, which is sound because an `.ofTMSubst`-transferred schema depends
only on its TM source — now below the tree — and so adds no intra-tree edge wherever it sits.
Finding 8's misfiling and a `Theorems/PlusTemporalDerived.lean` are their own record (R8).

### D7 — The `private` figure, restated

The dispatch carried this as "nine declarations lose `private`, mechanical but a real cost".
Under this design the figure is **14**, and splits into two kinds that should not be reported as
one:

- **Eleven closed schemata become public theorem-library declarations**: `untilIntroRule`,
  `sinceIntroRule`, `closed2`, `closed3`, `casesRule`, `leadsToConsequenceRule`,
  `leadsToTransRule`, `pastLeadsToConsequenceRule`, `pastLeadsToTransRule`,
  `nextOfAllFutureRule`, `prevOfAllPastRule`. These are public *because they are library
  theorems whose every sibling is public*, not because `private` was surrendered to a
  flattening. This is a correction of their status, not a cost.
- **Three genuinely new public proof-mode surfaces**: `futureMp` and `pastMp` (pure by D2, so
  they land in `Temporal.lean` and are consumed by `TemporalBoolean.lean`), and `apply3`.

And per R5, the cross-namespace pressure that motivated the original figure is itself avoidable:
the `transferBinary` idiom already used throughout `PlusTemporal.lean` lets the TM⁺ side consume
TM contextual rules directly, measured in the third probe.

## Per-Declaration Classification Table

Destinations: `T` = `ProofMode/Temporal.lean`, `TB` = `ProofMode/TemporalBoolean.lean`,
`TZ` = `ProofMode/TemporalZTime.lean`, `PT`/`PTB`/`PTZ` = the `Plus`-prefixed TM⁺ mirrors,
`PR` = `ProofMode/PlusRules.lean`. **Below** = leaves the proof-mode tree per D1.

### `TemporalComposition/Temporal.lean` — TM namespace

| Declaration | Kind | Conclusion / statement | Destination |
|---|---|---|---|
| `reflectThm` | closed schema | `⊢ B` | **Below**: `Theorems/TemporalDerived.lean` |
| `reflectContext` | contextual | `Γ.map reflectTime ⊢ A.reflectTime` — no Boolean | `T` |
| `reflectContext_involution` | plain theorem (no judgment) | context identity | `T` |
| `reflectGoal` | contextual | `Γ ⊢ A` | `T` |
| `gWeaken` | closed schema | `⊢ Gφ → G(ψ→φ)` | **Below**: `TemporalDerived.lean` |
| `untilIntroRule` | closed schema | `⊢ Gg → (Fe → U g e)` | **Below**: `TemporalDerived.lean` |
| `sinceIntroRule` | closed schema | `⊢ Hg → (Pe → S g e)` | **Below**: `TemporalDerived.lean` |
| `untilIntro` | contextual | `Γ ⊢ untl guard event` | `T` |
| `sinceIntro` | contextual | `Γ ⊢ snce guard event` | `T` |
| `futureKeep` | contextual | `Γ ⊢ P.allFuture.allFuture` | `T` |
| `pastKeep` | contextual | `Γ ⊢ P.allPast.allPast` | `T` |

### `TemporalComposition/Temporal.lean` — TM⁺ namespace

| Declaration | Kind | Note | Destination |
|---|---|---|---|
| `TemporalSchema.atom` | infra | family-neutral; merges with `PlusRules.schemaAtom` | `PR` |
| `TemporalSchema.assign4` | infra | family-neutral | `PR` |
| `TemporalSchema.apply2` | infra | family-neutral; superseded by `transferBinary` per R5 | `PR` |
| `reflectContext` | contextual | pure | `PT` |
| `reflectContext_involution` | plain theorem | — | `PT` |
| `reflectGoal` | contextual | pure | `PT` |
| `untilIntro` | contextual | pure; write via `transferBinary` (R5) | `PT` |
| `sinceIntro` | contextual | pure; write via `transferBinary` (R5) | `PT` |
| `futureKeep` | contextual | pure; consumes `futureIteration` (see finding 8) | `PT` |
| `pastKeep` | contextual | pure; consumes `pastIteration` (see finding 8) | `PT` |

### `TemporalComposition/TemporalBoolean.lean` — TM namespace

| Declaration | Kind | Conclusion | Destination |
|---|---|---|---|
| `closed2` | closed schema | `⊢ A→(B→C)`; names no temporal operator | **Below**: `Theorems/DeductionTheorem.lean` |
| `closed3` | closed schema | `⊢ A→(B→(C→D))`; names no temporal operator | **Below**: `Theorems/DeductionTheorem.lean` |
| `leadsToConsequenceRule` | closed schema | `⊢ …` | **Below**: `TemporalDerived.lean` |
| `leadsToTransRule` | closed schema | `⊢ …` | **Below**: `TemporalDerived.lean` |
| `casesRule` | closed schema | `⊢ (φ₁→χ)→((φ₂→χ)→(φ₁∨φ₂→χ))`; pure Boolean | **Below**: `Theorems/Propositional/Core.lean` |
| `pastLeadsToConsequenceRule` | closed schema | `⊢ …` | **Below**: `TemporalDerived.lean` |
| `pastLeadsToTransRule` | closed schema | `⊢ …` | **Below**: `TemporalDerived.lean` |
| `futureMp` | contextual | `Γ ⊢ B.allFuture` — clean | `T` (pure by D2) |
| `pastMp` | contextual | `Γ ⊢ B.allPast` — clean | `T` (pure by D2) |
| `leadsToConsequence` | contextual | `Γ ⊢ φ'.imp ψ'.someFuture` | `TB` |
| `leadsToTrans` | contextual | `Γ ⊢ φ.imp χ.someFuture` | `TB` |
| `progressConsequence` | contextual | `Γ ⊢ (φ'.imp ψ'.someFuture).allFuture` | `TB` |
| `progressCases` | contextual | `Γ ⊢ ((φ₁.or φ₂).imp ψ.someFuture).allFuture` | `TB` |
| `pastLeadsToConsequence` | contextual | `Γ ⊢ φ'.imp ψ'.somePast` | `TB` |
| `pastLeadsToTrans` | contextual | `Γ ⊢ φ.imp χ.somePast` | `TB` |
| `pastProgressConsequence` | contextual | `Γ ⊢ (φ'.imp ψ'.somePast).allPast` | `TB` |
| `pastProgressCases` | contextual | `Γ ⊢ ((φ₁.or φ₂).imp ψ.somePast).allPast` | `TB` |

### `TemporalComposition/TemporalBoolean.lean` — TM⁺ namespace

| Declaration | Kind | Destination |
|---|---|---|
| `apply3` | infra, family-neutral | `PR` |
| `leadsToConsequence`, `leadsToTrans`, `progressConsequence`, `progressCases`, `pastLeadsToConsequence`, `pastLeadsToTrans`, `pastProgressConsequence`, `pastProgressCases` | contextual, Boolean conclusion | `PTB` |

### `TemporalComposition/TemporalZTime.lean` — TM namespace

| Declaration | Kind | Conclusion | Destination |
|---|---|---|---|
| `untilContractRule` | closed schema | `⊢ (Xe ∨ X(g∧U g e)) → U g e` | **Below**: `Theorems/DiscreteUnfolding.lean` |
| `sinceContractRule` | closed schema | mirror | **Below**: `DiscreteUnfolding.lean` |
| `untilExpandRule` | closed schema, ZTime-gated | `⊢ U g e → (Xe ∨ X(g∧U g e))` | **Below**: `DiscreteUnfolding.lean` |
| `sinceExpandRule` | closed schema, ZTime-gated | mirror | **Below**: `DiscreteUnfolding.lean` |
| `nextOfAllFutureRule` | closed schema | `⊢ Gφ → (Xψ → Xφ)` | **Below**: `TemporalDerived.lean` |
| `prevOfAllPastRule` | closed schema | mirror | **Below**: `TemporalDerived.lean` |
| `untilContract` | contextual | `Γ ⊢ untl guard event` — clean | `TZ` |
| `sinceContract` | contextual | `Γ ⊢ snce guard event` — clean | `TZ` |
| `untilExpandCases` | contextual | `Γ ⊢ C`, `C` schematic | `TZ` |
| `sinceExpandCases` | contextual | `Γ ⊢ C`, `C` schematic | `TZ` |
| `nextOfAllFuture` | contextual | `Γ ⊢ φ.next` — clean | `TZ` |
| `prevOfAllPast` | contextual | `Γ ⊢ φ.prev` — clean | `TZ` |
| `nextKeep` | contextual | `Γ ⊢ P.allFuture.next` — clean | `TZ` |
| `prevKeep` | contextual | `Γ ⊢ P.allPast.prev` — clean | `TZ` |

### `TemporalComposition/TemporalZTime.lean` — TM⁺ namespace

| Declaration | Kind | Destination |
|---|---|---|
| `untilContractRule`, `sinceContractRule`, `untilExpandRule`, `sinceExpandRule` | closed Plus schemata, `.ofTMSubst` transfers | `PTZ` (per D6; the TM⁺ schema layer is a separate record) |
| `untilContract`, `sinceContract`, `untilExpandCases`, `sinceExpandCases`, `nextOfAllFuture`, `prevOfAllPast`, `nextKeep`, `prevKeep` | contextual, clean conclusions | `PTZ` |

### Plus `gWeaken`

There is no TM⁺ `gWeaken`; `lean_references` returns three locations, all TM (the declaration and
its two consumers). No Plus mirror row is owed.

## Import DAG Over the Six Destination Files

Edges point from importer to imported. The derived-theorem layer
(`Combinators`, `DeductionTheorem`, `GeneralizedNecessitation`, `Propositional/Core`,
`TemporalDerived`, `DiscreteUnfolding`, `ModalS5`) is below all six and imports none of them.

```
                    ┌─────────────────────────────────────────┐
                    │  Theorems/ layer (ALL closed schemata)  │
                    │  TemporalDerived · DiscreteUnfolding    │
                    │  DeductionTheorem · Propositional/Core  │
                    │  Combinators · GeneralizedNecessitation │
                    └────────────────▲────────────────────────┘
                                     │ (every module below reaches down)
          ┌──────────────────────────┼──────────────────────────┐
          │                          │                          │
     Boolean.lean               PlusRules.lean                  │
          ▲                          ▲                          │
          │                          │                          │
     Temporal.lean ◄──────────── PlusTemporal.lean              │
      ▲        ▲                     ▲                          │
      │        │                     │                          │
      │   TemporalZTime.lean ◄── PlusTemporalZTime.lean          │
      │                                                         │
 TemporalBoolean.lean ◄──────── PlusTemporalBoolean.lean ───────┘
```

Edge list (TM side):

| Importer | Imports | Reason |
|---|---|---|
| `Temporal.lean` | `Boolean.lean`, `TemporalDerived`, `DeductionTheorem`, `GeneralizedNecessitation` | `fMono`, `gTransitivity`, `futureBindRule`, `untilIntroRule`, `reflectThm`, `reverseDeduction` — all below |
| `TemporalBoolean.lean` | **`Temporal.lean`**, `TemporalDerived` | `futureKeep`, `pastKeep`, `futureMp`, `pastMp`; schemata below |
| `TemporalZTime.lean` | `Temporal.lean`, `Boolean.lean`, `DiscreteUnfolding` | `futureKeep`/`pastKeep`; `orCases`; contract/expand schemata |

Edge list (TM⁺ side, all already present in the tree today):

| Importer | Imports |
|---|---|
| `PlusTemporal.lean` | `PlusRules.lean`, `Temporal.lean` |
| `PlusTemporalBoolean.lean` | `PlusRules.lean`, `TemporalBoolean.lean` |
| `PlusTemporalZTime.lean` | `PlusTemporal.lean`, `TemporalZTime.lean` |

**Acyclic, and confirmed so three ways.** By construction (D3: every edge decreases family
index, and index inclusion is a partial order). By inspection (no node is reachable from itself
in the edge lists above; `Temporal.lean` has out-degree zero into the proof-mode tree, so it can
lie on no cycle). And by the removal of the one edge that caused the problem: `Temporal.lean:7`'s
import of `TemporalBoolean` disappears because its two causes, `futureBindRule` and
`pastBindRule`, are measured to compile below (R2).

**The two cycles named in the dispatch, resolved.** Cycle (1) —
`Temporal.lean → TemporalBoolean.lean` via `futureBindRule`/`pastBindRule`, and back via
`leadsToConsequenceRule`/`leadsToTransRule` → `futureConsequence`/`futureBind` — is broken at the
first arrow: both bind schemata go below, so `Temporal.lean` stops importing
`TemporalBoolean.lean`, and only the second arrow survives, in the permitted direction. Cycle (2)
— `untilIntro` → `untilIntroRule` → `gWeaken` — is broken the same way: all three of
`untilIntroRule`, `sinceIntroRule` and `gWeaken` go below, so `Temporal.lean`'s `untilIntro`
reaches down rather than sideways, and `gWeaken`'s two-destination consumer split (D4) stops
mattering because neither consumer is in the proof-mode tree any more.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| **`Theorems/TemporalDerived.lean` grows by ~13 declarations** (currently ~850 lines). | Acceptable: every incoming declaration is a closed temporal schema whose siblings are already there, and `gWeaken` generalises a theorem on line 331. If size becomes a concern, split by future/past or by operator — a later, independent decision that this ruling does not prejudge. |
| **`leadsTo*Rule`'s proofs must be rewritten** when they move below, because they currently route through the contextual `futureConsequence`/`futureBind`. | Measured, not assumed: the second probe compiled all four with those two bodies inlined to their one-line `ctxMp` stacks over `fMono`/`futureBindRule`, zero diagnostics. The rewrite is four two-line substitutions. |
| **Phase 2 is larger than "flatten three files"** — it now also touches four `Theorems/` modules. | This is the real cost of the ruling and should be priced in at plan time, not discovered. It is bounded: 23 declaration moves into four existing files, no new module, no new `sorry`, no proof redesign beyond the four noted above. R8 keeps the TM⁺ schema layer out of scope. |
| **`futureMp`/`pastMp` becoming public** widens `Temporal.lean`'s surface with two rules that read as infrastructure. | They are the contextual form of `gDistribution` and are pure by D2, exactly as `diamondConsequence` is pure in `Modal.lean`. If the public name is unwanted, the alternative is to inline them at their four call sites in `TemporalBoolean.lean`; either choice is acyclic. Flagged for the planner, not decided here. |
| **Candidate (a) remains rejected** and must not be re-adopted. | Four grounds, the fourth new here: it contradicts the plan's `gWeaken` instruction; it contradicts the committed `futureBindRule` placement; it softens the record's bolded principle as a bare filing choice; and — measured — it is *underdetermined*, since `gWeaken` has two consumers in two different destination files. D1 supersedes it by removing the schemata from the tree rather than relocating them within it. |
| **Candidate (b) remains rejected.** | It would need line 213 amended and, as the operator noted, risks reproducing the conflict for the next interaction module. D3 removes that risk structurally rather than by a per-module choice, and D5 leaves line 213 standing. |
| **The rearranged tree was never built.** | Stated plainly rather than papered over: this task's non-goals forbid editing source, so no `lake build` of the new layout exists. Every *component* dependency was compiled in isolation (R2, R3, R5), and R4 records exactly which claim is measured and which is not. Phase 2 owns the guarded full build. |

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task designs a module layout and edits no
  proof term; no proof goal was under investigation, so the Tactic Discovery Survey Protocol was
  not invoked. The four `lean_run_code` probes were used as compiled evidence for placement
  claims, not as tactic searches.

## Context Extension Recommendations

- **Topic**: the schema/rule layer boundary in this repository's derivation tier.
  **Gap**: `records/proof-mode-architecture.md`'s "Three tiers" table (lines 48–52) distinguishes
  Views, Derivation and Semantic, but the derivation tier's own internal split — closed theorem
  schemata below, contextual proof-mode rules above — is nowhere stated, which is how `gWeaken`,
  `futureBindRule` and eleven others came to be filed one layer too high.
  **Recommendation**: the D5 replacement text closes this in the record itself. No separate
  `.claude/context/` file is needed; the gap is in the project's own record, not in agent
  context.
- **Topic**: TM⁺ derived-theorem layer.
  **Gap**: there is no `FormalSystem/Theorems/PlusTemporalDerived.lean`, so Plus closed schemata
  have no home below `ProofMode/` and have begun accumulating in interaction modules
  (`futureIteration`/`pastIteration` in `ModalTemporalBoolean.lean`).
  **Recommendation**: file as its own record per R8; do not absorb into Phase 2.

## Appendix

### Compiled probes (all via `lean_run_code`, no working-tree edit)

| Probe | Content | Result |
|---|---|---|
| 1 | `gWeaken`, `reflectThm`, `untilIntroRule`, `sinceIntroRule`, `nextOfAllFutureRule`, `prevOfAllPastRule`, `closed2`, `closed3`, `casesRule`, `futureCollapse`, `futureBindRule`, `untilContractRule`, plus `example … := gWeaken a a` — against `TemporalDerived` + `DeductionTheorem` + `Propositional.Core` + `DiscreteUnfolding` | **PASS**, zero diagnostics |
| 2 | `leadsToConsequenceRule`, `leadsToTransRule`, `pastLeadsToConsequenceRule`, `pastLeadsToTransRule`, with `futureConsequence`/`futureBind` inlined — same import set minus `DiscreteUnfolding` | **PASS**, zero diagnostics |
| 3a | TM⁺ `untilIntro`/`sinceIntro` via `transferBinary` | FAIL — `Unknown identifier substContext`; missing `open FormalSystem.PlusLanguage.ProofMode` |
| 3b | same, with the namespace opened | **PASS**, zero diagnostics |

### Queries and lookups

- `lean_references` at `TemporalComposition/Temporal.lean:51:5` (`gWeaken`) → 3 locations, total 3.
- `grep -rn 'gWeaken' --include=*.lean .` → confirms the same 3, plus the unrelated
  `pairingWeakened`.
- `wc -l` on the five modules and the record → all five dispatch line counts exact.
- Declaration inventories by `grep -nE '^(namespace|end) FormalSystem|^(private )?(def|theorem|abbrev) '`
  over the three `TemporalComposition/` modules.
- Support-lemma siting by `grep -rnE '^(private )?(def|theorem|abbrev) (ctxMp|thmIn|deductionTheorem|reverseDeduction|orCases|impTrans|bCombinator|topThm|pairing|identity|pastNecessitation) '`
  → all below `ProofMode/` except `orCases` (`ProofMode/Boolean.lean`, `ProofMode/PlusRules.lean`).
- `futureIteration`/`pastIteration`/`liftContext`/`ofTMSubst`/`substPlus` siting → finding 8.

### Record lines cited

`records/proof-mode-architecture.md` lines 33 (principle 1), 40–42 (principle 4), 128,
135–136 (family table), 138–142 (purity paragraph, amended), 194–201 (interactions), 210–214
(interactions table), 221–230 (frame class), 232–248 (one scheme used six times), 259–273
(language extension), 283–306 (where the work sits), 294, 298.
