# Research Report: Task #999

**Task**: 999 - Re-pin the stale Challenge.lean Comparator snapshot against the connective signature layer, and decide how a non-elaborating snapshot gets detected
**Started**: 2026-11-26T00:00:00Z
**Completed**: 2026-11-26T00:00:00Z
**Effort**: Small (research); the actionable remedies are almost entirely out-of-repo
**Dependencies**: None
**Sources/Inputs**:
- `Challenge.lean` (repository root), `lakefile.toml`, `lean-toolchain`
- `.claude/scripts/lean-challenge-snapshot.sh`, `.claude/scripts/lean-challenge-observe.sh`, `.claude/scripts/run-task-observers.sh`, `.claude/scripts/lean-plan-compliance-check.sh`
- `.claude/context/project/lean4/domain/challenge-snapshot.md` (design record)
- `.claude/rules/plan-compliance.md` (Statement Fidelity)
- `FormalSystem/Semantics/TemporalIntervals.lean`, `FormalSystem/Semantics/TemporalRules.lean`, `FormalSystem/Semantics/PointTransport.lean`, `FormalSystem/Syntax/Connectives.lean`, `FormalSystem/Semantics/TruthClauses.lean`
- `specs/989_pointed_semantic_lemmas_after_merge_followups/plans/01_pointed-semantic-lemmas-followups.md`, and the three live `challenge/manifest.json` files
- `specs/events.jsonl`, `ORGANISATION.md`
- Compiled probes: `lake env lean`, `lean-challenge-snapshot.sh --check` / `--dry-run` / `--dry-run --compile`, `scripts/check-header-attribution.sh`, the lean extension's own `test-lean-challenge-snapshot.sh` suite
**Artifacts**:
- `specs/999_repin_challenge_lean_comparator_snapshot/reports/01_repin-challenge-comparator-snapshot.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The premise that the stale file breaks the `--check` comparison is false, measured twice over.**
  `do_check` retrieves the pinned Challenge from `git show <manifest.commit>:<challenge_path>` and,
  while scanning the current tree, explicitly skips the path equal to
  `project_root/challenge_path` — the working-tree `Challenge.lean` is excluded from the
  comparison *by design*. And `--check` performs no elaboration at all: it is a regex header
  extraction plus comment/whitespace normalisation and string equality. Non-elaboration of the
  working-tree file cannot affect that comparison, and never could have.
- **"Re-pinning as a plain re-run of the snapshot step against the current tree" is not an
  available operation.** The R1 route reads the task's own plan, not the tree. MEASURED:
  `lean-challenge-snapshot.sh --dry-run 989 .` exits 0 and re-assembles the stale module
  *byte-identically*, because `specs/989_.../plans/01_...md:427+` still carries the pre-refactor
  signatures verbatim. The tree-reading route (R2) is the legacy fallback used only when a plan
  has no `## Lean Challenge Statements` section, and this plan has one.
- **The working-tree `Challenge.lean` is a single shared path that every lean4 plan cycle
  overwrites.** `CHALLENGE_MODULE="Challenge"` is the hardcoded default and the observer passes
  no `--challenge-module`; seven snapshot commits have landed on that one path. The working copy
  is simply the last writer's (task 989, `5c2dd3253`). Any hand-repair of it is erased by the
  next lean4 `planned` resting status, so hand-repair is transient by construction.
- **The real defects are two, and neither is staleness.** (1) MEASURED: `--check 989 .` exits
  `71` (ambiguous resolution), never `0` or `65`, because the tool's identifier pattern excludes
  `.` and so harvests `theorem SameStateNowEnv.intro` as the name `SameStateNowEnv`, colliding
  with `def SameStateNowEnv`. (2) `run-task-observers.sh` writes each observer's stdout+stderr to
  a `mktemp` file and `rm -f`s it unread, and the observer always exits `0` by contract — so no
  `--check` verdict has ever reached any reader, for any task.
