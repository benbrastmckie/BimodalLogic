# Research Report: Task #962

**Task**: 962 - Proof mode: deduction theorems for the Star and Open calculi
**Started**: 2026-11-27T18:52:37-08:00
**Completed**: 2026-11-27T19:06:00-08:00
**Effort**: Medium. Two phases, Star then Open; every result below is already compiled, so
implementation is transcription plus the five-gate housekeeping in "Risks & Mitigations".
**Dependencies**: None (hard). Open half serializes against the three other records sharing
`FormalSystem/OpenLanguage.lean` and follows the 2026-11-05 demotion ruling for the L^▷ line.
**Sources/Inputs**:
- Codebase: `FormalSystem/StarLanguage/{Derivation,Axioms,Formula}.lean`,
  `FormalSystem/OpenLanguage/{OpenDerivation,OpenAxioms,Formula}.lean`,
  `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean`,
  `FormalSystem/Theorems/ProofMode/PlusRules.lean`,
  `FormalSystem/Theorems/TemporalDerived.lean`
- Gate scripts: `scripts/verify-all.sh`, `scripts/check-module-invariants.sh`,
  `scripts/check-metalogic-cycles.sh`, `scripts/measure-refactor-partitions.py`,
  `scripts/readme-lint.sh`
- `records/proof-mode.md` (M9a, M9b)
- lean-lsp MCP `lean_run_code` (five compiled probes; see Appendix)
**Artifacts**:
- `specs/962_proof_mode_deduction_theorems_star_open/reports/01_deduction-theorems-star-open.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Both calculi succeed in full. There is no obstruction to report for the three named
  results.** Every declaration the record's DONE WHEN asks for has been compiled sorry-free and
  axiom-declaration-free in this research pass, against the live tree, using only axioms already
  present in `StarAxiom` / `OpenAxiom`. No new axiom, no `sorry`, no semantic detour.
- **The reason it is easy is structural**: `StarDerivationTree` and `OpenDerivationTree` are
  constructor-for-constructor mirrors of `PlusDerivationTree`, and all three empty-context rules
  (MN, TN, TR) are *restricted to the empty context*. That restriction is exactly what makes a
  deduction theorem possible; nothing in either calculus blocks it. The
  `MinusDeduction.lean` `deductionOfSubset` template transcribes verbatim to both.
- **Star gets four generalized K rules** (`□`, `G`, `H`, `⊡`), matching the TM⁺ benchmark
  ("generalized K holds for all four universal operators", `records/proof-mode.md:59-60`).
  **Open gets six** (`□`, `G`, `H`, `⊡`, `▷`, `◁`) — `ofut_k` / `opast_k` supply the K axioms and
  `ofutNecessitation` / `opastNecessitation` already exist in `OpenDerivation.lean`.
- **`G`-distribution is not an axiom in either language and must be derived natively.** TM⁺
  borrows it from TM through `ofTMSubst`; neither Star nor Open has a substitution transfer
  (`substStar` / `substOpen` do not exist), and `ofPlus` only reaches the embedded fragment. The
  TM route from `right_mono_until` (BX3) plus propositional contraposition transcribes directly
  to both and is compiled below. `H`-distribution and past necessitation then follow by TR.
- **The only negative finding is scoped and secondary**: Star's register modalities `↑ⁱ` / `↓ⁱ`
  cannot carry a generalized K rule, because `liftContext` needs empty-context necessitation for
  its operator and `StarDerivationTree` has no register-necessitation rule — a deliberate
  omission recorded in its own module docstring. They are functional (self-dual) modalities, not
  universal operators, so they fall outside the record's "per universal operator" obligation;
  the honest disposition is a written note in `FormalSystem/StarLanguage/README.md`, not a
  blocked phase.
- **Recommended approach**: two phases, Star first. Each phase lands one new layer-0 file beside
  the calculus (`StarDeduction.lean`, `OpenDeduction.lean`), importing only that language's
  `Derivation` module, with acceptance examples in
  `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean` (which already has TM⋆ and L^▷
  sections).

## Context & Scope

Researched: whether `StarDerivationTree` (`FormalSystem/StarLanguage/Derivation.lean`) and
`OpenDerivationTree` (`FormalSystem/OpenLanguage/OpenDerivation.lean`) can be given the three
metatheoretic results a proof-mode instance needs — a deduction theorem, a generalized K rule per
universal operator, and context substitution — with no `sorry` and no new axiom; and, where one
cannot, which rule of the calculus blocks it.

Constraints honoured: no new axioms, no `sorry`, no semantic/completeness route (TM⁺'s
`PlusRules.lean` and TM⁻'s `MinusDeduction.lean` are both purely proof-theoretic and the new
modules must be too). Zero-debt policy: no deferral pattern is recommended anywhere below.

Out of scope: the proof-mode *interface* (tactic layer, typeclass extraction) — M9b is
explicitly independent of it; and the per-language accounting in the usage guide, which is
`proof_mode_instances_other_languages`'s job and the consumer of this record.

## Findings

### Codebase Patterns

**The three existing deduction theorems, and which one is the right template.**

| Calculus | Location | Shape |
|---|---|---|
| TM | `FormalSystem/Theorems/DeductionTheorem.lean` | `Metalogic.Core.deductionTheorem` |
| TM⁺ | `FormalSystem/Theorems/ProofMode/PlusRules.lean:158` | `mapUnderImp` recursion, `prop_s`-weakening helper |
| TM⁻ | `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean:122` | `deductionOfSubset` over an arbitrary `Γ' ⊆ A :: Γ` |

