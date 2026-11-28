# Research Report: Task #944

**Task**: 944 - Proof mode: S5-aware box scopes
**Started**: 2026-11-27T20:14:00Z
**Completed**: 2026-11-27T20:52:00Z
**Effort**: Medium — the carrying mechanism already exists; the work is four table rows, a `keeping` clause on two modal tactics, and one structural change to `CarryRule`
**Dependencies**: `proof_mode_split_shared_test_and_guide_files` (file layout only; already landed — `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` and `docs/user-guide/proof-mode/modal.md` both exist)
**Sources/Inputs**:
- Codebase: `FormalSystem/Automation/ProofMode/{Carrying,Modal,Temporal,Meta}.lean`, `FormalSystem/Theorems/ProofMode/{Modal,PlusModal,Temporal,PlusTemporal}.lean`, `FormalSystem/Theorems/ProofMode/Congruence/{Basic,Boolean,Modal}.lean`, `FormalSystem/Theorems/{Combinators,ModalS5,ModalDerived}.lean`, `FormalSystem/{ProofSystem,PlusLanguage}/Axioms.lean`, `FormalSystem/Tactic/FormulaSyntax.lean`, `Tests/BimodalTest/Automation/ProofMode/{CarryingTest,ModalTest,AxiomAuditTest}.lean`
- Records: `records/proof-mode-architecture.md`, `records/proof-mode.md` (M1), `docs/development/stability-operator-family.md`
- lean-lsp MCP: `lean_run_code` (7 compiled probes), `lean_local_search`
- No literature source referenced; the Literature Extraction Protocol does not apply.
**Artifacts**:
- `specs/944_proof_mode_s5_aware_box_scopes/reports/01_s5-aware-box-scopes.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The carrying mechanism is already merged.** The task description calls the temporal
  contribution that fixes the carrying table's shape "not yet merged"; it is in the tree.
  `FormalSystem/Automation/ProofMode/Carrying.lean` (92 lines, public) holds `CarryRule`,
  `carryRules`, `carryRule?` and `carriedFacts` keyed by `(source, target)` with a `framed`
  flag, exactly as the description specifies, and `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean`
  pins its four temporal rows. This task is therefore "add four modal rows and one `keeping`
  clause", not "build a parallel path".
- **All six candidate rules exist and compile, measured.** TM `boxKeep`/`diamondKeep` and TM⁺
  `boxKeep`/`diamondKeep`/`stabKeep`/`dstabKeep` were written and elaborated, and all six pass a
  faithful replication of `CarryingTest.lean`'s `run_meta` row audit (6 of 6 (row, language)
  pairs). Axiom profiles are `[propext]` or `[propext, Quot.sound]` — inside
  `AxiomAuditTest.lean`'s permitted set.
- **The Perpetuity constraint needs restating, and the compliant proof is verified.**
  `FormalSystem.Theorems.Perpetuity` is **already** in the import closure of
  `FormalSystem/Theorems/ProofMode/Modal.lean` (via `Theorems/ModalS5.lean`, which imports
  `Theorems/Perpetuity.lean`), so the task cannot be satisfied by an import-list rule. The
  enforceable condition is the one M1 actually states — the new rules must *cite* nothing under
  `FormalSystem/Theorems/Perpetuity/`. A locally derived `◇A → □◇A` (from
  `Axiom.modal_5_collapse` at `¬A`, `Propositional.contraposition`, `Propositional.doubleNegation`)
  has **0** Perpetuity constants in its transitive closure; the `Perpetuity.modal5` route has **3**.
- **One structural change is forced.** `CarryRule.rule : Name × Name` cannot express a TM⁺-only
  row, and the `stab`/`dstab` rows are TM⁺-only (TM's `Formula` has no `stab`). The field must
  become `Option Name × Name` (or gain a language field), `carryRule?` must skip a row absent in
  the current language *before* probing its source operator, and `CarryingTest.lean`'s row audit
  must stop iterating both languages unconditionally.
- **Recommended approach**: state 4 and 5 once as a `NecessityS5`-style structure over the
  congruence `Kit`, instantiate at TM `□`, TM⁺ `□` and TM⁺ `⊡`, derive four generic contextual
  wrappers, and name the six table entries from them. This whole route was compiled end to end.

## Context & Scope

Researched: how to extend `lmodal_intro necessity` (and, by the existing temporal precedent,
`lmodal_cases`) so a `□` scope can carry a `□A` fact into the body as `□A` and a `◇A` fact as
`◇A`, with the TM⁺ `⊡`/`⟐` mirror, while the default stripping behaviour of `using [...]` is
unchanged.

Constraints taken as binding:

- The revised family layout (dispatch + `records/proof-mode-architecture.md`): `⊡` and `⟐` are
  Modal-family members, there is no Stability module, rules are stated once over a necessity
  operator given as a parameter and instantiated per operator, each rule appears in both
  polarities, and in each Modal module the `□`-only rules come first with the `⊡` rules in a
  section of their own.
- One carrying mechanism shared by every scope (`carryRules`), with the modal rows folded into
  the same table rather than a parallel path.
- Zero-debt: no `sorry`, no new axiom, no vacuous definition.
- `records/proof-mode.md` M1: the acceptance scripts for the perpetuity principles must cite
  nothing under `FormalSystem/Theorems/Perpetuity/`, so the rules they rest on must not either.
- File layout: `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean`,
  `docs/user-guide/proof-mode/modal.md`, shared files touched only for an import or inventory line.

Evidence tier: lean-lsp was reachable throughout; every claim below marked "measured" comes from
a `lean_run_code` elaboration, not from reading. `lean_local_search` reported `index: warming`
on its one call, so no negative existence claim rests on it — the absences asserted below
(`Formula.stab`, `operatorSymbol` rows, `keeping` on `lmodal_intro`) were established by grep
over source text plus a compiled probe.

## Findings

### Codebase Patterns

**The carrying table, as merged.** `FormalSystem/Automation/ProofMode/Carrying.lean`:

```lean
structure CarryRule where
  source : Name          -- operator heading the carried fact
  target : Name          -- universal operator of the scope entered
  rule   : Name × Name   -- the TM and TM⁺ rules, Γ ⊢ source P  →  Γ ⊢ target (source P)
  framed : Bool          -- takes a leading `FrameClass.ZTime ≤ fc` certificate