- **The elaboration check already exists, already catches this exact file, and would not have
  prevented the staleness.** MEASURED: `--dry-run --compile 989 .` exits `74` with the same 13
  errors `lake env lean Challenge.lean` reports. But `--compile` is accepted only together with
  `--dry-run`, so it is structurally unreachable on the path that writes and commits; and at
  989's actual pin time the module *did* compile — the refactor landed roughly twenty hours
  later. A pin-time elaboration gate catches a malformed Challenge, not a later-staled one.
- **Recommended approach**: leave `Challenge.lean` alone, do not `--force` a re-pin, and file the
  two source-store defects (plus the one-line pattern fix this report measured green) in the
  repository that holds `/home/benjamin/.config/nvim/agent-system/`. The in-repo residue is a
  single `ORGANISATION.md` clarification.

## Context & Scope

Researched: what reads the working-tree `Challenge.lean`; whether "re-pinning" is a defined
operation; what the stale pin's drift actually consists of and whether any statement was
weakened; and whether a staleness or elaboration check belongs anywhere that does not already
have one.

Constraints observed: read-only research, no working-tree mutation (verified: `git status
--porcelain` identical before and after every probe, including the `--compile` run, which works
in a scratch `mktemp` directory). Three sibling tasks were dispatched this same cycle on this
same tree; nothing in this report's scope was edited, so no territory conflict arose.

Evidence tier: `lean-lsp` was registered and reachable, but every finding below rests on a
compiled or direct-source probe rather than on an index lookup, so no degraded-index caveat
applies.

## Findings

### Codebase Patterns

**F1 — `Challenge.lean` is one shared, serially-overwritten path, not a per-task artifact.**
`lean-challenge-snapshot.sh:117` sets `CHALLENGE_MODULE="Challenge"`; `:1057` derives
`CHALLENGE_REL_PATH="${CHALLENGE_MODULE}.lean"`. `lean-challenge-observe.sh:94` invokes
`"$SNAPSHOT_SCRIPT" "$TASK_NUMBER" "."` with no `--challenge-module`, so every lean4 plan cycle
writes and commits the same root path. `git log --oneline -- Challenge.lean` shows seven
`task N: snapshot lean challenge statements` commits (tasks 849, 850, 973, 975, 983, 989, 991).
`ORGANISATION.md:193` records this correctly: "each snapshot is pinned by its own commit, so the
working-tree copy is simply the most recent one."

Immutability is unaffected by the sharing: each manifest's SHA still retrieves its own bytes.
Verified for all three live manifests — `973` pins `a76a46f6e`, `991` pins `ba3f8f21a`, `989`
pins `5c2dd3253`, and the working tree matches `989`'s content.

**F2 — Nothing that needs the working-tree file to elaborate reads it.**
`do_check` (`lean-challenge-snapshot.sh:276-418`) gets the trust anchor from
`git -C "$PROJECT_ROOT" show "${commit}:${challenge_path}"`. When it then walks
`PROJECT_ROOT` for the current declarations, it contains the line

```python
challenge_abs = os.path.normpath(os.path.join(project_root, challenge_path))
...
    if os.path.normpath(path) == challenge_abs:
        continue  # exclude the pinned Challenge artifact itself from the comparison target
```

so the working-tree copy is neither anchor nor target. The comparison itself is `norm()` —
strip block/line comments, collapse whitespace — followed by `!=`. No Lean process is started.

