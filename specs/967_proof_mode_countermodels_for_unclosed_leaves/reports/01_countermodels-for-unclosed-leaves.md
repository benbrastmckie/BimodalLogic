# Research Report: Countermodels for unclosed proof-mode leaves

**Task**: 967 - proof_mode_countermodels_for_unclosed_leaves
**Started**: 2026-12-01T01:43:55Z
**Completed**: 2026-12-01T02:21:00Z
**Effort**: 4 implementation phases, medium-high (one new library module, one new executable-or-command surface, one guide section, three test files)
**Dependencies**: Hard — `theorem_library_countermodels` (complete), `proof_mode_transition_systems_tm_specifications` (complete). Sequencing — `proof_mode_decision_procedure_leaf_closers` (complete).
**Sources/Inputs**:

Records and reports
- `records/proof-mode.md` (M14b block, lanes, milestone graph)
- `records/theorem-library.md` (`## Countermodels`)
- `docs/development/proof-mode-transition-systems.md` (the division of labour this task follows)

In-repository source read at the paths cited
- `BimodalLib/Countermodel.lean`, `BimodalLib/Countermodel/Lookup.lean`, `BimodalLib/Countermodel/Gates.lean`, `BimodalLib/Index.lean`, `BimodalLib/Subsumption.lean`, `BimodalLib/INDEX.md`
- `FormalSystem/Automation/ProofMode/Close.lean`, `FormalSystem/Automation/ProofMode/Meta.lean`
- `FormalSystem/Metalogic/Decidability/WitnessFamily/Compression/Assembly.lean`
- `BimodalTools/README.md`, `BimodalTools/CanonicalWire/Cert.lean`, `BimodalTools/CanonicalWire/Parse.lean`, `BimodalTools/CanonicalWire/Json.lean`, `BimodalTools/TableauBridge.lean`, `BimodalTools/SentenceExport.lean`
- `lakefile.toml`, `scripts/check-module-invariants.sh` (B3), `scripts/check-proof-mode-error-coverage.sh`
- `docs/user-guide/proof-mode/closing.md`
- `Tests/BimodalLibTest/CountermodelTest.lean`

Compiled probes run in this session
- `./.lake/build/bin/check_certificate` (prebuilt), `./.lake/build/bin/tableau_bridge` (prebuilt)
- `lean_run_code` against `Compression.decidableValidZTime`
- `bash scripts/check-proof-mode-error-coverage.sh`

External repository, re-derived against the live tree rather than carried
- `~/Projects/ModelChecker/oracle/bimodal_logic/` — `cli.py`, `provider.py`, `translation.py`, `serialization.py`, executed

**Artifacts**:
- `specs/967_proof_mode_countermodels_for_unclosed_leaves/reports/01_countermodels-for-unclosed-leaves.md`

**Standards**: report-format.md, subagent-return.md, status-markers.md, artifact-management.md

**Landing Target**: `BimodalLib/ProofMode/Countermodel.lean` (the two in-repository steps as a tactic), `BimodalTools/LeafExport.lean` plus a `lean_exe` root (the ModelChecker channel), `docs/user-guide/proof-mode/closing.md` (the round trip), `Tests/BimodalLibTest/` and `Tests/BimodalToolsTest/` (the fixtures and the `#guard_msgs` pins). One located obstruction is recorded under Findings and Recommendations: the `⊡` arm of the precedence chain has no wire format on either side of the channel and cannot land inside this repository.

## Executive Summary

