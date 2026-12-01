# OpenLanguage — the language L^▷ (L⁺ plus the open-future and open-past modals)

This directory is a self-contained component at the library root. It defines a **fifth object
language** for the tree, **L^▷**, obtained from L⁺ (`FormalSystem/PlusLanguage/`) by adding the
two restricted modals that the manuscript's subsection *Restricted Modalities*
(`sub:RestrictedModalities`) introduces beside the stability modal `⊡`:

```
φ, ψ ::= pᵢ | ⊥ | φ → ψ | □φ | φ U ψ | φ S ψ | ⊡φ | ▷φ | ◁φ
```

`▷` (`ofut`) is the *open future* operator: it quantifies over `|τ⟩_x`, the possible worlds that
agree with the world of evaluation at every time up to and including the time of evaluation.
`◁` (`opast`) is the *open past* operator over `⟨τ|_x`, the worlds that agree from the time of
evaluation onward. `⊡` quantifies over `⟨τ⟩_x`, the worlds through the present world **state**.

L^▷ has a proof system, and its scope is exactly this: `OpenAxiom` (the TM⁺ schemata re-declared
at `OpenFormula` parameters, plus a restricted-modal block for `▷` and `◁`), the seven-rule
`OpenDerivationTree`, and the erasure `eraseOpen` back to `PlusFormula`. The metatheory lives in
`Metalogic/Conservativity/Open/`: **soundness** at every frame class, **conservativity over TM⁺ in
both directions** (unconditional and syntactic — no engine, no completeness hypothesis), and
**conservativity over TM at all four classes**, with the collapse under `Determined` in
`Metalogic/Deterministic/OpenCollapse.lean`.

**No completeness claim is made for L^▷, at any frame class, in any form.** The canonical-bundle
obstruction one language down is untouched: `plus_incomplete_base` stands as proved, the
Burgess-style limit-closure principle stays a non-theorem, and an LC_n-style schema is still
required here exactly as in L⁺. `Metalogic/Expressiveness/OpenFutureElimination.lean` states
*conditional reductions* carrying decidability and completeness of L^▷ validity at `.ZTime` and
`.RTime` back to their L⁺ counterparts, but each takes the L⁺ fact as an undischarged hypothesis,
so nothing there establishes either property for L^▷ either.

The novelty is **class-split**: `▷` is L⁺-definable over integer and real time and not definable
over the base and dense classes (`OpenFutureElimination.lean` and its non-definability companion),
so the system is a genuine extension of TM⁺ at `.Base` and `.Dense` and a notational variant of it
at `.ZTime` and `.RTime`.

## Why the component exists