```

`carryRules` currently holds four rows: `(allFuture, allFuture)`, `(allFuture, next, framed)`,
`(allPast, allPast)`, `(allPast, prev, framed)`. `carryRule?` selects by target then by whether
the fact's formula matches the row's source operator; `carriedFacts` elaborates the `keeping`
terms, applies the row's rule, and raises one of three diagnostics on failure.

**The `keeping` wiring to copy.** `FormalSystem/Automation/ProofMode/Temporal.lean`'s
`introduceKeeping` is the exact shape the modal path needs:

```lean
let selected ← scopedGuarantees judgment scope.operator terms
let kept     ← carriedFacts judgment scope.operator keptTerms
introduceScopeFromProofs scope.operator (← scope.rule judgment.language) #[]
  (selected ++ kept) names
```

`introduceScopeFromProofs` already lives in `Automation/ProofMode/Modal.lean` and is
operator-generic, so `lmodal_intro` needs no new scope plumbing — only the `keeping` syntax, the
`carriedFacts` call, and the `selected ++ kept` name ordering. `eventualityCases` is the
corresponding shape for `lmodal_cases`.

**Scope/operator names already registered.** `Scope.operator` gives `box` for `.necessity` and
`stab` for `.settled`; `introducePossibility`/`possibilityCases` use `diamond` and `dstab`. So
the four rows key as `(box, box)`, `(diamond, box)`, `(stab, stab)`, `(dstab, stab)` with no new
operator names.

**Axiom inventory.** TM (`FormalSystem/ProofSystem/Axioms.lean`) has `modal_t`,
`modal_5_collapse` (`◇□φ → □φ`) and `modal_k_dist` as primitives, with 4 and B derived
(`DerivedAxioms.modal4`, `modalB`). TM⁺ (`FormalSystem/PlusLanguage/Axioms.lean`) has `modal_4`
and `modal_b` as primitive constructors besides those, and for stability `stab_k`, `stab_t`,
`stab_4` (`⊡φ → ⊡⊡φ`) and `stab_5` (`⟐φ → ⊡⟐φ`, stated through `dstab`). `stab_5` is the
carrying rule for `⟐` *verbatim* — no derivation needed.

**The shared statement, as it stands.** `NecessityRules` in
`FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` carries only the congruence slice of the
K core (`operator`, `distribution`, `mono`) over a `Kit L P` whose `P` is the closed-derivation
predicate (`DerivationTree fc []` / `PlusDerivationTree fc []`). It has the three instances the
architecture record names (`tmBox`, `plusBox`, `plusStability`) but no `dual`, `t`, `four` or
`five` members. The architecture record's "the further laws extend it" is therefore a
not-yet-built extension, which this task is the first client of.

**The negative-test fixture already anticipates this task.** `CarryingTest.lean`'s closing
comment records that `Carrying.lean`'s "no carrying rule enters the {target} scope" arm "guards a
future caller passing, say, `box` -- `lmodal_intro` has no `keeping` clause today, so no such
call site exists." Once the modal rows land, every modal target has rows, so that arm stays
unreachable and the comment needs amending rather than a new pinned fixture.

### External Resources

No Mathlib or external search was needed: every rule resolves inside the project's own axiom
base and `FormalSystem/Theorems/` derived layer. No `lean_leansearch`/`lean_loogle`/
`lean_leanfinder` call was made, so no rate limit was reached and no search failed.

Internal references consulted: `records/proof-mode-architecture.md` (Operator families, the
Modal-family paragraph on the shared statement, the "Where the work sits" row for this record),
`records/proof-mode.md` M1, `docs/development/stability-operator-family.md`.

### Recommendations

1. **State 4 and 5 once over a necessity operator and its dual, as an extension of the
   congruence-`Kit` shared statement, and instantiate at TM `□`, TM⁺ `□` and TM⁺ `⊡`.**
   The measured shape is a structure with fields `operator`, `dual`, `four : ∀ A, P (imp (operator A) (operator (operator A)))`
   and `five : ∀ A, P (imp (dual A) (operator (dual A)))`, three instances, four generic
   contextual wrappers (`{tm,plus}{Universal,Existential}Keep`), and six named table entries
   derived from them.
   [VERIFIED: PASS -- the whole route elaborated in one `lean_run_code` probe importing
   `FormalSystem.Theorems.ProofMode.Congruence` and `...ProofMode.PlusModal`: structure, the
   three instances, four wrappers, six named entries, all errors clear; `#print axioms` on the
   six entries reported `[propext]` (TM) and `[propext, Quot.sound]` (TM⁺), inside
   `AxiomAuditTest.lean`'s permitted set]

