# Implementation Plan: Task #988

- **Task**: 988 - Fix scripts/readme-lint.sh reporting PASS in CI without checking stale dates
- **Status**: [COMPLETED]
- **Effort**: 1.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/988_readme_lint_stale_date_check_on_shallow_clones/reports/01_shallow-clone-stale-date-fix.md
- **Artifacts**: plans/01_shallow-clone-skip-annotation.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false

## Overview

Two of the task's three deliverables are already true on this branch and are planned as
verify-only, not re-implement. The one remaining implementation surface is deliverable (3): make
a shallow-clone `RESULT: PASS` lexically distinguishable from a full-history `RESULT: PASS` by
appending a `SHALLOW_CLONE`-conditioned annotation to all three terminal `RESULT:` echo call
sites in `scripts/readme-lint.sh`. A third phase corrects `docs/development/CI_CD_PROCESS.md`,
which currently asserts the opposite of both already-landed facts and so actively reproduces the
confusion this task exists to remove.

### Research Integration

The research report establishes, and this plan's own re-measurement confirms:

- `fetch-depth: 0` is present on the `build` job's single `actions/checkout@v5` step
  (`.github/workflows/ci.yml:43`), with a 16-line inline comment at lines 27-43 naming both
  `git log`-derived consumers and the specific failure mode each exhibits at depth 1. That
  comment is the deliverable-(1) "state which and why": the branch chosen is *check out enough
  history*, not *fail loudly*, justified at the point of use.
- The three READMEs named in the task description each carry `Last verified: 2026-11-25`, equal
  to their own directory's last-commit date, and none of the three appears in
  `scripts/readme-date-baseline.txt` (`grep -c` returns 0) — the deliverable-(2)-correct
  outcome, reached without widening the baseline.
- `scripts/readme-lint.sh`'s terminal gate (lines 412-427) computes `RESULT:` purely from
  `$MISSING`, `$BROKEN`, `$STALE_NEW`, `$NODATE_NEW` and never reads `$SHALLOW_CLONE`. The
  summary block does name the skip (line 346-349), but the one line every downstream reader
  keys on does not.

This plan follows the report's recommendation to scope narrowly and adds one phase the report did
not reach: the documentation surface found during plan-time verification (see Phase 3).

### Carried-Figure Re-Validation

Every trigger-class claim in the task description was checked against live state at plan time.
Result, stated explicitly even where it only confirms:

| Description claim | Live check | Verdict |
|---|---|---|
| stale-date arm skipped at `SHALLOW_CLONE=1`, lines 66-68, 250, 331 | `grep -n 'SHALLOW_CLONE'` | CONFIRMED; same line numbers, plus two further sites at 346 and 397 the description did not name |
| `actions/checkout` shallow by default, so CI reports `RESULT: PASS` regardless | `grep -n fetch-depth .github/workflows/ci.yml` | SUPERSEDED: `fetch-depth: 0` is now set at line 43, so the CI run is no longer shallow |
| `FAIL (3 new stale dates)` with full history | `bash scripts/readme-lint.sh` on this non-shallow tree | SUPERSEDED: `Stale dates (new): 0`, `Missing dates (new): 0`, `RESULT: PASS` |
| three named READMEs stale on main | per-file stamp vs `git log -1 --format=%cs -- <dir>` | SUPERSEDED: all three stamped `2026-11-25`, equal to their directory date |
| the three rows are not in the baseline | `grep -c` over `scripts/readme-date-baseline.txt` | CONFIRMED: 0 rows, still not widened |
| a shallow pass is indistinguishable from a full pass at the `RESULT:` line | shallow fixture (see Phase 2) printed a byte-identical `RESULT: PASS` | CONFIRMED — this is the live defect |

Current measured figures for the CI invocation form (`bash scripts/readme-lint.sh`, roots default
to `FormalSystem`): 87 READMEs, 0 missing, 0 broken references, 76 files-not-listed (info), 61
stale dates (info), 4 missing dates (info), 0 new stale, 0 new missing, `RESULT: PASS`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was supplied to this dispatch.

## Goals & Non-Goals

**Goals**:
- A reader (or grep) seeing only `scripts/readme-lint.sh`'s terminal `RESULT:` line can tell
  whether the stale-date arm actually ran.