- **The two halves of the channel are exactly complementary, and this is the single most consequential measurement in this report.** The in-repository tableau's gate bundle is measured `gated: true` at `Base`, `Dense` and `RTime` and `gated: false` at `ZTime` (both `region_label_check` and `temporal_witness_check` come back `false` there, even on `p → ⊥`). The ModelChecker oracle supports `ZTime` **and nothing else** (`supported_frame_classes = frozenset({"ZTime"})`, and `--frame-class Base` exits 1 with `unsupported frame class`). So the tableau grades exactly the three classes the oracle refuses, and the oracle grades exactly the one class the tableau cannot.
- **The full round trip works today, end to end, and was run.** The oracle produced a certificate for `p → □p`; the in-repository `check_certificate` returned `{"status":"countermodel","time":-2,"acceptance":"entailment"}` — the strongest verdict the binary emits, meaning Lean constructed a `WitnessFamily.Refutes` term. One concrete obstacle was measured: the certificate must be re-serialized with `separators=(',',':')` first. Under `json.dumps` defaults the same bytes are rejected with `{"status":"error","message":"expected a decimal numeral"}`.
- **The `⊡` arm of the precedence chain cannot be built in this repository.** `PlusFormula` has no wire format anywhere in `BimodalTools/` or `FormalSystem/` (grep for a Plus encoder/parser returns nothing), and the ModelChecker's `translation.py` enumerates six primitive tags and eleven sugar tags with no `stab` among them. Since the tableau accepts all four `FrameClass` values, `⊡` is the *only* out-of-language case, so part (3) as the description scopes it is unreachable. The honest arm is a stated refusal naming the absent channel.
- **Layering forces the siting, and it is not the proof mode's own directory.** `lakefile.toml` and check B3 forbid `FormalSystem -> BimodalLib` and `FormalSystem -> BimodalTools`; `BimodalLib -> BimodalTools` is forbidden too. The lookup lives in `BimodalLib`, the wire codec in `BimodalTools`. So steps (1) and (2) can only live in `BimodalLib/ProofMode/`, and step (3) can only live in `BimodalTools/`. Nothing can host all three below `BimodalTools`.
- **A cost of that siting, measured:** `check-proof-mode-error-coverage.sh`'s `SITE_DIRS` is exactly `("FormalSystem/Automation/ProofMode", "FormalSystem/Tactic")`, so every `throwError` the new tactic adds is **outside** the gate that currently passes at 210 sites with 0 uncovered. The `#guard_msgs` pins the task requires must be written by hand in `Tests/BimodalLibTest/`, unenforced by that gate.
- **`lclose` must not be touched.** Its three refusal messages are pinned verbatim in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` and credited by the coverage gate; appending a countermodel report to the third one would break both. The diagnostic belongs in a separate tactic that leaves the goal open.

## Context & Scope

M14b asks that a proof-mode leaf no closer proves be answered with a countermodel, under a fixed
precedence: (1) the countermodel half of `BimodalLib`, by its lookup; (2) failing that, the
in-repository tableau, at a stated grade, with an ungated verdict reported as heuristic; (3) only
for a leaf outside the tableau's language, the ModelChecker channel. A countermodel is a
diagnostic and never closes a goal.

Scope of this research: establish where each of the three steps can legally live, what each one
can actually deliver at each frame class, whether the channel in (3) works, and what the done-when
("an export command exists with a test on a non-derivable leaf, and the guide's closing page
documents the round trip") requires. Out of scope: the handshake case study and the
frame-construction lemma, which `docs/development/proof-mode-transition-systems.md` files as
separate follow-on items.

Two constraints from the task bound every recommendation below: the existing acceptance tests
must keep passing unchanged, and every new `throwError` path gets a `#guard_msgs` negative test.

## Findings

### Codebase Patterns

**The lookup is already built and already says it never closes a goal.**
`BimodalLib/Countermodel/Lookup.lean` provides `lookupCountermodel?` and `lookupCountermodelP?`
over both languages, matching an inference up to a renaming of atoms (mutual substitution-instance,
`sameUpToRenaming`). Its own module header states the contract this task implements: "This is the
proof mode's entry point: where a tableau leaves a leaf unclosed, the leaf's inference is looked up
here, and a hit is **reported against the leaf** rather than used to discharge it." Two behaviours
of it bear on the plan:

- The premise list is matched **positionally, in order**, not as a set — the inference is folded by
  `Γ.foldr .imp φ` and matched as one unit so a single assignment threads through. Every landed row
  has an empty premise list today, so the distinction is currently moot.