`MinusDeduction.lean` is the better template for Star and Open, for the reason its own docstring
gives: generalising over `Γ'` makes the `weakening` case a direct recursive call with no height
measure, and the three empty-context rules land in a single `deductionThm` arm. It needs exactly
`prop_s`, `prop_k`, and `DecidableEq` on the formula type. Both `StarFormula`
(`StarLanguage/Formula.lean:127`) and `OpenFormula` (`OpenLanguage/Formula.lean:108`) derive
`DecidableEq`, and both `StarAxiom` and `OpenAxiom` carry `prop_k`, `prop_s`, `ex_falso`,
`peirce`.

**The seven-rule mirror is the whole reason this is cheap.** All three trees have identical
constructor shapes (`axiom`, `assumption`, `modus_ponens`, `necessitation`,
`temporal_necessitation`, `time_reflection`, `weakening`), with MN/TN/TR confined to `[]`. Every
recursion in `MinusDeduction.lean` and in `PlusRules.lean`'s `substContext` / `liftContext` is
therefore arm-for-arm reusable.

**`liftContext` is the generalized-K engine, and it is operator-generic.** `PlusRules.lean:274`
takes an operator `op`, an empty-context necessitation rule for it, and a K-distribution theorem
for it, and returns `Γ ⊢ φ → Γ.map op ⊢ op φ`. Each generalized K rule is then one line. This
means the per-operator question reduces entirely to: *does the operator have (a) empty-context
necessitation and (b) a K axiom or theorem?*

**Per-operator availability, measured against the two axiom files:**

| Operator | Necessitation | K distribution | Star | Open |
|---|---|---|---|---|
| `□` | `necessitation` (primitive) | `modal_k_dist` (axiom) | yes | yes |
| `G` | `temporal_necessitation` (primitive) | **derived** from `right_mono_until` | yes | yes |
| `H` | derived: TR ∘ TN ∘ TR | derived: TR of `G`-dist | yes | yes |
| `⊡` | `stabNecessitation` (already in both `Derivation` modules) | `stab_k` (axiom) | yes | yes |
| `▷` | `ofutNecessitation` (already in `OpenDerivation.lean`) | `ofut_k` (axiom) | n/a | yes |
| `◁` | `opastNecessitation` (already in `OpenDerivation.lean`) | `opast_k` (axiom) | n/a | yes |
| `↑ⁱ` | **none** (no rule; see Obstruction) | `store_k` (axiom, an `iff`) | **no** | n/a |
| `↓ⁱ` | **none** (no rule; see Obstruction) | `recall_k` (axiom, an `iff`) | **no** | n/a |

