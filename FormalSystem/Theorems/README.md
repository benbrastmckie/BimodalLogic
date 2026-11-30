# Theorems

Derived theorems and proof infrastructure for TM bimodal logic.

This directory contains theorems that are provable within TM logic itself (as
derivations), organized by topic. These are distinguished from metalogical results
(in `Metalogic/`) which are proved about TM logic.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Theorems -->
| File | Lines | Description |
|------|-------|-------------|
| `Combinators.lean` | 966 | Propositional combinator lemmas: I, K, S, B, C, composition |
| `ConnectDerived.lean` | 211 | TC (`connectFuture`), `F H ψ → ψ`, NP (`discreteSymmFwd`) and NA (`discretePropagateBwd`) derived computably from US, UG, UC, NB, MF, MT, TN and TR, with the TR mirrors `connectPast`/`discreteSymmBwd` and the computable propositional stock (`compLeft`, `compRight`, `curryThm`, `lceImpThm`, `rceImpThm`, `untlBotFalseThm`, `gMonoThm`) |
| `ContextualProofs.lean` | 491 | Derivations carried out under a nonempty context |
| `DedekindDerived.lean` | 415 | Dedekind-class derived theorems: `△`-eliminators, the `F(Hψ) → ψ` / `F(Hψ) → U(⊤,ψ)` / `S(Hψ∧ψ,ψ) → Hψ` point-shifting lemmas, and `coDerived` (the paper's CO principle derived from the Reynolds gap basis) |
| `DeductionTheorem.lean` | 507 | The deduction theorem (`A :: Γ ⊢ B` gives `Γ ⊢ A → B`) and its converse. Keeps `namespace FormalSystem.Metalogic.Core`, a recorded exception its module docstring explains |
| `DiscreteUnfolding.lean` | 785 | The ℤ-exact one-step unfolding of `untl` at `FrameClass.ZTime` |
| `GeneralizedNecessitation.lean` | 324 | Generalized necessitation rules for modal and temporal operators |
| `Interaction.lean` | 356 | Modal-temporal interaction principles `Pthm:11`--`Pthm:22` ported from the paper's companion material: the `▽◇`/`◇▽` and `△□`/`□△` collapses (`sometimesDiamondToDiamond`, `alwaysDiamondToDiamond`, `sometimesBoxIffBox`, `alwaysBoxIffBox`, `boxAlwaysIffAlwaysBox`, `boxAlwaysIffBox`, `diamondAlwaysToDiamond`, `diamondToDiamondSometimes`, `diamondIffDiamondSometimes`, `sometimesDiamondToDiamondSometimes`, `diamondSometimesToSometimesDiamond`, `diamondSometimesIffSometimesDiamond`), the temporal duality P8 (`notSometimesToAlwaysNeg`, `alwaysNegToNotSometimes`) and the `temporalPastDerived` / `boxToAlwaysBox` helpers they consume |
| `LinearityDerived.lean` | 208 | TL (`tempLinearity`) derived from CN with UF and UE, DN (`density`) derived from NN with the Base schemata, the legacy order `tempLinearityLegacy`, the past mirror `tempLinearityPast`, and the computable disjunction stock (`orInlThm`, `orInrThm`, `claviusThm`, `orElimThm`) |
| `MinusDeduction.lean` | 334 | Syntax-only L⁻ layer, at layer 2 while keeping its `FormalSystem.Metalogic.Conservativity` namespace: the deduction theorem for TM⁻ (`minusDeductionTheorem`, computable, by structural recursion over a subset-generalized statement), its converse, five propositional combinators, S5's B and 4, and the four `□`-globality derivations `boxGlobalFuture`/`boxGlobalPast`/`notBoxGlobalFuture`/`notBoxGlobalPast` |
| `MinusTemporalDerived.lean` | 371 | Derived TM⁻ theorems as explicit `DerivationTree` terms, at layer 2 beside `MinusDeduction.lean` and in the same namespace: propositional `and`/`or` rules, `gMono`/`boxMono`, the generalized K rules `minusGeneralizedTemporalK`/`ModalK`/`PastK`, `gAnd`, `gAndF`, `fMono`, `notFBot`, the one DN use `fFOfF : ⊢⁻[.Dense] Fψ → FFψ`, and every past-side twin by TR (`hAnd`, `hAndP`, `tcPast`, `serialP`, `tlPast`, …) |
| `ModalDerived.lean` | 220 | Closed object-logic derivation helpers (`dneTheorem`, `boxDneTheorem`, the `G`/`H` analogues) collected out of `Metalogic/Bundle/` so canonical-model modules can reach them without the bundle machinery |
| `ModalS4.lean` | 422 | S4 modal theorems: consequences of T, 4, K axioms |
| `ModalS5.lean` | 780 | S5 modal theorems: consequences of T, 4, B, 5 axioms |
| `Perpetuity.lean` | 94 | Re-export for the Perpetuity subdirectory |
| `ProofMode.lean` | 32 | Re-export for native TM/TM⁺ composition rules |
| `TemporalDerived.lean` | 1,235 | Derived temporal theorems: temp_k_dist, temp_4 (derived from BX axioms) |
| `Perpetuity/` | — | Perpetuity principles P1-P6: `Helpers.lean`, `MonotonicityDuality.lean`, `Principles.lean` (3 files) |
| `ProofMode/` | — | Derivation-producing propositional, modal, temporal and discrete rules |
| `Propositional/` | — | Propositional tautologies and rules: Connectives, Core, Reasoning (3 files) |
<!-- END GENERATED -->

## Key Categories

- **Combinators**: Identity, composition, permutation, substitution lemmas
- **Propositional**: Classical tautologies (double negation, contraposition, de Morgan)
- **Modal S4/S5**: Axiom consequences for S4 and S5 fragments
- **Perpetuity**: P1-P6 perpetuity principles (G-H equivalences, eternal truths)
- **Temporal Derived**: Linearity-derived theorems (temp_k_dist, temp_4 are now derived)
- **Interaction**: the modal-temporal interaction principles `Pthm:11`--`Pthm:22` (the `▽◇`/`◇▽`
  and `△□`/`□△` collapses), the temporal duality P8, and the `temporalPastDerived` /
  `boxToAlwaysBox` helpers they consume

## Where a derived schema lives

`ProofSystem/` imports only `Syntax`, so a derived schema is placed at the lowest module whose
imports already supply its proof, and the chain is

`Combinators → DeductionTheorem → Propositional.Core → Connectives → GeneralizedNecessitation →
ConnectDerived → TemporalDerived → LinearityDerived → DedekindDerived`.

- `ProofSystem/DerivedAxioms.lean` (below `Combinators`): the TR mirrors and the schemata that
  need only raw constructors — UE (`untilF`), UT (`fUntilEquiv`), NF (`discretePropagateFwd`).
- `ConnectDerived.lean`: TC (`connectFuture`), NP (`discreteSymmFwd`), NA
  (`discretePropagateBwd`) with their mirrors; sits below `TemporalDerived`, which consumes TC.
- `LinearityDerived.lean`: TL (`tempLinearity`, from CN) and DN (`density`, from NN) with the
  legacy order and past mirror; sits above `TemporalDerived` for `someFutureMono`.
- `DiscreteUnfolding.lean`: the ZTime results — the discreteness witness (`succIndicator`), the
  one-step unfolding, DF (`dfSchema`) and Z1 (`z1Schema`, gated `z1SchemaAt`), together with the
  free past mirrors `prevIndicator`, `prevConj` and `unfoldBackwardSince`. It sits above
  `TemporalDerived`, which supplies the TK step Z1's event-strengthening needs.

Every derivation in `ConnectDerived` and `LinearityDerived` is computable, because the runtime
proof search and the dataset tooling build and traverse the trees.

## Related Documentation

- [Parent README](../README.md)
- [Perpetuity README](Perpetuity/README.md)
- [Propositional README](Propositional/README.md)

---

*Last verified: 2026-11-30*
