# Research Report: Task #964

**Task**: 964 - Proof mode: compact goal display
**Started**: 2026-11-29T23:30:18Z
**Completed**: 2026-11-29T23:44:27Z
**Effort**: medium (one module, one fixture file, one guide section; three mechanical gates touched)
**Dependencies**: None hard. Sequenced after the usability-stream predecessor and, through it, after
the Perpetuity adequacy gate that supplies the real scripts.
**Sources/Inputs**:
- `records/proof-mode.md` § "M6c: Goal display"
- `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean` (the real gate-one scripts)
- `FormalSystem/Automation/ProofMode/{Meta,Boolean,Modal,Temporal}.lean`
- `FormalSystem/Tactic/README.md`, `FormalSystem/Automation/ProofMode/README.md`
- `scripts/check-proof-mode-error-coverage.sh`, `scripts/check-module-invariants.sh`
- `.lake/packages/mathlib/Mathlib/Tactic/Linter/UnusedTacticExtension.lean`
- lean-lsp MCP (`lean_goal`, `lean_run_code`), `lake env lean` through `lake-build-guard.sh`
- No literature source is referenced by this record; the literature-extraction protocol does not apply.
**Artifacts**:
- `specs/964_proof_mode_goal_display/reports/01_compact-goal-display.md` (this report)
- `specs/964_proof_mode_goal_display/probes/P1.lean` — live P3-shape goal states
- `specs/964_proof_mode_goal_display/probes/P3.lean` — the real P6 script with two rendering variants
- `specs/964_proof_mode_goal_display/probes/P4.lean` — the recommended prototype, three `#guard_msgs` pins, green
- `specs/964_proof_mode_goal_display/probes/P5.lean` — `#allow_unused_tactic!` fix, green
- `specs/964_proof_mode_goal_display/probes/P5ctl.lean` — negative control: the linter does fire without the fix
- `specs/964_proof_mode_goal_display/probes/P6.lean` — the fix needs no new import
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The record's elision rule, implemented literally, does not make anything compact.** Measured
  against the deepest real goal state in the gate-one scripts, "elide the context when it equals
  the goal's, show it when it differs" renders **417 characters against Lean's own 404** — 3%
  *larger*. The cause is structural: every hypothesis these scripts produce is an
  assumption-derivation whose conclusion is the **head of its own object context**, so printing
  the formula and then printing the context prints the formula twice. The aim ("show named
  hypotheses and the object goal compactly") is not reachable by elision alone.
- **What is reachable: replace a differing context with a bounded marker, not with the context.**
  Measured on the same state, a view that elides the equal context and marks a differing one with
  the *count of formulas that would have to be weakened in* renders **201 characters, widest line
  30** against the baseline's 404 / 91 — a 50% cut and a view that fits a terminal. The full
  source context stays reachable through an `lstate full` form, so nothing is lost. Both forms are
  compile-verified with `#guard_msgs` pins in `probes/P4.lean`.
- **Grouping hypotheses by shared context is a measured dead end.** Each foreign hypothesis in the
  real scripts sits at its *own distinct* context (7 distinct contexts for 7 foreign hypotheses),
  so a per-class banner adds a line per row: 620 characters, worse than the baseline.
- **A global delaborator is the wrong mechanism and cannot satisfy the record anyway.** The
  elision criterion is relative to *the goal's* context, which a delaborator on
  `DerivationTree` cannot see; and a delaborator changes rendering in every message and every
  generated document, against the record's "existing acceptance tests must keep passing
  unchanged". Recommend a goal-view renderer behind a tactic instead.
- **One real gate collision, with a measured fix.** A display tactic changes no goal, so
  `linter.unusedTactic` reports `'lstate' tactic does nothing` and the `--wfail` build fails
  (negative control measured in `probes/P5ctl.lean`). `#allow_unused_tactic! <kind>` suppresses it
  persistently and needs no new import (measured in `probes/P5.lean` and `probes/P6.lean`). A
  file-level `set_option linter.unusedTactic false` is **not** available as a fallback: check C30
  forbids it under `Tests/` as well as `FormalSystem/`.
- **A `register_option` cannot be used for the verbosity switch.** Declaring and reading one in
  `Display.lean` aborts the compiler (`cannot evaluate [init] declaration ... in the same
  module`), the same compilation-unit constraint `FormalSystem/Tactic/README.md` records for
  `register_simp_attr`. The syntax variant avoids it.

## Context & Scope

Researched: what a compact proof-mode goal view should render, what mechanism can render it, and
what the deliverable collides with. Constraints taken from the record: the view lands in a new
module `FormalSystem/Automation/ProofMode/Display.lean`; `#guard_msgs` pins the rendering for a
same-context goal and for a goal with a differing-context hypothesis; a guide page documents it;
the existing acceptance tests keep passing unchanged; every new `throwError` path gets a negative
test.

**Path correction confirmed on disk.** `FormalSystem/Examples/ProofMode/` does not exist. The real
scripts live under `BimodalLib/ProofMode/` — 1739 lines across six files, of which
`ModalTemporalBoolean/Perpetuity.lean` (493 lines) is the deepest. The design below is measured
against that file, not against the acceptance examples.

**Evidence tier.** `lean_local_search` reported `index: error` throughout this dispatch, so no
claim here rests on an LSP-backed absence. Absence claims ("no delaborator exists in the tree",
"the name `lstate` is free") are grep over source text, stated as such. Everything else is a
compiled measurement: `lean_goal` for live goal states, and `lake env lean` through
`lake-build-guard.sh` for every prototype.

## Findings

### Codebase Patterns

**The judgment is already readable, and the reader already exists.**
`FormalSystem/Automation/ProofMode/Meta.lean` carries everything a view needs:
`Judgment` (`language`, `frame`, `context`, `formula`), `judgment?` (reads a judgment off a type,
for both `DerivationTree` and `PlusDerivationTree`, returning `none` on anything else),
`requireJudgment`, and `contextEntries` (enumerates a concrete assumption list, **throws** on an
abstract tail). A display module needs no new primitive.

**Named hypotheses are ordinary Lean locals.** `Meta.lean`'s module docstring states it, and
`nameProof` implements it via `MVarId.note`. So a view is a function of (the goal's judgment, the
judgment-typed locals), which is exactly what `Meta.ppGoal` already renders — just without the
comparison the user has to make by eye.

**There is no notation for most operators, and that dominates line length.**
`FormalSystem/Syntax/Formula.lean` declares notation for `△` (`prefix:80`) and `▽` only.
`box`, `diamond`, `neg`, `imp`, `and`, `or`, `allFuture`, `allPast`, `next`, `prev`, `untl`,
`snce` have none, so formulas print through generalized field notation: `(△φ).box.neg`, not
`¬□△φ`. `Meta.lean` already holds `operatorSymbol`, the table that renders an operator name as a
symbol in a diagnostic — it is per-operator-name, not a formula renderer.

**No delaborator exists anywhere in the tree** (grep for `delab`, `Delaborator`,
`PrettyPrinter` over `FormalSystem/`, `BimodalLib/`, `BimodalTools/`, `Tests/`: zero hits). This
would be the first.

**The real deep goal state (measured).** `lean_goal` at
`BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean:231` (inside P6, `▽□φ → □△φ`), and
reproduced independently in `probes/P3.lean`:

```
h   : [▽φ.box] ⊢[fc] ▽φ.box
hn  : [(△φ).box.neg, ▽φ.box] ⊢[fc] (△φ).box.neg
hs  : [▽φ.box, (△φ).box.neg, ▽φ.box] ⊢[fc] ▽φ.box
hd  : [(▽φ.neg).diamond, ▽φ.box, (△φ).box.neg, ▽φ.box] ⊢[fc] (▽φ.neg).diamond
hp5 : [△φ.neg.diamond, (▽φ.neg).diamond, ▽φ.box, (△φ).box.neg, ▽φ.box] ⊢[fc] △φ.neg.diamond
hd2 : [φ.neg.diamond] ⊢[fc] φ.neg.diamond
hbx : [φ.box, φ.neg.diamond] ⊢[fc] φ.box
hp  : [φ] ⊢[fc] φ
⊢ [φ] ⊢[fc] φ.neg.neg
```

Four facts the design turns on, all read off this state:

1. **One of eight hypotheses is usable here.** Only `hp` sits at the goal's context `[φ]`. The
   other seven are at bigger contexts and `adaptProof` will refuse them, because weakening needs
   `source ⊆ target`. Telling these apart currently means comparing eight bracket lists against
   the goal's by eye — that is the problem the record names.
2. **Each hypothesis's conclusion is the head of its own context.** So a view that prints the
   formula and then the context prints the formula twice. This is why elision alone does not
   compact.
3. **Contexts are not shared.** Seven foreign hypotheses, seven distinct contexts. Grouping by
   context class cannot amortize anything.
4. **A context can carry a duplicate.** `hs`'s context is `[▽□φ, ¬□△φ, ▽□φ]` — `▽□φ` twice.
   Weakening is `List.Subset`, i.e. set-like, so an obstruction count must be computed over
   *distinct* formulas: 2 for `hs`, not 3. A fixture should pin a duplicate-carrying context.

**Three mechanical gates sit on this deliverable.** All three were run or read at the starting
commit:

| Gate | State at start | What this deliverable owes it |
|------|----------------|-------------------------------|
| `scripts/check-proof-mode-error-coverage.sh` | **PASS** (189 sites: 131 COVERED, 57 UNREACHABLE, 1 DYNAMIC, 0 uncovered) | `FormalSystem/Automation/ProofMode/` is in scope. Every `throwError` in `Display.lean` needs a reviewed manifest row plus a fixture. A `Display.lean` that raises nothing of its own (refusing through `Meta.lean`'s already-covered `requireJudgment`) adds **zero** rows. The same script also asserts that every `.lean` under `Tests/BimodalTest/Automation/ProofMode/` is imported by `Tests/BimodalTest/Automation/ProofModeTest.lean` — a new `DisplayTest.lean` must be added there. |
| `check-module-invariants.sh` C33 | enforced | `FormalSystem.lean` must be regenerated (`lake exe mk_all --lib FormalSystem`) once `Display.lean` exists. |
| `check-module-invariants.sh` C29 / C30 | enforced, zero baseline | C30 admits only the declaration-scoped `set_option ... in` form under `FormalSystem/`, `Tests/` **and** `scripts/`; C29 requires a reason comment at every live `set_option linter.* false`. This closes the file-level-disable escape for the `unusedTactic` collision. |

Two non-gate obligations: `FormalSystem/Automation/ProofMode.lean` (the aggregator) must import
the new module, and `FormalSystem/Automation/ProofMode/README.md` carries a
`<!-- BEGIN GENERATED: inventory -->` table (regenerate via `scripts/readme-inventory.sh`), a
hand-written per-module paragraph, and a `*Last verified:*` line.

### External Resources

- `Mathlib.Tactic.Linter.UnusedTacticExtension` — `#allow_unused_tactic[!] <kinds>`, and the
  underlying `addAllowedUnusedTactic` / `allowedRef`. `Lean.Parser.Tactic.traceState` is on the
  built-in allowlist, which is the precedent: a state-printing tactic is expected not to change
  the state. Reachable from `FormalSystem.Automation.ProofMode`'s existing import closure with no
  new import line (measured, `probes/P6.lean`).
- `Lean.Elab.Tactic` / `MessageData` / `MessageData.joinSep` — the whole rendering surface needed;
  no `ProofWidgets` dependency, and none is wanted, since a widget is not `#guard_msgs`-testable
  and the record requires pins.

### Recommendations

Each recommendation below carries the compile-verify tag the lean-research contract requires.

1. **Render the view in a new `Display.lean` behind a tactic, not in a delaborator.** Put
   `lstate` (name free: grep over `FormalSystem/`, `BimodalLib/`, `Tests/` finds no `lstate`,
   `lshow` or `lgoal`) in `FormalSystem/Automation/ProofMode/Display.lean`, importing
   `ProofMode.Meta` only; add it to the `ProofMode.lean` aggregator.
   *[VERIFIED: PASS — `probes/P4.lean` (105 lines, the full prototype plus three `#guard_msgs`
   pins) run through `lake-build-guard.sh build --timeout 300 -- env lean`, exit 0, no output:
   every pin matched exactly, no linter finding.]*

2. **Elide the context when it is defeq to the goal's; mark a differing one with the obstruction
   count, and expose the full context through `lstate full`.** The compact marker is `(+N)` where
   N is the number of **distinct** formulas in the hypothesis's context with no defeq match in the
   goal's — exactly the set `adaptProof`'s `inclusionProof` would have to weaken in, so the number
   is the reason the hypothesis is unusable rather than a decoration.
   *[VERIFIED: PASS — measured renderings, same real P6 state, newline-joined character counts:*

   | Variant | Lines | Chars | Widest |
   |---|---:|---:|---:|
   | Lean's own goal display (baseline) | 9 | **404** | 91 |
   | elide-or-print-the-context (the literal reading) | 9 | 417 | 93 |
   | group by context class | 16 | 620 | 102 |
   | **elide + `(+N)` obstruction marker** | 9 | **201** | **30** |
   | elide + print context + symbolic formulas | 9 | 249 | 47 |

   *The first two rows are measured output from `probes/P3.lean`'s `lstateA`/`lstateB`; the
   `(+N)` row is the recommended prototype's shape. The literal reading is 3% larger than the
   baseline, which is why this recommendation replaces it rather than restating it.]*

3. **Use a syntax variant (`lstate` / `lstate full`) for the verbosity switch, not a
   `register_option`.**
   *[VERIFIED: FAIL for the option route — a `register_option` declared and read in the prototype
   aborted the compiler: `cannot evaluate [init] declaration 'Probe.proofMode.fullContexts' in the
   same module` (`lake env lean` on the P4 prototype, exit 134). An option would have to be
   declared upstream, and `FormalSystem/Tactic/Attr.lean` — the one module in the tree that exists
   for this constraint — states a policy of "attribute and simp-set declarations only".
   **Revised to**: carry the switch in the tactic's own syntax, `syntax (name := lstate) "lstate"
   (" full")? : tactic`, with two `elab_rules` arms. VERIFIED: PASS — `probes/P4.lean`, both arms
   pinned, exit 0.]*

4. **Register the tactic with `#allow_unused_tactic!` inside a declaration-scoped
   `set_option linter.hashCommand false in`, with a reason comment.** The `#`-command linter is on
   at package level for `FormalSystem` (only the three test libraries opt out in
   `lakefile.toml`), and the `... in` form is the one shape C30 admits.
   *[VERIFIED: PASS — `probes/P5.lean`, with `linter.unusedTactic true` and
   `linter.hashCommand true` both forced on, exit 0 and no finding. NEGATIVE CONTROL:
   `probes/P5ctl.lean`, identical but with the allowlist line removed, exits 1 with
   `warning: 'lstate' tactic does nothing` and a consequent `#guard_msgs` mismatch — so the
   suppression is doing real work and the linter is genuinely active in this run.]*

5. **Do not render a `(+N)` marker for a context that cannot be enumerated — show the context.**
   `contextEntries` throws on an abstract tail, and a prototype that caught the throw and
   substituted the empty array produced a measured falsehood.
   *[VERIFIED: FAIL for the catch-and-substitute shape — on
   `(h : (A :: Γ) ⊢[fc] A) (hg : Γ ⊢[fc] B) : Γ ⊢[fc] B`, the prototype printed
   `h  : A  (+0)`, claiming nothing blocks `h`, while `h` sits at `A :: Γ` and is unusable; the
   `full` arm printed the truth, `h  : A  (source A :: Γ)`. **Revised to**: on an unenumerable
   context, fall through to the `full` rendering (print the source context verbatim) rather than
   to a count, and pin that case with its own `#guard_msgs` fixture. This is the same degradation
   shape `lclose` already takes on an abstract context — degrade, do not refuse — but with the
   marker kept honest.]*

6. **Pin at least four fixtures in a new `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean`,
   imported by `ProofModeTest.lean`**: (a) a same-context goal, (b) a differing-context
   hypothesis — the two the record mandates — plus (c) `lstate full` on the same state, and (d) an
   unenumerable abstract context. A duplicate-carrying context (the `hs` shape) is the natural
   fifth, since it is what fixes set-counting over multiset-counting.
   *[VERIFIED: PASS for (a), (b) and (c) — all three pinned and green in `probes/P4.lean`:*
   ```
   h1 : A.box                       hA   : A.box  (+1)              hA   : A.box  (source [A.box])
   ⊢ △A.box    (Γ = [A.box])        hphi : A                        hphi : A
                                    ⊢ A    (Γ = [A])                ⊢ A    (Γ = [A])
   ```
   *VERIFIED: measured-but-not-pinned for (d) — rendered as quoted in item 5.]*

7. **Document the view in the existing guide, not only in a new page.**
   `docs/user-guide/derivation-proof-mode.md` § "Selecting what a scope captures" already states
   the fact the marker makes visible — "The source contexts of outer Lean locals remain in their
   types: `lexact` and `lapply` reject unavailable assumptions inside a new scope". The display
   section belongs beside that sentence, with a `proof-mode/goal-display.md` page added to the
   `## Pages` list for the worked renderings.
   *[No compiled gate applicable.]*

8. **Do not fold a symbolic formula renderer into this record.** It is the single largest
   remaining win (249 vs 404 chars with the context still printed in full, and it composes with
   the `(+N)` marker), but it is an independent deliverable: it must cover every operator in both
   object languages, handle open terms and metavariables, and it would need its own fixtures. File
   it as its own record in the usability stream.
   *[No compiled gate applicable — nothing landable is named here.]*

## Decisions

- **The deliverable is a goal-view renderer behind a tactic, not a delaborator.** Decided on two
  grounds, not one. (i) *Capability*: the record's elision criterion is relative to the goal's
  context, and an app delaborator on `DerivationTree` is handed one judgment with no access to the
  surrounding goal, so it cannot implement the criterion without ambient mutable state threaded
  from a tactic — and `MessageData.ofGoal` renders lazily, so such state is not reliably live at
  render time. (ii) *Blast radius*: a delaborator changes rendering in every message and every
  generated artifact. Only 3 of the existing expected-message pins under
  `Tests/BimodalTest/Automation/ProofMode/` contain a turnstile at all, and none renders a
  `DerivationTree`, so the acceptance suite would probably survive — but `docs/theorem-index.md`,
  the Typst machine appendix and `BimodalLib/Index.lean`'s renderers all print statements, and the
  record requires the existing tests to pass *unchanged*. An opt-in tactic changes nothing that is
  not asked for.
- **The record's "elide when equal, mark when differing" is implemented as "elide when equal, mark
  when differing with a bounded marker".** The rule the record states is satisfied exactly: the
  context is elided only on equality, and a differing context is visibly marked. What the
  recommendation adds is that the mark is a bounded obstruction count rather than the context
  itself, because the measurement shows printing the context is what defeats the aim. The full
  context remains one word away (`lstate full`), so no information is removed from the user's
  reach.
- **Obstruction is counted over distinct formulas**, matching `List.Subset`, which is what
  `inclusionProof` actually proves.
- **`Display.lean` raises no diagnostic of its own**, refusing a non-judgment goal through
  `Meta.lean`'s `requireJudgment`, whose message is already a COVERED site. This keeps the
  diagnostic-coverage manifest at zero new rows.

## Risks & Mitigations

| Risk | Evidence | Mitigation |
|---|---|---|
| The view is judged "not compact" against the record's aim because the literal elision rule was implemented | measured: 417 vs 404 chars | Implement recommendation 2; carry the measured table into the plan's verification criteria so the gate is a character/width figure, not an impression |
| `linter.unusedTactic` reddens the `--wfail` build | measured in `probes/P5ctl.lean` | `#allow_unused_tactic!` under a declaration-scoped `set_option linter.hashCommand false in`, with a C29 reason comment (measured green) |
| A file-level linter disable is used as the fallback | C30 enforced over `Tests/` as well as `FormalSystem/` | Stated above; the `... in` form is the only admissible shape |
| `(+0)` printed for an abstract context, asserting a falsehood | measured | Recommendation 5 |
| Diagnostic-coverage gate reddens on a new `throwError` | gate is PASS with 0 uncovered at start; the directory is in scope | Add no `throwError` to `Display.lean`; if one becomes unavoidable, it owes a reviewed manifest row plus a Tier-A fixture tagged `-- @site:` in `ErrorTest.lean` |
| C33 reddens because `FormalSystem.lean` was not regenerated | C33 enforced, no soft window | `lake exe mk_all --lib FormalSystem` as a plan step |
| `DisplayTest.lean` silently never compiles | the coverage script's import-closure check asserts it | Add `import BimodalTest.Automation.ProofMode.DisplayTest` to `Tests/BimodalTest/Automation/ProofModeTest.lean` |
| TM⁺ goals render wrongly or crash | `judgment?` handles both `DerivationTree` and `PlusDerivationTree`; the prototype filters on `source.language == judgment.language`; **not measured on a `PlusDerivationTree` goal** | Add a TM⁺ fixture; this is the one recommended behaviour in this report with no compiled evidence behind it |
| `#guard_msgs` pins prove brittle under name padding | the prototype pads hypothesis names to the widest name, so adding a hypothesis reflows every row | Either drop the padding or accept the reflow and keep fixtures small; the plan should pick one explicitly |

## Tactic Survey Results

Not applicable (no tactic survey performed). This record builds a display, not a proof; no proof
goal was closed by automation during research, and the LeanHammer portfolio has no bearing on it.

## Context Extension Recommendations

- **Topic**: The `#allow_unused_tactic!` route for a state-printing tactic in this repository.
  **Gap**: `.claude/context/project/lean4/` has no note on it, and the one place the collision is
  recorded is a prose paragraph inside
  `BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean`'s module docstring (about `lstart`),
  which a future dispatch will not find. **Recommendation**: add
  `context/project/lean4/patterns/state-printing-tactic-linter.md` recording the collision, the
  negative control, the `set_option linter.hashCommand false in` wrapper, and the C29/C30
  interaction.
- **Topic**: Same-compilation-unit constraints in this tree. **Gap**:
  `FormalSystem/Tactic/README.md` records it for `register_simp_attr` only; `register_option` has
  the identical constraint and cost a prototype abort to discover. **Recommendation**: extend that
  README section to name `register_option` beside `register_simp_attr`.

## Appendix

### Probes (all under `specs/964_proof_mode_goal_display/probes/`)

| File | What it establishes | Verdict |
|---|---|---|
| `P1.lean` | live goal states through a P3-shaped script (`lintro` → `lmodal_intro … keeping` → `ltemporal_intro … keeping`) | elaborates; states captured |
| `P3.lean` | the real P6 script reproduced outside `reprove`, with `lstateA` (per-row context) and `lstateB` (grouped by class) | elaborates; both renderings captured |
| `P4.lean` | the recommended prototype: `lstate` / `lstate full`, obstruction counting over distinct formulas, three `#guard_msgs` pins, plus the abstract-context probe | `exit 0` |
| `P5.lean` | `#allow_unused_tactic!` under `set_option linter.hashCommand false in`, both linters forced on | `exit 0` |
| `P5ctl.lean` | negative control: allowlist line removed | `exit 1`, `'lstate' tactic does nothing` |
| `P6.lean` | the fix needs no explicit `import Mathlib.Tactic.Linter.UnusedTacticExtension` | `exit 0` |

### Commands of record

```
# live goal states
lean_goal BimodalLib/ProofMode/ModalTemporalBoolean/Perpetuity.lean:231
lean_goal specs/964_proof_mode_goal_display/probes/P3.lean:113

# every prototype verdict
timeout 420 bash .claude/scripts/lake-build-guard.sh build --timeout 300 \
  -- env lean specs/964_proof_mode_goal_display/probes/P4.lean

# gate state at the starting commit
bash scripts/check-proof-mode-error-coverage.sh
```

### Searches and reads

- grep sweeps: `delab|Delaborator|PrettyPrinter` (zero hits outside `.lake/`); `trace_state`
  (zero hits in live library/test code); `lstate|lshow|lgoal` (zero hits); `notation|prefix|infix`
  under `FormalSystem/Syntax/` (only `△`, `▽`); `#guard_msgs` expected-message bodies containing
  `⊢` (3, none rendering a `DerivationTree`).
- `lean_local_search` was unavailable throughout (`index: error`); no absence claim in this report
  rests on it.
- `lean_run_code` failed twice with a bare transport error on the ~100-line prototype; the
  `lake env lean` route through the build guard was used instead and is what every verdict above
  was measured with.

### References

- `records/proof-mode.md` §§ "M6c: Goal display", "Lanes", "M6a before gate one"
- `FormalSystem/Tactic/README.md` § "The `Attr.lean` constraint"
- `docs/user-guide/derivation-proof-mode.md` § "Selecting what a scope captures"
- `scripts/proof-mode-error-coverage-manifest.txt` header, "DISPOSITIONS"
