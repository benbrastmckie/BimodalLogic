# StarLanguage — the language L⋆ (L⁺ plus the time store/recall operators)

This directory is a self-contained component at the library root, holding **all** of the
language L⋆: its syntax, its proof system TM⋆, and its semantics. It was assembled by the
language-extension merge, which collapsed the two directories the syntax and semantics halves
used to occupy under `Syntax/` and `Semantics/` into this single one.

It defines a **fourth object language** for the tree, **L⋆**, obtained from L⁺
(`FormalSystem/PlusLanguage/`) by adding the manuscript's two hybrid **time registers**:

```
φ, ψ ::= pᵢ | ⊥ | φ → ψ | □φ | φ U ψ | φ S ψ | ⊡φ | ↑ⁱφ | ↓ⁱφ
```

`↑ⁱ` (`timeStore i`) writes the present time into register `i`; `↓ⁱ` (`timeRecall i`) moves the
point of evaluation to the time register `i` holds. This is the manuscript's `\BL^\star` in the
presentation `def:BLstar-semantics` gives it for the deterministic-frame appendix: points are
`(τ, x, v⃗)` with `v⃗` a vector of stored **times**, and the world registers `↑_M`/`↓_M` are
suppressed.

L⋆ is a **separate inductive** (`StarFormula`) with a constructor-to-constructor embedding
`ofPlus : PlusFormula → StarFormula`, following the landed `MinusLanguage/` and `PlusLanguage/`
pattern. Every derived operator has `PlusFormula`'s right-hand side verbatim, so the embedding
commutes with each of them by `rfl`.

## Why the operators are not added to `PlusFormula`

