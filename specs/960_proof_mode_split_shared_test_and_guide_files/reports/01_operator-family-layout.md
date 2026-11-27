# Research Report: Task #960

**Task**: 960 - Proof mode: establish the operator-family layout
**Started**: 2026-11-27T17:45:00Z
**Completed**: 2026-11-27T18:40:00Z
**Effort**: large (6 work items; ~45 Lean modules, 10 test files, 8 guide pages, 2 READMEs, 3 gate baselines, 22 open record scopes)
**Dependencies**: None (the stated blocker, the temporal contribution, is merged -- see Findings)
**Sources/Inputs**:
- `records/proof-mode-architecture.md` (binding layout authority), `records/proof-mode.md`, `records/theorem-library.md`, `records/milestones.md`
- Codebase: `FormalSystem/Theorems/ProofMode/`, `FormalSystem/Automation/ProofMode/`, `Tests/BimodalTest/Automation/ProofMode*.lean`, `docs/user-guide/`
- Gate scripts: `scripts/check-module-invariants.sh`, `scripts/readme-lint.sh`, `scripts/c16-roots-baseline.txt`, `scripts/header-attribution-baseline.txt`, `scripts/verify-all.sh`
- `specs/state.json` (`file_scope` of every open `proof_mode_*` record)
- `git log`/`git branch` measurement of the merge status of `feat/proof-mode-temporal`
- Measured gate runs: `check-module-invariants.sh --emit-inventory --check`, `readme-lint.sh FormalSystem`
**Artifacts**:
- This report: `specs/960_proof_mode_split_shared_test_and_guide_files/reports/01_operator-family-layout.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The stated blocker is gone.** The temporal contribution merged as PR #8 (`72a375eea Merge
  pull request #8 from tannerduve/feat/proof-mode-temporal`), no local or remote
  `feat/proof-mode-temporal` branch survives, and the record's hold is already lifted
  (`roadmap_annotation: "hold lifted"`, `status: researching`). Implementation is admissible.
- **About half the layout already exists; the residue is the shared files plus a rename sweep.**
  Per-family modules, tests and guide pages for the merged rewriting and temporal contributions
  are already in place (`Automation/ProofMode/{Modal,Temporal,TemporalBoolean,TemporalZTime,ModalBoolean}.lean`,
  8 per-family test files, 7 per-family guide pages). What remains: the four pre-split rule
  modules and their `Plus` mirrors, two pre-split tactic modules, the 35-example
  `ProofModeTest.lean`, the flat guide-page layout, the guide index, and both READMEs.
- **The record's bolded purity test and its family-content tables conflict, and the record
  itself settles the conflict.** `records/proof-mode-architecture.md` states "A pure family
  module contains no implication in any statement", yet its Modal row names "`◇` introduction
  and consequence" as Modal content and `diamondConsequence`'s statement is
  `Γ ⊢ (A.imp B).box → Γ ⊢ A.diamond → Γ ⊢ B.diamond`. The reconciling reading, which every
  family row and the merged precedent both satisfy: **a judgment-level rule is pure even when a
  premise's scoped formula names an implication; a closed theorem schema whose conclusion is an
  object-language implication is not.** This single reading drives the whole classification
  table below and must be fixed in the plan before any file is moved.
- **Three path-keyed gate baselines and one generated file break on the rename sweep** and are
  not self-healing: `scripts/c16-roots-baseline.txt` (2 rows keyed on
  `BimodalTest.Automation.ProofMode{,Temporal}Test`), `scripts/header-attribution-baseline.txt`
  (a waiver row on `FormalSystem/Automation/ProofMode/Discrete.lean`), the repository-root
  `FormalSystem.lean` (C33, byte-for-byte `lake exe mk_all --lib FormalSystem`), and the two
  READMEs' generated inventory blocks (descriptions are keyed on filename, so a rename silently
  drops each hand-written description and substitutes `<!-- TODO: add description -->`).