**F3 — One live consumer of the working-tree path does exist, and it is a name-existence grep.**
`lean-plan-compliance-check.sh:270-282` (its Decision D4) joins `manifest.project_root` with
`manifest.challenge_path` and appends the result to `search_roots` under must-exist polarity.
Because the path is shared (F1), that join contributes whatever the *most recent* snapshot left
in the tree, not the checked task's own pinned Challenge. Elaboration is irrelevant to a grep, so
the stale content costs nothing here directly; the structural exposure is that a must-exist
identifier could be satisfied by a foreign task's Challenge. Absence degrades silently (`[ -f ...
] && extra_paths+=(...)`).

**F4 — No build or CI step observes the file, confirming the description's claim.**
`lakefile.toml` has `defaultTargets = ["FormalSystem"]`; every `[[lean_lib]]` root is
`FormalSystem`/`BimodalTest`/`BimodalTools`/`BimodalLib` (+ the two test libs), none of which
reaches a root-level `Challenge` module. MEASURED: `scripts/check-header-attribution.sh` reports
`roots : FormalSystem`, `headed files : 810`, exit `0` — `Challenge.lean` (which carries no
copyright header at all) is outside its sweep. The only CI step that touches the path is
`.github/workflows/ci.yml:346`'s `git ls-files -s -- '*.lean'` executable-bit check, which reads
the file mode and not the contents.

**F5 — The elaboration failure, measured.** `timeout 420 lake env lean Challenge.lean` exits `1`
with 13 error messages at 11 distinct positions:

| Position | Error |
|---|---|
| `10:52`, `18:52` | `synthInstanceFailed`: `Syntax.HasBot L` |
| `26:60` | `synthInstanceFailed`: `Syntax.HasAllFuture L` |
| `33:58` | `synthInstanceFailed`: `Syntax.HasAllPast L` |
| `40:67`, `44:57`, `49:33`, `55:48`, `60:4`, `65:4` | `Point` / `IffTransport` unknown — "Function expected at `Point`" |
| `63:77` | `invalidField` |

Note the first group is *not* a removed-field error: `UntlClause.untl` and friends still resolve.
The failure is that `neg` now needs `[HasBot L]` and `[HasImp L]` binders the pinned signature
does not carry. The second group is the missing `open PointTransport` / `StarLanguage` the
description names.

**F6 — `--check` is permanently `71` for this manifest, for a reason unrelated to staleness.**
MEASURED: `bash .claude/scripts/lean-challenge-snapshot.sh --check 989 .` exits `71`:

```
ERROR: 'SameStateNowEnv' resolves to more than one declaration in the current tree: ./FormalSystem/Semantics/PointTransport.lean, ./FormalSystem/Semantics/PointTransport.lean
ERROR: 'ShiftedEnv' resolves to more than one declaration in the current tree: ./FormalSystem/Semantics/PointTransport.lean, ./FormalSystem/Semantics/PointTransport.lean
```

Cause: `export LEAN_IDENT_PATTERN="[^\W\d][\w']*"` excludes `.`, so `theorem
SameStateNowEnv.intro` (`PointTransport.lean:241`) harvests the bare name `SameStateNowEnv`,
colliding with `def SameStateNowEnv` (`PointTransport.lean:237`). The same holds for
`ShiftedEnv`/`ShiftedEnv.intro` (`:250`/`:255`). Every pinned parent whose dotted child sits in
the same file hits this, so the verdict can never be `0` or `65`.

This is a **third** false-ambiguity class, distinct from the "research prototype under `specs/`"
one the design record already names as an open precondition for promoting the verdict to
blocking.

**F7 — The drift, once visible, is four true findings and four false ones.**
MEASURED against a scratchpad copy with the pattern widened to
`[^\W\d][\w']*(?:\.[^\W\d][\w']*)*`: the same invocation exits `65` and reports all eight pinned
identifiers.

*Genuine, refactor-induced drift (4):*

| Identifier | What changed |
|---|---|
| `release_iff_forall` | `[HasBot L] [HasImp L] [HasUntl L]` binders added; `neg (UntlClause.untl (neg guard) (neg event))` replaced by `release event guard` |
| `trigger_iff_forall` | `[HasBot L] [HasImp L] [HasSnce L]` added; unfolded form replaced by `trigger event guard` |
| `allFuture_persist_of_tense` | `[HasAllFuture L]` added; `AllFutureClause.allFuture` → `HasAllFuture.allFuture` |
| `allPast_persist_of_tense` | `[HasAllPast L]` added; `AllPastClause.allPast` → `HasAllPast.allPast` |

*False drift — pure `variable`-block artifact (4):* `SameStateNowEnv`, `ShiftedEnv`,
`star_iffTransport_stateLocal`, `star_iffTransport_timeShift`. The pinned header spells
`{L : Type} [TruthEnv L] {F : TaskFrame}` explicitly, while the live declaration inherits those
binders from a `variable` block in `PointTransport.lean`. `--check` compares header *text* and
structurally cannot absorb that. This is a second limitation the design record does not name,
alongside the alpha-renaming limitation it does.

**F8 — No pinned statement was weakened.** This is the question `plan-compliance.md`'s Statement
Fidelity section exists to answer, and the answer is clean:

- `FormalSystem/Syntax/Connectives.lean:227` reads
  `abbrev release (φ ψ : L) : L := neg (HasUntl.untl (neg ψ) (neg φ))` — definitionally the
  pinned term, modulo the `UntlClause.untl` → `HasUntl.untl` namespace move. Same for `trigger`
  at `:247`.
- `FormalSystem/Semantics/TruthClauses.lean:239` reads
  `class BotClause (L : Type) [TruthEnv L] [HasBot L] : Prop`. `[HasBot L]` is a *parameter* of
  `BotClause`, i.e. a presupposition of writing `[BotClause L]` at all — not an added
  hypothesis. Likewise `AllFutureClause` at `:291` and `UntlClause` at `:259`.

So the four genuine drifts restate identical mathematical claims against the new class layout.
No laundering question arises, and nothing here is grounds to mark anything `[BLOCKED]` under
that rule.

**F9 — The `--check` verdict reaches no reader, for any task.** `run-task-observers.sh:128-137`:

```bash
capture_file="$(mktemp ...)"
"$timeout_bin" "${timeout_seconds:-30}" "$resolved_script" ... >"$capture_file" 2>&1
rc=$?
...
rm -f "$capture_file" 2>/dev/null || true
```

`capture_file` is never read. And `lean-challenge-observe.sh` always `exit 0` by written
contract, so the `rc` recorded in the `task_observer_run` event detail is always `0`. Every such
event in `specs/events.jsonl` reads `observer lean-challenge-observe completed (rc=0)`. The
"consuming call site" the design record introduces therefore produces no retained observation at
all — the staleness is invisible through it whether or not the verdict is meaningful.

**F10 — "Re-pin by re-running against the current tree" does not exist.** MEASURED:
`--dry-run 989 .` exits `0` and prints the module re-assembled from
`specs/989_.../plans/01_pointed-semantic-lemmas-followups.md:429+`, which still carries
`[BotClause L] [ImpClause L] [UntlClause L]` and `neg (UntlClause.untl ...)` verbatim. The output
is byte-identical to the stale working-tree file, and `git status --porcelain` was unchanged
afterwards. R1 reads the plan; only the legacy R2 route reads the tree, and R2 applies only to a
plan with no `## Lean Challenge Statements` section. The non-dry-run path refuses twice over:
status `completed` is past `planned` (exit `73`) and the manifest already exists (exit `73`).