2. **Derive `◇A → □◇A` locally from `Axiom.modal_5_collapse` at `¬A`, and do not route it
   through `Perpetuity.modal5`.** The body is
   `impTrans (Propositional.contraposition (DerivationTree.axiom [] _ (Axiom.modal_5_collapse A.neg) (FrameClass.base_le fc))) (Propositional.doubleNegation A.diamond.box)`,
   mirroring `Combinators.modalB`'s own M5 step (whose private `contraBase`/`dneBase` are not
   reusable from another file, hence the public `Propositional` pair).
   [VERIFIED: PASS -- compiled; a transitive-constant scan over the declaration's closure
   reported "closure 229 constants, Perpetuity hits = 0" for the local derivation and
   "closure 255 constants, Perpetuity hits = 3
   [Perpetuity.modal5, Perpetuity.diamond4, Perpetuity.contraposition]" for the
   `Perpetuity.modal5` route. This is the gate M1's "citing nothing under
   FormalSystem/Theorems/Perpetuity/" names, run against both candidates]

3. **Change `CarryRule.rule` to `Option Name × Name` and make `carryRule?` language-aware before
   it probes the source operator.** The `stab`/`dstab` rows have no TM counterpart, and a
   language-blind `carryRule?` reaching a `stab` row under TM throws an operator-availability
   error from `FormulaSyntax.operatorProbe` rather than the language diagnostic the user needs.
   [VERIFIED: FAIL for the unchanged shape -- a compiled `run_meta` probe called
   `operatorArgs? Language.tm.formulaType `stab 1 ...` and it threw
   "operator stab is not available at Formula" (it does not return `none`); the same probe
   confirmed `diamond` and `box` at `Formula` on a non-modal formula correctly return
   `isSome = false`. Revised to: land the `Option Name × Name` field, have `carryRule?` skip a
   row whose slot for `judgment.language` is absent *before* calling `operatorArgs?`, and amend
   `CarryingTest.lean`'s `run_meta` audit to iterate only the languages a row supplies]

4. **Land the six rules as the four table rows, with the TM⁺-only rows carrying no TM slot.**
   Rows: `(box, box)` → `boxKeep`, `(diamond, box)` → `diamondKeep`, both in TM and TM⁺;
   `(stab, stab)` → `stabKeep` and `(dstab, stab)` → `dstabKeep`, TM⁺ only; all four
   `framed := false` (none of the four rules takes a frame certificate — 4 and 5 hold at every
   frame class, `FrameClass.base_le fc` sufficing).
   [VERIFIED: PASS -- all six rules compiled, and a faithful replication of `CarryingTest.lean`'s
   `run_meta` row audit (not-a-derivation-rule / fact-is-last / wrong-language / wrong-source /
   wrong-target / fact-is-kept / wrong-frame-flag) reported "row audit passed for 6 (row,
   language) pairs". That audit is the existing compiled gate deciding whether an inventory row
   is accepted]

5. **Give `keeping` to both `lmodal_intro necessity`/`settled` and `lmodal_cases`, following
   `Temporal.lean`'s `introduceKeeping` and `eventualityCases` verbatim.** Name order stays
   "event (cases only), then `using` guarantees in order, then `keeping` facts in order", as the
   temporal family's guide and its pinned "(using, then keeping)" diagnostic already fix. Keep
   `using`-stripping as the default so existing `ModalTest.lean` fixtures pass unchanged.
   [No compiled gate applicable -- this is an elaborator-shape recommendation; the acceptance
   gate for it is the new fixtures themselves, which do not yet exist]

6. **Add `diamond => "◇"` and `dstab => "⟐"` to `Meta.lean`'s `operatorSymbol`.** Without them
   `carriedFacts`' rejection message reads "carries only box, diamond-scoped facts into the □
   scope" — `operatorSymbol` falls through to `operator.toString` for both. This is the one-line
   shared-file touch the file-layout rule permits.
   [VERIFIED: PASS -- read directly from `FormalSystem/Automation/ProofMode/Meta.lean:79-86`:
   the table has rows for `allFuture`, `allPast`, `box`, `stab`, `next`, `prev` and a
   catch-all `| operator => operator.toString`; `diamond` and `dstab` are absent]

7. **Do not add `(box, stab)` or `(diamond, stab)` rows in this task.** Both are derivable —
   `□A ⊢ ⊡□A` by `modal_4` then `box_stab`, and `◇A ⊢ ⊡◇A` by 5 then `box_stab` — but the
   task's DONE WHEN names only a `□` body, and the `□`→`⊡` inclusion is filed in the
   architecture record as its own pure Modal rule rather than a carrying row. Record them as
   available for `proof_mode_cross_modal_scopes_mf_tf` or a later record.
   [VERIFIED: PASS -- both compiled as `boxIntoStab` and `diamondIntoStab`, with
   `#print axioms` reporting `[propext]` and `[propext, Quot.sound]`; the recommendation is to
   defer them, and the measurement establishes that deferring costs no derivability]

## Decisions

- **The Perpetuity prohibition is read as a citation constraint, not an import constraint.**
  Measured: `FormalSystem.Theorems.Perpetuity.modal5` resolves from a file importing only
  `FormalSystem.Theorems.ProofMode.Modal`, because `Theorems/ModalS5.lean` (which that module
  imports) imports `Theorems/Perpetuity.lean`. An import-list rule is therefore unsatisfiable
  without re-cutting `ModalS5`'s imports, which is out of scope here. `records/proof-mode.md`
  M1's own wording — "citing nothing under `FormalSystem/Theorems/Perpetuity/`" — is the
  constraint that can be met and checked, and the transitive-constant scan in Recommendation 2
  is how to check it.
- **`ModalDerived.axiom5NegativeIntrospection` is rejected as the source of 5**, even though it
  states exactly `¬□φ → □¬□φ` (which at `φ := A.neg` is `◇A → □◇A` by `rfl`) and its own closure
  is Perpetuity-free (measured). Using it would add `FormalSystem.Theorems.ModalDerived` to
  `Theorems/ProofMode/Modal.lean`'s imports, where it is currently absent (measured: the
  constant is unknown from that import). The three-line local derivation adds no import.