- The annotation rides every `RESULT:` call site, `FAIL` variants included, not just `PASS`.
- Deliverables (1) and (2) are confirmed intact by re-measurement and the evidence recorded.
- `docs/development/CI_CD_PROCESS.md` describes the gate as it actually behaves.

**Non-Goals**:
- No change to `.github/workflows/ci.yml`. `fetch-depth: 0` and its rationale comment are
  already in place; re-touching the file would risk a no-op or conflicting commit against
  concurrent siblings on this shared tree.
- No change to `scripts/readme-date-baseline.txt`, and no re-stamping of the three named
  READMEs. Both are already in the deliverable-correct state; the task explicitly forbids
  widening the baseline.
- No hard failure on a detected shallow clone, and no CI-environment detection added to the
  script. A shallow local or sandbox run is legitimate; deliverable (1)'s either/or is already
  discharged by the `fetch-depth: 0` branch, so the residual requirement is visibility, not
  refusal. (Considered and rejected: a `README_LINT_REQUIRE_HISTORY=1` opt-in set in the CI step
  so a future removal of `fetch-depth: 0` would fail loudly. It is a genuine belt-and-braces
  improvement but goes beyond the three deliverables and would re-open `ci.yml`; it belongs in
  its own task if wanted.)
- No annotation for `ENFORCE_README_DATES=0`. That setting demotes the stale/missing-date
  findings from gating to advisory — the arm still runs and still prints its counts — which is
  a different condition from a skipped arm, and the summary block already states it.
- No work on `scripts/check-header-attribution.sh`, which shares the same `fetch-depth`
  dependency. Out of this task's scope.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The annotation is added to the `PASS` branch only, leaving a shallow-clone `FAIL` indistinguishable from a full-history `FAIL` | M | M | Phase 2 enumerates all three echo sites (lines 417, 419, 424) and includes a deliberate negative test that forces a `FAIL` inside the shallow fixture |
| A sibling task (997, 999, 1000 dispatch this same cycle, none with a declared `file_scope`) edits `scripts/readme-lint.sh` or `docs/development/CI_CD_PROCESS.md` concurrently | M | L | Re-read each file immediately before editing; stage only this task's own hunks by explicit file list; never run `git-snapshot.sh` in its reverting default mode; on observing a foreign commit or modification, stop and report |
| The Phase 3 doc edit narrates its own correction ("previously", "no longer", "the workflow used to…") | M | M | `.claude/rules/no-record-versioning-in-deliverables.md` and `no-task-references-in-deliverables.md` both bind `docs/**`: state the current design only, cite `ci.yml`'s comment and `ENFORCE_README_DATES` as durable anchors, never a task number or a prior draft |
| `docs/development/CI_CD_PROCESS.md` is outside the task's declared `file_scope`, so `git-commit-scoped.sh`'s containment guard refuses the Phase 3 commit | M | H | Phase 1 widens `file_scope` in `specs/state.json` before any such edit exists |
| `verify-touched.sh` reports 8 failing suites for missing `agent-system/**` fixtures, unrelated to this task | L | H | Known standing baseline in this checkout (the `agent-system/` source store is absent here); attribute away rather than treat as a regression |
| The shallow-clone fixture is created inside the working tree and committed | M | L | Clone only into the session scratchpad, never under the repository; remove it in the same phase |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Re-validate the Already-Satisfied Deliverables and Widen file_scope [COMPLETED]

**Goal**: Establish, by measurement rather than inheritance, that deliverables (1) and (2) are
intact; capture the baseline figures Phase 3 will cite; and widen the task's declared
`file_scope` so Phase 3's commit is admissible.

**Tasks**:
- [x] `grep -n "fetch-depth" .github/workflows/ci.yml` and read the surrounding `with:` block
      (lines 26-43). Confirm `fetch-depth: 0` on the `build` job's one checkout step and that the
      comment names `readme-lint.sh`'s skipped stale-date arm. Record the line number.
      *(completed: fetch-depth: 0 confirmed at ci.yml:43, sole site)*