**F11 — `--compile` is the elaboration check, and it is already wired to the wrong mode.**
MEASURED: `timeout 500 bash .claude/scripts/lean-challenge-snapshot.sh --dry-run --compile 989 .`
exits `74`, reproducing the same 13 errors from F5 against a scratch `/tmp/tmp.*/Challenge.lean`.
But `lean-challenge-snapshot.sh:165` refuses `--compile` without `--dry-run`, so the gate cannot
run on the path that writes and commits; and the observer's producing call site passes neither
flag. Decisively: 989's snapshot was created `2026-11-25T01:24:28Z` and the signature refactor's
phase-7 handoff is stamped `20261125T212128Z`, so the module *did* compile at pin time. A
pin-time `--compile` gate would have passed and would not have caught this staleness.

**F12 — Deploy staleness does not affect this evidence.** The dispatch warns that the `lean`,
`core` and `filetypes` extensions' deployed copies are stale. Verified byte-identical between
`.claude/scripts/` and the source store: `lean-challenge-snapshot.sh`,
`lean-challenge-observe.sh`, `lean-plan-compliance-check.sh`, `run-task-observers.sh`. Every
measurement above is therefore equally a measurement of the source store.

### External Resources

- `.claude/context/project/lean4/domain/challenge-snapshot.md` — the design record. Its
  "Gate Strength: Advisory Only" section already declines promotion on two grounds, one of which
  is a known false-ambiguity defect. F6 and F7 add two further defect classes to that ledger;
  this report's findings therefore *reinforce* the existing declination rather than challenging
  it.