**`G`-distribution has to be re-derived, and the route already exists in TM.**
`FormalSystem/Theorems/TemporalDerived.lean:275` defines `gDistribution` as
`temporalKDistDerived`, which routes through BX3 (`right_mono_until`) plus propositional
contraposition in four steps (`negContrapositiveImpNeg`, `fNegContraImpFNeg`, `gImpToGContra`,
`gContraToGK`). TM⁺ does not repeat that work: `PlusRules.lean:253` pulls the TM schema across
with `.ofTMSubst`. **That door is shut for Star and Open** — grepping `FormalSystem/` for
`substStar` / `substOpen` returns nothing, and the only transfers are `StarAxiom.ofPlusAxiom` /
`OpenAxiom.ofPlus`, whose images are confined to `ofPlus`-shaped formulas. So the BX3 route must
be transcribed natively in each language. It transcribes without structural change (compiled,
below); `right_mono_until (φ ψ χ) : G(φ→ψ) → ((χ U φ) → (χ U ψ))` at `χ := ⊤` is `F`-monotonicity,
and `allFuture φ` is `(someFuture φ.neg).neg` definitionally in both languages, so the two
contraposition steps go through by `rfl`-level unfolding.

**Propositional prerequisites the new modules must carry.** The derivation above needs
`impTrans`, `contraposeImp` (the internalised `(A→B) → (¬B→¬A)`), and `contraposition`. All three
are derivable *through* the new deduction theorem itself, exactly as
`MinusDeduction.lean`'s `minusImpTrans` / `minusContrapos` are — the deduction theorem comes
first and keeps the combinators short. **Conjunction elimination (`lceImp`/`rceImp`, and hence
`iffMp`/`iffMpr`) is needed only if a register axiom is touched**, because Star's register
schemata are stated as `iff`s while every axiom the four universal operators need
(`modal_k_dist`, `stab_k`, `right_mono_until`, `prop_*`) is a bare implication. Open needs no
conjunction elimination at all.

**TR transport for `H`.** `pastNecessitation` is `time_reflection ∘ temporal_necessitation ∘
time_reflection`, closed by `reflect_time_all_future` and `reflect_time_involution`. Star has
both lemmas (`StarLanguage/Formula.lean:287,251`). **Open does not**:
`OpenLanguage/Formula.lean` exports `reflect_time_involution`, `reflect_time_someFuture`,
`reflect_time_somePast`, `reflect_time_dofut`, `reflect_time_dopast`, `reflect_time_dstab` — but
no `reflect_time_allFuture` / `_allPast` / `_neg`. Measured workaround, compiled: unfold through
the derived-operator definitions in the `simpa only` set
(`OpenFormula.allFuture, allPast, someFuture, somePast, neg, top, reflectTime,
reflect_time_involution`). Adding the two missing push-through lemmas to
`OpenLanguage/Formula.lean` is the cleaner alternative but touches a file three other records
also read; the unfold route keeps the Open phase inside `OpenDeduction.lean`.

**One elaboration wrinkle, found and fixed.** In the `H`-distribution proof the `have` that
applies `time_reflection` to `gDistribution A.reflectTime B.reflectTime` cannot infer `fc` from
a `variable {fc : FrameClass}` binder; it must be pinned explicitly
(`OpenDerivationTree.time_reflection (fc := fc) _ (gDistribution (fc := fc) ...)`). Without the
pin the probe reported four cascading errors, all from that one cause.

### The obstruction, stated precisely: Star's register modalities

The record's obligation is "a generalized K rule **per universal operator**", and the TM⁺
benchmark it is calibrated against names four (`records/proof-mode.md:59-60`). Star's `↑ⁱ`
(`timeStore`) and `↓ⁱ` (`timeRecall`) are not universal operators: `store_k` and `recall_k` are
stated as **biconditionals** (`StarLanguage/Axioms.lean:458,462`), which is the axiom-level
record that each is *functional* — one successor point, hence self-dual — rather than a
necessity. They are therefore outside the obligation as written. Two further facts make the
disposition a written note rather than a blocked phase:

1. **The blocking rule is a named, deliberate omission.**
   `StarLanguage/Derivation.lean`'s module docstring states it in terms:
   *"There is no register-necessitation rule and no `⊡`-necessitation rule."* The rule
   `⊢⋆ φ ⟹ ⊢⋆ ↑ⁱφ` is **sound** (validity quantifies the stored-time vector universally), and
   the docstring says so; it is omitted because adding it would break the exact seven-rule mirror
   that `StarDerivationTree.ofPlusTree` and the soundness companion recursion depend on.
   `liftContext` requires exactly that rule at the empty context, so the generalized K rule for
   `↑ⁱ` / `↓ⁱ` is unavailable *by the shape of the calculus*, not by a failed proof attempt.