- [x] For each of `FormalSystem/Automation/ProofMode/README.md`, `FormalSystem/Tactic/README.md`,
      `FormalSystem/Theorems/ProofMode/README.md`: compare its `Last verified` stamp against
      `git log -1 --format=%cs -- "$(dirname FILE)"`. Confirm stamp is not older than the
      directory date.
      *(completed: all three stamped 2026-11-25, equal to their directory's last-commit date)*
- [x] `grep -c "FormalSystem/Tactic/README.md\|Automation/ProofMode\|Theorems/ProofMode" scripts/readme-date-baseline.txt`
      and confirm it returns 0 (the baseline was never widened).
      *(completed: returns 0)*
- [x] Run `bash scripts/readme-lint.sh` (the CI invocation form, no arguments) and capture its
      `=== Summary ===` block verbatim. Confirm `Stale dates (new): 0`, `Missing dates (new): 0`,
      `RESULT: PASS`.
      *(completed: 87 READMEs, 76 files-not-listed, 61 stale (info), 4 missing dates (info), 0 new of each, RESULT: PASS)*
- [x] Run `bash scripts/readme-lint.sh FormalSystem BimodalTools BimodalLib` (the wider local
      form) and capture its summary block too; note that the two forms report different
      informational counts because `ROOTS` differs.
      *(completed: 107 READMEs, 76 files-not-listed, 62 stale (info), 4 missing dates (info), 0 new of each, RESULT: PASS)*
- [x] Re-read `specs/state.json` immediately beforehand (a sibling may have written it), then add
      `docs/development/CI_CD_PROCESS.md` to task 988's `file_scope` array. Use a `python3` edit
      with `json.dump(..., ensure_ascii=False)` — the file already contains non-ASCII characters
      that `ensure_ascii=True` would corrupt wholesale.
      *(completed: already present in file_scope from an earlier commit; re-verified live via `jq`, no new edit needed)*
- [x] Commit `specs/state.json` by explicit file list.
      *(deviation: altered — no commit needed since file_scope already carried the entry; nothing to stage for this item)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the phase's only edit is one `file_scope` array entry in
`specs/state.json`, which no build or lint gate derives from, and every claim it makes is
established by running `scripts/readme-lint.sh` itself — the single gate this task concerns.

**Scope Hypothesis**: `fetch-depth: 0` appears at exactly one site in `.github/workflows/ci.yml`
(line 43); the baseline grep returns 0; all three READMEs are stamped `2026-11-25` against a
`2026-11-25` directory date; the CI-form run reports 76 files-not-listed, 61 stale (info), 4
missing dates (info), 0 new of each. Confirm each by running the command above before relying on
it; if any figure differs, record the live value and use that in Phase 3 instead.

**Files to modify**:
- `specs/state.json` - add `docs/development/CI_CD_PROCESS.md` to task 988's `file_scope`

**Verification**:
- All five checks above produce the stated results, or the divergence is recorded explicitly.
- `jq '.active_projects[]|select(.project_number==988)|.file_scope' specs/state.json` lists four
  entries including `docs/development/CI_CD_PROCESS.md`.
- `python3 -c "import json;json.load(open('specs/state.json'))"` exits 0.

---

### Phase 2: Annotate the Terminal RESULT Lines With the Skipped Arm [COMPLETED]

**Goal**: `scripts/readme-lint.sh`'s terminal `RESULT:` line states when the stale-date arm did
not run, on every exit path, so a pass that checked less is lexically distinguishable from a full
pass by any reader of that one line.

**Tasks**:
- [x] Re-read `scripts/readme-lint.sh` lines 405-430 and `grep -n 'RESULT:' scripts/readme-lint.sh`
      to confirm exactly three echo call sites before editing.
      *(completed: exactly three sites, at 417/419/424 before the header-comment edit shifted
      them)*
- [x] Immediately above the terminal `if` (currently line 413), compute the annotation once:
      `SHALLOW_NOTE=""` then `[ "$SHALLOW_CLONE" = "1" ] && SHALLOW_NOTE=" [stale-date check SKIPPED: shallow clone]"`.
      *(completed)*
- [x] Append `$SHALLOW_NOTE` to all three `echo "RESULT: ..."` lines: both `FAIL` variants and
      the `PASS` one. Leave the existing `Stale dates (info): (skipped: ...)` summary line
      untouched — it serves a reader scanning the whole summary; this annotation serves a reader
      who sees only the last line.
      *(completed)*
- [x] Update the script's own header comment (lines 42-46, which documents the exit-code contract)
      to state that the `RESULT:` line carries a skipped-arm annotation when the stale-date arm
      could not run.
      *(completed)*
- [x] `bash -n scripts/readme-lint.sh`.
      *(completed: exits 0)*
- [x] Full-history test: `bash scripts/readme-lint.sh` on this tree. Expect bare `RESULT: PASS`
      with no annotation (`git rev-parse --is-shallow-repository` reports `false` here).
      *(completed: bare "RESULT: PASS" confirmed)*
- [x] Shallow-clone positive test, inside the session scratchpad only:
      `git clone --depth 1 --no-local file:///home/benjamin/Projects/BimodalLogic sc988`, then
      `cd sc988 && git rev-parse --is-shallow-repository` (expect `true`) and
      `bash scripts/readme-lint.sh FormalSystem`. Expect
      `RESULT: PASS [stale-date check SKIPPED: shallow clone]`.
      *(completed: a plain `git clone` of this local repo only reflects committed history, so
      the uncommitted edited script was copied into the shallow clone before running it, to
      exercise the real edited behavior against a real shallow-history repo rather than the
      prior committed script; confirmed `RESULT: PASS [stale-date check SKIPPED: shallow clone]`)*
- [x] Shallow-clone negative test, in that same throwaway clone and never in the real tree:
      remove the `Last verified` line from one in-scope README to force `NODATE_NEW > 0`, re-run,
      and confirm the `FAIL` line also carries the annotation. Then `rm -rf` the fixture.
      *(completed: confirmed `RESULT: FAIL (0 new stale dates, 1 new missing dates) [stale-date check SKIPPED: shallow clone]`; fixture removed, `git status --short` shows no residue)*
- [x] Commit `scripts/readme-lint.sh` by explicit file list.
      *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the edit is confined to `scripts/readme-lint.sh`'s terminal echo lines
and is covered directly by `bash -n` plus running that script in both clone modes; no other gate
consumes its stdout (CI's `Report results` step reads the step's `outcome`, never its output).

**Scope Hypothesis**: exactly three `RESULT:` echo call sites exist (currently lines 417, 419,
424) and `scripts/readme-lint.sh` is the only file this phase needs to touch. Confirm with the
`grep -n` in the first task; if a fourth site exists, annotate it too rather than leaving it bare.

**Files to modify**:
- `scripts/readme-lint.sh` - compute `SHALLOW_NOTE` once at the terminal gate; append it to all
  three `RESULT:` echoes; extend the header comment's exit-code note

**Verification**:
- `bash -n scripts/readme-lint.sh` exits 0.
- Full-history run prints a bare `RESULT: PASS` (no annotation) and exits 0.
- Shallow-fixture run prints `RESULT: PASS [stale-date check SKIPPED: shallow clone]`.
- Shallow-fixture forced-failure run prints a `RESULT: FAIL (...)` line that also carries the
  annotation.
- `git status --short` shows no fixture directory anywhere under the repository.

---

### Phase 3: Correct the CI/CD Documentation of This Gate [COMPLETED]

**Goal**: `docs/development/CI_CD_PROCESS.md` describes the README-health gate as it actually
behaves — Check 4 gating on new findings, full history checked out, and the `RESULT:`-line
annotation as the distinguishability mechanism.

**Tasks**:
- [x] Re-read `docs/development/CI_CD_PROCESS.md` (the "Check README Health Step" section, around
      lines 203-219, and the `readme-lint.sh` Check 4 paragraph, around lines 371-377)
      immediately before editing.
      *(completed)*
- [x] Correct the "Informational only (never fails CI)" claim for Check 4: with
      `ENFORCE_README_DATES` defaulting to 1, a *new* stale or missing-date finding — one not
      pinned in `scripts/readme-date-baseline.txt` — fails the script. Only the
      baseline-grandfathered findings are informational. `MODULE_INVARIANTS.md`'s
      `ENFORCE_README_DATES` section already describes this correctly and is the durable anchor
      to cite.
      *(completed: "What it gates" and "Informational only" paragraphs rewritten, citing
      MODULE_INVARIANTS.md's ENFORCE_README_DATES section)*
- [x] Correct the Check 4 distortion paragraph: the `build` job checks out full history
      (`fetch-depth: 0`), so CI's Check 4 does run and does match a local full-history run; name
      the shallow-clone condition and the `RESULT:`-line annotation as what makes a skipped arm
      visible if history is ever absent again.
      *(completed)*
- [x] Replace the two hand-recorded counts in that section with Phase 1's measured CI-form
      figures (files-not-listed and the stale/missing-date informational counts), or restate them
      as "see the script's own summary block" rather than pinning a number that drifts.
      *(completed: restated as "the script's own summary block" rather than pinning a count)*
- [x] MUST state the current design only: no "previously", "no longer", "used to", "this
      document formerly said", and no task-number citation anywhere in the file
      (`.claude/rules/no-record-versioning-in-deliverables.md`,
      `.claude/rules/no-task-references-in-deliverables.md`).
      *(completed: `grep -niE "task [0-9]+|previously|no longer|used to|formerly" docs/development/CI_CD_PROCESS.md` returns no match)*
- [x] Commit `docs/development/CI_CD_PROCESS.md` by explicit file list.
      *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `docs/development/CI_CD_PROCESS.md` - correct Check 4's gating status, the `fetch-depth`
  paragraph, and the stale hand-recorded counts; record the skipped-arm annotation

**Verification**:
- Re-read both edited sections and confirm each claim against the live files
  (`.github/workflows/ci.yml:43`, `scripts/readme-lint.sh`'s `ENFORCE_README_DATES` default and
  terminal gate).
- `grep -niE "task [0-9]+|previously|no longer|used to|formerly" docs/development/CI_CD_PROCESS.md`
  surfaces no occurrence introduced by this phase.
  *(confirmed: no match)*
- Scoped touched-path check: `bash .claude/scripts/verify-touched.sh` over this task's touched
  paths (`scripts/readme-lint.sh`, `docs/development/CI_CD_PROCESS.md`, `specs/state.json`).
  The 8 suites that fail on missing `agent-system/**` fixtures are a standing, task-independent
  baseline in this checkout and are attributed away, not treated as a regression.
  *(run: 83 passed, 2 failed (NEW), 10 skipped, 95 total. The 2 NEW failures
  (test-orchestrate-batch-gate.sh, test-deploy-baseline-lib.sh) neither reference nor depend on
  either touched file; test-orchestrate-batch-gate.sh passed 65/65 when re-run in isolation
  (concurrency-induced flake against this shared batch's gate-lock mutex);
  test-deploy-baseline-lib.sh failed deterministically on 3 runs on a gate1 cache-skip control
  case outside gate1's declared `.claude/{scripts,hooks,context}/...` corpus, which excludes
  both `scripts/readme-lint.sh` (repo-root, not `.claude/scripts/`) and
  `docs/development/CI_CD_PROCESS.md` -- attributed as a standing, task-independent defect, not
  a regression from this phase; recorded via issue-record.sh)*
- The complete gate battery is NOT run as this phase's own criterion: under `/orchestrate` it is
  owed once per invocation and is explicitly deferred to the orchestration close.

## Testing & Validation

- [ ] Full-history run of `bash scripts/readme-lint.sh` exits 0 with a bare `RESULT: PASS`.
- [ ] Shallow-clone fixture run prints `RESULT: PASS [stale-date check SKIPPED: shallow clone]`.
- [ ] Shallow-clone forced-failure run carries the same annotation on its `RESULT: FAIL` line.
- [ ] `bash -n scripts/readme-lint.sh` exits 0.
- [ ] `.github/workflows/ci.yml` and `scripts/readme-date-baseline.txt` are unmodified
      (`git status --short` lists neither).
- [ ] The three named READMEs are unmodified.
- [ ] No fixture directory remains under the repository.

## Artifacts & Outputs

- `scripts/readme-lint.sh` with a skipped-arm annotation on all three terminal `RESULT:` lines.
- `docs/development/CI_CD_PROCESS.md` describing the gate's actual behavior.
- `specs/state.json` with a `file_scope` widened by one documentation path.
- One execution summary under
  `specs/988_readme_lint_stale_date_check_on_shallow_clones/summaries/`.

## Rollback/Contingency

Each phase commits exactly its own files, so reverting is per-phase and independent. Phase 2's
edit is a handful of lines in one shell script: `git revert` of that phase's commit, or a
targeted re-edit, restores the prior terminal gate with no cross-file coupling. Phase 3's edit is
prose-only. Phase 1's `file_scope` widening is harmless if left in place even if Phases 2-3 are
abandoned. On a shared, concurrently-dispatched working tree, do NOT use
`git-snapshot.sh` in its reverting default mode; if a defensive checkpoint is wanted, use
`bash .claude/scripts/git-snapshot.sh 988 --no-revert`.