- **4 for TM uses `DerivedAxioms.modal4`, as the task description directs**, not a fresh
  derivation; for TM⁺ it uses the primitive `PlusAxiom.modal_4`. Both measured.
- **`framed := false` on all four rows.** 4 and 5 are frame-class-generic; the only framed rows
  in the table are the two `next`/`prev` temporal ones.
- **`lmodal_cases` is included in scope** on the strength of the temporal precedent (both
  `ltemporal_intro` and `ltemporal_cases`/`ladvance` take `keeping`) and the architecture
  record's both-polarities rule, even though the task's DONE WHEN names only a `□` body.

## Risks & Mitigations

- **Risk**: `CarryingTest.lean`'s `#guard carryRules.map ... == #[...]` row pin and its
  `run_meta` audit both break the moment a modal row lands.
  **Mitigation**: treat both as required edits in the same phase as the rows, not as fallout.
  The `#guard` list is an inventory line, which the file-layout rule explicitly permits touching
  in a shared file. The audit needs the `Option` change from Recommendation 3.
- **Risk**: `AxiomAuditTest.lean` pins one representative script per tactic family with
  `#guard_msgs`-fixed `#print axioms` rows, and its module docstring warns that widening a
  `[propext]`-only row deletes evidence. A new `keeping` path in a modal fixture could move a row.
  **Mitigation**: measured profiles for all six rules are `[propext]` (TM) or
  `[propext, Quot.sound]` (TM⁺), matching the documented TM/TM⁺ asymmetry; if a mirror row does
  move, add a new named mirror `def` for the `keeping` script rather than widening an existing row.