2. **`⊡`'s rescue has no register analogue.** `⊡` has no primitive rule either, and is rescued by
   a bridge from `□`: MS (`box_stab : □φ → ⊡φ`) turns `necessitation` into `stabNecessitation`.
   The store/recall axiom block contains no bridge of that shape. Its interaction axioms cover
   `→` (`store_k`, `recall_k`), `□` (`store_box`, `recall_box`), `⊡` (`store_stab` only — the
   docstring records that `↓ⁱ⊡φ ↔ ⊡↓ⁱφ` is **refuted**), atoms (`store_atom` only), the registers
   themselves (`store_recall_same`, `recall_store_same`, `recall_recall`, `store_store_comm`),
   and rigidity/export for `↓ⁱ` (`recall_rigid_*`, `future/past_rigid_recall`,
   `recall_export_until/since` — these put the recall in the `until`'s **event** argument, not
   outside the `untl`). **There is no axiom placing `↑ⁱ` or `↓ⁱ` outside an `untl`/`snce`, and
   none about `↑ⁱ⊥` / `↓ⁱ⊥`.** An inward-pushing derivation of register necessitation therefore
   has no base case once a `U`/`S` or a bare `⊥` is reached, and no `□φ → ↑ⁱφ`-shaped axiom
   offers an alternative entry.

   The fragment boundary is sharp and was measured, not argued: `⊢⋆ ↑ⁱ⊤` and
   `⊢⋆ ↑ⁱ(A → A)` at arbitrary `A` **are** derivable (compiled; `store_k` backwards plus the
   identity theorem), so the failure is specific to `U`/`S` and to `⊥` under a register, not
   general.

**Evidence tier, stated honestly.** The above establishes that register necessitation has no
derivation *within the present axiom block by the available routes*, which is what the DONE WHEN
asks a written obstruction to name. It is **not** a proof of underivability: since the rule is
sound, a formal underivability result would need a non-standard model or a proof-theoretic
normalisation argument, neither of which exists in this tree and neither of which the record
asks for. The README note must say this much and no more.

### External Resources

None consulted. This is formalization-native metatheory: `records/proof-mode.md` carries no
literature source for M9b, and both `StarDerivationTree` and `OpenDerivationTree` are marked
`Paper: —` (formalization-native) in their own docstrings. The Literature Extraction Protocol
does not apply.

### Recommendations

1. **Land the Star half as `FormalSystem/StarLanguage/StarDeduction.lean`, importing only
   `FormalSystem.StarLanguage.Derivation`**, with: the five deduction case helpers,
   `deductionOfSubset`, `starDeductionTheorem`, `starDeductionConverse`, `thmIn`, `ctxMp`,
   `substContext`, `impTrans`, `contraposeImp`, `contraposition`, `gDistribution`,
   `pastNecessitation`, `hDistribution`, `liftContext`, and the four generalized K rules
   `generalizedModalK`, `generalizedTemporalK`, `generalizedPastK`, `generalizedStabK`.
   *[VERIFIED: PASS — the full set compiled with `{"success":true,"diagnostics":[]}` via
   `lean_run_code` across probes 1, 2, 3 and 5; probe 5 composes `gDistribution`,
   `hDistribution`, `pastNecessitation`, `liftContext` and all four generalized K rules in one
   namespace end to end, with an `.RTime` acceptance `example`, and probe 1 additionally
   compiled `substContext`.]*

2. **Land the Open half as `FormalSystem/OpenLanguage/OpenDeduction.lean`, importing only
   `FormalSystem.OpenLanguage.OpenDerivation`**, with the same inventory plus
   `generalizedOfutK` and `generalizedOpastK` — **six** generalized K rules — and with the
   `H`-side proofs closing by unfolding the derived operators rather than by
   `reflect_time_allFuture` (which Open does not have).
   *[VERIFIED: PASS — the complete Open module, all six generalized K rules, the deduction
   theorem, its converse and `substContext`, compiled with
   `{"success":true,"diagnostics":[]}` via `lean_run_code` (probe 4b). The first attempt
   (probe 4a) failed on the `fc`-inference wrinkle above and was corrected by pinning
   `(fc := fc)`; the corrected form is what passed.]*