- `.claude/rules/plan-compliance.md`, Statement Fidelity — supplies the test F8 answers, and
  supplies the prohibition that rules out the tempting "re-pin to match the implementation" move.
- Lean toolchain: `leanprover/lean4:v4.33.0-rc1`, Mathlib tag `v4.33.0-rc1`. No Mathlib lemma
  search was required; this task's substance is tooling behaviour, not proof search.

### Recommendations

- **R1 — Do not hand-edit the working-tree `Challenge.lean`, and do not delete or relocate it.**
  It is the last snapshot's residue (F1), nothing that needs it to elaborate reads it (F2, F4),
  and the next lean4 `planned` resting status overwrites it regardless, so any repair is
  transient by construction. `ORGANISATION.md:193`'s existing "Leave in place; do not delete or
  relocate" is correct as written. *[No compiled gate applicable]*

- **R2 — Do not `--force` a re-pin of task 989's manifest.** The four genuine drifts are
  refactor-induced restatements of identical claims (F8), not weakenings, so there is nothing to
  correct; and `plan-compliance.md` names "quietly edit the recorded Challenge to match what was
  implemented" as one of the two moves that launder exactly the defect the section exists to
  catch. A `--force` re-pin would also replace the trust anchor for a `completed` task with one
  produced long after its implementation. *[No compiled gate applicable]*

- **R3 — Widen `lean-challenge-snapshot.sh`'s `LEAN_IDENT_PATTERN` to
  `[^\W\d][\w']*(?:\.[^\W\d][\w']*)*` so a dotted child name no longer collides with its
  parent.** This is the single change that turns `--check` from structurally mute into
  informative on this repository.
  *[VERIFIED: PASS — a scratchpad copy of `lean-challenge-snapshot.sh` carrying exactly that
  pattern took `--check 989 .` from exit `71` (two ambiguity errors, no verdict) to exit `65`
  with a complete eight-identifier drift report; and the lean extension's own
  `test-lean-challenge-snapshot.sh` suite reports `41 passed, 0 failed, 0 skipped`, exit `0`,
  both before and after the patch]*
  **Filed elsewhere, not here**: the edit target resolves under
  `/home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/`, so per
  `source-store-deploy-boundary.md`'s Task Siting subsection this must be a task created in the
  repository whose filesystem holds that `source_dir`.

- **R4 — Make the observer's verdict observable before considering any further check.** Today
  `run-task-observers.sh` discards every observer's output unread and the observer always exits
  `0` (F9), so the `--check` verdict has never been readable. Until that is fixed, adding a new
  staleness or elaboration check anywhere buys nothing — its verdict would land in the same
  deleted temp file. The cheapest shape is to fold the captured output (or at least the
  underlying `snapshot_rc` the observer already echoes to stderr) into the existing
  `task_observer_run` event's `detail_json`, which is already assembled and already persisted.
  *[No compiled gate applicable — no existing gate decides whether an event-detail field is
  accepted]*
  **Filed elsewhere, not here**: `run-task-observers.sh` is a `core`-extension source-store path.

- **R5 — Do not add a new elaboration check; reach the one that exists.** `--compile` already
  detects this exact file fatally (F11). Two accurate statements about it, which the planner
  should carry forward rather than re-derive: it is `--dry-run`-only and so cannot guard the
  committing path, and it would have *passed* at 989's pin time, so wiring it to the producing
  call site would not have caught this staleness. Only a *recurring* check — i.e. a working
  `--check` (R3) whose verdict is visible (R4) — detects a pin that goes stale after the fact.
  *[No compiled gate applicable]*

- **R6 — The only in-repo work is one `ORGANISATION.md` clarification.** Extend the
  `Challenge.lean` row to record that the path is shared and serially overwritten by every lean4
  plan cycle, that the authoritative artifact is the per-task commit SHA rather than the working
  copy, and that the working copy is therefore expected to be stale and expected not to
  elaborate. This converts the file from an apparent defect into a documented residue, which is
  what a future reviewer needs — the branch review that raised it filed it as "an undocumented
  loose root file", and the existing one-line entry does not say the copy is expected to be
  stale. *[No compiled gate applicable]*