- **Risk**: `lmodal_intro settled keeping [h]` in TM reports "operator stab is not available at
  Formula" (measured) instead of "settledness requires the TM⁺ language".
  **Mitigation**: Recommendation 3's language-aware `carryRule?`; belt-and-braces, call
  `scope.rule judgment.language` before `carriedFacts` in the modal introduction path, so the
  language check fires first either way.
- **Risk**: the shared-statement route (Recommendation 1) is a new structure in
  `Congruence/Modal.lean`, a file whose present content is the congruence kit for logical
  rewriting; adding S5 laws there mixes two clients.
  **Mitigation**: the architecture record already designates `NecessityRules` in that file as the
  K core and says "the further laws extend it", so the siting is the record's own. If the planner
  prefers to keep `Congruence/` for rewriting alone, the fallback is the six concrete per-language
  rules with no shared structure — also compiled and measured — at the cost of the
  state-once-per-operator requirement; in that case the shared extraction belongs to
  `proof_mode_abstract_frontend_interface`.
- **Risk**: `◇A` is a defined operator (`A.neg.box.neg`), so `operatorArgs?` matches it by
  unification rather than head constant.
  **Mitigation**: measured — `operatorArgs?` for `diamond` returns `isSome = false` on a
  non-diamond formula and does not cross-match `box`, so row selection is order-insensitive
  between `(box, box)` and `(diamond, box)`.

