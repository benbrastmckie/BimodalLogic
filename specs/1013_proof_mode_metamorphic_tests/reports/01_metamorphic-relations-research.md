# Research Report: Task #1013

**Task**: 1013 - Proof mode: test invariances that need no oracle (metamorphic tests)
**Started**: 2026-12-02T22:33:57Z
**Completed**: 2026-12-02T22:43:42Z
**Effort**: 4-6 hours implementation (one test module of roughly 350-450 lines, one import line)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `FormalSystem/Automation/ProofMode/*.lean` (17 modules), `FormalSystem/Automation/ProofMode/README.md`, `docs/user-guide/proof-mode/languages.md`, `records/proof-mode-architecture.md`, `Tests/BimodalTest/Automation/ProofMode/*.lean` (18 files), `scripts/check-proof-mode-error-coverage.sh`
- Compiled probes: four scratch files elaborated with `lake-build-guard.sh build -- env lean <file>`, preserved under `specs/1013_proof_mode_metamorphic_tests/scratch/`
- lean-lsp MCP: not needed; every claim below marked "measured" is from a compiled probe, the rest from `grep`
**Artifacts**: - specs/1013_proof_mode_metamorphic_tests/reports/01_metamorphic-relations-research.md
**Standards**: report-format.md, subagent-return.md
**Landing Target**: `Tests/BimodalTest/Automation/ProofMode/MetamorphicTest.lean` (new), plus one import line in `Tests/BimodalTest/Automation/ProofModeTest.lean`

## Executive Summary

- The command is feasible as described: a working prototype ran all five relations over 16 scripts covering every operator family, and all four negative controls fired.
- All five relations hold at TM for every family except two reflection cases: scripts in a `△` scope and scripts using `lsometimes cases` do not survive time reflection. Both belong in the module as findings with pinned refusals.
- Calculus parity is the relation with the most findings. Boolean scripts close in all five calculi and necessity/`G`/`H` scope scripts close at TM⁻, which the guide and README say does not work yet. Four tactics at TM⁻ refuse with a wrong-shape message instead of an instance-absence message, although TM⁻ has the instance.
- Frame monotonicity holds for all 12 Base scripts measured. For the gated families it needs a declared base class (`at ZTime`), because no ZTime script closes at Base.
- Three implementation choices are forced by measurement: mirror syntax kinds (not only keywords), count logged errors (not only exceptions), and compare derivation terms for renaming.
- Recommended approach: one `metamorphic` command in the test file that emits a single info message with the whole result matrix, pinned per call by `#guard_msgs`, and throws on any violated relation.

## Context & Scope

The task asks for `MetamorphicTest.lean` with a command that takes one script and elaborates it against transformed statements under five relations, a negative control per relation, and at least one script per operator family. This research settled whether the command can be built, what each relation must mean concretely, and which relations the mode does not satisfy.

Premises in the task description, re-checked:

- "18 files under `Tests/BimodalTest/Automation/ProofMode/`": confirmed by `ls` (18).
- "about 650 hand-written cases": consistent. `grep -hcE '^(noncomputable )?example\b'` gives 432 and `grep -hc '#guard_msgs'` gives 227, sum 659. The two patterns overlap (a pinned example counts twice), so the distinct count is lower.
- "none is generated or relational": nearly right. `grep -lE 'elab |macro |syntax |run_meta|run_cmd'` hits `CarryingTest.lean`, `TemporalTest.lean`, `ErrorTest.lean` and `ViewsErrorTest.lean`; the `CarryingTest.lean` `run_meta` row audit loops over the carry table, so it is generated. None is relational.
- "`ltime_reflect` has no forced home": consistent with `docs/development/proof-mode-adequacy-temporal.md` item 15 (found by grep, not re-derived).

Out of scope: fixing any finding in `FormalSystem/`. The task says a relation the mode does not satisfy is recorded, not repaired.

## Findings

### Codebase Patterns

**The prototype.** `specs/1013_proof_mode_metamorphic_tests/scratch/metamorphic-prototype.lean` defines the command and runs 16 scripts; `metamorphic-prototype-more-cases.lean` holds 9 more cases run against the same command definition. Their logs sit beside them. Surface syntax used:

