# Automation Tests

Tests for proof automation tactics.

## Contents

| File | Description |
|------|-------------|
| TacticsTest.lean | Custom tactic tests |
| TacticsTest_Simple.lean | Simple tactic examples |
| ProofSearchTest.lean | Proof search tests |
| ProofSearchBenchmark.lean | Proof search benchmarks |
| EdgeCaseTest.lean | Edge case coverage |
| NormalizationTest.lean | Normalization, all four `Tactic/Attr.lean` simp sets (`formula_unfold`/`formula_fold` and `truth_norm`/`reflect_time_norm`), serialization and enumerator counts |
| LemmaDBTest.lean | The `@[tmLemma]` attribute database and `tryLemmaMatch` backward chaining, plus executed `MetaM`/`TermElabM` probes for `Tactic/Meta.lean`'s helpers |
| ProofModeTest.lean | Import-only aggregator over the per-family files under `ProofMode/` |
| ProofMode/BooleanTest.lean | Boolean rewriting and simplifier diagnostics |
| ProofMode/ModalTest.lean | Modal scope acceptance examples and scope diagnostics |
| ProofMode/ModalBooleanTest.lean | Modal simplification and named formula views |
| ProofMode/TemporalBooleanTest.lean | Temporal rewriting and frame premises |
| ProofMode/ModalTemporalBooleanTest.lean | Rewriting across modal and temporal scopes, carrying a `□` fact into a `G`, `H` or `△` scope in both time directions and both languages, and the six perpetuity principles `perpetuity1`-`perpetuity6` re-derived as proof-mode scripts |
| ProofMode/CarryingTest.lean | The carrying table: pinned keys, rule statements, every row in TM and TM⁺, rejections |
| ProofMode/CloseTest.lean | Propositional leaf closing: the leaf shapes `lclose` closes and its interleavings with the mode |
| ProofMode/TemporalBooleanProgressTest.lean | Strict leads-to composition |
| ProofMode/DisplayTest.lean | The compact goal view (`lstate`, `lstate full`): elided context, `(+N)` marker, distinct-formula counting, unenumerable-context fallback, TM⁺ goal |
| ProofMode/TemporalTest.lean | Contextual temporal proof examples, including the `△`/`▽` family: the `△` scope, the three `△` use rules, `alwaysMp`, the three `lsometimes` introductions, the three-way `lsometimes cases`, and the `lsplit`/`lcases` coexistence pin |
| ProofMode/TemporalZTimeTest.lean | One-step temporal rules and integer-time frame guards |
| ProofMode/AxiomAuditTest.lean | Pinned `#print axioms` rows, one per tactic family, in TM and TM⁺ |
| ProofMode/InstancesTest.lean | The per-language interface instances as acceptance tests: generic rules applied at TM⁻, TM⋆ and TM▷ with nothing restated, the three `languageName` self-naming rows, the three TM⁻ absence rows (`Modal.stability`, `Temporal.strictFuture`/`strictPast` all `none`), and twenty-one `#guard_msgs`-pinned `#print axioms` rows at `[propext]` |
| ProofMode/ErrorTest.lean | Per-site `#guard_msgs` pins for the proof mode's diagnostic messages, tagged to the sites they cover |
| ProofMode/MetamorphicTest.lean | Metamorphic tests: the `metamorphic` command runs one script against transformed statements under five relations (time reflection, substitution, renaming, calculus parity, frame monotonicity), one pinned call per operator family, a negative control per relation, and the relations the mode does not satisfy pinned as findings |
| DatasetGeneratorTest.lean | Structural pre-filter pins and hybrid labelling smoke tests |

## Coverage

- apply_axiom tactic
- modal_t tactic
- modal_search automation
- Proof search algorithms
- Edge cases and failure modes
- The `Tactic/` support layer: all four `Attr.lean` simp sets, and `Meta.lean`'s
  `MetaM` helpers under executed probes rather than signature pins alone

## Related

- [Source: Automation/](../../../FormalSystem/Automation/)
- [Parent README](../README.md)

---

*Last Updated: 2026-11-23*