## Tactic Survey Results

Not applicable in the usual sense: every goal here is a derivation-tree construction in the
project's own object calculus, closed by applying named constructors and proved rules, not by
Lean-level proof search. No `simp`/`omega`/`aesop`/`decide` attempt was made or would be
meaningful — the project's own rule forbids anything semantic standing in for a derivation, and
all six candidate rules were discharged by explicit term construction. The compiled probes
recorded above take the place of a tactic survey.

| Goal | Tactic | Result | Premises/Config |
|------|--------|--------|-----------------|
| `Γ ⊢ □A → Γ ⊢ □□A` (TM) | explicit term | success | `ctxMp (thmIn (DerivedAxioms.modal4 A)) h` |
| `Γ ⊢ ◇A → Γ ⊢ □◇A` (TM) | explicit term | success | `ctxMp (thmIn (diamond5Thm A)) h`, `diamond5Thm` from `Axiom.modal_5_collapse`, `contraposition`, `doubleNegation` |
| `Γ ⊢ □A → Γ ⊢ □□A` (TM⁺) | explicit term | success | `.axiom _ _ (.modal_4 A) (FrameClass.base_le fc)` |
| `Γ ⊢ ◇A → Γ ⊢ □◇A` (TM⁺) | explicit term | success | `.ofTMSubst` transfer of the TM schema |
| `Γ ⊢ ⊡A → Γ ⊢ ⊡⊡A` (TM⁺) | explicit term | success | `.axiom _ _ (.stab_4 A) (FrameClass.base_le fc)` |
| `Γ ⊢ ⟐A → Γ ⊢ ⊡⟐A` (TM⁺) | explicit term | success | `.axiom _ _ (.stab_5 A) (FrameClass.base_le fc)` — the axiom verbatim |

## Context Extension Recommendations

- **Topic**: "the carrying table is the one mechanism for scope-entry persistence"
  **Gap**: `.claude/context/project/lean4/` has no note on this repository's proof-mode carrying
  table, so each successive scope record (this one, `proof_mode_cross_modal_scopes_mf_tf`,
  `proof_mode_always_sometimes_scopes`) must rediscover that `Carrying.lean` exists, that
  `carryRule?` is keyed by `(source, target)`, and that `CarryingTest.lean`'s `run_meta` audit is
  the acceptance gate for a new row.
  **Recommendation**: the durable home is the repository's own
  `FormalSystem/Automation/ProofMode/README.md`, which already carries a `Carrying.lean` row —
  extend that row's prose with the row-audit gate and the `Option`-slot convention once
  Recommendation 3 lands, rather than adding a `.claude/context/` file.
- **Topic**: transitive-constant scanning as a citation gate
  **Gap**: `context/project/lean4/patterns/dependency-tracing.md` covers tracing declaration
  dependencies and why `#print axioms` cannot answer it, but carries no copyable `run_meta`
  recipe for "assert that no constant in this declaration's closure lies under namespace N" —
  which is exactly what M1's Perpetuity condition needs, here and for
  `proof_mode_reprove_perpetuity`.
  **Recommendation**: add the recipe used in this report (a `NameSet`-seen fold over
  `ConstantInfo.type.getUsedConstants ++ value?.getUsedConstants`, with a namespace-prefix hit
  list) to that pattern file.

## Appendix

### Compiled probes run (all via `lean_run_code`)

1. Import-closure probe — `#check @FormalSystem.Theorems.Perpetuity.modal5` from
   `FormalSystem.Theorems.ProofMode.Modal`: **resolves**
   (`{fc} → (φ) → ⊢[fc] φ.diamond.imp φ.diamond.box`). `ModalDerived.axiom5NegativeIntrospection`
   from the same import: **unknown**.
2. Import-closure probe — `Perpetuity.modal5` from `FormalSystem.Theorems.ModalDerived`:
   **unknown** (so `ModalDerived` is Perpetuity-free).