- The pure lookup takes the rows **as data**. The registry is the set of constants of the entry type
  in the environment, which a compiled function cannot walk, so the environment walk lives in
  meta-code. `BimodalLib/Index.lean`'s `countermodelRows` is that walk, but it returns a printable
  `CountermodelRow` (premises and conclusion only as pretty-printed strings), not values the lookup
  can consume. A new meta-code helper is needed.

**Registry size, read off the generated index.** `BimodalLib/INDEX.md` (generated) records 13
registered countermodels: 11 `semantic`, 1 `certificate`, 1 `gated tableau`; by class, 6 at `Base`,
2 at `Dense`, 3 at `ZTime`, 2 at `RTime`; one of the 13 is an L⁺ row
(`Countermodels.ModalBoolean.Base.cmStabBox`, the `⊡p → □⊡p` refutation). So step (1) does serve a
`⊡` leaf, and is the only step that can.

**The lift from `Expr` to `Formula` has a precedent in the right library.**
`BimodalLib/Subsumption.lean:154` does `unsafe evalExpr Formula (mkConst ``Formula) (← instantiateMVars stmt)`
inside a `try`/`catch`, returning `none` when the expression does not reduce to a closed formula.
That is exactly the shape the new tactic needs, and it means a schematic leaf (one whose formulas
mention local `Formula` fvars) degrades to a stated message rather than crashing. `Close.lean`'s
`groundReify`/`groundSubst` do the same job over fresh reserved atoms but are `private`, so they are
a pattern to copy, not a function to call.

**The goal reader is public and reusable across the library boundary.**
`FormalSystem.Automation.ProofMode.requireJudgment` and the `Judgment` structure
(`formulaType`, `derivation`, `frame`, `context`, `formula`) are public in
`FormalSystem/Automation/ProofMode/Meta.lean`. `BimodalLib -> FormalSystem.Automation` is a legal
edge — the prohibition that exists is `FormalSystem/Theorems/` not importing
`FormalSystem/Automation/`, which is unaffected.

**The gate bundle the `gatedTableau` grade needs is already in `BimodalLib`.**
`BimodalLib.gatesOK φ fc b ord` conjoins the five check flags, the two empty searches and the
root-denial pair over a plain `List SignedFormula`, and `not_genericConsequenceIn_of_gatesOK` is the
bridge. Its header is explicit that **no tableau is rebuilt in the kernel**: soundness rests on the
gates alone. A duplicate bundle lives in `BimodalTools.TableauBridge` because
`BimodalLib -> BimodalTools` is forbidden; `Tests/BimodalLibTest/GateAgreementTest.lean` pins their
agreement.