```lean
metamorphic at ZTime in [TM, TM⁺] A : [A.allPast] ⟹ A.allPast.prev := by
  lstart hA
  lstep past using [] keeping [hA] as hA
  lexact hA
```

Schematic letters are bare identifiers, the statement is an object context and a conclusion, `at` names the base frame class (default `Base`) and `in` lists the calculi expected to close (default all five). Each variant is a generated `example` elaborated against a private message log.

**Results at TM, by family (measured).** "Yes" means the relation held.

| Family | Script core | Reflection, mirrored | Reflection, `ltime_reflect` | Substitution | Renaming | Frame |
|---|---|---|---|---|---|---|
| Boolean | `lapply`/`lexact` | yes | yes | yes | yes | yes |
| Boolean (closer) | `lclose` | yes | yes | yes | yes (0 names) | yes |
| Modal | `lmodal_intro necessity` | yes | yes | yes | yes | yes |
| Temporal | `luntil intro` | yes | yes | yes | yes | yes |
| Temporal | `ltemporal_cases` | yes | yes | yes | yes | yes |
| Temporal | `llinearity cases` | yes | yes | yes | yes | yes |
| Temporal (`△`) | `ltemporal_intro always` | yes | **no** | yes | yes | yes |
| Temporal (`▽`) | `lsometimes cases` | **no** | **no** | yes | yes | yes |
| ModalBoolean | `lfold diamond` | yes | yes | yes | yes | yes |
| TemporalBoolean | `lprogress using` | yes | yes | yes | yes | yes |
| TemporalBoolean (liveness) | `lleadsto of_imp` | yes | yes | yes | yes | yes |
| ModalTemporalBoolean | `ltemporal_intro future keeping [□]` | yes | yes | yes | yes | yes |
| TemporalZTime | `lstep past` | yes | yes | yes | yes | yes, from ZTime |
| TemporalDense | `ldense future` | yes | yes | yes | yes | yes, from Dense |
| TemporalRTime | `luntil gap` | yes | yes | yes | yes | yes, from RTime |

The two reflection failures, with the messages to pin:

- `△` scope, `ltime_reflect` route: `the goal does not have the requested universal modality`. This is the documented limitation that `ltime_reflect` does not fold through `△` (`docs/user-guide/proof-mode/temporal.md` line 169). The mirrored-script route closes.
- `lsometimes cases`: the mirrored script fails with an `Application type mismatch`, and the `ltime_reflect` route fails with `lsometimes cases requires a ▽ fact`. The cause of the first is that the tactic opens its branches in past, present, future order, which is not reflection-symmetric: mirroring swaps the direction words inside the bullets but not the bullet order. This is a real asymmetry of the mode, not a prototype defect.

**Calculus parity (measured).** Refusal text is the first line of the message.

| Script | TM | TM⁺ | TM⁻ | TM⋆ | TM▷ |
|---|---|---|---|---|---|
| Boolean `lapply`/`lexact` | closes | closes | closes | closes | closes |
| `lcases` with `⟨a, b⟩` and `(a \| b)` patterns | not run | not run | not run | closes | closes |
| `lmodal_intro necessity` | closes | closes | closes | `failed to synthesize` (`Modal`) | same |
| `ltemporal_intro future using` | closes | closes | closes | `failed to synthesize` (`Temporal`) | same |
| `ltemporal_intro future keeping [□]` | closes | closes | `failed to synthesize` | same | same |
| `ltemporal_intro always keeping` | closes | closes | `failed to synthesize` | same | same |
| `lfold diamond` | closes | closes | `view diamond does not match a formula in this location` | same | same |
| `ltemporal_cases` | closes | closes | `expected a strict future or past eventuality goal` | same | same |
| `lprogress using` | closes | closes | `lprogress expected a future- or past-scoped progress goal` | same | same |
| `llinearity cases` | closes | closes | `llinearity cases requires a future, past, Until or Since fact` | same | same |
| `ldense future` (at Dense) | closes | closes | `dense reasoning requires the matching universal temporal goal` | same | same |
| `luntil intro` | closes | closes | statement does not elaborate (no `untl`) | `intro expects an Until formula` | same |
| `lstep past` (at ZTime) | closes | closes | statement does not elaborate (no `prev`) | `this calculus has no integer-time data for its Since operator` | statement does not elaborate |
| `luntil gap` (at RTime) | closes | closes | statement does not elaborate | `gap reasoning requires the matching Until or Since goal` | same |
| `lclose` | closes | `lclose closes TM goals only; this goal is a TM⁺ derivation, which has no propositional closer yet` | same with `TM⁻` | same with `TM⋆` | same with `TM▷` |