Branching-time (Ockhamist) historical necessity quantifies over the histories that share the
*past* of the moment of evaluation. On a tree, "same moment" and "same past" coincide. On a task
frame they do not: the present world state fixes the alternatives of `⊡`, and two possible worlds
through one state need share neither past nor future. The operator of this semantics that
corresponds to historical necessity is therefore `▷`, **not** `⊡`. The component states that
distinction as library theorems, so that an argument which relies on shared pasts is not
transferred to `⊡` by mistake.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/OpenLanguage -->
| File | Lines | Description |
|------|------:|-------------|
| `Formula.lean` | 310 | `OpenFormula`, the derived operators (with `PlusFormula`'s right-hand sides), the duals `dofut` and `dopast`, `reflectTime` with `reflect_time_involution` and the `reflect_time_*` push-through lemmas, and the embedding `ofPlus` with `ofPlus_injective`, `ofPlus_reflectTime` and its `rfl` commutation pins |
| `OpenAxioms.lean` | 577 | `IsPureFutureOpen` / `IsPurePastOpen` (the purity side conditions of the pasting and rigidity schemata, with their two crossed recursive clauses); the Reynolds operators `OpenFormula.kPlus` / `kMinus`; `OpenAxiom` — 71 constructors, the 53 TM⁺ schemata re-declared at `OpenFormula` parameters plus an 18-constructor restricted-modal block; and `OpenAxiom.minFrameClass`, a **wildcard-free** dispatch, so a constructor added without an arm fails to compile |
| `OpenClasses.lean` | 170 | The three history classes `stabClass`, `openFutureClass`, `openPastClass` (the stability, open-future and open-past classes of a world at a time); the membership lemmas `mem_stabClass_iff`, `mem_openFutureClass_iff`, `mem_openPastClass_iff`; `sameState_equivalence`, `agreeUpTo_equivalence`, `agreeFrom_equivalence`; the inclusions, `openFutureClass_inter_openPastClass`, `openFutureClass_anti`, `openPastClass_mono`, and `paste_mem_openFutureClass_inter_openPastClass` |
| `OpenDeduction.lean` | 363 | The L^▷ calculus's proof-mode prerequisites: the five deduction case helpers and `openDeductionOfSubset`, `openDeductionTheorem` with `openDeductionConverse`, `openSubstContext`, the propositional combinators, the natively derived `openGDistribution` and `openHDistribution` with `openPastNecessitation`, `openLiftContext`, and the six generalized K rules for `□`, `G`, `H`, `⊡`, `▷` and `◁` — every universal operator of the calculus, with no obstruction |
| `OpenDerivation.lean` | 385 | `OpenContext`; `OpenDerivationTree` — the same seven rules as TM⋆, TM⁺ and TM, with `OpenAxiom` in the `axiom` rule; `lift`, `height` and the height lemmas the soundness recursion's termination argument uses; `OpenDerivable` with `mono`; the three derived necessitation rules; `OpenDerivationTree.ofPlus` and `openDerivable_of_plusDerivable` — backward conservativity over TM⁺ — with its four class rows |
| `OpenErasure.lean` | 484 | `eraseOpen` — the retraction `PlusFormula`-ward that deletes `▷` and `◁` — with `eraseOpen_ofPlus`; the purity transports `isPureFuture_eraseOpen` / `isPurePast_eraseOpen`; `dischargeAxiom`, the 71-arm wildcard-free discharge table producing a TM⁺ derivation of each schema's erasure; `OpenDerivationTree.erase`; and both conservativity rows over TM⁺ — `plusDerivable_of_openDerivable` (forward, unconditional) and `plusDerivable_openDerivable_iff` (both directions, syntactic, no engine) |
| `OpenOckhamist.lean` | 400 | The Ockhamist separating pair: `hnOpen`, `hnOpenMixed`, `hnStab` with `hnStab_eq_ofPlus`; `hnOpen_openValid` and `hnOpenMixed_openValid` over every task frame; the countermodel `SinkState`, `sinkFrame`, `sinkFunA`, `sinkFunB`, `sinkFunA_isStepPath`, `sinkFunB_isStepPath`, `sinkHistA`, `sinkHistB`, `sinkModel`; `hnStab_refuted_sinkFrame`, `not_openValid_hnStab`, `not_plusValid_hnStab`; the mirror `hnOpenMirror`, `hnStabMirror`, `hnOpenMirror_eq`, `hnStabMirror_eq`, `hnOpenMirror_openValid`, `openValid_hnOpenPast`, `not_openValid_hnStabMirror`; the five converse failures `not_openValid_box_of_stab`, `not_openValid_stab_of_ofut`, `not_openValid_stab_of_opast`, `not_openValid_opast_of_ofut`, `not_openValid_ofut_of_opast`; and the five transferred refutations `not_openValid_stab_box`, `not_openValid_allFuture_stab`, `not_openValid_stab_allFuture_past`, `not_openValid_determined`, `not_openValid_somePast_stab` |
| `OpenReversal.lean` | 222 | The L^▷ half of `lem:time-reflection`: the class swaps this layer owns, `agreeUpTo_rev_iff` and `agreeFrom_rev_iff`, plus `image_rev_stabClass`, which says `τ ↦ τ⁻` carries `⟨τ⟩_x` onto `⟨τ⁻⟩_{-x}`; the transport theorem `openTruthAt_rev`; `openValidOn_rev_iff` and `openValid_reflectTime`. The reversal operations it reasons about are declared in `Semantics/`: `FrameOver.rev` with all four frame axioms and `TaskFrame.rev` in `Semantics/TaskFrame.lean`, `TaskModel.rev` / `WorldHistory.rev`, the pointwise class-fixing lemma `sameState_rev_iff`, and the base-language transport `truthAt_rev` in `Semantics/Reversal.lean` |
| `OpenTruth.lean` | 354 | `OpenTruthAt` — the nine-clause truth recursion, the last two clauses the manuscript's for the open-future and open-past operators; the `TruthEnv` and `StabClauses` instances; the `OpenTruth.*` clause lemmas (`ofut_iff`, `opast_iff`, `dofut_iff`, `dopast_iff`); `openTruthAt_ofPlus`; pointwise S5 (`ofut_k`, `of_ofut`, `ofut_four`, `ofut_five` and the `opast` mirrors) and the ordering `stab_of_box`, `ofut_of_stab`, `opast_of_stab`; and the definability of `⊡` from the two restricted modals — `stab_to_ofut_opast` (no frame axiom), `ofut_opast_to_stab` (one `paste`) and the two biconditionals `stab_iff_ofut_opast`, `stab_iff_opast_ofut` |
| `OpenValidity.lean` | 259 | `TaskFrame.OpenValidOn`, `OpenValidOnFrames`, `OpenValidIn`, `OpenValid` with `mono`, `of_forall`, `apply`, `of_not`; conservativity over L⁺ (`openValidOn_ofPlus_iff`, `openValidOnFrames_ofPlus_iff`, `openValidIn_ofPlus_iff`, `openValid_ofPlus_iff`); S5 as validities (`openValid_ofut_k`, `openValid_ofut_t`, `openValid_ofut_four`, `openValid_ofut_five` and the `opast` mirrors); the ordering `openValid_stab_of_box`, `openValid_ofut_of_stab`, `openValid_opast_of_stab`; the two definability implications `openValid_stab_imp_ofut_opast`, `openValid_ofut_opast_imp_stab` |
<!-- END GENERATED -->

The sibling aggregator is `FormalSystem/OpenLanguage.lean`. The library root, the repository-root
`FormalSystem.lean`, is generated by `lake exe mk_all --lib FormalSystem` and imports that
aggregator and every module in this directory directly.

## Proof-mode prerequisites: deduction, substitution, generalized K

A proof-mode instance for an object language needs three things: a deduction theorem, context
substitution, and a generalized K rule per universal operator. `OpenDeduction.lean` carries all
three for this calculus, importing only `OpenDerivation.lean` — nothing semantic, no
completeness detour, and no `FormalSystem.Theorems.*` module, so no upward import edge is
created.

| Result | Declaration |
|--------|-------------|
| Deduction theorem | `openDeductionTheorem`, generalized over `Γ' ⊆ A :: Γ` as `openDeductionOfSubset`, with the five case helpers `openDeductionAxiom`, `openDeductionThm`, `openDeductionAssumptionSame`, `openDeductionAssumptionOther`, `openDeductionMp` |
| Its converse | `openDeductionConverse` |
| Context substitution | `openSubstContext`, with the plumbing `openThmIn` and `openCtxMp` |
| Generalized K, `□` | `openGeneralizedModalK` |
| Generalized K, `G` | `openGeneralizedTemporalK` |
| Generalized K, `H` | `openGeneralizedPastK` |
| Generalized K, `⊡` | `openGeneralizedStabK` |
| Generalized K, `▷` | `openGeneralizedOfutK` |
| Generalized K, `◁` | `openGeneralizedOpastK` |

**All three prerequisites hold for this calculus with no obstruction**, and that is the one
sentence worth carrying beside the sibling verdict: `FormalSystem/StarLanguage/README.md`'s
*The registers carry no generalized K rule* records that TM⋆'s `↑ⁱ`/`↓ⁱ` fall outside the
obligation, whereas every universal operator of L^▷ has a rule. The reason is structural rather
than fortunate. The engine `openLiftContext` needs two things per operator — empty-context
necessitation and a K-distribution theorem — and this calculus's seven-rule tree supplies the
first for `⊡`, `▷` and `◁` by *deriving* it from `□` through the bridge axioms `stab_of_box`,
`ofut_of_stab` and `opast_of_stab` (`OpenDerivation.lean`), while `stab_k`, `ofut_k` and
`opast_k` supply the second. TM⋆'s registers have neither a bridge of that shape nor a
primitive rule.

`G` is the one operator with no K axiom here either, and no transfer route to import one:
`OpenAxiom.ofPlus` reaches only `ofPlus`-shaped formulas. So `openGDistribution` is re-derived
natively from BX3 (`right_mono_until`) at `χ := ⊤` plus propositional contraposition, in the four
steps `openNegContrapositiveImpNeg`, `openFNegContraImpFNeg`, `openGImpToGContra`,
`openGContraToGK`; `H` follows by time reflection on both halves. Since this component exports
no `reflect_time_allFuture` or `reflect_time_allPast`, the two `H`-side proofs unfold the derived
operators in their `simpa only` set instead of pushing `reflectTime` through a named lemma.

Worked instances at `FrameClass.RTime` live in
`Tests/BimodalTest/Syntax/LanguageDerivationTest.lean`.

## Paper-label correspondence

Every manuscript `\label` this component touches, mapped to a Lean declaration or to an explicit
exclusion. Anchors are cited by `\label` or by a quotable phrase, never by line number.

| Paper anchor | Claim | Lean |
|---|---|---|
| `sub:RestrictedModalities`, the open-future and open-past operators | two primitive unary operators beside `⊡`, with duals | `OpenFormula.ofut`, `OpenFormula.opast`, `dofut`, `dopast` (`Formula.lean`); `reflectTime` exchanges the two |
| `sub:RestrictedModalities`, the clauses for the open-future and open-past operators | `M,τ,x ⊨ ▷φ` iff `M,σ,x ⊨ φ` for all `σ` in the open-future class of `τ` at `x`; likewise `◁` over the open-past class | the `ofut` and `opast` clauses of `OpenTruthAt`, with `OpenTruth.ofut_iff` / `OpenTruth.opast_iff` (`OpenTruth.lean`) |
| `def:BLstar-semantics` (`⟨τ⟩_x`) | `⟨τ⟩_x := {σ ∈ H_F \| σ(x) = τ(x)}`, "an equivalence class under the relation `σ ∼_x τ`" | `stabClass`, `sameState_equivalence` (`OpenClasses.lean`) |
| `sub:RestrictedModalities`, item *Open Futures* | `\|τ⟩_x := {σ ∈ H_F \| σ(y) = τ(y) for all y ≤ x}` | `openFutureClass`, `agreeUpTo_equivalence` (`OpenClasses.lean`) |
| `sub:RestrictedModalities`, item *Open Pasts* | `⟨τ\|_x := {σ ∈ H_F \| σ(y) = τ(y) for all y ≥ x}` | `openPastClass`, `agreeFrom_equivalence` (`OpenClasses.lean`) |
| `sub:RestrictedModalities`, "we may then prove that …" | `\|τ⟩_x ⊆ ⟨τ⟩_x` and `⟨τ\|_x ⊆ ⟨τ⟩_x`, where `\|τ⟩_x ∩ ⟨τ\|_x = {τ}` | `openFutureClass_subset_stabClass`, `openPastClass_subset_stabClass`, `openFutureClass_inter_openPastClass`; `⟨τ⟩_x ⊆ H_F` is `stabClass_subset_univ` |
| `sub:RestrictedModalities`, "moving forward in time narrows the open futures and widens the open pasts" | `\|τ⟩_y ⊆ \|τ⟩_x` and `⟨τ\|_x ⊆ ⟨τ\|_y` for `x ≤ y` | `openFutureClass_anti`, `openPastClass_mono` |
| footnote to the stability clause, "an equivalence class … the monomodal logic of `⊡` is also S5" | the same argument for the open-future and open-past classes: K, T, 4 and 5 for each of `▷` and `◁` | `openValid_ofut_k`, `openValid_ofut_t`, `openValid_ofut_four`, `openValid_ofut_five`, `openValid_opast_k`, `openValid_opast_t`, `openValid_opast_four`, `openValid_opast_five` (`OpenValidity.lean`) — **not stated in the manuscript**, which asserts S5 for `⊡` only |
| footnote to the stability clause, "`⊡` is strictly weaker than `□`" | the strength ordering `□ ⟹ ⊡ ⟹ ▷` and `⊡ ⟹ ◁`, from the three inclusions | `openValid_stab_of_box`, `openValid_ofut_of_stab`, `openValid_opast_of_stab` (`OpenValidity.lean`) |
| conservativity over L⁺ (no paper anchor) | an L⁺ formula is L^▷-valid iff it is L⁺-valid, at every frame class | `openTruthAt_ofPlus` (`OpenTruth.lean`), `openValidIn_ofPlus_iff`, `openValid_ofPlus_iff` (`OpenValidity.lean`) — **formalization-native** |
| `lem:time-reflection` (the converse frame) | the converse relation, with the world `τ⁻(x) = τ(-x)` over the converse frame, a bijection between the worlds of the two frames | `FrameOver.rev`, `FrameOver.rev_taskRel_neg`, `TaskFrame.rev`, `WorldHistory.rev`, `WorldHistory.rev_rev_hist`, `WorldHistory.rev_surjective` (`OpenReversal.lean`) — built semantically for an arbitrary task frame, with all four axioms of `def:frame` discharged |
| `lem:time-reflection` (truth and validity) | truth at a point is truth of the time reflection at the reflected point; validity is closed under time reflection | `openTruthAt_rev`, `openValidOn_rev_iff`, `openValid_reflectTime` (`OpenReversal.lean`) — the manuscript states the lemma for its base language; the extension to `⊡`, `▷` and `◁` through the class swaps `agreeUpTo_rev_iff`, `agreeFrom_rev_iff` and the semantic layer's `sameState_rev_iff` (with its image form `image_rev_stabClass`) is **formalization-native** |
| the Ockhamist principle HN for the open-future operator (no paper anchor) | `Pα → ▷P▷̂α` and the mixed `Pα → ▷P⟐α` are valid over every task frame | `hnOpen_openValid`, `hnOpenMixed_openValid` (`OpenOckhamist.lean`) — **not a manuscript result** |
| HN transposed to the stability operator (no paper anchor) | `Pp → ⊡P⟐p` is refuted on a finite integer-time frame satisfying all four axioms of `def:frame` | `hnStab_refuted_sinkFrame`, `not_openValid_hnStab`, `not_plusValid_hnStab` over `sinkFrame` (`OpenOckhamist.lean`) — **not a manuscript result**; it is what separates `⊡` from historical necessity |
| the mirrored pair, through `lem:time-reflection` (no paper anchor) | `Fα → ◁F◁̂α` is valid at every `α`; its stability transposition `Fp → ⊡F⟐p` is not valid | `hnOpenMirror_openValid`, `openValid_hnOpenPast`, `not_openValid_hnStabMirror` (`OpenOckhamist.lean`), each one line from `openValid_reflectTime` — **not a manuscript result** |
| footnote to the stability clause, "`⊡` is strictly weaker than `□`" | the ordering is strict at every link: `⊡p → □p`, `▷Pp → ⊡Pp` and `◁Fp → ⊡Fp` each fail | `not_openValid_box_of_stab`, `not_openValid_stab_of_ofut`, `not_openValid_stab_of_opast` (`OpenOckhamist.lean`), each on the permissive frame `NF` over `ℤ` |
| `▷` and `◁` are incomparable (no paper anchor) | `▷Pp → ◁Pp` and `◁Fp → ▷Fp` both fail — the manuscript records only that the two classes meet in `{τ}` | `not_openValid_opast_of_ofut`, `not_openValid_ofut_of_opast` (`OpenOckhamist.lean`) — **not a manuscript result** |
| the L⁺ refutations (no paper anchor) | the five formulas refuted for L⁺ stay invalid in L^▷ | `not_openValid_stab_box`, `not_openValid_allFuture_stab`, `not_openValid_stab_allFuture_past`, `not_openValid_determined`, `not_openValid_somePast_stab` (`OpenOckhamist.lean`), each through `openValid_ofPlus_iff` |
| `app:gluing` (two histories) | a world whose past is `τ`'s and whose future is `σ`'s, for `σ ∈ ⟨τ⟩_x` | `paste_mem_openFutureClass_inter_openPastClass`, over `paste` of `PlusLanguage/PlusPasting.lean`; the general case of `app:gluing` is `gluing_clause` (`Semantics/Gluing.lean`) |
| `app:gluing` (two histories), operator form | the operator-level consequence: `⊡φ ↔ ▷◁φ ↔ ◁▷φ` on every regular task frame, so `⊡` is **definable** from the two restricted modals. It is the product structure of `⟨τ⟩_x` — the open pasts and the open futures as its two factors — read at the level of the modals rather than the classes, with `▷` and `◁` as the two projections | `stab_to_ofut_opast` (the `→` half, no frame axiom), `ofut_opast_to_stab` (the `←` half, one `paste`), `stab_iff_ofut_opast`, `stab_iff_opast_ofut` (`OpenTruth.lean`); `openValid_stab_imp_ofut_opast`, `openValid_ofut_opast_imp_stab` (`OpenValidity.lean`) — **formalization-native**; the manuscript sets the restricted modals aside and states no such equation |

## Manuscript operators without a formalization

| Manuscript item | Status |
|---|---|
| An axiomatization, soundness or completeness result for `▷` and `◁` | **Excluded.** The manuscript gives none — "I will omit further consideration of the restricted modals" — and none is claimed here. The S5 laws and the ordering above are validities, not axioms of a proof system. The conditional reductions in `Metalogic/Expressiveness/OpenFutureElimination.lean` are not an exception: their antecedents are undischarged, so no such result follows from them |
| The nomic operator of `sub:RestrictedModalities`, over a four-place task relation indexed by world states | **Formalized**, not here but in `FormalSystem/NomicLanguage/` (BL plus `◈`, semantic only, in this component's separate-inductive-plus-embedding pattern), over the nomic frames of `FormalSystem/Semantics/Nomic/`; see its README's correspondence table |
| The world registers `↑_M`, `↓_M` of `sub:Extension` | **Excluded.** `FormalSystem/StarLanguage/` formalizes the time registers only. **State** registers, which the manuscript does not have, are formalized in `FormalSystem/HybridLanguage/`; the world registers stay excluded |

## Module Invariants

**Syntax before semantics within this directory**, exactly as in the sibling language components.
Every file here has a layer in the `LANGUAGE_FILE_LAYERS` table of
`scripts/measure-refactor-partitions.py` — 0 for a syntax file, 1 for a semantic module — and
`bash scripts/check-metalogic-cycles.sh` fails if a layer-0 file of any language directory imports
a layer-1 file of any of them, or anything under `FormalSystem/Semantics/`. **A new file in this
directory needs a row in that table.**

## References

* JPL paper — `sub:RestrictedModalities`, `def:BLstar-semantics`, `def:world-history`,
  `def:frame`, `def:frame-validity`, `lem:time-reflection`, `app:gluing`
* `FormalSystem/Semantics/Gluing.lean` — `app:gluing` in full generality (`gluing_clause`), the
  general case of the two-history pasting this language's product decomposition rests on
* [M. Reynolds, *An Axiomatization of Prior's Ockhamist Logic of Historical
  Necessity*][reynolds2003] — the HN axiom
* [R. H. Thomason, *Combinations of Tense and Modality*][thomason1984], §4 — Kamp's AK12
* `FormalSystem/PlusLanguage/README.md` — L⁺, the language this one extends
* `FormalSystem/StarLanguage/README.md` — the sibling extension of L⁺ by the time registers

---

*Last verified: 2026-12-01*