3. **Do not claim a generalized K rule for `↑ⁱ` / `↓ⁱ`, and do not attempt one.** Write the
   obstruction into `FormalSystem/StarLanguage/README.md` as its own short subsection, naming
   (a) the absent register-necessitation rule in `StarDerivationTree` and the mirror-preservation
   reason its docstring gives for the omission, (b) the absence of any `↑ⁱ`/`↓ⁱ`-over-`untl`/
   `snce` or `↑ⁱ⊥`/`↓ⁱ⊥` axiom as the reason no inward-pushing derivation terminates, (c) the
   functional/self-dual character (`store_k`, `recall_k` are `iff`s) that puts the registers
   outside "universal operator", and (d) the evidence tier — no derivation by the available
   routes, **not** a proved underivability.
   *[VERIFIED: PASS — the positive half of the boundary claim was compiled: `⊢⋆ ↑ⁱ⊤` and
   `⊢⋆ ↑ⁱ(A → A)` at arbitrary `A` both derive (probe 4, via native `lceImp`/`rceImp`/`iffMpr`
   over `store_k`), so the README note's "the failure is specific to `U`/`S` and `⊥`" is
   measured, not asserted. The negative half is a complete enumeration of the store/recall
   constructors in `StarLanguage/Axioms.lean:445-498`, which is a reading of the file, not a
   compiled result, and the note is worded to claim only that.]*

4. **Keep the two phases separate and put Star first**, as the record directs, and treat the Open
   phase as independently droppable: it shares `FormalSystem/OpenLanguage.lean` with three other
   records and the L^▷ line is demoted by the 2026-11-05 ruling. Nothing in the Star half depends
   on the Open half or vice versa — the two modules share no declaration.
   *[No compiled gate applicable — a sequencing decision, not a landable artifact.]*

5. **Add the layer rows before the build, not after.**
   `scripts/measure-refactor-partitions.py`'s `LANGUAGE_FILE_LAYERS` needs
   `"StarDeduction": 0` under `"StarLanguage"` and `"OpenDeduction": 0` under `"OpenLanguage"`;
   its own comment states that without a row `layer_of` *raises*, and a missing or stale row
   fails assertion B of `scripts/check-metalogic-cycles.sh`.
   *[No compiled gate applicable — the gate here is a Python table lookup, verified by reading
   `measure-refactor-partitions.py:168-215` and the invariant text in `FormalSystem/StarLanguage.lean:65-81`,
   not by a Lean compile. Running it is phase work, not research work, because the row cannot be
   added before the file exists.]*

6. **Put the acceptance examples in `Tests/BimodalTest/Syntax/LanguageDerivationTest.lean`**,
   which already carries a `## TM⋆ (StarLanguage/Derivation.lean)` section and imports
   `FormalSystem.StarLanguage.Derivation`. Per language: the deduction theorem and its converse
   at a non-`Base` frame class, each generalized K rule at a two-formula context, and
   `substContext` discharging one assumption.
   *[VERIFIED: PASS — a `StarDerivable FrameClass.RTime` acceptance `example` of exactly this
   shape compiled inside probe 5.]*

7. **Name the Star file as the task names it (`StarDeduction.lean`), and fix the one prose line
   that goes stale.** `FormalSystem/StarLanguage/` currently names its layer-0 files
   unprefixed (`Axioms`, `Derivation`, `Embedding`, `Formula`) and its layer-1 files
   `Star`-prefixed, so `StarDeduction.lean` is the first prefixed layer-0 file in that
   directory. That is permitted — `measure-refactor-partitions.py` is explicit that the table is
   "AN EXPLICIT TABLE, NOT A FILENAME HEURISTIC" — but its comment's parenthetical that a prefix
   rule "would be right for all files but that one" becomes wrong for two files and should be
   updated in the same edit. Open has no such tension: `OpenDeduction.lean` matches the
   `Open`-prefixed convention of every file in that directory except `Formula.lean`.
   *[No compiled gate applicable — a naming and comment-accuracy item with no landable Lean
   artifact and no gate deciding its acceptance.]*