What this shows:

1. **The tactic layer reaches further than the documentation says.** `languages.md` ("What does not yet work is the tactic layer at a non-TM calculus") and the ProofMode README both say tactics wait on deleting `Judgment.language`. Measured: every Boolean tactic tried closes at all five calculi, and necessity, `G` and `H` scope introduction close at TM⁻. This matches the grep count of `.language` reads: 0 in `Boolean.lean`, `Modal.lean` and `Close.lean`.
2. **Four TM⁻ refusals are not instance-absence messages, although the instance exists.** TM⁻ has `Temporal`, `TemporalBoolean` and `TemporalDense` instances (`languages.md` table), yet `ltemporal_cases`, `lprogress`, `ldense` and `llinearity cases` refuse with a goal-shape message. The elaborators read `judgment.language.formulaType`, which reports TM, so the operator probe fails before any instance is consulted. `llinearity` is a mixed case: TM⁻ genuinely has no `TemporalLinear` instance, but the message it gives is still the shape one.
3. **The relation as worded in the task ("refused with the instance-absence message otherwise") holds in three forms and fails in a fourth**: Lean's own `failed to synthesize <Class> <Formula> <Derivation>` (Modal, Temporal, ModalTemporalBoolean at a calculus without them); the mode's own `this calculus has no ...` (one case seen); `lclose`'s named-calculus refusal; and the wrong-shape messages of item 2, which are the findings.
4. **A statement that cannot be written in a calculus is a third outcome**, distinct from closing and from refusal. TM⁻ has no `untl`, `prev` or `sometimes`. The command should report it as "not expressible" rather than as a refusal.
5. The `.language` count in `languages.md` and the README is 106 sites across 10 modules. `grep -rn '\.language\b' FormalSystem/Automation/ProofMode/*.lean | grep -v languageName` gives 121 lines across 11 files today; two of those are the accessor's own definition and docstring in `Meta.lean`. [COVERAGE-UNVERIFIED: the single grep pattern above / the figure is context for finding 2, not a work list, so no second pattern was run]

**Negative controls (measured; each makes the command throw).**