The atomization route to TM⁺ soundness
(`Metalogic/Conservativity/Plus/Atomization.lean`) rests on `stab_state_only`
(`PlusLanguage/PlusTruth.lean`): `⊡φ`'s truth depends on the world state **alone**, at any time.
That invariant is **false inside a recall scope** — `⊡↓ⁱφ` reaches back to a time the register
names, which the present world state does not determine — so adding `timeStore`/`timeRecall` to
`PlusFormula` would silently invalidate a landed conservativity result. Breaking the invariant is
the whole point of this language, and it must be broken in a *separate* type.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/StarLanguage -->
| File | Lines | Description |
|------|------:|-------------|
| `Axioms.lean` | 564 | `StarAxiom` — TM⋆'s axiom set: the 53 TM⁺ schemata re-declared directly over `StarFormula` (`modal_future` alone under a `RecallFree` side condition), plus the sixteen register schemata of the store/recall block; `StarAxiom.minFrameClass` |
| `Derivation.lean` | 208 | `StarDerivationTree` (the seven TM⁺ rules, verbatim), the notation `⊢⋆[fc]`, `StarDerivable` with `StarDerivable.mono`, the structural apparatus `lift`/`height`/`ofWeakeningNil`, and the derived, **unrestricted** `stabNecessitation` |
| `Embedding.lean` | 221 | `StarAxiom.ofPlusAxiom` and `StarAxiom.minFrameClass_ofPlusAxiom`, `StarDerivationTree.ofPlusTree`, `starDerivable_of_plusDerivable`, `starDerivable_of_derivable` — every TM⁺ theorem is a TM⋆ theorem at its embedded formula |
| `Formula.lean` | 642 | `StarFormula`, the derived operators (with `PlusFormula`'s right-hand sides), `reflectTime` with `reflect_time_involution` and the `reflect_time_*` push-through family, and the embedding `ofPlus`/`ofStarCtx` with its injectivity, distinctness and `rfl` commutation pins |
| `StarDeduction.lean` | 336 | TM⋆'s proof-mode prerequisites: the five deduction case helpers and `starDeductionOfSubset`, `starDeductionTheorem` with `starDeductionConverse`, `starSubstContext`, the propositional combinators, the natively derived `starGDistribution` and `starHDistribution` with `starPastNecessitation`, `starLiftContext`, and the four generalized K rules for `□`, `G`, `H` and `⊡` |
| `StarDeterminism.lean` | 317 | `app:deterministic-future`'s positive half (`sentDet_of_deterministic`) and Theorem C's `Det-pm` half: `star_congr_of_deterministic`, `detPM`, `detPM_unfold`, `detPM_of_deterministic`, `deterministic_of_detPM`, `deterministic_starDefinable` (the three-way equivalence) — the last two theorems of ZFC |
| `StarNonValidities.lean` | 197 | `app:deterministic-future`'s negative half: `refute_sentDet` over `NF`, the same countermodel `refute_determined` uses, and `not_starValid_sentDet`; also `refute_modal_future` and `refute_erasure` |
| `StarStateLocal.lean` | 375 | The **state-locality** fragment of L⋆: `StarFormula.StateLocal` (syntactic) and `IsStateLocal` (semantic); the soundness induction `isStateLocal_of_stateLocal`, the three non-preservation witnesses on `NF`, and the headline `φ ↔ ⊡φ` |
| `StarTruth.lean` | 410 | `StarTruthAt` — the truth recursion for L⋆ over the manuscript's points `(τ, x, v⃗)`; the `StarTruth.*` clause lemmas; `starTruthAt_ofPlus`; and the transport layer `star_truth_congr_ext`, `update_shift_comm`, `starTruthAt_timeShift` (the vector **shifted**, never dropped) |
| `StarValidity.lean` | 274 | `TaskFrame.StarValidOn`, `StarValidOnFrames`, `StarValidIn`, `StarValid` — L⋆ mirrors of Validity.lean with the stored-time vector as an extra binder; `starValidOn_ofPlus`; `settledDisj`, `sentDet` (`sent:det`), `sentDet_unfold`, and `not_starValidOn_sentDet` |
<!-- END GENERATED -->

The sibling aggregator is `FormalSystem/StarLanguage.lean`. The library root, the repository-root
`FormalSystem.lean`, is generated by `lake exe mk_all --lib FormalSystem` and imports that
aggregator and every module in this directory directly; nothing here is reached only through
an intermediate root file.

## The proof system TM⋆: `StarAxiom` is declared

`StarAxiom` (`Axioms.lean`) is TM⋆'s axiom set. The manuscript supplies no proof system for
`\BL^\star` — every result this component was originally built for is semantic — so TM⋆ is a
formalization-native system, built to the shape of `PlusAxiom`/`PlusDerivationTree` so that the
two are structurally comparable and the L⁺ ⊂ L⋆ questions can be *stated*.

The one structural decision worth naming here is that `StarAxiom` **re-declares** the TM⁺
schemata over `StarFormula` rather than embedding them, exactly as `PlusAxiom` re-declares the 45 TM-shaped
TM schemata over `PlusFormula`. Fifty-two of the 53 are valid at arbitrary `StarFormula`
metavariables, each proved individually; `paste` and `untl_paste` carry L⋆ counterparts of the
purity conditions their `PlusAxiom` mirrors already carry.

`modal_future` (`□φ → □Gφ`) is the sole exception: it is *refuted* over `StarFormula`
(`refute_modal_future`, `StarLanguage/StarNonValidities.lean`). MF is the only schema in the TM
block whose soundness proof consumes time-shift homogeneity — audited, and recorded in the
`Metalogic/Soundness.lean` module docstring's *The time-shift consumer set* section, which is the
authority: one schema, two declarations (`modal_future_valid` and `mf_reflect_time_valid`, the
latter carrying TF, which is not a separate `Axiom` constructor) — and the L⋆ time-shift lemma
shifts the stored-time vector with the history, which a `↓ⁱ` can observe. It is therefore carried
alone under a `RecallFree` (`↓ⁱ`-free) side condition. That fragment is **strictly wider** than the
embedded one: `□↑¹p → □G↑¹p` is an instance, and `↑¹p` is not an `ofPlus` image
(`ofPlus_ne_timeStore`). The embedding survives as the derived function `StarAxiom.ofPlusAxiom`
(`Embedding.lean`), which adds nothing to TM⋆.

**No L⋆ atomization, ever.** The TM⁺ soundness arms go through
`Metalogic/Conservativity/Plus/Atomization.lean`, which rests on `stab_state_only` — the
invariant `StarFormula` is built to break, since neither `↓ⁱχ` nor `↑ⁱχ` is state-determined.
There is no L⋆ analogue and there cannot be one. Facing 53 schematic arms this is the shortcut a
future contributor is most likely to reach for; every arm is a fresh direct proof against
`StarTruthAt` instead, and uniform substitution is unavailable too (TM⁺ is not
substitution-closed, via `atom_stab`).

`StarDerivationTree`, the notation `⊢⋆[fc]` and the name TM⋆ for the resulting system are
declared in `Derivation.lean`: the same seven inference rules as TM⁺ and TM, constructor for
constructor, with `StarAxiom` in the `axiom` rule.

**`⊡`-necessitation reaches every formula.** In TM⁺, `⊢ φ ⟹ ⊢ ⊡φ` is derivable at every formula
via `necessitation` and MS (`□φ → ⊡φ`); the same now holds in TM⋆ at every `ψ : StarFormula`,
registers included (`stabNecessitation`, `Derivation.lean`). Under the earlier embedding-only
design the derived rule reached embedded formulas only, because MS arrived only at `ofPlus`
instances. The rule was *sound* at every formula throughout — the `stab` clause merely restricts
the `box` clause's quantifier — so that restriction was an artefact of axiom packaging rather
than of the logic, and declaring `box_stab` natively removed it.

## Proof-mode prerequisites: deduction, substitution, generalized K

A proof-mode instance for an object language needs three things: a deduction theorem, context
substitution, and a generalized K rule per universal operator. `StarDeduction.lean` carries all
three for TM⋆, importing only `Derivation.lean` — nothing semantic, no completeness detour, and
no `FormalSystem.Theorems.*` module, so no upward import edge is created.

| Result | Declaration |
|--------|-------------|
| Deduction theorem | `starDeductionTheorem`, generalized over `Γ' ⊆ A :: Γ` as `starDeductionOfSubset`, with the five case helpers `starDeductionAxiom`, `starDeductionThm`, `starDeductionAssumptionSame`, `starDeductionAssumptionOther`, `starDeductionMp` |
| Its converse | `starDeductionConverse` |
| Context substitution | `starSubstContext`, with the plumbing `starThmIn` and `starCtxMp` |
| Generalized K, `□` | `starGeneralizedModalK` |
| Generalized K, `G` | `starGeneralizedTemporalK` |
| Generalized K, `H` | `starGeneralizedPastK` |
| Generalized K, `⊡` | `starGeneralizedStabK` |

The engine is `starLiftContext`: an operator with empty-context necessitation and a
K-distribution theorem lifts a whole context under that operator, so each of the four rules is
one line. `□` and `⊡` have both halves already — primitive `necessitation` with the
`modal_k_dist` axiom, and the derived `stabNecessitation` with the `stab_k` axiom. `G` has
primitive `temporal_necessitation` but no K axiom, and TM⋆ has no substitution transfer to
import one across (`StarAxiom.ofPlusAxiom` reaches only `ofPlus`-shaped formulas), so
`starGDistribution` is re-derived natively from BX3 (`right_mono_until`) at `χ := ⊤` plus
propositional contraposition, in the four steps
`starNegContrapositiveImpNeg`, `starFNegContraImpFNeg`, `starGImpToGContra`, `starGContraToGK`.
`H` follows from `G` by time reflection on both halves (`starPastNecessitation`,
`starHDistribution`). The propositional combinators the route consumes — `starImpTrans`,
`starContraposeImp`, `starContraposition` — are themselves discharged through
`starDeductionTheorem`.

Worked instances at `FrameClass.RTime` live in
`Tests/BimodalTest/Syntax/LanguageDerivationTest.lean`.

## The registers carry no generalized K rule

The four universal operators above are all of them. `↑ⁱ` (`timeStore`) and `↓ⁱ` (`timeRecall`)
carry no generalized K rule, and this is a recorded boundary rather than an omission. Four
things, and no more than these four:

**(a) The calculus has no register-necessitation rule.** `Derivation.lean`'s own module
docstring states it in terms: there is no register-necessitation rule. The rule `⊢⋆ φ ⟹ ⊢⋆ ↑ⁱφ`
is *sound* — validity quantifies the stored-time vector universally — and the docstring says so;
it is omitted because adding it would break the exact seven-rule mirror that
`StarDerivationTree.ofPlusTree` and the soundness companion recursion depend on.
`starLiftContext` needs precisely that rule at the empty context, so the register K rule is
unavailable by the shape of the calculus, not by a failed proof attempt.

**(b) The store/recall axiom block offers no substitute entry.** `⊡` has no primitive rule
either, and is rescued by a bridge from `□`: MS (`box_stab : □φ → ⊡φ`) turns `necessitation`
into `stabNecessitation`. Reading the store/recall block of `Axioms.lean`, there is no bridge of
that shape for a register: no `□φ → ↑ⁱφ`-shaped axiom, no axiom placing `↑ⁱ` or `↓ⁱ` outside an
`untl`/`snce` (the `recall_export_until`/`recall_export_since` pair puts the recall in the
`untl`'s *event* argument, not outside it), and nothing about `↑ⁱ⊥` or `↓ⁱ⊥`. An inward-pushing
derivation of register necessitation therefore has no base case once a `U`/`S` or a bare `⊥` is
reached. This claim is a reading of the axiom block, which is what it is.

**(c) The registers are functional, not necessities.** `store_k` and `recall_k` are stated as
**biconditionals** — the axiom-level record that each register names one successor point and is
therefore self-dual rather than universal. That is why the registers fall outside the
"per universal operator" obligation in the first place.

**(d) Evidence tier.** The above establishes that register necessitation has **no derivation by
the available routes**. It is **not** a proof of underivability: since the rule is sound, a
formal underivability result would need a non-standard model or a proof-theoretic normalisation
argument, and this tree carries neither. The boundary is also specific rather than general:
`⊢⋆ ↑ⁱ⊤` and `⊢⋆ ↑ⁱ(A → A)` at arbitrary `A` *are* derivable, via `store_k` read backwards
together with the identity theorem, so what fails is confined to `U`/`S` and to `⊥` under a
register.

## Syntax before semantics

The two halves of this directory are ordered, even though they now share it. `Formula.lean`,
`Axioms.lean`, `Derivation.lean`, `Embedding.lean` and `StarDeduction.lean` define no truth
relation, no validity predicate and no frame, and import nothing from
`FormalSystem/Semantics/`. The semantic modules
beside them do, and that edge is what gives L⋆ its meaning:

| File | What it carries |
|------|-----------------|
| `StarTruth.lean` | `StarTruthAt` over `(τ, x, v⃗)`; the `StarTruth.*` clause lemmas; `starTruthAt_ofPlus`; the transport layer `star_truth_congr_ext`, `update_shift_comm`, `starTruthAt_timeShift` |
| `StarValidity.lean` | `TaskFrame.StarValidOn`, `StarValidOnFrames`, `StarValidIn`, `StarValid`; `starValidOn_ofPlus`; `settledDisj`, `sentDet`, `sentDet_unfold`, `not_starValidOn_sentDet` |
| `StarDeterminism.lean` | `star_congr_of_deterministic`, `sentDet_of_deterministic`, `detPM`, `detPM_unfold`, `detPM_of_deterministic`, `deterministic_of_detPM`, `deterministic_starDefinable` |
| `StarNonValidities.lean` | `refute_sentDet`, `not_starValid_sentDet`; `mfWitness` and `refute_modal_future` (MF is not an L⋆ schema); `storeG_recall_valid` with `refute_erasure` (register erasure is not a conservativity translation) |
| `StarStateLocal.lean` | `StarFormula.StateLocal` (syntactic) and `IsStateLocal` (semantic); `isStateLocal_box`, `isStateLocal_stab`, `isStateLocal_of_stateLocal`; `not_isStateLocal_someFuture`, `not_isStateLocal_somePast`, `not_isStateLocal_timeRecall`; `stateLocal_stab_iff`, `stateLocal_starValid_iff_stab` |

This ordering is recorded in `FormalSystem/StarLanguage.lean`'s module docstring as the
component's standing invariant, and it is checked. Before the merge the directory boundary
enforced it; now `bash scripts/check-metalogic-cycles.sh` does, in two ways. Every file here has
a layer in the `LANGUAGE_FILE_LAYERS` table of `scripts/measure-refactor-partitions.py` — 0 for
the syntax half, 1 for the semantic modules — and the script's syntax-before-semantics
assertion fails if a layer-0 file of any language directory imports a layer-1 file of any of
them, or anything under `FormalSystem/Semantics/`. **A new file in this directory needs a row in
that table**; without one the check fails, naming the file.

L⋆'s metatheory stays under `Metalogic/`:

| File | What it carries |
|------|-----------------|
| `FormalSystem/Metalogic/Conservativity/Star/` | TM⋆'s metatheory: `starAxiom_validIn_min`, `starAxiom_reflect_time_validIn_min`, `star_soundness_validIn`, `starDerivable_ofFormula_iff`, `starConservative_of_plusComplete`, `plusIncomplete_of_starNonconservative` |
| `FormalSystem/Metalogic/Independence/StarDiscrimination.lean` | `driftLinear`, `fzero_refutes_sentDet`, `f1_sentDet`, `sentDet_discriminates`, `star_discriminates_where_plus_cannot` |
| `FormalSystem/Metalogic/Independence/ForwardDeterministicFrame.lean` | `fnRel`, `FN`, `fn_forwardDeterministic`, `fn_not_deterministic`, `states_eq_of_forwardDeterministic`, `fn_sentDet_stateLocal`, `fn_separates`, `fn_refutes_sentDet_somePast`, `fn_sentDet_bounds` |

## Paper-label correspondence

Every manuscript `\label` this component touches, mapped to a Lean declaration or to an explicit
exclusion. Anchors are cited by `\label` only, never by line number.

| Paper anchor | Claim | Lean |
|---|---|---|
| `def:BLstar-semantics` (store/recall clauses) | `M,τ,x,v⃗ ⊨ ↑ⁱφ` iff `M,τ,x,v⃗[x/vᵢ] ⊨ φ`; `M,τ,x,v⃗ ⊨ ↓ⁱφ` iff `M,τ,vᵢ,v⃗ ⊨ φ` | `StarLanguage/StarTruth.lean` — the `timeStore`/`timeRecall` clauses of `StarTruthAt`, with `StarTruth.timeStore_iff` / `StarTruth.timeRecall_iff` |
| `def:BLstar-semantics` (world registers `↑_M`, `↓_M`) | — | **Excluded**: world registers are suppressed on the main path, exactly as the deterministic-frame appendix suppresses them. A single-world-register `Det-m` was declared optional at plan time and is not built. **State** registers, which the manuscript does not have, are formalized in `FormalSystem/HybridLanguage/`; the world registers stay excluded |
| `sub:RestrictedModalities` (open future, open past, nomic operators) | `⟨τ⟩ₓ`-style open future and open past over worlds agreeing up to/from `x`, and a nomic-necessity operator over a four-place task relation, defined alongside `Stability` | The open-future and open-past operators are **formalized**, not in this component but in `FormalSystem/OpenLanguage/` (L⁺ plus `▷` and `◁`, with its own sound proof system); see its README's correspondence table. The nomic operator is **formalized** in `FormalSystem/NomicLanguage/` (BL plus `◈`, semantic only), over the nomic frames of `FormalSystem/Semantics/Nomic/` |
| `lem:deterministic-singleton` (⇒) | Deterministic ⟹ `⟨τ⟩_x = {τ}` | `states_eq_of_deterministic` (`PlusLanguage/PlusDeterminism.lean`), restated at the predicate as `singletonClasses_of_deterministic` (`Semantics/DeterministicBridge.lean`); choice-free |
| `lem:deterministic-singleton` (⇐) | `⟨τ⟩_x = {τ}` ⟹ Deterministic | `deterministic_of_singletonClasses` (`Semantics/DeterministicBridge.lean`); a theorem of **ZFC**, via `thm:extension` |
| `lem:deterministic-singleton` (biconditional) | the two together | `deterministic_iff_singletonClasses` |
| `sent:det` | `↑¹\Future↑²↓¹(⊡↓²¬φ ∨ ⊡↓²φ)` | `sentDet` (`StarLanguage/StarValidity.lean`); `\Future` is the manuscript's **universal** future, so the tree's `allFuture` |
| `app:deterministic-future` (`(∗)` chain) | the four-line unfolding | `sentDet_unfold` |
| `app:deterministic-future` (positive half) | `sent:det` valid over every deterministic frame | `sentDet_of_deterministic` (`StarLanguage/StarDeterminism.lean`) |
| `app:deterministic-future` (negative half) | `sent:det` invalid over some non-deterministic frame | `refute_sentDet` (`StarLanguage/StarNonValidities.lean`), over `NF` — the manuscript's own reused countermodel |
| footnote after `app:deterministic-future` | store/recall discriminate `F°` from `F¹` | `fzero_refutes_sentDet`, `f1_sentDet`, `sentDet_discriminates`, `star_discriminates_where_plus_cannot` (`Metalogic/Independence/StarDiscrimination.lean`) |
| `app:drift` | `F°` is a non-deterministic frame validating *Determined* | already landed: `Metalogic/Independence/DriftFrame.lean`, `DeterminismUndefinable.lean` |
| `cor:no-characterization` | no store/recall-free sentence set characterizes the deterministic frames | already landed: `deterministic_not_plusDefinable` (`Metalogic/Independence/DeterminismUndefinable.lean`) |
| `cor:saturation-finite` (finite-**fibres** variant) | *Saturation* from finite fibres | `TaskFrame.saturation_of_fib_finite` (`Semantics/TaskFrame.lean`) — not a paper result; the paper's corollary is the finite-**carrier** one, which does not reach `FN` |
| Theorem C, `Det-pm` half (report-level) | `Det-pm` defines the deterministic frames, as a three-way equivalence: `Det-pm`'s validity at bare sentence letters already **forces** determinism, and determinism **delivers** `Det-pm` at every `StarFormula` | `detPM` (schematic), `deterministic_starDefinable` (`StarLanguage/StarDeterminism.lean`) |
| Theorem C, `Det-m` half (report-level) | `Det-m` defines the deterministic frames | **Excluded**: needs a world register, declared optional at plan time and not built |
| `sent:det` defines only *forward* determinism (report-level) | separating frame `F^N`, with the validity widened from sentence letters to the whole **state-locality** fragment and the two-sided bound recorded as one object | `FN`, `fn_forwardDeterministic`, `fn_not_deterministic`, `fn_sentDet_stateLocal`, `fn_separates`, `fn_sentDet_bounds` (`Metalogic/Independence/ForwardDeterministicFrame.lean`) |
| state-locality of L⋆ (no paper anchor) | a state-local `φ` is already `⊡`-stable: `φ ↔ ⊡φ` is valid on the fragment, and `□`/`⊡` belong to it for an *arbitrary* argument | `StarFormula.StateLocal`, `isStateLocal_of_stateLocal`, `stateLocal_starValid_iff_stab` (`StarLanguage/StarStateLocal.lean`) — **not a manuscript result**; it is the structural closure of the reason the sentence-letter form gave for itself |
| TM⋆ (a proof system for L⋆) | — | **Formalization-native**, not a manuscript result: the manuscript supplies no proof system for `\BL^\star`. `StarAxiom` (`Axioms.lean`), `StarDerivationTree` and `⊢⋆[fc]` (`Derivation.lean`) present TM⋆, shaped after `PlusAxiom`/`PlusDerivationTree` so the two systems are structurally comparable |
| MF over L⋆ (formalization-native) | `□φ → □Gφ` is **not** valid over `StarFormula`, and is valid at every `↓ⁱ`-free formula | `refute_modal_future` (`StarLanguage/StarNonValidities.lean`) — which is why `StarAxiom.modal_future` alone among the 53 mirror constructors carries a `RecallFree` side condition; the fragment is strictly wider than the `ofPlus` image |
| TM⋆ soundness (formalization-native) | every TM⋆ theorem at `fc` is `StarValidIn fc` | `star_soundness_validIn` (`Metalogic/Conservativity/Star/StarSoundness.lean`), at all four classes, with `star_not_derivable_nil_bot` for consistency at `.Base` |
| L⁺ ⊂ L⋆, backward (formalization-native) | every TM⁺ theorem is a TM⋆ theorem at its embedding | `starDerivable_of_plusDerivable` (`StarLanguage/Embedding.lean`) |
| L ⊂ L⋆, conservativity (formalization-native) | TM⋆ is a conservative extension of TM, both directions, all four classes, **unconditionally** | `starDerivable_ofFormula_iff` (`Metalogic/Conservativity/Star/Forward.lean`) |
| L⁺ ⊂ L⋆, conservativity (formalization-native) | **CONDITIONAL**: general TM⁺ completeness at `fc` implies TM⋆ is conservative over TM⁺ at `fc`; and, unconditionally, any separating witness for non-conservativity *is* a witness of TM⁺ incompleteness. The hypothesis is **refuted at Base** (`Metalogic/Independence/PlusIncompleteness.lean`), which leaves conservativity at Base undecided; it is open at the other three classes | `starConservative_of_plusComplete` and `plusIncomplete_of_starNonconservative` (`Metalogic/Conservativity/Star/Forward.lean`). Both syntactic routes are closed: naive erasure by `storeG_recall_valid`/`refute_erasure`, register collapse by the rigidity schema |
| TM⋆ completeness, any class | — | **OPEN**, never stated and never sorried, with two obstructions named in `Metalogic/Conservativity/Star/README.md`: the four TM engines build deterministic countermodels and `sent:det` is valid on every deterministic frame but not `StarValid`, with no "narrow to the deterministic class" escape because registers do not collapse there; and the standard hybrid pure-axiom/PASTE route needs nominals, which L⋆ has none of |

**Report-level results are cited as such.** `Det-pm`, `Det-m`, and the forward-determinism
sharpening are recorded in the PossibleWorlds repository's determinism-axiom-correspondence
report (`reports/02_determinism-axiom-correspondence.md`, §3.2, §3.3, §4) and are **pending paper
integration**. They are never cited as manuscript text and never as conjectures.

**One recorded divergence from that report's Theorem A, now bounded from both sides.**
`fn_sentDet_stateLocal` is stated at every **state-local** instance, not schematically. The
schematic form is *refutable* over `F^N`, and `fn_refutes_sentDet_somePast` is the
machine-checked refutation: forward determinism settles the future and says nothing about the
past, so a past-looking instance such as `P p` distinguishes two possible worlds of the same
stability class at a *future* time. Theorem A itself is stated at the sentence-letter level (it
runs the singleton valuation `|p| = {τ(y)}`), so nothing in the report is contradicted — the
Lean statement is *stronger* than Theorem A on the positive side, and the schematic reading must
still not be assumed.

The restriction is no longer an artifact. The sentence-letter form gave as its reason "an atom's
truth depends on nothing but the state at the time of evaluation" — a reason about
state-locality, not about atoms. `StarFormula.StateLocal` (`StarLanguage/StarStateLocal.lean`) is
that reason cut as a syntactic fragment, and `fn_sentDet_bounds` records the resulting two-sided
bound as a single machine-checked object: valid at every state-local instance, refuted at `P p`,
which the middle conjunct certifies lies outside the fragment.

## Module Invariants

**1. Syntax before semantics within this directory.** `Formula.lean`, `Axioms.lean`,
`Derivation.lean` and `Embedding.lean` import nothing from `FormalSystem/Semantics/`; the
semantic modules beside them do. Checkable by
`grep -rln 'import FormalSystem.Semantics' FormalSystem/StarLanguage/`, whose matches must all
be semantic modules. This replaces the pre-merge directory-level separation, which the merge
falsifies by construction — see the *Syntax before semantics* section above.

**2. No L⋆ atomization, ever, and no argument by uniform substitution.** Both shortcuts are
permanently unavailable, not merely unused:

- *Atomization* rests on `stab_state_only` (`Metalogic/Conservativity/Plus/Atomization.lean`) —
  the very invariant `StarFormula` is built to break, since neither `↓ⁱχ` nor `↑ⁱχ` is
  state-determined. There is no L⋆ analogue and there cannot be one.
- *Uniform substitution* is unsound over this family: TM⁺ is already not substitution-closed via
  `PlusAxiom.atom_stab`.

The 53 schematic validity arms in `Metalogic/Conservativity/Star/StarAxiomValidity.lean` are each
a fresh direct proof against `StarTruthAt`. Facing that many arms, atomization is the shortcut a
future contributor is most likely to reach for; it is recorded here so the reach is stopped at
the invariant list rather than at a failed proof.

## References

* JPL paper `possible_worlds.tex` — `def:BLstar-semantics`, `sub:Extension`, `sent:det`,
  `app:deterministic-future`, `app:drift`, `cor:no-characterization`,
  `lem:deterministic-singleton`, `thm:extension`
* `FormalSystem/PlusLanguage/README.md` — L⁺, the language this one extends
* The PossibleWorlds `02_determinism-axiom-correspondence.md` report — Theorem C and the
  forward-determinism sharpening, both pending paper integration

---

*Last verified: 2026-12-01*