## Decisions

- **`MinusDeduction.lean`'s `deductionOfSubset`, not `PlusRules.lean`'s `mapUnderImp`, is the
  deduction-theorem template.** Both work; the former is shorter, needs no height measure, and
  handles `weakening` by a direct recursive call. Decided on structure, then confirmed by
  compiling it for both calculi.
- **`G`-distribution is derived natively in each language rather than transferred.** Forced, not
  chosen: no `substStar`/`substOpen` exists and `ofPlus` reaches only the embedded fragment.
  Building a substitution transfer for either language would be a far larger piece of work than
  the four-step BX3 route and is not needed for anything else in this record.
- **Open's `H`-side proofs unfold the derived operators instead of adding
  `reflect_time_allFuture`/`_allPast` to `OpenLanguage/Formula.lean`.** Keeps the Open phase
  inside its own new file and off a `Formula.lean` that three other records read. Adding the two
  lemmas remains the cleaner long-run move and is noted, not taken.
- **The register result is a README obstruction note, not a `[BLOCKED]` phase.** The registers
  fall outside the record's "per universal operator" wording, the DONE WHEN explicitly admits a
  written obstruction, and the three named results all succeed. Blocking the task on a
  non-obligation would be wrong.
- **The obstruction note claims "no derivation by the available routes", not underivability.**
  Register necessitation is sound; a genuine underivability proof needs machinery this tree does
  not have and the record does not ask for.

## Risks & Mitigations

- **Five mechanical gates fire on adding a file to a language directory, and only one of them is
  obvious.** Mitigation — treat all five as phase checklist items:
  1. `scripts/measure-refactor-partitions.py` `LANGUAGE_FILE_LAYERS` row (else `layer_of` raises;
     `check-metalogic-cycles.sh` assertion B fails). Recommendation 5.
  2. The generated inventory block in each language README
     (`<!-- BEGIN GENERATED: inventory dir=... -->`, `StarLanguage/README.md:38`,
     `OpenLanguage/README.md:50`): regenerate with
     `bash scripts/check-module-invariants.sh --emit-inventory`, verify with
     `--emit-inventory --check`. The INV check fails on a stale block.
  3. The README `Last verified` stamp (`StarLanguage/README.md:223` is 2026-09-21,
     `OpenLanguage/README.md:127` is 2026-10-14). `readme-lint.sh` check 4 is **gated** against
     `scripts/readme-date-baseline.txt` and responds to a *new* stale finding; a commit to the
     directory without bumping the stamp creates exactly one.
  4. `FormalSystem.lean` is the mk_all-generated root and C33 asserts it byte-for-byte: run
     `lake exe mk_all --lib FormalSystem` (verify-all check 9 runs `--check`).
  5. The per-directory aggregator (`FormalSystem/StarLanguage.lean`,
     `FormalSystem/OpenLanguage.lean`) needs both the `import` line and a bullet in its prose
     module list.
- **Style gates on the new declarations.** C26 forbids a non-trailing underscore in a
  `def`/`abbrev` name, so every helper must be camelCase (`deductionOfSubset`, not
  `deduction_of_subset`); C23 forbids live `lemma` (use `theorem`); C19 enforces a 90% docstring
  floor, so each declaration carries a docstring; C28 enforces a per-file warning budget.
  Mitigation — follow `MinusDeduction.lean`'s own shape, which already satisfies all four.
- **C17 dead-declaration scan will list the new names.** It is **reporting-only** (no
  `ENFORCE_C17` flag) and its occurrence corpus includes markdown, so naming each declaration in
  the language README clears the row anyway. Not a blocker; noted so it is not mistaken for one.
- **Concurrency on `FormalSystem/OpenLanguage.lean`.** Three other records touch the same
  aggregator. Mitigation — the orchestrator already serializes; within the phase, the aggregator
  edit is two lines and should be the last edit, not the first.
- **Build cost.** The two new modules sit at layer 0 of their language directories, so a change
  to either rebuilds that language's downstream semantic modules and the Conservativity trees
  above them. Mitigation — verify each phase with a scoped guarded build
  (`bash .claude/scripts/lake-build-guard.sh build --timeout 1800 -- build
  FormalSystem.StarLanguage.StarDeduction`) and reserve the unscoped build for the final phase.