| Relation | Violating script | What the command reports |
|---|---|---|
| Reflection | `lapply (ConnectDerived.connectPast A)`: cites a one-direction library fact | both routes fail: `lapply conclusion does not match the goal` |
| Substitution | `fail_if_success lsplit` before `lexact`, on a goal that is a bare letter | `The tactic provided to fail_if_success succeeded but was expected to fail` |
| Renaming | a `run_tac` that looks the hypothesis up by the name literal `` `hA `` | renamed script fails (the literal is not renamed) |
| Frame | plain `exact (identity A : ⊢ A.imp A)`, which does not lift | `Type mismatch` at Dense, ZTime, RTime and the abstract class |
| Frame, positive twin | the same with `lexact` | closes at every class |

A parity control came for free: listing `in [TM]` for the `lfold diamond` script made the command throw `parity: closes at unlisted TM⁺`.

**Implementation facts the prototype forced (all measured).**

- *Mirror the syntax kind.* `elab_rules` dispatch on node kind, so rewriting the atom `luntil` to `lsince` alone leaves the tactic running as `luntil` (first prototype: `intro expects an Until formula` on the mirrored statement). Seven kind pairs need swapping: `luntil`/`lsince`, and their `Intro`, `Contract`, `Expand`, `Induction`, `Gap` forms, plus `linvariantWeakFuture`/`linvariantWeakPast`. Direction words that are identifiers (`future`, `past`, `next`, `prev`) and name components (`allFuture`, `someFuture`, `untl`, `kPlus` and their mirrors) are swapped by a component map.
- *Count logged errors.* A term-level runner that only catches exceptions reported "closes" for failing scripts, because tactic-block errors are logged and recovered to `sorry` (`term-runner-probe.lean`: three failing scripts each returned a term, with 1-2 logged errors). The runner must clear the message log, elaborate, and treat any logged error as failure.
- *Generate `noncomputable example`.* An `lclose` script in a plain generated `example` fails to compile (`depends on tautologyDerivableFc', which is noncomputable`). `noncomputable example` on a computable body raises nothing.
- *Keep statements in dot notation.* `Formula.untl A B` and `Formula.top` pin the statement to TM and make every other calculus fail with a type mismatch. `A.untl B` and `.top` elaborate at every calculus that has the operator.
- *Renaming compares terms.* Elaborating `fun letters => (by script : statement)` for the original and renamed scripts and comparing with `==` gave identical terms in all 16 passing cases (139 to 1031 nodes). `Expr` equality ignores binder names, so this is stronger than equal size. Bound names are collected from `lstart`, `lintro`, `lhave` and everything after an `as` atom; direction words are identifiers too, so renaming every identifier would break the script.
- *The `ltime_reflect` route needs letters reflected in the script.* After `ltime_reflect` the goal's letters are `Temporal.reflection.map A`. A script that mentions a letter in a term (`lhave hB : B.someFuture`) fails as written and closes with `B.reflectTime` in its place (`term-runner-probe.lean`). The letter substitution already built for relation 2 does this.
- *Substitution is syntactic.* `A.imp B` is one identifier token, so substituting `A` means rebuilding it as `(t).imp`. The prototype uses one substitution (even letters to `P.imp Q.box`, odd letters to `P.allFuture.and Q`).
- `DerivationTree.height` exists in all five calculi and `d.height = 1 := by rfl` checked for the Boolean script over atom variables, if a numeric size is wanted alongside term equality.

### External Resources

- None needed. No Mathlib lemma is involved; the command uses only `Lean.Elab.Command`, `Lean.Syntax` traversal and quotations.
- Cost: each prototype file (16 and 9 `metamorphic` calls, about 14 variants each) elaborated in roughly one minute.

### Recommendations

1. Build the command on the prototype's design: generated `noncomputable example` variants, a private message log with logged errors counted, one info message carrying the matrix, a thrown error on violation. [VERIFIED: PASS -- `lake-build-guard.sh build -- env lean` on `scratch/metamorphic-prototype.lean`; 16 calls ran and produced the tables above; exit 1 came from the 5 control calls and 3 mis-specified family calls (two wrong `in [...]` lists, one `Formula.top` statement, the last corrected and re-run in the second file)]
2. Pin each call's matrix with `#guard_msgs`, so a refusal message is pinned where it occurs and any drift in reach turns the build red. [No compiled gate applicable]
3. Implement reflection as two checks: the mirrored script on the mirrored statement, and `ltime_reflect` followed by the original script with letters replaced by their reflections. The second is the forced home for `ltime_reflect`. [VERIFIED: PASS -- both routes close for 13 of 15 family scripts in the prototype; letter replacement checked in `scratch/term-runner-probe.lean`]
4. Mirror syntax kinds through an explicit table of the seven pairs, and add a test that fails if a new `luntil*`/`lsince*` kind appears without a pair. [VERIFIED: PASS -- with the kind table the `luntil intro`, `lstep`, `luntil gap` scripts mirror and close; without it the first prototype failed]
5. Give frame monotonicity an `at <class>` base and check three things: closes at every concrete class above the base, closes at an abstract class with a `base ≤ fc` certificate, and is refused below the base with the gate message in the pinned matrix. [VERIFIED: PASS -- ZTime, Dense and RTime scripts in the prototype]
6. Give parity an `in [...]` list and three outcomes per calculus: closes, refused (message pinned), not expressible. The prototype does not yet separate the third from the second; decide it by elaborating the statement alone first. [VERIFIED: FAIL -- prototype reports `Invalid field 'untl'` as a refusal for TM⁻; revised to: elaborate the statement type on its own, and report "not expressible" when that fails]
7. Compare instantiated derivation terms for renaming and print the node count. [VERIFIED: PASS -- identical terms in all passing prototype cases; the name-literal control differs]
8. Record as findings, each with its pinned message and a one-line comment: `△` under `ltime_reflect`; `lsometimes cases` under both reflection routes; the four TM⁻ wrong-shape refusals; the Boolean and scope reach beyond what the guide states. [VERIFIED: PASS -- every message quoted above is from the prototype logs]
9. Use the scripts in the family table as the DONE-WHEN set: one per family already runs under all five relations. Use the four controls in the controls table. [VERIFIED: PASS -- same run]
10. Run more than one substitution per call (for example all-implication, all-conjunction, and a modal/temporal mix), since one substitution only probes one head shape. [No compiled gate applicable]

