# Research Report: Task #986

**Task**: 986 - Proof mode views report swallowed view error
**Started**: 2026-11-27T17:42:00Z
**Completed**: 2026-11-27T17:49:00Z
**Effort**: small — one handler rewrite (~25 lines) plus two negative tests; no statement or tactic syntax changes
**Dependencies**: None. Lands before `proof_mode_views_tier` (969), which edits the same file.
**Sources/Inputs**:
- `FormalSystem/Tactic/FormulaViews.lean` (the handler under repair)
- `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean` (the test home named in `file_scope`)
- Lean v4.33.0-rc1 toolchain sources: `Lean/Meta/Tactic/Rewrite.lean`, `Lean/Elab/Tactic/Rewrite.lean`, `Lean/CoreM.lean`, `Lean/Exception.lean`
- `specs/reviews/pr-reviews-2026-11-21/pr7-review.md` (the follow-up note this record descends from)
- lean-lsp MCP `lean_run_code` (four compiled probes); no Mathlib search was needed
**Artifacts**:
- `specs/986_proof_mode_views_report_swallowed_view_error/reports/01_report-swallowed-view-error.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and reproduces. `applyView`'s `catch _ => saved.restore` (working tree
  lines 114-115, not the 106-107 the description cites — line 106 is the loop header) discards
  every caught error, so `lunfold`/`lfold` report `view <name> does not match a formula in this
  location` whatever failed. A compiled probe registering a reflexivity-shaped view reproduces
  it: the real cause is `Invalid rewrite argument: The pattern to be substituted is a
  metavariable`, and the user is told the formula has the wrong shape.
- **The swallowed set is narrower than "ANY error".** `TacticM`'s `catch` routes through
  `Lean.Core.tryCatch`, which re-throws interrupt and runtime exceptions (`maxHeartbeats`,
  `maxRecDepth`) *before* any handler runs (`Lean/CoreM.lean:792-800`). Measured: `set_option
  maxHeartbeats 2 in ... lunfold diamond` surfaces the heartbeat error, not the generic message.
  What is swallowed is exactly the non-runtime `Exception.error` values raised by
  `rewriteTarget`/`rewriteLocalDecl`.
- **Recommended discriminator: a `kabstract` pre-check run only in the catch handler.** Lean's
  `rewrite` decides "wrong shape" at `Lean/Meta/Tactic/Rewrite.lean:47-50` by checking whether
  `kabstract e lhs` leaves loose bvars. Re-running that one test on the failed row, after
  `saved.restore`, separates wrong-shape from everything else structurally — no error-text
  matching, and zero added cost on the success path.
- **Verified end to end before this recommendation was written.** Six behaviours measured across
  two probes: success unchanged, wrong shape at the goal, wrong shape at a hypothesis, a
  cross-type two-row registry (one row succeeding; both rows wrong-shape), the `fold` direction,
  and a genuine other-failure reporting its real cause.
- One adjacent follow-up is **not** reachable here: the pr7 review's `same-state possibility
  requires TM⁺` for `lunfold dstab` on a TM goal needs `ProofMode`'s `Language`, which
  `FormulaViews.lean` cannot import — it carries `assert_not_exists
  FormalSystem.ProofSystem.DerivationTree`. Leave it to `proof_mode_views_tier` or its own record.

## Context & Scope

Researched: how `applyView` can distinguish a formula of the wrong shape from every other
failure, which failure classes are actually reachable and swallowed, and what two `#guard_msgs`
negative tests should assert.

Constraints honoured:
- `file_scope` is `FormalSystem/Tactic/FormulaViews.lean` and
  `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`. Nothing outside it is proposed for
  edit.
- `FormulaViews.lean` sits below the judgment layer (`assert_not_exists
  FormalSystem.ProofSystem.DerivationTree FormalSystem.PlusLanguage.PlusDerivationTree`, lines
  17-18). No fix may import `FormalSystem.Automation.ProofMode`.
- No statement or tactic syntax changes; `lunfold`/`lfold` surface syntax is untouched.
- Zero-debt: no `sorry`, no new axiom. Everything below is a total, compiling construction.
- Sibling task 960 is dispatched this same cycle; its declared `file_scope` is
  `FormalSystem/Automation/ProofMode/`, `FormalSystem/Theorems/ProofMode/` and the ProofMode test
  tree — **disjoint** from this task's two files. No territory collision. No foreign commit or
  foreign modification was observed; `git status` showed only `specs/` churn.