- **`fc` inference in TR-transport proofs.** Measured failure mode (probe 4a). Mitigation — pin
  `(fc := fc)` on both `time_reflection` and the transported theorem inside the `have`.

## Tactic Survey Results

Tactic survey was performed against the specific goals the derivations raise. Every proof below
is a term-mode derivation-tree construction; tactics appear only in the TR-transport steps and in
the three list-membership side goals.

| Goal | Tactic | Result | Premises/Config |
|---|---|---|---|
| `Γ' ⊆ A :: Γ` membership in the `assumption` arm | `simp only [List.mem_cons]` then `Or.resolve_left` | success | exactly `MinusDeduction.lean`'s own step |
| `ψ ∈ [A, B.neg, A.imp B]` in `contraposeImp` | `simp` | success | default simp set |
| `Γ ⊆ A :: Γ` in the `rceImp` weakening step | `intro x hx; simp at hx ⊢; tauto` | success | `tauto` needed; bare `simp` leaves a disjunction |
| Star `pastNecessitation` TR transport | `simpa only [...]` | success | `StarFormula.reflect_time_all_future, reflect_time_involution` |
| Star `hDistribution` TR transport | `simpa only [...]` | success | adds `StarFormula.reflectTime` to the above; `(fc := fc)` pins required |
| Open `pastNecessitation` TR transport | `simpa only [...]` | success | `OpenFormula.allFuture, allPast, someFuture, somePast, neg, top, reflectTime, reflect_time_involution` — the derived operators must be unfolded because Open lacks `reflect_time_allFuture` |
| Open `hDistribution` TR transport | `simpa only [...]` (no `fc` pin) | **fail** | "don't know how to synthesize implicit argument `fc`", 4 cascading errors |
| Open `hDistribution` TR transport | `simpa only [...]` with `(fc := fc)` | success | same simp set, `fc` pinned on `time_reflection` and `gDistribution` |
| Star/Open `gDistribution` composition | term mode (`impTrans`, `ctxMp`) | success | no tactic needed; `allFuture` unfolds to `(someFuture _.neg).neg` by `rfl` |

`lean_hammer_premise` and `lean_state_search` were not needed: every goal was closed by the
transcribed step from the TM/TM⁻ original or by one of the three tactics above.

## Context Extension Recommendations

- **Topic**: The five-gate checklist for adding a file to a `FormalSystem/*Language/` directory.
- **Gap**: The obligation is documented in three unrelated places —
  `FormalSystem/StarLanguage.lean`'s Module Invariant section (the
  `measure-refactor-partitions.py` row), `scripts/readme-inventory.sh`'s deprecation shim (the
  generated inventory block), and `scripts/readme-lint.sh`'s header (the `Last verified` gating)
  — with nothing collecting them. A dispatch that only reads the task description will miss four
  of the five and discover them as a red gate at phase end.
- **Recommendation**: Add
  `context/project/lean4/patterns/language-directory-file-addition.md` collecting the five items,
  each with its gate script, its failure message, and the one command that clears it; then
  reference it from `context/project/lean4/patterns/plan-authoring-gate-collisions.md`, which
  already exists for exactly this class of finding.

- **Topic**: Mirror-calculus metatheory transcription.
- **Gap**: Nothing records that `MinusDeduction.lean` is a reusable template, or that the
  seven-rule mirror across TM / TM⁻ / TM⁺ / TM⋆ / L^▷ makes `deductionOfSubset`, `substContext`
  and `liftContext` transcribable arm-for-arm. This research pass rediscovered it from scratch;
  `proof_mode_instances_other_languages` and any future language will do the same.
- **Recommendation**: A short note under `context/project/lean4/patterns/` naming the five
  mirrored calculi, the three transcribable templates and their source files, and the two things
  that are *not* transcribable (schema transfer via `ofTMSubst`, which only TM⁺ has; and
  `reflect_time_*` push-through lemmas, which each language exports a different subset of).

## Appendix

### Compiled probes (all via `lean_run_code`, against the live tree)