## Decisions

- The command lives in the test file itself, as the task says. It raises no diagnostic under `FormalSystem/`, so `scripts/check-proof-mode-error-coverage.sh` gains no site; its check 6 requires the new file to be imported by `ProofModeTest.lean`, which the task already asks for.
- "Size of the built derivation" is read as the instantiated derivation term, compared up to binder names.
- Frame monotonicity is read relative to a declared base, since the literal wording (closing at `Base`) excludes the three gated families.
- Parity failures that are wrong-shape messages are findings to pin, not prototype bugs to work around.
- The stale reach statement in `languages.md` and the README is reported here and left alone: both files are outside this task's landing target.

## Risks & Mitigations

- **A pinned matrix is long.** Fifteen lines per call, repeated per script. Mitigation: print only non-default lines (refusals, findings, the node count) and one summary line for the rest.
- **Pinned Lean-internal text.** `failed to synthesize` messages carry a hint line that can change with the toolchain. Mitigation: keep the first line only, as the prototype does.
- **Error-coverage Tier B.** That check counts a `#guard_msgs` `error:` expectation that fullmatches a site template. The matrix is an `info:` message and the control errors are prefixed by `metamorphic relation violated:`, so neither should fullmatch a site; run the check after the module lands to confirm. Not measured here.
- **Build time.** About 14 elaborations per call; the prototype's 16 calls took about a minute. A module with 20-25 calls should stay within a few minutes.
- **`lclose` under substitution.** `lclose` refuses goals with 16 or more distinct leaves, and substitution doubles the letter count. Keep `lclose` scripts to few letters, or pin the refusal if one is hit.
- **Mirror map completeness.** A script citing a library lemma by name (`futureConsequence`) is not mirrored by the component map. Such scripts fail reflection by construction; that is the reflection control, and family scripts should avoid it.

## Tactic Survey Results

- Not applicable (no tactic survey performed). The task builds a test command; no proof goal was under investigation.

## Context Extension Recommendations

- **Topic**: running a compiled scratch probe in research
- **Gap**: `long-builds.md` covers `lake build`; it does not say that `lake-build-guard.sh build -- env lean <file>` elaborates a scratch file against the built library without touching tracked files.
- **Recommendation**: add a short "scratch probe" paragraph to `context/project/lean4/operations/long-builds.md`.

- **Topic**: error recovery in metaprogrammed test runners
- **Gap**: nothing in the Lean context notes that tactic-block errors inside `Term.elabTerm` are logged and recovered, so a try/catch runner reports false passes.
- **Recommendation**: add it to `context/project/lean4/patterns/` beside the metaprogramming notes.

## Appendix

- Prototype and logs: `specs/1013_proof_mode_metamorphic_tests/scratch/metamorphic-prototype.lean` (+ `.log`), `metamorphic-prototype-more-cases.lean` (+ `.log`; prepend the command definition from the first file to run it), `term-runner-probe.lean`.
- Probe command: `bash .claude/scripts/lake-build-guard.sh build --timeout 300 --no-share -- env lean <file>`.
- Grep patterns used: `\.language\b` minus `languageName` (accessor reads); `^(noncomputable )?example\b` and `#guard_msgs` (case counts); `elab |macro |syntax |run_meta|run_cmd` (generated-test markers); `syntax|declare_syntax_cat|^elab|^macro` over `FormalSystem/Automation/ProofMode/*.lean` (tactic surface, for the mirror table).
- Family scheme: `records/proof-mode-architecture.md`, sections "Families", "Interactions", "Frame class".