Nothing was edited or built during this phase. All evidence is from reading the working tree,
reading the pinned toolchain sources, and four `lean_run_code` probes.

## Findings

### Codebase Patterns

**The handler, as it stands** (`FormalSystem/Tactic/FormulaViews.lean:101-116`):

```lean
def applyView (name : TSyntax `ident) (location : Option (TSyntax `ident))
    (fold : Bool) : TacticM Unit := withMainContext do
  let rows := (allViews (← getEnv)).filter (fun row => row.name == name.getId)
  if rows.isEmpty then throwErrorAt name "unknown formula view {name.getId}"
  let localId ← location.mapM fun ident => getFVarId ident
  for row in rows do
    let saved ← saveState
    try
      let equation := mkCIdent row.equation
      match localId with
      | some id => rewriteLocalDecl equation fold id
      | none => rewriteTarget equation fold
      return
    catch _ =>
      saved.restore
  throwErrorAt name "view {name.getId} does not match a formula in this location"
```

Two paths are **already correct** and must not be disturbed:
- Unknown view name: thrown at line 104, before the loop. Measured: `lunfold nosuchview` gives
  `unknown formula view nosuchview`.
- Unknown hypothesis: `getFVarId` at line 105, before the loop. Measured: `lunfold diamond at
  nosuchhyp` gives `Unknown identifier `nosuchhyp``.

Only the loop's `catch` is at fault.

**The loop is multi-row by design, and that is why per-row classification is required.** `rows`
filters by view *name* only, so `diamond` yields two rows — `Formula` and `PlusFormula`
(lines 61-64). On a `Formula` goal the `PlusFormula` row genuinely fails by wrong shape, and that
failure is expected, not reportable. `register_lview` rejects a duplicate `(name, formulaType)`
pair (lines 95-97), so at most one row per formula type can match; cross-type rows are the only
multi-row case in practice.

**The file already telescopes a view equation to read its shape** — `viewHead?` at lines 70-75
does `forallTelescope (← getConstInfo view.equation).type` and `type.eq?`. The recommended
pre-check is the same move with `forallMetaTelescopeReducing` (metavariables, so the pattern can
be matched rather than only inspected), so it introduces no new technique to the file.

**Message conventions in this area** are lowercase, no trailing period, no `Error:` prefix:
`unknown formula view {name}`, `view already registered for {formulaType}`, `formula equalities
belong to named views (lunfold or lfold)` (`ProofMode/Rewriting.lean:347`), `rewrite would leave
the formula unchanged`, `lsimp budget exhausted: ...` (`ProofMode/Simplification.lean:79-80`),
`settled possibility requires TM⁺` (`ProofMode/Modal.lean:178`).

**Existing `#guard_msgs` convention in the target test file**
(`Tests/BimodalTest/Automation/ProofModeBooleanTest.lean:31-49`): a `/-- error: ... -/` docstring
immediately above `#guard_msgs in`, then an `example`. Four such tests exist today, all
single-line. Measured: a 119-character `#guard_msgs` docstring line draws **no**
`linter.style.longLine` warning, although the linter is active in this project
(`lakefile.toml` `weak.linter.mathlibStandardSet = true`) and did fire on a long code line in the
same probe. A multi-line expected message is therefore admissible.

### External Resources

**Where Lean decides "wrong shape"** — `Lean/Meta/Tactic/Rewrite.lean:47-50`, v4.33.0-rc1:

```lean
let eAbst ← withConfig (fun oldConfig => { config, oldConfig with }) <| kabstract e lhs config.occs
unless eAbst.hasLooseBVars do
  let (tgt, pat) ← addPPExplicitToExposeDiff e lhs
  throwTacticEx `rewrite mvarId m!"Did not find an occurrence of the pattern{indentExpr pat}\nin the target expression{indentExpr tgt}"
```

This is the single test that defines the wrong-shape class, and it is re-runnable from outside
`rewrite` with no reliance on message text.

**The pattern side depends on `fold`.** Lines 90-95 of the same file: `symm := true` calls the
continuation with `rhs lhs` swapped, so under `fold` the pattern searched for is the equation's
**rhs**. `rewriteTarget equation fold` passes `fold` as `symm`, so the pre-check must select
`rhs` when `fold` is true and `lhs` otherwise.

**No structured error tag exists.** Every rewrite failure is an `Exception.error`; the
wrong-shape one is distinguished only by its rendered text. Text matching is therefore the wrong
discriminator, and it would additionally be version-fragile — this message was reworded in recent
Lean releases ("Did not find an occurrence of the pattern" vs. the older "did not find instance
of the pattern").

**Runtime exceptions are already re-thrown** — `Lean/CoreM.lean:783-800`:

```lean
def Exception.isRuntime (ex : Exception) : Bool :=
  ex.isMaxHeartbeat || ex.isMaxRecDepth

@[inline] protected def Core.tryCatch (x : CoreM α) (h : Exception → CoreM α) : CoreM α := do
  try x
  catch ex =>
    if ex.isInterrupt || ex.isRuntime then throw ex else h ex
```

`MonadExceptOf Exception CoreM` installs this as `tryCatch`, so `catch _` in `TacticM` never sees
a heartbeat, a recursion-depth exhaustion, or an interrupt. This is the premise correction in the
Executive Summary and it shrinks the task: resource exhaustion is not among the bugs to fix.

**Reachable swallowed failure classes**, filtered against what `register_lview` already rejects
at lines 84-94:

| Class | Reachable? | Evidence |
|---|---|---|
| `Did not find an occurrence of the pattern` | yes — this *is* the wrong-shape case | measured |
| `Invalid rewrite argument: The pattern to be substituted is a metavariable` | yes, via any registered equation whose pattern side is a bare variable | measured |
| `motive is not type correct` / `Motive is dependent` | not constructible for derivation-tree goals in this probe round; `replaceLocalDecl` clears dependents instead of failing | measured negative |
| `Expected an equality or iff proof` | no — `register_lview` gates on `type.eq?` (line 85) | read |
| `a formula view cannot require proof premises` | no — gated at line 93 | read |
| `Occurs check failed` | no — the equation is a closed constant | read |
| `maxHeartbeats` / `maxRecDepth` / interrupt | **not swallowed** — re-thrown by `Core.tryCatch` | measured |

So exactly one non-wrong-shape class is reachable and testable today: the metavariable-pattern
one. That is the right vehicle for the second negative test, and it is reachable without `sorry`,
because the registration gate accepts a plain `rfl` equation whose pattern side is a variable.

**The adjacent pr7 follow-up is blocked by layering, not by effort.** The review asks that
`lunfold dstab` on a TM goal say `same-state possibility requires TM⁺`, citing
`Language.operatorName`. Two mechanical facts: `Language.operatorName` does not exist anywhere in
the tree (`Language.ruleName` does, used in `ProofMode/Meta.lean`, `Modal.lean`,
`TemporalZTime.lean`); and `FormulaViews.lean`'s `assert_not_exists
FormalSystem.ProofSystem.DerivationTree` forbids importing the judgment layer where `Language`
lives. A language-aware message is not implementable inside this file.

### Recommendations

1. **Classify each caught failure with a `kabstract` pre-check run inside the catch handler, and
   report the first non-wrong-shape cause.** Add two private helpers beside `viewHead?` and
   rewrite the loop:

   ```lean
   /-- The side of a view equation `rewrite` keys its search on. -/
   private def viewPattern? (row : View) (fold : Bool) : MetaM (Option Expr) := do
     let proof ← mkConstWithFreshMVarLevels row.equation
     let (_, _, type) ← forallMetaTelescopeReducing (← inferType proof)
     match (← matchEq? type) with
     | some (_, lhs, rhs) => return some (if fold then rhs else lhs)
     | none => return none

   /-- Whether a view's pattern occurs in `e`, the test `rewrite` itself performs.
   Conservative: `true` whenever the question cannot be settled. -/
   private def patternOccurs (row : View) (fold : Bool) (e : Expr) : MetaM Bool :=
     withoutModifyingState do
       try
         let some pattern ← viewPattern? row fold | return true
         if pattern.getAppFn.isMVar then return true
         return (← kabstract (← instantiateMVars e) pattern).hasLooseBVars
       catch _ => return true
   ```

   ```lean
     let mut cause : Option MessageData := none
     for row in rows do
       let saved ← saveState
       try
         let equation := mkCIdent row.equation
         match localId with
         | some id => rewriteLocalDecl equation fold id
         | none => rewriteTarget equation fold
         return
       catch ex =>
         saved.restore
         let .error _ message := ex | throw ex
         if cause.isNone then
           let subject ← match localId with
             | some id => pure (← id.getDecl).type
             | none => getMainTarget
           if ← patternOccurs row fold subject then
             cause := some message
     match cause with
     | some message =>
       throwErrorAt name "view {name.getId} failed to apply:{indentD message}"
     | none =>
       throwErrorAt name "view {name.getId} does not match a formula in this location"
   ```

   Four properties make this the right shape, each one deliberate:
   - the pre-check runs **only** in the catch handler, so the success path pays nothing;
   - it is **conservative** — an unsettled or self-failing pre-check returns `true`, so a cause is
     reported rather than a wrong-shape claim invented. The `pattern.getAppFn.isMVar` guard is
     load-bearing: `rewrite` rejects an mvar-headed pattern at line 44 *before* it ever reaches
     `kabstract`, so without that guard `kabstract` would report "no occurrence" and the
     metavariable-pattern failure would be misclassified as wrong shape;
   - `let .error _ message := ex | throw ex` re-throws non-`error` exceptions (`Exception.internal`
     — an aborted tactic, `unsupportedSyntax`) instead of folding them into a cause string;
   - `cause.isNone` keeps the **first** real cause while still letting a later row succeed, so a
     cross-type registry behaves correctly in both directions.

   [VERIFIED: PASS -- `#guard_msgs` + compiled `lean_run_code` probes against this exact handler
   body, six measured behaviours: success path silent; wrong shape at goal → `view diamond does
   not match a formula in this location`; wrong shape at hypothesis → same; two-row cross-type
   registry with the `PlusFormula` row first → `Formula` row succeeds; two-row registry with both
   rows wrong-shape → structural message, *not* the `PlusFormula` row's pattern-not-found text;
   `fold` direction success and wrong shape → correct in both; metavariable-pattern row → real
   cause reported]

2. **Assert the wrong-shape case with its message byte-identical to today's.** In
   `Tests/BimodalTest/Automation/ProofModeBooleanTest.lean`:

   ```lean
   /-- error: view diamond does not match a formula in this location -/
   #guard_msgs in
   example : Γ ⊢[fc] A.imp A := by
     lunfold diamond
   ```

   Preserving the text is what lets `proof_mode_views_tier` land afterwards without re-editing
   this assertion, and it keeps the already-correct diagnostic correct.

   [VERIFIED: PASS -- run against the current tree (the message is already emitted verbatim) and
   against the proposed handler (the discriminator classifies this goal as wrong shape, including
   when both `diamond` rows are present)]

3. **Assert the other-failure case with a purpose-registered probe view.** `register_lview`
   accepts a `rfl` equation whose pattern side is a bare variable, which makes the second test
   total and `sorry`-free:

   ```lean
   /-- A view whose pattern is a bare variable: `rewrite` rejects it before matching. -/
   private theorem probeReflexive (A : Formula) : A = A := rfl

   register_lview reflProbe probeReflexive

   /--
   error: view reflProbe failed to apply:
     Invalid rewrite argument: The pattern to be substituted is a metavariable (`?A`) in this equality
       ?A = ?A
   -/
   #guard_msgs in
   example : Γ ⊢[fc] A.imp A := by
     lunfold reflProbe
   ```

   On the current tree this same script yields `view reflProbe does not match a formula in this
   location` — which is the bug, stated as a test.

   [VERIFIED: PASS -- `register_lview reflProbe` accepted after `import
   FormalSystem.Automation.ProofMode` (measured, registration gate passes: `Formula`-typed
   equality, no `Prop` premise); current-tree message measured as the generic one; proposed-handler
   message measured byte-for-byte as the three-line text above, with `indentD`; the 101-character
   middle line draws no `linter.style.longLine` warning inside a `#guard_msgs` docstring]

4. **Do not attempt a language-aware message (`same-state possibility requires TM⁺`) in this
   task.** `FormulaViews.lean:17-18` asserts the judgment layer absent, so `ProofMode`'s
   `Language` is unimportable here, and the helper the pr7 review names
   (`Language.operatorName`) does not exist. Route it to `proof_mode_views_tier` or a record of
   its own. [No compiled gate applicable — the finding is a grep-and-read result:
   `grep -rn operatorName --include=*.lean .` returns nothing, and the `assert_not_exists` lines
   are read directly from the file]

## Decisions

- **Structural discrimination over text matching.** Re-running `rewrite`'s own `kabstract` test is
  preferred to inspecting `ex.toMessageData` for the pattern-not-found wording. The message text
  was reworded between recent Lean releases, and the toolchain pin is a project-level fact that
  will change; the `kabstract` predicate will not.
- **Pre-check in the catch handler, not before the rewrite.** An ordering that pre-checks every
  row before attempting it would be marginally simpler to read but would double pattern matching
  on the success path, which is the hot path for `lunfold`/`lfold`. Classification is only ever
  needed after a failure.
- **Conservative default.** Wrong-shape is claimed only when the pre-check positively says the
  pattern is absent. Any other outcome — pattern present, pattern unreadable, pre-check itself
  throwing — reports the cause. The failure mode of this choice is a slightly noisier message; the
  failure mode of the opposite choice is the bug being repaired.
- **First cause wins, and the loop still runs to completion.** Later rows are still attempted
  after a real failure is recorded, so a registry where one row fails substantively and another
  succeeds still succeeds.
- **The wrong-shape message text is frozen.** Changing it would force
  `proof_mode_views_tier` to re-edit an assertion this task has just written.
- **Scope held at two cases.** The language-mismatch refinement, and the positional-argument
  follow-up the same pr7 review raises, are both left out — the first for a hard layering reason,
  the second as unrelated to error reporting.

## Risks & Mitigations

- **Risk**: the probe view registered by the test file enters a persistent environment extension
  and would be visible to any module importing that test.
  **Mitigation**: nothing imports `ProofModeBooleanTest` except the `Tests/BimodalTest.lean`
  aggregator root, which nothing imports in turn (verified by grep). Naming it `reflProbe` keeps
  it self-describing if it ever surfaces. If the planner prefers zero registry footprint, the
  alternative is a second test module, but that would leave the `file_scope` the task declares.
- **Risk**: `kabstract` on the goal in the failure path adds work.
  **Mitigation**: it runs only after a row has already failed, is bounded by the same traversal
  `rewrite` just performed, and is wrapped in `withoutModifyingState` so no metavariable leaks
  into the restored state.
- **Risk**: `withoutModifyingState` plus `saveState`/`restore` interleaving could leave stale
  metavariables.
  **Mitigation**: the pre-check runs strictly after `saved.restore`, and
  `withoutModifyingState` discards everything it allocates. Measured: the success-path probe
  completes with `lexact provider`, so the restored state remains usable.
- **Risk**: the exact `Invalid rewrite argument: ...` text is a Lean-version dependency baked into
  a `#guard_msgs` docstring, and a toolchain bump could break the test.
  **Mitigation**: accepted, and it is the same exposure every `#guard_msgs` test in this repo
  already carries. The breakage is loud, local, and a one-line docstring repair — in exchange, the
  test is the only thing that mechanically proves the cause reaches the user.
- **Risk**: `motive is not type correct` could not be constructed, so one plausible other-failure
  class is untested.
  **Mitigation**: the conservative default covers it by construction — any class whose pattern is
  present reports its cause without needing to be enumerated in advance. The untested class is a
  gap in test coverage, not in handler behaviour.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task is Lean metaprogramming — a tactic
  handler's error reporting — not a proof obligation, so there is no goal for `simp`/`omega`/
  `aesop` to close. The verification work took the form of four compiled `lean_run_code` probes
  instead; they are listed in the Appendix.

## Context Extension Recommendations

- **Topic**: which exception classes a `catch` in `TacticM` can and cannot see.
- **Gap**: nothing under `context/project/lean4/` records that `Lean.Core.tryCatch` re-throws
  interrupt and runtime exceptions, so a bare `catch _` in a tactic never swallows
  `maxHeartbeats` or `maxRecDepth`. This record's own task description assumed the opposite ("on
  ANY error"), and the same assumption would mislead any future swallowed-error audit — including
  the open `proof_mode_error_message_coverage` record, whose premise is exactly this class of
  defect.
- **Recommendation**: add `context/project/lean4/patterns/tactic-exception-classes.md` recording
  the `Core.tryCatch` / `tryCatchRuntimeEx` split with its `Lean/CoreM.lean` line anchors, the
  `Exception.isRuntime` / `isInterrupt` / `isMaxRecDepth` predicates, and the resulting rule: a
  swallowed-error audit should enumerate `Exception.error` classes only, and should re-throw
  `Exception.internal` rather than folding it into a message.

## Appendix

**Compiled probes run (all via lean-lsp `lean_run_code`, no source edit, no `lake build`):**

1. Baseline, current tree: `lunfold diamond` on `Γ ⊢[fc] A.imp A`; `lunfold nosuchview`;
   `lunfold diamond at nosuchhyp`. Established the three current messages and confirmed that the
   unknown-view and unknown-hypothesis paths are already correct.
2. Bug reproduction, current tree: `register_lview reflView refl_eq` with
   `refl_eq (A : Formula) : A = A := rfl`, then `lunfold reflView` → `view reflView does not match
   a formula in this location`; the same equation under plain `rw` → `Invalid rewrite argument: The
   pattern to be substituted is a metavariable (`?A`) in this equality / ?A = ?A`. Also probed, and
   ruled out as other-failure vehicles: `lunfold diamond at provider` with a dependent hypothesis
   (succeeds — `replaceLocalDecl` clears the dependent), `set_option maxHeartbeats 2`
   (error escapes the catch), `set_option maxRecDepth 2` (likewise).
3. Discriminator, single row: the proposed handler as `punfold`, with the success path, wrong
   shape at the goal, wrong shape at a hypothesis, and the metavariable-pattern row.
4. Discriminator, multi-row and `fold`: the same handler as `punfold2`/`pfold2` over a two-row
   `#[plus_diamond_eq, diamond_eq]` registry, covering a `PlusFormula`-row-first success, a
   both-rows-wrong-shape goal, and the `fold` direction in both success and failure.
5. Message rendering: the `indentD` form, to capture the exact three-line `#guard_msgs` text, and
   a 119-character docstring line to confirm `linter.style.longLine` does not fire inside a
   `#guard_msgs` doc comment (it did fire on a long code line in probe 4, so the linter is active).

**Toolchain sources read** (`~/.elan/toolchains/leanprover--lean4---v4.33.0-rc1/src/lean/`):
`Lean/Meta/Tactic/Rewrite.lean` (lines 28-102, the whole of `MVarId.rewrite`),
`Lean/Elab/Tactic/Rewrite.lean` (lines 25-69, `elabRewrite`/`rewriteTarget`/`rewriteLocalDecl`),
`Lean/CoreM.lean` (lines 655-835, the exception-classification and `tryCatch` block),
`Lean/Exception.lean` (lines 175-250, `isInterrupt`/`isMaxRecDepth`/`throwMaxRecDepthAt`).

**Working-tree line anchors** (re-read at research time, not taken from the description):
`FormalSystem/Tactic/FormulaViews.lean` — `assert_not_exists` 17-18, `View` 27-33, `views`
extension 36-40, `coreViews` 60-64, `allViews` 67, `viewHead?` 70-75, `register_lview` 78-98,
`applyView` 101-116 with the swallowing `catch` at 114-115 and the generic throw at 116,
`lunfold`/`lfold` syntax 119-126.

**No searches of Mathlib were performed.** The question is about Lean's own `rewrite`
implementation and this repository's handler, both read directly; `lean_leansearch`,
`lean_loogle`, `lean_leanfinder` and `lean_hammer_premise` were not needed and were not called,
so no rate limit was approached. `lean_local_search` was not needed either: every declaration
referenced above was located by reading the files that define it.
