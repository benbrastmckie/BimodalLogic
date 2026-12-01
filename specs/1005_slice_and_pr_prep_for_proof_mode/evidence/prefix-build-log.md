# Per-prefix build and check log

Series document: `.slice-plans/proof-mode.json`. Target `origin/main` at `f0ea79bbc` (last fetch; no fetch was run). Work ref `dev/m7-ladder-continuation`; the non-specs tree of every prefix was taken from the work ref at `b7301e41a`, and no non-specs path has changed on the branch since.

Each prefix is `origin/main` plus the slices up to and including the one named, materialised with the same `git diff --name-status` call and the same overlay that `slice-series.sh build` performs, in a scratch repository outside the checkout. Nothing was built in the primary checkout.

Compile steps, by the commands of `.github/workflows/ci.yml`: `lake build --wfail`, `lake test`, `lake lint`, each `lean_exe` root, `lake build BimodalTools --wfail`, `BimodalToolsTest`, `BimodalLib`, `BimodalLibTest`. Check steps: the twelve steps the workflow's report reads, each run verbatim from the prefix's own copy of the workflow.

Acceptance bar (decision recorded in the plan): build-green. Every prefix passes the compile steps; a check step that is red at an intermediate prefix is listed here in advance.

After these runs two scripts were moved to the slices they belong to: `scripts/measure-refactor-partitions.py` from slice 19 to slice 03 (it carries the layer rows of the two deduction modules) and `scripts/warning-budget.py` from slice 19 to slice 20. Neither is a Lean or lake input and no compile step reads either. Prefixes 03 to 19 were re-materialised and the one check step that reads the first script, `metalogic-cycles`, was re-run on each; its column entries below are from that re-run, and every other entry for those prefixes is from the run before the move.

## Baseline

The twelve check steps on `origin/main` itself, in the same scratch repository: red are **header-attribution, readme-lint, paper-definitions**. These three are red before any slice lands and stay red at every prefix until the slice that repairs them; they are listed in their own column so that a slice is not charged with them.

## Prefixes

| Prefix ends at | Compile steps (8) | Check steps (12) | Red, introduced by the stack | Red, already red on `origin/main` |
|---|---|---|---|---|
| 01-signature-layer | all 8 pass | 6 pass, 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 02-theorems-metalogic | all 8 pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 03-deduction-star-open | all 8 pass | 4 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync, mk-all-check | header-attribution, readme-lint, paper-definitions |
| 04-views-tier | all 8 pass; 1 module(s) not yet named by a root built explicitly: pass | 4 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync, mk-all-check | header-attribution, readme-lint, paper-definitions |
| 05-proof-mode | all 8 pass | 4 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync, mk-all-check | header-attribution, readme-lint, paper-definitions |
| 06-error-coverage | reused from previous prefix (no Lean or lake input changed) | 4 pass (evidence-probes reused), 1 not in this prefix's workflow | library-index, module-invariants, typst-sync, mk-all-check | header-attribution, readme-lint, paper-definitions |
| 07-user-guide | reused from previous prefix (no Lean or lake input changed) | 4 pass (evidence-probes reused), 1 not in this prefix's workflow | library-index, module-invariants, typst-sync, mk-all-check | header-attribution, readme-lint, paper-definitions |
| 08-retire-moved-files | all 8 pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 09-lib-registry-pairing | all 8 pass; 1 module(s) not yet named by a root built explicitly: pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 10-lib-stability-countermodels | all 8 pass; 1 module(s) not yet named by a root built explicitly: pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 11-lib-unclosed-leaves | all 8 pass; 2 module(s) not yet named by a root built explicitly: pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 12-lib-proof-mode-entries | all 8 pass; 14 module(s) not yet named by a root built explicitly: pass | 5 pass, 1 not in this prefix's workflow | library-index, module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 13-lib-index-roots | all 8 pass | 6 pass, 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 14-adequacy-sweeps | all 8 pass | 6 pass, 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 15-cost-baseline | all 8 pass | 6 pass, 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 16-transition-systems-report | reused from previous prefix (no Lean or lake input changed) | 6 pass (evidence-probes reused), 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 17-reference-manual-chapter | reused from previous prefix (no Lean or lake input changed) | 6 pass (evidence-probes reused), 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 18-dataset-sync | reused from previous prefix (no Lean or lake input changed) | 6 pass (evidence-probes reused), 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 19-dataset-tooling | all 8 pass | 6 pass, 1 not in this prefix's workflow | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 20-gates-ci | reused from previous prefix (no Lean or lake input changed) | 7 pass | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 21-records | reused from previous prefix (no Lean or lake input changed) | 7 pass (evidence-probes reused) | module-invariants, typst-sync | header-attribution, readme-lint, paper-definitions |
| 22-hubs | all 8 pass | 8 pass | module-invariants | header-attribution, readme-lint, paper-definitions |