- **Item 6 finds real contradictions, not just stale paths.** Records 945 and 946 declare
  `ModalTemporal.lean` / `PlusModalTemporal.lean` / `ModalTemporalTest.lean` /
  `modal-temporal.md` -- five paths the architecture record explicitly forbids ("rejected
  because the module would hold a handful of rules ... no library fragment corresponds to it").
- **Recommended shape**: one plan, five phases, in dependency order -- rule classification and
  move; tactic rename; test split; guide move and index rewrite; READMEs, gate baselines and
  record scopes. Do not interleave; each of the first four invalidates a different gate.

## Context & Scope

Researched: what the operator-family layout requires, module by module, against the tree as it
actually stands after the temporal contribution merged, and what mechanically breaks when the
rename sweep lands.

Binding authority, in order: `records/proof-mode-architecture.md` (explicitly binding over the
task description "wherever they differ"), then the task description's six numbered work items.
The task description is internally contradictory on one point -- its first sentence says "NO
ModalTemporal MODULE OR CLASS" and a later sentence lists "ModalTemporal" among the
interactions. The record resolves it: its Interactions table has exactly three rows
(`ModalBoolean`, `TemporalBoolean`, `ModalTemporalBoolean`) and its text rejects a
`ModalTemporal` module by name. **There is no `ModalTemporal` module.**

Out of scope for this record (declared by other open records, confirmed against their
`file_scope`): the views tier (969, 1002), `Boolean.lean` tactic additions (963), leaf closing
(955, 966), display (964), dense/RTime rules (951), the purity gate itself (1003).

Concurrency: sibling task 986 is dispatched this same cycle with `file_scope`
`FormalSystem/Tactic/FormulaViews.lean` and `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`.
**The second path is one this record moves.** That is a direct territory overlap on a single
file and is called out under Risks.

## Findings

### Codebase Patterns

**Merge status of the stated blocker.** `git log --oneline --all --grep='proof-mode-temporal'`
yields `72a375eea Merge pull request #8 from tannerduve/feat/proof-mode-temporal`; `git branch -a`
shows no `*proof*` branch, local or remote. The record's own status already reflects this
(`roadmap_annotation: "hold lifted"`).

**What the merged contributions already landed.** `FormalSystem/Automation/ProofMode/` already
carries `Modal.lean`, `Temporal.lean`, `TemporalBoolean.lean`, `TemporalZTime.lean`,
`ModalBoolean.lean`; `FormalSystem/Theorems/ProofMode/` carries `ModalBoolean.lean`,
`ModalTemporalBoolean.lean`, `Congruence/{Basic,Boolean,Modal,Temporal}.lean` and
`TemporalComposition/{Temporal,TemporalBoolean,TemporalZTime}.lean`; `Tests/BimodalTest/Automation/`
carries 8 per-family test files; `docs/user-guide/` carries 7 per-family pages.

**The classification rule, derived from the record and confirmed against the merged precedent.**
The record states purity twice and the two statements disagree:

| Record text | Verdict on `diamondConsequence` |
|---|---|
| "A pure family module contains no implication in any statement" (bold) | not pure -> `ModalBoolean` |
| Modal family row: "the K core, which is scope introduction ... with `◇` introduction and consequence" | pure -> `Modal` |

`diamondConsequence`'s statement
(`FormalSystem/Theorems/ProofMode/Possibility.lean:23`) is
`(hMap : Γ ⊢[fc] (A.imp B).box) (hA : Γ ⊢[fc] A.diamond) : Γ ⊢[fc] B.diamond` -- it names
`.imp`. The family row is the more specific instruction and the record elsewhere supplies the
reading that reconciles them: "A pure rule is stated at the level of judgments, so it needs no
connective from another family: scope introduction takes a context of `□`-facts to a
`□`-conclusion and mentions no implication, where the axiom K mentions both." The operative
test is therefore:

> **A rule is pure-family iff its premises and conclusion are derivability judgments and its
> conclusion's formula names no other family's connective. An object-language implication
> appearing inside a premise's scoped formula does not break purity. A closed theorem schema
> whose conclusion is an object-language implication is an interaction rule.**

Checked against the record's own family rows and the merged tree: it gets `diamondConsequence`
(Modal), `untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent` ("guard and event monotonicity",
Temporal), `futureBind`/`pastBind` ("bind", Temporal), `gDistribution` ("distribution of `G` and
`H`", TemporalBoolean) and `leadsToConsequence`/`leadsToTrans` ("leads-to consequence,
transitivity", TemporalBoolean) all right. It identifies exactly one misfiling the merged
contribution left: `gWeaken`
(`FormalSystem/Theorems/ProofMode/TemporalComposition/Temporal.lean:50`), a closed schema
`⊢[fc] φ.allFuture.imp (ψ.imp φ).allFuture` sitting in a Temporal module.

**Rule classification (work item 1), per declaration.** Every declaration currently in the four
pre-split TM modules plus the two misfiled ones, with its target module:

| Source | Declarations | Target |
|---|---|---|
| `Basic.lean` | `context_refl`, `context_nil`, `context_cons`, `context_weaken_head`, `substContext`, `nilContextProofs`, `consContextProofs`, `cut`, `andFst`, `andSnd`, `orCases` | `Boolean.lean` |
| `Basic.lean` | `diamondIntro` (`Γ ⊢ A → Γ ⊢ A.diamond`; names `◇` only) | `Modal.lean` |
| `Possibility.lean` | `diamondConsequence` | `Modal.lean` |
| `Temporal.lean` | `futureConsequence`, `pastConsequence`, `futureBind`, `pastBind`, `untilGuard`, `untilEvent`, `sinceGuard`, `sinceEvent` | `Temporal.lean` |
| `Temporal.lean` | `futureCollapse`, `pastCollapse`, `futureConjunction`, `pastConjunction`, `futureBindRule`, `pastBindRule` (closed schemas, conclusion names `.imp`), `futureAnd`, `pastAnd` (conclusion names `.and`), `progressTrans`, `pastProgressTrans` | `TemporalBoolean.lean` |
| `Temporal.lean` | `futureBackwardInduction`, `pastBackwardInduction` (carry `hFrame : FrameClass.ZTime ≤ fc`), `nextConsequence`, `prevConsequence` | `TemporalZTime.lean` |
| `Discrete.lean` | `nextK`, `prevK`, `nextNecessitation`, `prevNecessitation`, `generalizedNextK`, `generalizedPrevK`, `prevNext`, `forwardInvariantRule`, `forwardInvariant`, `pastInvariantRule`, `pastInvariant` | `TemporalZTime.lean` |
| `ModalBoolean.lean` (TM half) | `doubleNegationIff`, `conjunctionSelfIff` (name `¬`, `∧`, `↔` and NO modal operator) | `Boolean.lean` -- misfiled today |
| `TemporalComposition/Temporal.lean` | `gWeaken` (closed, conclusion names `.imp`) | `TemporalBoolean.lean` -- misfiled today |
| `ScopeConversions.lean` | `boxIteration`, `futureIteration`, `pastIteration`, `boxToStability` | `ModalTemporalBoolean.lean` (record: "scope conversions in `ModalTemporalBoolean`") |

The `Plus` mirrors follow the same classification with their `Plus` prefix:
`PlusModal.lean` keeps its four declarations; `PlusTemporal.lean` splits into
`PlusTemporal.lean` + `PlusTemporalBoolean.lean` + `PlusTemporalZTime.lean` on the rows above;
`PlusDiscrete.lean` becomes part of `PlusTemporalZTime.lean`; `PlusRules.lean` stays as the TM⁺
base, unsplit, per the task description's explicit carve-out.

**`TemporalComposition/` and `Congruence/` are not symmetric.** The architecture record names
`FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` as the home of `NecessityRules`
(verified: `Congruence/Modal.lean` declares `NecessityRules`, `Step.necessity`, `tmBox`,
`plusBox`, `plusStability`), so `Congruence/` is a named, surviving subdirectory. The record
mentions `TemporalComposition` **zero times**; its three files are already named for families
(`Temporal`, `TemporalBoolean`, `TemporalZTime`) but nested under a non-family parent, and each
holds both languages in one file. Flattening them into the sibling family modules is a
mechanical merge -- all three use exactly the two namespaces the flat modules use
(`FormalSystem.Theorems.ProofMode`, `FormalSystem.PlusLanguage.ProofMode`) with no name
collisions against the flat files -- plus a TM/TM⁺ split into `Plus`-prefixed files. Open
records 950 and 951 independently confirm the `Plus`-prefixed-file convention by declaring
`PlusTemporalZTime.lean`, `PlusTemporalDense.lean` and `PlusTemporalRTime.lean` in their
`file_scope`.

**Tactic classification (work item 2).** `Automation/ProofMode/Basic.lean` (`lstart`, `lintro`,
`lexact`, `lapply`, `lhave`, `lsplit`, `lcases`, `lleft`, `lright`) -> `Boolean.lean`.
`Automation/ProofMode/Discrete.lean` (`lstep`, `linvariant`, `linduction`) is **not a rename**:
`TemporalZTime.lean` already exists, holding the temporal contribution's
`luntil`/`lsince expand`/`contract`, and `Discrete.lean` imports it. The move is a merge of
`Discrete.lean`'s 129 lines into `TemporalZTime.lean`, after which `Discrete.lean` is deleted.
`Meta.lean`, `Carrying.lean`, `Rewriting.lean`, `RuleRegistry.lean` and `Simplification.lean`
are infrastructure, not family modules, and keep their names -- the record names
`FormalSystem/Automation/ProofMode/Carrying.lean` explicitly, and the task description says
`Meta.lean` is unchanged.

**Test split (work item 3).** `ProofModeTest.lean` holds 35 `example`s and 3 `#guard_msgs`
negative tests. Its `/-! ## Negative tests: the added diagnostics in `Modal.lean`, `Meta.lean`
and `Discrete.lean` -/` comment (line 242) names a module this record deletes and must be
updated to `TemporalZTime.lean`. The 9 existing per-family test files move from
`Tests/BimodalTest/Automation/ProofMode<Family>Test.lean` to
`Tests/BimodalTest/Automation/ProofMode/<Family>Test.lean`. `ProofModeAxioms.lean` should become
`ProofMode/AxiomAuditTest.lean` -- that is the path completed record 961 declared in its own
`file_scope`, which is durable evidence of the intended name.
`readme-lint.sh` is invoked only on `FormalSystem BimodalTools BimodalLib`
(`scripts/verify-all.sh:104`), so the new `Tests/BimodalTest/Automation/ProofMode/` directory is
**not** required to carry a README by that gate.

**Guide move (work item 4).** The 7 pages are flat (`docs/user-guide/proof-mode-*.md`) and must
move to `docs/user-guide/proof-mode/*.md`. Their only referrer is the index itself
(`docs/user-guide/derivation-proof-mode.md`, 7 links at lines 84-86 and 137-140). Four of the
pages themselves link back out to test files (`../../Tests/...`), which become `../../../Tests/...`
after the move **and** change filename. `docs/user-guide/README.md:53` links the index, not the
pages. Two families have tactics but no page: **Boolean** (the existing `proof-mode-boolean.md`
covers only Boolean *rewriting*, not `lstart`/`lintro`/`lcases`/...) and **Modal**
(`lmodal_intro`/`lmodal_use`/`lmodal_cases` are documented only in the index's tables). Both
pages must be authored from content currently in the index, and the index must gain the
three-tiers paragraph and a link to `records/proof-mode-architecture.md` (verified tracked, not
gitignored).

**Record `file_scope` audit (work item 6).** Every open `proof_mode_*` record was checked. Three
classes of finding:

1. **Forbidden paths** -- 945 and 946 name `FormalSystem/Theorems/ProofMode/ModalTemporal.lean`,
   `PlusModalTemporal.lean`, `FormalSystem/Automation/ProofMode/ModalTemporal.lean`,
   `Tests/BimodalTest/Automation/ProofMode/ModalTemporalTest.lean` and
   `docs/user-guide/proof-mode/modal-temporal.md`. The architecture record forbids a
   `ModalTemporal` module by name. All five must be re-pointed at the
   `ModalTemporalBoolean` equivalents.
2. **Correct-by-anticipation** -- 944, 949, 950, 951, 953, 954, 955, 956, 963, 964, 966, 967,
   969, 1002 already name the target layout (`Tests/BimodalTest/Automation/ProofMode/*Test.lean`,
   `docs/user-guide/proof-mode/*.md`, `FormalSystem/Automation/ProofMode/Boolean.lean`). These
   need no edit; they are the reason the layout must land before those records are dispatched.
3. **Stale-in-this-record** -- 960's own `file_scope` names
   `Tests/BimodalTest/Automation/ProofModeTest.lean` and the two directories, which is correct,
   but omits `docs/user-guide/proof-mode-*.md` (the sources of the guide move),
   `Tests/BimodalTest.lean`, `FormalSystem.lean`, both READMEs, and the three gate baselines.

### External Resources

No Mathlib or external-library lookup was needed: this record moves existing declarations and
adds no mathematical content. No Mathlib search tool (leansearch/loogle/leanfinder/state_search)
was called, and none would have borne on the question. The lean-lsp index was not consulted
either; every claim above rests on source text read directly, which is the stronger evidence
tier for a layout question.

Gate scripts consulted as primary sources: `scripts/check-module-invariants.sh` (checks INV,
C4, C5, C8, C12, C13, C16, C33 bear on this record), `scripts/readme-lint.sh`,
`scripts/verify-all.sh`, `scripts/c16-roots-baseline.txt`, `scripts/header-attribution-baseline.txt`.

### Recommendations

- **Fix the purity reading in the plan, before any file moves.** Adopt the judgment-level
  reading stated under Findings, cite the Modal row's "`◇` introduction and consequence" as its
  warrant, and record `gWeaken` and the `ModalBoolean.lean` TM half as the two misfilings it
  catches. Without this, a mechanical "contains `.imp`" sweep empties `Temporal.lean` entirely
  and contradicts the task's own instruction to split `Temporal.lean` into two non-empty files.
  *[No compiled gate applicable -- measured: `grep -in 'purity\|no implication'
  scripts/check-module-invariants.sh` returns nothing; no purity gate exists in this tree, and
  open record 1003 (`proof_mode_interaction_purity_check`) is the record that would add one.]*
- **Five phases, strictly ordered: rules, tactics, tests, guide, then bookkeeping.** Each of the
  first four invalidates a different mechanical check (C33/C4 for rules and tactics, C16 for
  tests, C12/C13 for the guide), and the bookkeeping phase is the only one that can see all
  four results. *[No compiled gate applicable -- a phase ordering is not a landable artifact.]*
- **Regenerate `FormalSystem.lean` with `lake exe mk_all --lib FormalSystem` in the same commit
  as each rename**, never by hand. C33 compares it byte-for-byte against that command's output
  and is enforced (`ENFORCE_C33=1`, `scripts/check-module-invariants.sh:778`); the file currently
  names five proof-mode modules this record renames (lines 786, 792, 795, 799, 801).
  *[Gate named: C33, in `scripts/check-module-invariants.sh`. Not runnable against the artifact
  at research time -- the regenerated root does not exist until the rename lands. Measured
  pre-state: the five stale import lines are present at the cited line numbers.]*
- **Hand-edit the two `scripts/c16-roots-baseline.txt` rows; do not run
  `python3 scripts/c16_roots_baseline.py --update`.** Rows 33-34 pin
  `BimodalTest.Automation.ProofModeTemporalTest docBlame 1` and
  `BimodalTest.Automation.ProofModeTest docBlame 1`. After the move the first re-keys to
  `BimodalTest.Automation.ProofMode.TemporalTest` and the second should drop to zero (an
  import-only aggregator declares nothing for `docBlame` to find). The file's own header warns
  that `--update` "rewrites it wholesale from the handed-in logs and would bless the regression
  along with everything else".
  *[Gate named: C16, in `scripts/check-module-invariants.sh`. Not runnable against the artifact
  at research time. Measured pre-state: exactly 2 rows name ProofMode modules, at lines 33-34.]*
- **Re-supply every hand-written inventory description after the rename.** The generated
  inventory block keys the trailing description column on the file name
  (`scripts/check-module-invariants.sh:259-266`), so a renamed module loses its description and
  gets `<!-- TODO: add description -->`. Both READMEs carry a block
  (`FormalSystem/Theorems/ProofMode/README.md`, 15 rows;
  `FormalSystem/Automation/ProofMode/README.md`, 12 rows). Write them with
  `bash scripts/check-module-invariants.sh --emit-inventory`, then verify with `--check`.
  *[VERIFIED: PASS -- `timeout 300 bash scripts/check-module-invariants.sh --emit-inventory
  --check` run against the current tree: `PASS  INV  every generated inventory block is current,
  every hand-maintained one is exhaustive`, exit 0. The post-rename block is not constructible
  at research time; the measured fact is that INV is green now, so any INV failure after the
  sweep is this record's own.]*
- **Implement work item 5 ("one bounded inventory section per module") as hand-written prose
  OUTSIDE the `BEGIN GENERATED` markers**, not by expanding the generated table. The generated
  block is machine-owned and rewritten in place; a hand-maintained table must instead register
  itself with `<!-- INVENTORY: hand-maintained (dir=...) -->` and is then asserted to have "a row
  for every live file and subdirectory and no row for anything else" -- a stricter contract than
  a per-module prose inventory needs.
  *[VERIFIED: PASS -- same INV run as above; the marker semantics are read from
  `scripts/check-module-invariants.sh:270-275` and `:526-534`.]*
- **Update the `scripts/header-attribution-baseline.txt` waiver on
  `FormalSystem/Automation/ProofMode/Discrete.lean` to name `TemporalZTime.lean`.** The gate's
  author scan is already rename-aware (`git log --no-merges ... --name-status -M`,
  `scripts/check-header-attribution.sh:169`), so the waived `Benjamin Brast-McKie` candidate
  follows the content to the new path and the row must follow with it or the gate goes red on an
  unreviewed candidate.
  *[Gate named: `scripts/check-header-attribution.sh`, check 4 of `scripts/verify-all.sh`. Not
  runnable against the artifact at research time. Measured pre-state: the `Discrete.lean` waiver
  is at `scripts/header-attribution-baseline.txt:45`, and the `-M --name-status` single pass is
  at `check-header-attribution.sh:169`.]*
- **Correct five `file_scope` entries on records 945 and 946** to their `ModalTemporalBoolean`
  equivalents, and extend 960's own `file_scope` with the guide sources, `Tests/BimodalTest.lean`,
  `FormalSystem.lean`, both READMEs and the three gate baselines.
  *[No compiled gate applicable -- `file_scope` is documented as "descriptive/anticipated (not
  filesystem-validated)" in `.claude/rules/state-management.md`.]*
- **Collapse `Tests/BimodalTest.lean:70-79` to a single
  `import BimodalTest.Automation.ProofModeTest`** and keep `ProofModeTest.lean` as the
  import-only aggregator. Its name is referenced as the aggregator by 15 open records'
  `file_scope`, so renaming it to `ProofMode.lean` would invalidate all of them for no gain.
  `Tests/BimodalTest.lean` is hand-maintained (C33 covers only the `FormalSystem` root).
  *[No compiled gate applicable -- C8's aggregator convention walks only `FormalSystem/`,
  `FormalSystem/Metalogic/`, `FormalSystem/Syntax/` and `FormalSystem/Semantics/`, per
  `scripts/check-module-invariants.sh:34-36`; `Tests/` is outside its scope.]*
- **Keep `TemporalBooleanTest.lean` and `TemporalBooleanProgressTest.lean` as two files**, and
  likewise keep the topical `CarryingTest.lean`. The one-file-per-family reading would merge
  them, but open records 954, 956 and 964 already declare topical, non-family test files
  (`ErrorTest.lean`, `LivenessTest.lean`, `DisplayTest.lean`) in the same directory, so the
  scheme demonstrably tolerates them, and merging would churn 23 examples for no gate.
  *[No compiled gate applicable -- no check asserts a one-to-one family/test-file mapping;
  measured by reading the full check list of `scripts/check-module-invariants.sh`.]*

## Decisions

- **The architecture record governs the task description wherever they differ**, as the
  description itself instructs. Consequences taken: no `Stability` family, no `StabilityModal`
  module, and **no `ModalTemporal` module** despite the description listing one.
- **The purity test is read at the judgment level**, as stated under Findings. Warrant: the
  record's own Modal family row names "`◇` introduction and consequence" as Modal content, and
  `diamondConsequence` names `.imp`. The alternative (literal "contains no implication") was
  rejected on measurement: it empties `Temporal.lean` of all 22 declarations, contradicts the
  task's instruction to split that file into two, and is already violated by the merged
  `gWeaken`.
- **`TemporalComposition/` is flattened; `Congruence/` is kept.** Warrant: the record names
  `Congruence/Modal.lean` explicitly and mentions `TemporalComposition` zero times, and
  `TemporalComposition/`'s three files are already family-named.
- **TM⁺ gets `Plus`-prefixed sibling files, not shared two-namespace files.** Warrant: the task
  description's "the TM⁺ copies likewise with their `Plus` prefix", corroborated by open records
  950 and 951 declaring `PlusTemporalZTime.lean`, `PlusTemporalDense.lean`,
  `PlusTemporalRTime.lean`.
- **`ProofModeTest.lean` keeps its name as the aggregator.** Warrant: 15 open records name that
  exact path, and C8 does not reach `Tests/`.
- **No sorry, no axiom, no placeholder is in prospect.** This record moves proved declarations
  and renames modules; the zero-debt gate is not at risk from any step above. `lake build` and
  `lake test` passing with every existing example unchanged is the record's own stated DONE
  condition, and it is achievable with no proof work at all.

## Risks & Mitigations

- **Territory collision with sibling 986 on `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`.**
  986 is dispatched this same cycle and declares that exact file; this record moves it to
  `ProofMode/BooleanTest.lean`. *Mitigation*: the test-split phase must re-read the file
  immediately before moving it, stage only its own hunks, and treat a foreign modification as
  986's in-flight edit rather than a regression. If 986 is still open when the test phase runs,
  move the other 8 test files and leave this one for last, or defer it with an explicit note.
- **`readme-lint.sh FormalSystem` is already RED before any edit.** Measured:
  `RESULT: FAIL (12 new stale dates, 0 new missing dates)`, two of them on
  `FormalSystem/Theorems/ProofMode/README.md` and
  `FormalSystem/Theorems/ProofMode/TemporalComposition/README.md`. *Mitigation*: recorded in
  this task's `issues.jsonl` as a pre-existing gate collision. Bumping the two ProofMode
  `*Last verified*` stamps clears 2 of the 12; the other 10 are outside this record's scope and
  must not be attributed to it.
- **A rename sweep's diff signature hides real edits.** Near-equal `+`/`-` counts across ~45
  files will read as mechanical propagation. *Mitigation*: the classification phase changes
  which file a declaration lives in but not its text, so it genuinely is propagation and earns
  no new `Authors:` entry under `docs/development/LEAN_STYLE_GUIDE.md` §4 -- except where a
  misfiling is corrected (`gWeaken`, the `ModalBoolean.lean` TM half) or a module is merged
  (`Discrete.lean` into `TemporalZTime.lean`), which do alter file substance. Decide per file,
  not per sweep.
- **C5, C12 and C13 will catch broken prose paths, but only in a full invariants pass.** The
  guide move changes 7 filenames and their depth; 9 non-`specs/` files reference the moved test
  modules (`records/milestones.md`, `records/proof-mode.md`, `scripts/c16-roots-baseline.txt`,
  4 guide pages, `docs/reference/diagnostics.md`, `docs/development/proof-mode-cost-baseline.md`,
  `Tests/BimodalTest/Automation/README.md`, `FormalSystem/Automation/ProofMode/README.md`).
  *Mitigation*: enumerate those referrers in the plan as explicit checklist items rather than
  relying on the gate to find them; a full `check-module-invariants.sh` pass needs a build and
  is too slow to iterate against.
- **`ProofModeAxioms.lean` carries pinned cost-baseline rows.**
  `docs/development/proof-mode-cost-baseline.md` says its `#guard_msgs` row pins the table.
  *Mitigation*: rename it to `ProofMode/AxiomAuditTest.lean` and update the two doc references
  in the same commit; the `#guard_msgs` content itself is untouched, so no measurement changes.
- **Scope creep from item 5's wording.** "One bounded inventory section per module" could be
  read as a full declaration listing for all ~45 modules. *Mitigation*: bound it explicitly in
  the plan -- a short prose paragraph per module naming its rule or tactic groups, not a
  declaration-by-declaration table.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This record moves and renames already-proved
  declarations and already-working elaborators; its DONE condition is that no statement, proof
  or tactic behaviour changes. There is no proof goal to survey tactics against, and
  `lean_multi_attempt` / `lean_hammer_premise` would have no subject.

## Context Extension Recommendations

- **Topic**: path-keyed gate baselines and what a rename sweep does to them.
- **Gap**: this tree carries at least seven baseline files keyed on a path or module name
  (`c16-roots-baseline.txt`, `header-attribution-baseline.txt`, `readme-date-baseline.txt`,
  `nolints.json`, `warning-budget.txt`, `debug-artifact-allowlist.txt`,
  `nolint-attribute-allowlist.txt`). No context file enumerates them or says which are
  self-healing, which need a hand edit, and which have a `--update` writer that must NOT be run.
  Each rename-heavy record rediscovers this by grep.
- **Recommendation**: add `context/project/lean4/patterns/rename-sweep-baselines.md` with one
  row per baseline: its key shape, its regeneration command (or "hand-edit only"), and whether
  it is CI-reachable. The measurement for the first two rows is in this report and in
  `specs/997_gate_coverage_rename_awareness_and_c16_roots/reports/01_rename_awareness_c16_roots_blind_spot.md`.

## Appendix

**Measured gate runs**

- `timeout 300 bash scripts/check-module-invariants.sh --emit-inventory --check`
  -> `PASS  INV  every generated inventory block is current, every hand-maintained one is
  exhaustive`, exit 0.
- `timeout 240 bash scripts/readme-lint.sh FormalSystem`
  -> `RESULT: FAIL (12 new stale dates, 0 new missing dates)`; 0 broken file references;
  0 missing READMEs; 87 READMEs in scope.

**Searches and probes used**

- `git log --oneline --all --grep='proof-mode-temporal'`; `git branch -a`; `git branch --list '*proof*'`
  -- merge status of the stated blocker.
- `jq '.active_projects[] | select(.project_name | startswith("proof_mode_"))'` over
  `specs/state.json` -- the 22-record `file_scope` audit.
- `grep -oP '^(theorem|lemma|def|abbrev|structure|instance)\s+\K...'` over
  `FormalSystem/Theorems/ProofMode/*.lean` and `Congruence/`, `TemporalComposition/`
  -- declaration inventory.
- `grep -oP '"\K[a-z][a-z_]*(?=\s*\")'` over `FormalSystem/Automation/ProofMode/*.lean`
  -- tactic-token surface per module, which is how `Discrete.lean` and `TemporalZTime.lean` were
  shown to be disjoint ZTime tactic sets rather than a rename pair.
- `grep -rn` sweeps for referrers of the flat guide pages, of the proof-mode test modules, and of
  the modules to be renamed, excluding `specs/` and `.claude/`.
- `grep -in 'purity\|no implication' scripts/check-module-invariants.sh` -- establishing that no
  purity gate exists.

**No Mathlib search tool was called.** The record adds no mathematical content, so
leansearch/loogle/leanfinder/state_search had no subject; the lean-lsp symbol index was likewise
not consulted, and no claim in this report depends on an absence-of-declaration finding.

**References**

- `records/proof-mode-architecture.md` -- Operator families, Interactions, Frame class, "One
  scheme, used six times", Where the work sits.
- `records/proof-mode.md` -- milestone M0, the layout stream.
- `docs/development/stability-operator-family.md` -- grounds for `⊡` in Modal (verified present,
  24 KB).
- `docs/development/LEAN_STYLE_GUIDE.md` §4 -- copyright-header authorship threshold.
- `scripts/check-module-invariants.sh` -- INV, C4, C5, C8, C12, C13, C16, C33.