- **R7 — Record the two new `--check` limitation classes in the design record's own ledger.** Its
  "Gate Strength: Advisory Only" section already lists one false-ambiguity defect as an open
  promotion precondition; the dotted-name collision (F6) and the `variable`-block header
  divergence (F7) belong on the same list, the second as a limitation that a textual header
  comparison cannot fix at all. *[No compiled gate applicable]*
  **Filed elsewhere, not here**: `challenge-snapshot.md` is a `lean`-extension source-store path.

## Decisions

- **D1 — The task's first decision question is answered NO.** Re-pinning is *not* a plain re-run
  of the snapshot step against the current tree, because the snapshot's primary route reads the
  plan rather than the tree and reproduces the stale bytes exactly (F10). No "re-pin against the
  tree" operation exists in the tool.
- **D2 — The task's second decision question is answered: a check belongs nowhere new.** An
  elaboration check already exists (`--compile`), already catches this file, and would not have
  prevented the staleness (F11). The gap is not a missing check but a mute one (F6) whose output
  is discarded (F9).
- **D3 — The stale working-tree file is residue, not a defect to repair.** Its non-elaboration
  has no observable consequence: it is excluded from `--check` by design, read by no build or CI
  step, and overwritten by the next lean4 plan cycle.
- **D4 — No statement fidelity violation occurred**, so nothing here is grounds to mark a phase
  `[BLOCKED]` or to downgrade any task's status (F8). This is additionally reinforced by the
  design record's standing ADVISORY-ONLY ruling on the `--check` verdict.
- **D5 — Three of this report's four substantive remedies are out-of-repo** (R3, R4, R7), under
  `/home/benjamin/.config/nvim/agent-system/extensions/{lean,core}/`. Per
  `source-store-deploy-boundary.md`'s Task Siting subsection they must be created as tasks in the
  repository whose filesystem holds those `source_dir` paths. The in-repo half is R1, R2 (both
  "do nothing", deliberately) and R6.

## Risks & Mitigations

- **Risk**: a future reader repeats the premise that the stale file breaks the snapshot
  comparison, and "fixes" it by hand-editing `Challenge.lean`.
  **Mitigation**: R6's `ORGANISATION.md` clarification states the shared-path and
  expected-stale facts at the one place a reader who notices the file will look.
- **Risk**: R3 lands and `--check` begins emitting exit `65` on a correct tree, because four of
  the eight findings are `variable`-block false positives (F7).
  **Mitigation**: the verdict is ADVISORY ONLY by standing ruling and R4 would surface it in an
  event detail, not a gate. R7 records the limitation so the false-positive rate is understood
  before anyone proposes promotion. R3 strictly improves on today's state, where the verdict is
  `71` and conveys nothing at all.
- **Risk**: R3 is applied to the deployed `.claude/scripts/` copy instead of the source store,
  and is wiped by the next `deploy-headless.sh`.
  **Mitigation**: R3 and R7 both name the source-store path explicitly and both are marked as
  requiring a task filed in the repository that holds it.
- **Risk**: the cross-task name-collision exposure in `lean-plan-compliance-check.sh` (F3) is
  mistaken for a live failure and over-scoped into this work.
  **Mitigation**: no collision is observed on the current tree; the eight pinned names from 989
  and the five from 991 are disjoint. Recorded as a structural observation, not a recommendation.
- **Risk**: task 999 is itself `task_type: lean4`, so the observer will fire at its own `planned`
  resting status and attempt a snapshot from its plan.
  **Mitigation**: this task has no theorem deliverable, so its plan must carry a present
  `## Lean Challenge Statements` section containing the literal
  `<!-- lean-challenge-statements:none -->` marker and an empty `**Goals**:`, which yields the
  side-effect-free exit `72`. A plan omitting the marker but also omitting fenced blocks is a hard
  `71`; a plan omitting the section entirely falls through to the R2 legacy route. The planner
  must handle this deliberately.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This task required no proof search: the ten
  declarations the snapshot names are all already landed and proved in the library
  (`TemporalIntervals.lean:114`/`:134`, `TemporalRules.lean:205`/`:216`,
  `PointTransport.lean:237`/`:241`/`:250`/`:255`/`:439`/`:449`), and the task's substance is
  tooling behaviour rather than a proof obligation.