**`lclose`'s refusal surface is fixed and credited.** `Close.lean` has exactly three `throwError`
sites, quoted verbatim in `docs/user-guide/proof-mode/closing.md`'s "The three refusals" section and
pinned in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`. The third — "lclose cannot close
this leaf: its propositional skeleton is not a tautology, so no propositional closer applies" — is
reused deliberately for both arms' declines "so the closer stays at exactly three refusals with no
new diagnostic site". The entry point for a countermodel report is therefore *after* `lclose`, in a
tactic of its own, not inside it.

### External Resources

**The channel, measured end to end.** Running the live oracle at
`~/Projects/ModelChecker/oracle/bimodal_logic/` on
`{"tag":"imp","left":{"tag":"atom","name":"p"},"right":{"tag":"box","child":{"tag":"atom","name":"p"}}}`
returned `"result": "invalid"` with a `countermodel.certificate` field in the witness-family wire
shape. Piping that field to the prebuilt `./.lake/build/bin/check_certificate` returned:

```
{"status":"countermodel","time":-2,"acceptance":"entailment","echo":"{\"target\":{\"premises\":[]..."}
```

`"acceptance":"entailment"` is the stronger of the two documented values: per
`BimodalTools/README.md`, it means Lean constructed a term of `WitnessFamily.Refutes Γ Δ` for this
target rather than merely deciding four conditions. The echo was present and matched the bytes sent.

**The one measured obstacle in that round trip.** The same certificate, serialized by Python's
`json.dumps` defaults (`", "` / `": "` separators), is **rejected**:
`{"status":"error","message":"expected a decimal numeral"}`. Re-serializing with
`separators=(',',':')` is what makes it accepted. The canonical parser admits no interior
whitespace at all, which `BimodalTools/README.md` states; what is measurably false is
`serialize_countermodel`'s own docstring claim that a caller "can pass this field straight through
with no translation layer" — under the CLI's default dump it cannot. The producing side's claim is
about the *object*, and it holds; it does not hold of the CLI's *bytes*.

**The oracle is `ZTime`-only.** `provider.py:102` is
`supported_frame_classes = frozenset({"ZTime"})`, the CLI's `--frame-class` default is `ZTime`, and
an explicit `--frame-class Base` exits 1 with `Error: unsupported frame class 'Base'. Supported: ['ZTime']`.

**The oracle's input surface is one folded formula, not a `target` object.** `cli.py` takes a single
positional `formula_json`; there is no premises/conclusions input. The `target.premises` and
`target.conclusions` fields appear only on the *returned* certificate, populated by the oracle from
its own semantics objects. So the outward half of this task's export must fold the leaf as
`Γ.foldr Formula.imp σ` and send one formula — exactly as
`docs/development/proof-mode-transition-systems.md` prescribes, though for a different reason than
that report gives (see the correction below).

**No `⊡` channel exists on either side.** `translation.py`'s documented vocabulary is six primitive
tags (`atom`, `bot`, `imp`, `box`, `untl`, `snce`) plus eleven sugar tags (`neg`, `top`, `and`, `or`,
`diamond`, `next`, `prev`, `some_future`, `some_past`, `all_future`, `all_past`); `stab` appears
nowhere in the file. On this side, a grep for a `PlusFormula` encoder, decoder or JSON printer across
`BimodalTools/` and `FormalSystem/` returns nothing. `PlusFormula` is `Formula` plus one constructor,
`stab`, so the gap is exactly one tag wide on each side — but closing it requires a change in the
other repository, which cannot be landed from here.

**Two corrections to carried claims in `docs/development/proof-mode-transition-systems.md`**, both
re-derived here rather than accepted:

1. That report says "`decidableValidZTime` takes empty premises only, so fold first". Read against
   `FormalSystem/Metalogic/Decidability/WitnessFamily/Compression/Assembly.lean`, that is no longer
   the case: `decidableSemanticConsequenceZTime (Γ : Context) (σ : Formula)` is declared at line 207
   and the module header states it "covers `SemanticConsequenceIn FrameClass.ZTime Γ σ` at arbitrary
   finite `Γ`", with `decidableValidZTime` (line 188) and `decidableSemanticConsequenceNil` (line 218)
   as its specializations. The fold is still the right thing to send *to the oracle*, because the
   oracle's CLI takes one formula — not because the Lean procedure requires it.
2. That report presents the tableau as the step-(2) decider without stating that it cannot grade a
   `ZTime` leaf. The gate measurement below is what makes the division of labour in its own
   §"Division of labour with the ModelChecker" incomplete rather than wrong.

**`Compression.decidableValidZTime` is not usable by `decide`, measured.** Two `lean_run_code`
attempts on the smallest interesting formula, `p → ⊥`:

| Attempt | Options | Result |
|---|---|---|
| 1 | `maxHeartbeats 1000000`, default `maxRecDepth` | `maximum recursion depth has been reached` |
| 2 | `maxHeartbeats 1000000`, `maxRecDepth 100000` | `maximum recursion depth has been reached` |

(A third, prior attempt without `letI` failed at instance synthesis, confirming the module's own
note that it is a `def` and not an `instance`.) This matches the module's own honest complexity
statement — `candsCtx` is "roughly `(2^k)^{3B(1 + k)}`" and the cost is the literature's, GKWZ 2003
§6.5's EXPSPACE-hardness lower bound for `PTL × S5`. The consequence for this task: there is **no
in-repository ZTime refutation procedure a tactic can run**, so the certificate grade at `ZTime` can
only come from an externally produced certificate re-checked by `decidableCertifies` — which is
cheap, as the round trip above shows.

**The gate measurement, run on the prebuilt bridge.** `tableau_decide` on `p → ⊥` at each frame
class:

| Frame class | `status` | `region_label_check` | `temporal_witness_check` | `gated` |
|---|---|---|---|---|
| `Base` | `invalid` | true | true | **true** |
| `Dense` | `invalid` | true | true | **true** |
| `ZTime` | `invalid` | **false** | **false** | **false** |
| `RTime` | `invalid` | true | true | **true** |

All other six flags were `true` in every row. `p → □p` at `ZTime` returned `status: timeout`
rather than `invalid`, so the `ZTime` row above is not an artefact of a hard formula: the gates fail
on the most trivially invalid formula available. `BimodalTools/TableauBridge.lean`'s own header
predicts this ("At `"ZTime"` today `region_label_check` and `temporal_witness_check` are measured
`false` on open branches"); this report re-measures it rather than carrying it, because the whole
shape of the recommendation turns on it.

**Layering, read off `lakefile.toml` and check B3.** The header of `lakefile.toml` states, and
`scripts/check-module-invariants.sh`'s B3 asserts, that no module under `FormalSystem/` imports
`BimodalTools.*` or `BimodalLib.*`. `BimodalTools -> FormalSystem` and `BimodalTools -> BimodalLib`
are sanctioned; `BimodalLib -> BimodalTools` "is NOT in use and should not be added". The resulting
siting lattice is forced:

| Step | Needs | Only legal home |
|---|---|---|
| (1) library lookup | `BimodalLib.lookupCountermodel?` | `BimodalLib/` (or above) |
| (2) tableau + gates | `FormalSystem.Metalogic.Decidability`, `BimodalLib.gatesOK` | `BimodalLib/` (or above) |
| (3) wire codec | `BimodalTools.CanonicalWire.encodeFormula`, `printCJson` | `BimodalTools/` only |

`FormalSystem/Automation/ProofMode/` can host none of the three.

**The error-coverage gate's scope, read off its source.**
`scripts/check-proof-mode-error-coverage.sh` sets
`SITE_DIRS = ("FormalSystem/Automation/ProofMode", "FormalSystem/Tactic")` — "named explicitly
rather than reached by a recursive glob" — with `EXPECTATION_ROOTS = ("Tests/BimodalTest/Automation", "Tests/BimodalTest/Syntax")`.
Run in this session the gate reports: 210 in-scope sites, 139 COVERED, 70 UNREACHABLE, 1 DYNAMIC,
**0 uncovered, RESULT: PASS**. A `BimodalLib/ProofMode/*.lean` file is outside both tuples, so the
new tactic's diagnostics neither count toward nor can be credited by this gate.

### Recommendations

Ordered. Each names what lands where, and carries its verification tag.

**R1. Land steps (1) and (2) as one tactic in `BimodalLib/ProofMode/Countermodel.lean`, not in the proof mode's own directory.**
Read the goal with `requireJudgment`, lift `judgment.context` and `judgment.formula` to values with
the `unsafe evalExpr Formula` / `try`-`catch` shape `BimodalLib/Subsumption.lean:154` already uses,
then: walk the environment for `CountermodelEntry` constants and run `lookupCountermodel?` /
`lookupCountermodelP?`; on a miss and a TM goal, run `buildTableau` plus `BimodalLib.gatesOK` as
ordinary compiled Lean inside `MetaM` (no `evalExpr` needed once the formula is a value), reporting
at the `gatedTableau` grade when the bundle is `true` and as an explicitly heuristic verdict when it
is not. Report with `logInfo`, leave the goal untouched, assign nothing.
`[No compiled gate applicable]`

**R2. Do not modify `lclose` or `Close.lean`.**
Its three messages are quoted in `closing.md`, pinned in `ErrorTest.lean`, and credited by the
coverage gate at the 210-site PASS measured above. The new tactic is invoked after `lclose` refuses.
`[VERIFIED: PASS — ran `bash scripts/check-proof-mode-error-coverage.sh`; 210 sites, 0 uncovered, RESULT: PASS, establishing the baseline any edit to that file would have to preserve]`

**R3. Pin the new tactic's refusals by hand in `Tests/BimodalLibTest/`, and state in the module header that the gate does not reach them.**
The task requires a `#guard_msgs` negative test per new `throwError`; `Tests/BimodalLibTest/CountermodelTest.lean`
already uses `#guard_msgs(error) in`, so the idiom is in place. The honest statement to record is
that `check-proof-mode-error-coverage.sh` cannot credit them, with the measurement behind it.
`[VERIFIED: PASS — the gate's own `SITE_DIRS` tuple, read at `scripts/check-proof-mode-error-coverage.sh:128`, is exactly the two `FormalSystem/` directories, so a `BimodalLib/ProofMode/` site is out of scope by construction; the gate's 210-site PASS is unchanged by adding one]`

**R4. Land step (3) in `BimodalTools/`, as a tactic that emits the oracle query plus a `lean_exe` round-trip driver, and scope its trigger to what the channel can actually serve.**
The outward half folds the leaf as `Γ.foldr Formula.imp σ` (because the oracle CLI takes one
formula, not a `target`) and prints it through `encodeFormula` and `printCJson`. The inward half is
already built: `lake exe check_certificate`. The driver must re-serialize the oracle's
`countermodel.certificate` field compactly before piping it.
`[VERIFIED: PASS — ran the full round trip: live oracle on `p → □p` produced a certificate; `./.lake/build/bin/check_certificate` on the compactly re-serialized bytes returned `{"status":"countermodel","time":-2,"acceptance":"entailment"}`. The same bytes under `json.dumps` defaults returned `{"status":"error","message":"expected a decimal numeral"}`, so the compaction step is required, not cosmetic]`

**R5. Report a `⊡` leaf with a stated refusal naming the absent channel; do not attempt an export for it.**
This replaces the description's step (3) for the `⊡` case, which cannot be implemented from this
repository. The refusal gets its own `#guard_msgs` pin, and the `BimodalLib` row
`Countermodels.ModalBoolean.Base.cmStabBox` demonstrates that step (1) is the one step a `⊡` leaf
can still be served by.
`[VERIFIED: FAIL — the gate here is the ModelChecker's own tag reader. `translation.py` enumerates six primitive and eleven sugar tags with no `stab`; a grep for any `PlusFormula` encoder/decoder/printer across `BimodalTools/` and `FormalSystem/` returns nothing. An export of a `⊡` leaf therefore cannot be accepted by the consumer. Revised to: emit a stated refusal naming the absent `stab` tag and pointing the reader at the library lookup, and file the two-sided wire extension as a separate record rather than attempting it here]`

**R6. Document the round trip in `docs/user-guide/proof-mode/closing.md`, and correct two of its neighbours' claims while there.**
The page is the done-when's named home. Add a section stating the precedence, the frame-class
complementarity table measured above, the compaction requirement, and the `⊡` refusal. The two
corrections: `closing.md`'s own "Which decision procedures can close a leaf" table lists
`Compression.decidableValidZTime` as "verdict only ... semantic" without recording that it is not
reachable by `decide` at any size, and `docs/development/proof-mode-transition-systems.md` states
the empty-premises restriction that `decidableSemanticConsequenceZTime` lifts.
`[VERIFIED: PASS — the `decide` unreachability was measured twice via `lean_run_code` (recursion-depth exhaustion at default and at `maxRecDepth 100000`); `decidableSemanticConsequenceZTime (Γ : Context) (σ : Formula)` is declared at `FormalSystem/Metalogic/Decidability/WitnessFamily/Compression/Assembly.lean:207`]`

**R7. Widen step (3)'s trigger, or accept that every `ZTime` leaf gets only a heuristic verdict — this is the one question the artifacts cannot settle.**
As the description scopes it, the channel fires only for a leaf outside the tableau's language.
Measured, the tableau accepts all four `FrameClass` values, so the only such leaf is a `⊡` one, which
R5 shows has no channel — leaving the channel, which works, unused, while every `ZTime` leaf (the
class the entire transition-system line is sited at) falls to step (2)'s ungated heuristic arm. The
natural repair is to read step (3)'s trigger as "a leaf the tableau cannot grade", which at `ZTime`
is every leaf. This amends the precedence M14b states, so it is recorded as a decision for the user
rather than taken here; R4's done-when ("an export command exists with a test on a non-derivable
leaf") is satisfiable under either reading, because the command can be user-invoked on any TM leaf
independently of where it sits in the automatic chain.
`[VERIFIED: PASS — the complementarity is measured on both sides: the four-row gate table above (`gated: false` at `ZTime` alone), and `provider.py:102`'s `supported_frame_classes = frozenset({"ZTime"})` confirmed by `--frame-class Base` exiting 1]`

## Decisions

- **The diagnostic is a new tactic, not an extension of `lclose`.** Forced by three independent
  constraints: a countermodel must leave the goal open; `lclose`'s three messages are pinned and
  credited; and `lclose`'s library cannot import the lookup.
- **Steps (1)+(2) land in `BimodalLib/ProofMode/`, step (3) in `BimodalTools/`.** Forced by the
  import lattice. The split is clean because step (3) is the out-of-reach arm anyway, so no single
  tactic needs all three.
- **Compiled evaluation is admitted in the diagnostic and only there.** `buildTableau` is
  `termination_by`-recursive and so kernel-irreducible; the proof mode's refusal of compiled
  evaluation (`closing.md`) is a rule about what may stand in for a *derivation*. A diagnostic that
  assigns no proof term puts nothing in the trust base, so running the tableau natively in `MetaM`
  is admissible. This must be stated in the module header rather than left implicit.
- **The `gatedTableau` grade is reported, not registered.** The tactic prints the gate flags and
  names the bridge theorem, exactly as `TableauBridge`'s `"gated": true` "licenses exactly one
  claim". Constructing a kernel term and registering a `CountermodelEntry` is the library's own
  bulk-admission work, which `records/theorem-library.md` records as blocked on the pipeline
  emitting open branches.
- **A schematic leaf degrades with a stated message rather than being ground-reified.** Grounding
  over fresh atoms would be sound as a diagnostic, but `groundReify` is `private` to `Close.lean`
  and duplicating it buys a case that no fixture needs yet. Record the degradation; do not build it.

## Risks & Mitigations

- **The channel depends on an external working copy.** The round trip above ran against
  `~/Projects/ModelChecker` on this machine. Mitigation: the `lean_exe` driver takes the certificate
  on stdin and never invokes the oracle itself, so the in-repository test is a fixture-driven
  `check_certificate` round trip with a stored certificate — reproducible without the other
  repository. Keep the live-oracle run as a documented manual step in `closing.md`, not a test.
- **The compaction requirement is easy to regress and silent when it does.** A consumer that
  forgets it gets `expected a decimal numeral`, which reads like a malformed-number bug rather than
  a whitespace one. Mitigation: state it in `closing.md` in the same sentence as the field name, and
  include a negative fixture with the pretty-printed bytes asserting that exact message.
- **The `⊡` refusal will look like an unfinished feature.** Mitigation: the message names the one
  missing tag on each side and points at the library lookup, and the two-sided wire extension is
  filed as its own record with the grep measurement attached.
- **`BimodalLib` is absent from `defaultTargets`.** A diagnostic tactic there is not available to
  anyone who runs a bare `lake build`. This is honest — a diagnostic is tooling — but it must be
  said in `closing.md`, since that page documents the proof mode, whose library is `FormalSystem`.
- **Positional premise matching in the lookup.** Every landed row has empty premises, so a leaf with
  a non-empty context can only ever miss on step (1) today. Mitigation: state it where the tactic's
  miss is reported, so a user does not read a miss as "the library has nothing like this".
- **The `ZTime` gate failure is a fact about the current `.ZTime` rules, not a theorem.** If those
  rules change, the complementarity in R7 changes with them. Mitigation: the plan's verification
  criteria should re-run the four-row gate table rather than cite this report's copy of it.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task adds elaborator and tooling surface; it
  discharges no proof goal, so there was no goal state against which to survey
  `simp`/`omega`/`aesop`/`decide`. The compiled probes that stand in for a tactic survey here are the
  `decide` feasibility measurement on `Compression.decidableValidZTime` and the four-class gate
  table, both reported under Findings.

## Context Extension Recommendations

- **Topic**: The import lattice as a *siting* constraint on new tactics.
  **Gap**: `lakefile.toml`'s header and check B3 state the import prohibitions, and
  `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md` covers gate collisions,
  but nothing records the derived fact that a tactic needing both the results library and the
  tooling library has exactly one legal home, and that it is not the proof mode's own directory.
  **Recommendation**: add a short section to
  `.claude/context/project/lean4/patterns/plan-authoring-gate-collisions.md` naming the three-library
  lattice and the resulting siting table, so a later plan does not start by proposing
  `FormalSystem/Automation/ProofMode/` and discover B3 at build time.

- **Topic**: Coverage-gate scope as a planning input.
  **Gap**: `check-proof-mode-error-coverage.sh`'s `SITE_DIRS` is narrow by deliberate design, and a
  plan that adds `throwError` sites outside it will satisfy the gate trivially while meeting none of
  its intent.
  **Recommendation**: record in the same file that the gate's denominator is two directories wide,
  so "the error-coverage gate passes" is never read as evidence about a diagnostic sited elsewhere.

## Appendix

### Commands run in this session

```
./.lake/build/bin/tableau_bridge          # tableau_decide on p → ⊥ at Base/Dense/ZTime/RTime
./.lake/build/bin/check_certificate       # on the oracle certificate, pretty and compact
bash scripts/check-proof-mode-error-coverage.sh
lean_run_code                             # Compression.decidableValidZTime via letI + decide, ×2
python3 (ModelChecker oracle)             # bimodal_logic.cli check, ZTime and Base
```

### Carried figures, marked

- `CARRIED-UNVERIFIED` (source: `records/theorem-library.md`) — "1,047 distinct gated statements" in
  the pipeline, "2,981 gated refutations" in the countermodel half, "~70 wrapped source lines per
  row", "~73,000 lines across some fifty files". Not re-measured; they bear on the library's bulk
  admission, which this task does not touch.
- `CARRIED-UNVERIFIED` (source: `docs/user-guide/proof-mode/closing.md`) — `lclose`'s
  `maxDistinctLeaves` ceiling of 15 and the 13/14/15-leaf timing figures. Not re-measured; cited
  only to establish that `lclose`'s refusal surface is fixed.
- The 13-row registry census is read off `BimodalLib/INDEX.md`, a generated file, in this session.
  That is a live read rather than a carried figure, but it is one step removed from the environment:
  the index is regenerated, not continuously validated, so a plan that depends on the row count
  should re-run the index walk.

### References

- `records/proof-mode.md` — M14b: Refutation of unclosed leaves; lanes; the milestone graph
- `records/theorem-library.md` — `## Countermodels`, the two unimplemented parts
- `docs/development/proof-mode-transition-systems.md` — §"Division of labour with the ModelChecker", and "The transition-system export path" follow-on item this task is
- `docs/user-guide/proof-mode/closing.md` — the three refusals; the 25-row decision-procedure table
- `BimodalLib/Countermodel/Lookup.lean` — the lookup, and its "this never closes a goal" header
- `BimodalLib/Countermodel/Gates.lean` — `gatesOK`, `not_genericConsequenceIn_of_gatesOK`
- `BimodalTools/README.md` — the certificate re-verification protocol, `acceptance`, `echo`
- `BimodalTools/TableauBridge.lean` — the `"gates"` key and what `"gated": true` licenses
- `FormalSystem/Metalogic/Decidability/WitnessFamily/Compression/Assembly.lean` — the ZTime procedures and their honest complexity statement
- `lakefile.toml`, `scripts/check-module-invariants.sh` — the one-way library splits
- `scripts/check-proof-mode-error-coverage.sh` — `SITE_DIRS`, `EXPECTATION_ROOTS`, the manifest contract