3. TM rule probe — `boxKeep` via `DerivedAxioms.modal4` and `diamondKeep_viaPerpetuity`: both
   compile.
4. Six-rule probe — TM `diamond5Thm`/`boxKeep`/`diamondKeep` and TM⁺
   `boxKeep`/`diamondKeep`/`stabKeep`/`dstabKeep`: all compile; `#print axioms` →
   `[propext]` ×4, `[propext, Quot.sound]` for TM⁺ `diamondKeep`.
5. Row-audit replication — `CarryingTest.lean`'s `run_meta` body run over the four candidate rows
   with an `Option` TM slot: "row audit passed for 6 (row, language) pairs".
6. Operator-availability probe — `operatorArgs? Language.tm.formulaType `stab 1 □⊥` **throws**
   "operator stab is not available at Formula"; `diamond` and `box` at `Formula` on `⊥` return
   `isSome = false`.
7. Citation-closure scan — transitive `getUsedConstants` fold: `diamond5Thm` 229 constants /
   0 Perpetuity hits; local `diamondKeep` 244 / 0; `diamondKeepPerp` 255 / 3
   (`Perpetuity.modal5`, `Perpetuity.diamond4`, `Perpetuity.contraposition`).
8. Deferred-row probe — `boxIntoStab` (`□A ⊢ ⊡□A`) and `diamondIntoStab` (`◇A ⊢ ⊡◇A`): compile,
   `[propext]` and `[propext, Quot.sound]`.
9. Shared-statement probe — `NecessityS5` structure, instances `tmBoxS5`/`plusBoxS5`/`plusStabS5`,
   wrappers `{tm,plus}{Universal,Existential}Keep`, entries
   `tmBoxKeep`/`tmDiamondKeep`/`plusBoxKeep`/`plusDiamondKeep`/`plusStabKeep`/`plusDstabKeep`:
   all compile; `[propext]` ×2 and `[propext, Quot.sound]` ×4.

No search-tool query was issued (no Mathlib lemma was needed), so the fallback table in
`patterns/mcp-fallback-table.md` was never exercised and no rate limit was hit. No blocked tool
(`lean_diagnostic_messages`, `lean_file_outline`) was called.

### Files the implementation will touch

| Path | Change |
|---|---|
| `FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` | the shared 4/5 statement and its three instances (Recommendation 1) |
| `FormalSystem/Theorems/ProofMode/Modal.lean` | TM `boxKeep`, `diamondKeep`, the local 5 schema; `□`-only section first |
| `FormalSystem/Theorems/ProofMode/PlusModal.lean` | TM⁺ `boxKeep`, `diamondKeep`, then a `⊡`/`⟐` section with `stabKeep`, `dstabKeep` |
| `FormalSystem/Automation/ProofMode/Carrying.lean` | `rule : Option Name × Name`, language-aware `carryRule?`, four new rows, docstring table |
| `FormalSystem/Automation/ProofMode/Modal.lean` | `keeping` on `lmodal_intro` and `lmodal_cases` |
| `FormalSystem/Automation/ProofMode/Meta.lean` | `operatorSymbol` rows for `diamond`, `dstab` (one line each) |
| `Tests/BimodalTest/Automation/ProofMode/ModalTest.lean` | carrying fixtures (a `□` fact and a `◇` fact used intact in a `□` body; the TM⁺ `⊡`/`⟐` mirror) and `#guard_msgs` negative tests for the current-fact rejection |
| `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` | the `#guard` row inventory, the `run_meta` audit's language loop, and the closing comment about the unreachable `box` target |
| `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` | a mirror `def` for the modal `keeping` script, only if an existing row would otherwise move |
| `docs/user-guide/proof-mode/modal.md` | a `keeping` section mirroring `temporal.md`'s, and the command-table rows |
| `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Theorems/ProofMode/README.md` | the `Modal.lean` / `PlusModal.lean` / `Carrying.lean` inventory lines |

No change is needed to `Tests/BimodalTest/Automation/ProofModeTest.lean` (no new test file) or to
`docs/user-guide/derivation-proof-mode.md` (no new guide page).