## Context Extension Recommendations

- **Topic**: the shared-path overwrite semantics of `Challenge.lean`.
  **Gap**: `challenge-snapshot.md`'s Manifest Schema section shows `"challenge_path":
  "Challenge.lean"` without stating that the path is a fixed default which every lean4 plan cycle
  overwrites in the working tree, nor that the working copy is consequently expected to be stale.
  A reader of that record cannot currently derive F1 or D3 from it.
  **Recommendation**: add a short subsection to `challenge-snapshot.md` (source store) stating the
  shared-path fact and its consequence, alongside R7's two limitation entries.

- **Topic**: observer output discard.
  **Gap**: `docs/guides/creating-extensions.md`'s "Post-Task Observers" contract, as reflected in
  `lean-challenge-observe.sh`'s header, documents that the return code is recorded and otherwise
  ignored — but not that *stdout and stderr are captured and then deleted unread*. An extension
  author reading the contract would reasonably expect the captured output to be retained
  somewhere.
  **Recommendation**: state the discard explicitly in the observer contract (core source store),
  so the next author does not write a diagnostic that goes nowhere.

## Appendix

### Probes run, with verdicts

| Probe | Verdict |
|---|---|
| `timeout 420 lake env lean Challenge.lean` | exit `1`, 13 errors at 11 positions |
| `lean-challenge-snapshot.sh --check 989 .` | exit `71`, two ambiguity errors, no drift verdict |
| same, with `LEAN_IDENT_PATTERN` widened (scratchpad copy) | exit `65`, full eight-identifier drift report |
| `lean-challenge-snapshot.sh --dry-run 989 .` | exit `0`, module byte-identical to the stale file; tree unchanged |
| `lean-challenge-snapshot.sh --dry-run --compile 989 .` | exit `74`, same 13 errors, in `/tmp/tmp.*/`; tree unchanged |
| `test-lean-challenge-snapshot.sh` (unpatched copy) | `41 passed, 0 failed, 0 skipped`, exit `0` |
| `test-lean-challenge-snapshot.sh` (widened-pattern copy) | `41 passed, 0 failed, 0 skipped`, exit `0` |
| `scripts/check-header-attribution.sh` | exit `0`; `roots : FormalSystem`, so the root file is outside its sweep |
| `diff` of four scripts, deploy vs. source store | all four byte-identical |
| `git status --porcelain` before/after every probe | unchanged throughout |

### Source anchors

- `lean-challenge-snapshot.sh`: `:117` module default, `:161`/`:165` flag combination refusals,
  `:228` `LEAN_IDENT_PATTERN`, `:276-418` `do_check`, `:967-977` dry-run + `--compile` branch,
  `:1005` status gate, `:1047` manifest-exists refusal, `:1057` challenge path derivation.
- `run-task-observers.sh`: `:128-137` capture-then-delete.
- `lean-challenge-observe.sh`: `:92-107` resting-status dispatch, `:110` unconditional `exit 0`.
- `lean-plan-compliance-check.sh`: `:270-282` manifest join into `search_roots`.
- `TruthClauses.lean`: `:239` `BotClause`, `:259` `UntlClause`, `:291` `AllFutureClause`.
- `Connectives.lean`: `:67` `HasBot`, `:82` `HasUntl`, `:97` `HasAllFuture`, `:227` `release`,
  `:247` `trigger`.
- `specs/989_.../plans/01_pointed-semantic-lemmas-followups.md`: `:427` the pinned section.
- `ORGANISATION.md`: `:193` the `Challenge.lean` row.

### Searches used

No Mathlib search tool (`leansearch`, `loogle`, `leanfinder`, `state_search`,
`hammer_premise`) was called: the task names no unknown mathematical concept and every
declaration at issue is already in this repository. Evidence was gathered by direct source
reading, `grep`/`git` over the working tree, and the compiled probes tabulated above. No rate
limit was encountered and no MCP fallback was needed.