| Probe | Contents | Result |
|---|---|---|
| 1 | Star: 5 deduction helpers, `deductionOfSubset`, `starDeductionTheorem`, `starDeductionConverse`, `ctxMp`, `thmIn`, `substContext`, `liftContext`, `generalizedModalK`, `generalizedStabK` | `{"success":true,"timed_out":false,"diagnostics":[]}` |
| 2 | Star: `impTrans`, `contraposeImp`, `contraposition`, `negContrapositiveImpNeg`, `fNegContraImpFNeg`, `gImpToGContra`, `gContraToGK`, `gDistribution` | `{"success":true,"timed_out":false,"diagnostics":[]}` |
| 3 | Star: `pastNecessitation`, `hDistributionOf` (TR transport, `gDistribution` as parameter) | `{"success":true,"timed_out":false,"diagnostics":[]}` |
| 4 | Star: `lceImp`, `rceImp`, `iffMp`, `iffMpr`, `storeTop` (`⊢⋆ ↑ⁱ⊤`), `storeIdentity` (`⊢⋆ ↑ⁱ(A→A)`) | `{"success":true,"timed_out":false,"diagnostics":[]}` |
| 4a | Open: full module, first attempt | FAIL — 4 errors, all from unresolved `fc` in `hDistribution` |
| 4b | Open: full module with `(fc := fc)` pinned — deduction theorem, converse, `substContext`, `liftContext`, `gDistribution`, `pastNecessitation`, `hDistribution`, and all six generalized K rules | `{"success":true,"timed_out":false,"diagnostics":[]}` |
| 5 | Star: everything composed in one namespace — `gDistribution`, `pastNecessitation`, `hDistribution`, `liftContext`, all four generalized K rules, plus an `.RTime` acceptance `example` | `{"success":true,"timed_out":false,"diagnostics":[]}` |

Probe 1's source is retained at
`/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/f2e93d0e-b449-4e28-8c3d-fe2e95df7777/scratchpad/star_probe1.lean`
(session scratchpad, not durable). The probes are reproducible from the Recommendations above
plus the two source templates, and the implementation phase should re-derive them in the real
files rather than copying from the scratchpad.

### Searches and lookups

- `lean_run_code` ×7 (the probes above). No rate-limited search tool was needed: every lemma name
  came from reading the two axiom files and the three existing deduction-theorem modules, so
  `lean_leansearch` / `lean_loogle` / `lean_leanfinder` / `lean_state_search` /
  `lean_hammer_premise` were not called and no rate limit was reached.
- `lean_local_search` was not called either; declaration existence was settled by direct reads of
  `StarLanguage/Axioms.lean`, `OpenLanguage/OpenAxioms.lean`, `StarLanguage/Formula.lean` and
  `OpenLanguage/Formula.lean`, which is a stronger evidence tier than an index lookup for a
  "which constructors exist" question.
- Grep sweeps: `ofTMSubst|substPlus|substStar|substOpen` across `FormalSystem/` (established that
  no Star/Open substitution transfer exists); `temporalKDistDerived` (located the BX3 route);
  `DecidableEq|deriving` in both `Formula.lean` files; `reflect_time` in both `Formula.lean`
  files (found Open's missing push-through lemmas);
  `StarLanguage|OpenLanguage` in `scripts/measure-refactor-partitions.py` and
  `scripts/module-invariants-manifest.txt`.
- Gate inventory read from `scripts/verify-all.sh` (eleven checks) and
  `scripts/check-module-invariants.sh`'s C1–C37 header.

### References

- `FormalSystem/Metalogic/Conservativity/MinusDeduction.lean` — the deduction-theorem template
- `FormalSystem/Theorems/ProofMode/PlusRules.lean` — `liftContext` and the four TM⁺ generalized K
  rules; the benchmark this record is calibrated against
- `FormalSystem/Theorems/TemporalDerived.lean:107-260` — the BX3 route to `G`-distribution
- `FormalSystem/StarLanguage/Derivation.lean` module docstring — the register-necessitation
  omission, in the calculus's own words
- `FormalSystem/StarLanguage/Axioms.lean:445-498` — the store/recall axiom block, enumerated
- `records/proof-mode.md:59-60, 355-390` — M9a's citation requirement and M9b's DONE WHEN
- `scripts/measure-refactor-partitions.py:150-215` — `LANGUAGE_FILE_LAYERS` and the
  explicit-table rule