"Reused" means the step was not re-run because no `.lean` file, lakefile, manifest or toolchain
file differs from the previous prefix; the previous prefix's result stands. The evidence-probe
step is reused on the same condition unless its own script changed.

Slices 04 and 09 to 12 add modules that no root names until a later slice (the test root in 05,
the library roots in 13). CI's own targets do not compile those modules at that prefix, so each
was built explicitly by module target; all pass.

## Merges made during the builds

Each row is a build that failed and the regrouping that followed. No slice was widened without a
build result behind it.

| Tried | Failed step | Regrouping |
|---|---|---|
| Views tier in the first slice with the signature layer | `lake build`: `Automation.ProofMode.Meta` on `main` calls `Language.ruleName`, which the new `Tactic/FormulaSyntax.lean` removes | `FormulaSyntax.lean` and its test moved into slice 05; the rest of the views tier became slice 04 |
| Supporting theorems without library registry rows | `lake build BimodalLib`: `Theorems/Complete.lean` refuses 31 unregistered derivations | three `BimodalLib/Theorems/` files of registry rows moved into slice 02 |
| Rule layer before the tactics (two forms) | `lake build` | rules and tactics are one slice |
| Rules and tactics before the tests | `lake test`: three test files on `main` fail against the new tactics | the tests joined slice 05 |
| Test root in slice 05 with the views test in a later slice | `lake test`: bad import `BimodalTest.Syntax.FormulaViewsTest` | views tier placed before slice 05 |
| Library entries before the registry | `lake build BimodalLib`: `Pairing.lean` needs `PlusTheoremEntry` | library slices reordered along the import graph: registry and pairing first |
| Adequacy probe left under the standing `specs/**` holdback | `evidence-probes` at slice 20: `specs/evidence/proof-mode-adequacy-sweep/sweep-probe.lean` missing | the two probe directories that landing scripts read are named in slices 14 and 15 |

## Expected-red inventory

The checks that are red when a slice reaches the bottom of the stack, and the slice at which
each turns green. Compile steps are green at every prefix.

| Check step | Red at prefixes | Why | Turns green at |
|---|---|---|---|
| `mk-all-check` | 03 to 07 | `FormalSystem.lean` changes once, in slice 05. Slices 03 and 04 add modules it does not yet name; from 05 the two moved L⁻ files are still present under their old names. | 08 |
| `library-index` | 02 to 12 | `BimodalLib/INDEX.md` is generated from the registry; registry rows land from slice 02 and the regenerated index lands in slice 13. | 13 |
| `typst-sync` | 01 to 21 | `typst/generated/status.typ` is a hub file stating counts over the whole tree; it lands in slice 22. | 22 |
| `module-invariants` | 01 to 22 | Prefixes 01 to 21: generated inventory blocks and `file.lean:NNN` citations in READMEs and documents that land later (INV, C20, C5, C6, C12, C33 at different prefixes). From slice 20 the workflow runs the full pass. Prefix 22: one finding, C16, `docBlame` on `BimodalLib.Diagnostics.Emit` with 8 entries and no row in `scripts/c16-roots-baseline.txt`. The last prefix's tree is the work ref's tree outside `specs/`, so this finding belongs to the branch, not to the division into slices. | not within the series |
| `header-attribution` | 01 to 22, and on `origin/main` | In the scratch repository every prefix commit has a scratch author, and the check reads authorship from history. With CI's command on the primary checkout at the work ref it passes. The result on a real slice commit depends on who authors it and was not measured. | unknown |
| `readme-lint` | 01 to 22, and on `origin/main` | Stale README dates. With CI's command (`readme-lint.sh FormalSystem BimodalTools BimodalLib`) on the primary checkout at the work ref it also fails: 16 new stale dates. | not within the series |
| `paper-definitions` | 01 to 22, and on `origin/main` | Drift against the paper sources. On the primary checkout at the work ref it also fails: 24 recorded definitions drifted. | not within the series |

`metalogic-cycles`, `copyright-headers`, `evidence-probes` and `lint-style` pass at every prefix.
`proof-mode-error-coverage` is absent from the workflow until slice 20 and passes from there.

## The last prefix

The tree of prefix 22 equals the work ref's tree on every path outside `specs/` and
`.slice-plans/` (checked by `prefix-tools/prefix.py`; zero paths differ). All eight compile
steps pass on it. Eight of the twelve check steps pass; the four that do not are the last four
rows of the inventory above, and none of them is caused by the slicing: three are red on
`origin/main` before any slice, and the fourth is red on the work ref's own tree.
