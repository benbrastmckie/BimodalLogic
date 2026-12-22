# CI/CD Process

This document describes the Continuous Integration and Continuous Deployment (CI/CD) pipeline for the ProofChecker project.

## Overview

The ProofChecker project uses GitHub Actions to automatically build, test, and lint the codebase on every push to `main` and on every pull request, whatever branch it targets. This ensures code quality and prevents regressions from being merged.

### Pipeline Summary

```
Push/PR → GitHub Actions → Build → Test → Lint → lean_exe roots →
  BimodalTools → BimodalLib → library-index.sh --check →
  check-module-invariants.sh (full pass) → check-copyright-headers.sh --strict →
  readme-lint.sh → … → mk_all --lib FormalSystem --check → lint-style → Results
```

**Typical CI runtime**: 7-10 minutes (with Mathlib cache) for the build/test/lint stages, plus
roughly 40s for most of the check-script steps documented below (see "Runtime Budget" in
"Wiring a New Check Script") and a further ~4m14s for `check-module-invariants.sh` now that it
runs in full mode rather than `--no-build` — typical CI runtime is therefore roughly 11-15
minutes end to end. See "Check Module Invariants Step" and "Known Not-in-CI Gaps" below for the
measured figures this covers.

## Workflow Configuration

The CI workflow is defined in `.github/workflows/ci.yml` and uses the official [leanprover/lean-action](https://github.com/leanprover/lean-action) GitHub Action.

### Triggers

| Event | Trigger |
|-------|---------|
| Push to `main` | Automatic |
| Pull request to any base branch | Automatic |
| Manual dispatch | Via GitHub Actions UI |

`pull_request` carries no `branches:` filter. Such a filter matches the pull request's base
branch, so restricting it to `main` withholds CI from every pull request in a stacked series
except the bottom one, and from any slice that GitHub auto-retargets onto `main` when its own
base merges (`base_ref_changed` is not a `pull_request` activity type, so retargeting creates
no run). Keeping the trigger unfiltered is what lets each slice of a stack be reviewed against
its own checks.

### Jobs

The workflow runs a single job named "Build, Test, and Lint" with the following steps:

1. **Checkout**: Clone the repository
2. **lean-action**: Build, test, and lint using Lake with Mathlib caching

### Configuration Options

```yaml
uses: leanprover/lean-action@v1
with:
  build: true          # Run lake build
  test: true           # Run lake test
  lint: true           # Run lake lint
  use-mathlib-cache: true  # Download Mathlib cache
  build-args: "--wfail"    # Compiler warnings fail the build
```

## CI Steps Explained

### Build Step

**Command**: `lake build`

The build step compiles all Lean source files in the project:

- `FormalSystem` library (the default target; package `BimodalLogic`)
- `BimodalTest` test library
- All executable scripts

**What it checks**:
- Lean syntax correctness
- Type checking
- Import resolution
- Elaboration success

**Warning gate — two gates, both live.**

`--wfail` on this step is the hard stop: any compiler warning fails the build. C28 in the
"Check module invariants" step is the diagnostic half — it measures the warning surface from
Lake's own trace store and compares it per file and per linter against `scripts/warning-budget.txt`,
so a failure says which file and which linter rather than just stopping. C28 is build-free by
construction, so it runs identically whether invoked with `--no-build` or in a full pass —
independent of which mode CI's "Check module invariants" step runs (full, as of this writing).

The asymmetry is the point. If an upstream Mathlib deprecation lands mid-cycle and floods the
tree, reverting the one `build-args` line above leaves C28 still holding the line on every other
class, and the new class can be absorbed into the baseline with an explicit disposition and a
recorded reason rather than by turning the gate off. Every non-zero baseline entry must carry a
`#` reason line directly above it or the scanner exits 2.

The baseline is currently **zero**: `scripts/warning-budget.txt` records no entries, so any new
warning fails both gates.

The warnings these gates see include Mathlib's standard syntax-linter set, which `lakefile.toml`
enables at package level (`weak.linter.mathlibStandardSet`, plus `weak.linter.style.longFile`).
The set's only opt-out is `hashCommand` for the `BimodalTest` library. Every class in the set has
a `blocking` disposition row in `scripts/warning-budget.txt`. The policy for scoped suppressions,
long-file baselines and heartbeat budgets is in `LEAN_STYLE_GUIDE.md`, under "Lint-Suppression
Policy". C30 forbids blanket linter options and unscoped heartbeat budgets.

`--iofail` is rejected permanently, not merely deferred: it is `--fail-level=info`, and
`FormalSystem/MainResults.lean` emits 54 deliberate `info:` messages (25 `#check` plus 29
`#print axioms`) as a documented invariant surface that C2, C14 and C21 all read. cslib's CI
records its own `--wfail --iofail` combination as permanently red by design; that precedent is
not copyable here.

### Test Step

**Command**: `lake test`

The test step runs the project's test suite using the configured test driver (`lake exe test`).

**What it runs**:
- Unit tests for formula construction, contexts, operators
- Integration tests for soundness, proof workflows
- Property tests using the plausible library
- Example derivation tests

See [TESTING_STANDARDS.md](TESTING_STANDARDS.md) for detailed test organization.

### Lint Step

**Command**: `lake lint`

The lint step runs the project's lint driver (`lintAll`) which orchestrates:

1. **Environment linters** (`runEnvLinters`): Post-compilation checks on declarations
2. **Style linters** (`lintStyle`): Text-based checks including:
   - Trailing whitespace
   - Line length (100 character limit)
   - Non-breaking spaces

**Auto-fixing**: Run `lake lint -- --fix` locally to auto-fix some issues.

### Compile lean_exe Roots Step

**Step name**: `Compile lean_exe roots (outside the library closures)`

**Command**: for each `lean_exe` root printed by `python3 scripts/lake_targets.py exe-roots`, `lake build "$root"`.

`scripts/lake_targets.py` is the single reader of `lakefile.toml` for every script and CI step
that enumerates Lake targets (this step, and C6, C16, C25 and C25N in
`check-module-invariants.sh`). It applies Lake's omitted defaults and exits non-zero when the
lakefile is missing, unparseable, or declares no target of the requested kind, so a moved or
reshaped lakefile fails the step instead of producing an empty root list.

Every `lean_exe` root sits outside both library root closures (`FormalSystem`, `BimodalTest`),
so the lean-action build step above never elaborates any of them on its own. This step compiles
each one as a MODULE target (elaboration and C emission, no linking), reusing the Lake cache the
lean-action step already populated. It exists because an executable root broke without CI
noticing, since nothing else observed it. The local counterpart is `check-module-invariants.sh`'s
C25, which reads the same root list; the "Check Module Invariants Step" below now runs in full
mode and so also runs C25, redundantly with this step and with lean-action. The redundancy is
accepted: this step's early, cache-warm failure localizes a broken exe root faster than waiting
for the later full-mode step.

### Compile BimodalLib Steps

**Step names**: `Compile BimodalLib (outside defaultTargets)`, `Compile BimodalLibTest`,
`Check the library index (scripts/library-index.sh --no-build --check)`

**Commands**: `lake build BimodalLib --wfail`; `lake build BimodalLibTest --wfail`;
`bash scripts/library-index.sh --no-build --check`.

`lean_lib BimodalLib`, the library of TM results, is outside `defaultTargets`, so the
lean-action build step compiles none of it. The first step builds it with warnings as errors.
That build is also the registration check: `BimodalLib/Theorems/Complete.lean` fails to
elaborate when a closed derivation under `FormalSystem/Theorems/` has no `register_theorem`
line. The second step builds the tests, which pin the failing direction of each command against
a fixture. Both are hard stops, as the other compile steps are.

The third is a check step in the sense of "Wiring a New Check Script": it carries
`id: library-index` and `continue-on-error: true` and is reported by `Report results`. It fails
when the committed `BimodalLib/INDEX.md` differs from a fresh rendering. It calls `lean`, so it
has no `if: !cancelled()` guard and is skipped when the build is broken. The library and the
commands are described in [bimodal-lib.md](../reference/bimodal-lib.md).

### Check Module Invariants Step

**Step name**: `Check module invariants (scripts/check-module-invariants.sh)`

**Command**: `bash scripts/check-module-invariants.sh`

**What it gates**: the full module-invariant suite (import resolution, copyright/
task-reference/path checks, sorry inventory, docstring coverage, README duplication, the
per-root `env_linter` ceiling, axiom-baseline drift, and more), including the checks that
require a fresh `lake build` — C1/C2/C6/C14's `#print axioms` half/C16 (both halves)/C24/C25/
C36b. It runs after the lean-action and lean_exe steps so the Lake cache is warm. Measured on a
warm cache: ~4m37s wall for the full pass versus ~23.6s for the structural-only `--no-build`
pass — a delta of roughly 4m14s (see "Known Not-in-CI Gaps" below for the coverage that delta
buys).

**Run locally**: `bash scripts/check-module-invariants.sh` (the full form CI now runs), or
`bash scripts/check-module-invariants.sh --no-build` for the faster structural-only subset when
iterating on a check that does not touch the build-dependent half.

**C9D became gating (2026-09-17)**: `ENFORCE_C9_DOCS` now defaults to 1 in the script (no
task-number citations under `docs/`), so this CI step gates on it too, with no workflow change
required — `ci.yml` invokes `check-module-invariants.sh` bare and inherits whatever default the
script sets. See `docs/development/MODULE_INVARIANTS.md`'s "Adding a Check" section.

### Check Copyright Headers Step

**Step name**: `Check copyright headers (scripts/check-copyright-headers.sh --strict)`

**Command**: `bash scripts/check-copyright-headers.sh --strict --exclude '*/Boneyard/*' FormalSystem`

**What it gates**: every live (non-`Boneyard`) `.lean` file under `FormalSystem/` carries a
conforming copyright header. The bare invocation (no `--strict`) always exits 0 regardless of
findings, so only this strict, live-set form is a real gate — never wire the bare form.

**Run locally**: the exact command above.

### Check README Health Step

**Step name**: `Check README health (scripts/readme-lint.sh)`

**Command**: `bash scripts/readme-lint.sh`

**What it gates**: Checks 1 (every directory with `.lean` files has a README) and 3 (every
relative markdown link in a `FormalSystem/**/README.md` resolves) always affect the exit code.
Check 4 (a README's `Last verified` date, missing or predating its directory's last commit)
also affects the exit code, but only for a *new* finding — one absent from
`scripts/readme-date-baseline.txt`. `ENFORCE_README_DATES` controls this and defaults to 1; see
`MODULE_INVARIANTS.md`'s `ENFORCE_README_DATES` section for the full debt-pinning mechanism.

**Informational only (never fails CI)**: Check 2 (files not listed in a README's own file
table) is reported but deliberately never gated — see the script's own header comment for why.
Check 4's baseline-grandfathered findings are informational in the same sense; every finding
present when the baseline was generated is reported without failing the gate. The script's
summary block states the live info/new counts for both checks on each run, and its terminal
`RESULT:` line is the authoritative pass/fail signal — additionally annotated with
`[stale-date check SKIPPED: shallow clone]` on every exit path whenever Check 4's stale-date
sub-check could not run against a shallow clone's history, so a pass that checked less remains
distinguishable from a full pass by that one line alone.

**Run locally**: `bash scripts/readme-lint.sh`.

### Typst Sync Check — Local Pre-Commit Counterpart

`scripts/typst-sync-check.sh`'s Check 2 (count freshness: `typst/generated/status.typ` vs. a
live regeneration) now has a local pre-commit counterpart, `.githooks/pre-commit`, installed via
`bash scripts/install-git-hooks.sh` (see `CONTRIBUTING.md`'s "Development Setup"). The hook
fires only when a commit's staged set touches a `.lean` path, and calls
`scripts/typst-sync-check.sh --counts-only` (build-free) to block the commit on drift before it
ever reaches CI.

This is a convenience, not a replacement: **CI's `typst-sync-check.sh` step is deliberately
unchanged** and remains the authoritative backstop. `git commit --no-verify` bypasses the local
hook (the legitimate case being drift caused by another writer's uncommitted `.lean` files on a
shared tree), and CI's own Check 2 still catches an unfixed bypass. See
`scripts/typst-sync-check.sh --help` for the full mode list (`--counts-only`, `--fix`).

## Wiring a New Check Script

This is the convention every task that adds a new gating step to `.github/workflows/ci.yml`
follows. It was established when `check-module-invariants.sh --no-build`,
`check-copyright-headers.sh --strict`, and `readme-lint.sh` were first wired in, alongside the
independently-wired `check-evidence-probes.sh`, `check-metalogic-cycles.sh`, and
`typst-sync-check.sh` steps.

### 1. Step Naming

The step's `name:` contains the script's path (or its exact invocation, when a flag
distinguishes the gated form from a non-gating one, e.g. `--strict`), so the Actions UI
identifies which script failed without opening the log. The step body is:

```yaml
- name: <Human label> (scripts/<script>.sh <relevant flags>)
  id: <short-slug>
  continue-on-error: true
  # Only for a check with no lake/lean dependency -- see "Non-Blocking Checks" below.
  if: ${{ !cancelled() }}
  run: |
    set -euo pipefail
    echo "::group::bash scripts/<script>.sh <exact args>"
    bash scripts/<script>.sh <exact args>
    echo "::endgroup::"
```

`set -euo pipefail` and the `::group::`/`::endgroup::` wrapping match the existing `Compile
lean_exe roots` step's convention.

### 1a. Non-Blocking Checks and the Aggregating Gate

Every check step carries `id:` and `continue-on-error: true`, and the `Report results` step at
the bottom of the job is what actually fails the job, from the collected `outcome` of each check.

This is deliberate. The checks are mutually independent — a stale README says nothing about
whether `lint-style` passes — so a check that hard-stops the job destroys information: it hides
the verdict of every check below it, and the next run after the fix is the first time anyone
learns whether those checks were green. That cost is a full job round trip, and this job runs
roughly 30 minutes. It is not hypothetical: a run that failed on `readme-lint.sh` left the five
checks after it unexecuted, and all five turned out to be green, so the whole round trip bought
nothing.

Two rules follow, and a new check step must satisfy both:

1. **Add a `report` line to `Report results`** for the new step, and bump its `expected` count.
   A check whose outcome is never reported there can fail without failing the job. The count
   assertion in that step exists to make this omission loud rather than silent — it fails the
   job with an explicit out-of-sync error.
2. **`if: ${{ !cancelled() }}` iff the check needs no `lake`/`lean`.** A pure text check stays
   meaningful when the build is broken, so it should still run and report then. A check that
   calls `lake` or `lean` must *not* carry this guard: it is left on the default `if: success()`
   so a broken build skips it instead of producing a cascade of failures that all restate the
   build failure.

`skipped` is a legitimate non-failure outcome in the gate, and is exactly how that second rule
surfaces. The build and compile steps themselves remain hard stops, and fail the job on their
own.

### 1b. Derived-Artifact Gates on a Stacked Pull Request

A gate whose subject is a DERIVED artifact — one regenerated from the whole tree — cannot be
satisfied by a slice in the middle of a stacked series. README `Last verified:` stamps,
`typst/generated/*.typ`, the generated root `FormalSystem.lean` and the module-invariant
manifests are all functions of the entire tree, so a series regenerates them once, in the slice
that owns the repository-level change — necessarily the last one. Enforcing them on a slice
under review reports a fact about the series' shape, not a defect in that slice.

Such a gate is therefore wired through `report_derived` rather than `report` in the "Report
results" step. The classification keys on the pull request's HEAD branch: when
`github.head_ref` matches `slice/<series>/<slice>` — the branch shape `/slice` creates — and
the head branch lives in this repository rather than a fork, a failing derived gate prints an
`ADVISORY` line instead of `FAIL` and does not fail the job; its own log group is still printed
in full, and a `::warning::` names the count. The gate stays BLOCKING on a push to `main`,
which is the only tree that is supposed to be coherent, and on every pull request that is not a
series slice. A non-derived gate failing on a slice still fails the job as usual.

The head branch, not the base, is what answers the question the rule means to ask — is this a
tree a series is still being assembled through? Keying on the base instead holds the series'
BOTTOM slice to the full set, because that slice targets `main`, even though its tree is no
more coherent than any other mid-series tree; that slice is then the only one in a series
reported red.

The branch name is the only marker available, because both documents that declare a series'
members are unreadable from a landing commit, by two unrelated mechanisms:

| Document | Path | Why a landing commit does not carry it |
|---|---|---|
| Series | `specs/.orchestration/slices/<id>.json` | Gitignored, by `specs/.gitignore`'s `**/.orchestration/`, so untracked on every ref — orchestrator runtime state by design. The rest of `specs/` is tracked; `.orchestration/` is carved out of it. |
| Plan | `.slice-plans/<id>.json` | Tracked on the work ref, but held out of every landing commit by the series' own `not_landing: [".slice-plans/**"]`. |

Neither is a gap to close by landing a manifest that projects them. The series document is
deliberately runtime state, so a tracked copy of it would have to be kept in step by hand or by
a hook, and would be wrong exactly when it was not. The branch shape needs no synchronisation
and `/slice` guarantees it by construction, which is why the convention is the design here
rather than a workaround for a missing file.

One consequence follows and is worth stating: the series' LAST slice is advisory here too, and
its tree is the coherent one, so its derived gates are the ones that carry information. Read
them before merging that slice. The push-to-main run is what enforces them.

The advisory set is exactly those gates measured to fail mid-stack for this reason:
`check-module-invariants.sh`, `check-header-attribution.sh --strict`, `readme-lint.sh`,
`typst-sync-check.sh`, and `mk_all --lib FormalSystem --check`. Add to it only on the same
evidence — a measured mid-stack failure traceable to whole-tree regeneration — never on the
expectation that a gate might be inconvenient.

### 2. Skip-and-Report-Neutral Convention

When a check's input may legitimately be absent in CI (for example, an external paper the repo
does not vendor), the step or script must detect that case explicitly, print a line starting
`SKIP (neutral): <reason>`, and exit 0. A missing input must never be reported as a failure, and
a present-but-wrong input must never be silently skipped — the skip path is for a genuinely
absent input only, not a shortcut around a real check.

`check-paper-definitions.sh` is the reference implementation of this convention: when the
upstream paper file is absent (always the case on the runner) and neither `--against` nor
`--resolve` was given, it prints `SKIP (neutral): paper not found at <path>` and exits 0, while a
missing record file stays a failure (exit 2).

### 3. Cache-Warm Placement

Any check that calls `lake`/`lean` is placed after the lean-action step and after the `Compile
lean_exe roots` step, so it reuses the Lake cache both already populated rather than triggering
a cold build. A check with no `lake`/`lean` dependency (pure `bash`/`grep`/`python3` text
scanning) has no placement constraint of its own, but by convention every new step is still
appended directly before `Report results`, so the step list reads top-to-bottom in the order
checks were wired.

### 4. Runtime Budget

Measured locally on a warm Lake cache (`lake build` already run), 2026-09-16. The two "Local"
columns are two independent measurements of the same commands: "full env" is a normal shell
run; "minimal env, extracted body" re-derives the exact `run:` body from the committed YAML
(never retyped) and runs it under a minimal `env -i` PATH, as a rough local approximation of the
`ubuntu-latest` runner:

| Step | Local, full env | Local, minimal env (extracted body) | Actions-measured |
|------|------------------|--------------------------------------|-------------------|
| `Check module invariants (scripts/check-module-invariants.sh)` (full pass) | ~4m37s, measured 2026-11-27 (warm cache; the step runs the full pass, not the structural-only `--no-build` invocation) | — | _(fill in from a confirmation run — see the implementation summary's remote-confirmation checklist)_ |
| `Check copyright headers (scripts/check-copyright-headers.sh --strict)` | 10.98s | 4.5s | _(pending)_ |
| `Check README health (scripts/readme-lint.sh)` | 7.34s | 4.7s | _(pending)_ |
| `Typst sync check (scripts/typst-sync-check.sh)` | 13.6s | 14.1s | _(pending)_ |
| `Check paper definitions (scripts/check-paper-definitions.sh)` | 0.85s (paper present, full manifest walk; 0.03s on the unchanged-checksum fast path), measured 2026-09-17 | 0.02s (paper absent: the neutral-skip path CI takes) | _(pending)_ |
| `Check the generated library root (lake exe mk_all --lib FormalSystem --check)` | 0.84s (executable already built), measured 2026-09-21 | 0.82s | _(pending; the first run on a cold runner also compiles and links the `mk_all` executable, which the local figures exclude)_ |
| `Text-based style linters (lake exe lint-style)` | 4.1s (executable already built), measured 2026-09-21 | 4.7s | _(pending; the first run on a cold runner also compiles and links the `lint-style` executable)_ |
| **Sum (added local delta)** | **~5m15s** (~4m37s module-invariants + ~38s remaining steps) | _(not comparable — the module-invariants full pass has not been measured in the minimal-env harness)_ | _(pending)_ |

A task that wires a new check step updates this table in the same change, adding its own row
and re-summing.

### Known Not-in-CI Gaps

CI runs `check-module-invariants.sh` in full mode (no `--no-build`), so every check the script
defines executes there, including the build-dependent half. A full-mode run on this codebase
(2026-11-27, warm cache) was measured green across C1, C2, C6, C14's `#print axioms` half, C16
(both halves), C24, C25, and C36b (see `scripts/check-module-invariants.sh`'s header and C28's
header note for the corresponding local/CI coverage statements).

No check this script defines is absent from CI. Should a future check introduce a
`--no-build`-only path (for example, a new evaluative check gated behind a flag this script does
not set unconditionally), record it here.

**C33 is build-free by design, for the same reason as C28 below**: it asserts that the
generated library root `FormalSystem.lean` is byte-current, and it does so with a build-free
python3 mirror of Mathlib's generator, so it has always run under both `--no-build` and a full
pass identically. The generator itself runs too, as the separate `lake exe mk_all --lib
FormalSystem --check` step, so a Mathlib bump that changes `mk_all`'s output is caught by the
real tool rather than by a mirror that has silently drifted.

**C28 is build-free by design, for the same reason.** The compiler-warning budget reads Lake's
own `.lake/build/lib/lean/**/*.trace` store, which records each module's diagnostics and replays
them on a cache hit, so it has always run identically under `--no-build` and in a full pass —
independent of which mode CI runs, and unaffected by this flip.

`readme-lint.sh`'s Check 4 (README date freshness) dates each directory via
`git log -1 -- "$dir"`, which requires real commit history. The `build` job's single
`actions/checkout@v5` step sets `fetch-depth: 0` (see the inline comment on that step), so CI
checks out full history and Check 4's stale-date sub-check runs there exactly as it does in a
local full-history run. If a checkout step is ever reduced to a shallow depth, `readme-lint.sh`
detects the condition, skips only the stale-date sub-check (the missing-date sub-check needs no
history and is unaffected), and marks every exit-path `RESULT:` line with
`[stale-date check SKIPPED: shallow clone]` so that condition stays visible rather than
producing a `RESULT: PASS` indistinguishable from a full pass.

## Caching Strategy

### Mathlib Cache

The lean-action automatically downloads prebuilt Mathlib binaries using `lake exe cache get`. This reduces build time from ~40 minutes to ~5 minutes.

**Cache key factors**:
- Mathlib version (from `lake-manifest.json`)
- Lean toolchain version (from `lean-toolchain`)

### GitHub Actions Cache

Build artifacts are cached between workflow runs. This caching is provided by
`leanprover/lean-action@v1` itself — every workflow's build step invokes that action, whose
`use-github-cache` input defaults to `true`, and the cache it restores/saves covers the whole
`.lake` directory (so `.lake/build`, this repository's own compiled artifacts, is covered along
with Mathlib's oleans). There is deliberately no separate `actions/cache` step anywhere under
`.github/workflows/`; its absence is not evidence that `.lake/build` goes uncached — it is
already handled by the action in use.

- **Primary key**: OS + architecture + manifest + commit hash
- **Fallback key**: OS + architecture + manifest

**To disable caching** (for debugging):
```yaml
use-github-cache: false
```

**Known boundary — per-job save point.** The `actions/cache/save` half of this mechanism runs
*inside* the single `lean-action` step, once that step's own build/test/lint work finishes. Any
`lake build` invocation placed *after* that step in the same job writes into `.lake/build` after
the snapshot was already taken, so that later output is not persisted and is re-elaborated on
every subsequent run. In `ci.yml`'s `build` job this currently affects the `Compile lean_exe
roots` loop, the `lake build BimodalTools --wfail` / `lake build BimodalToolsTest --wfail`
steps and the `lake build BimodalLib --wfail` / `lake build BimodalLibTest --wfail` steps that
follow the main `lean-action` step. This is a known characteristic of the current
design, not a defect being tracked for a fix here; closing it would mean setting
`use-github-cache: false` and hand-rolling a job-wide `actions/cache/restore` (right after
checkout) plus `actions/cache/save` (as the job's last step) instead, a change that should carry
its own before/after timing rather than being assumed to help.

**Re-verifying the live cache.** To confirm caching is actually active for this repository
rather than trusting this description: `gh api repos/<owner>/<repo>/actions/caches` lists the
live cache store entries (key family, size, last-accessed time); and inside a completed run's
log (`gh run view <run-id> --log`), the "Build, test, and lint with Lean" step reports a `Cache
restored from key:` (or `Cache hit for restore-key:`) line on a cache hit, and a `Cache Size:`
line when the save half runs. `leanprover/lean-action@v1`'s cache behavior is described here as
observed under the `v1` tag at the time of writing; since `v1` is a moving tag, re-run these two
checks rather than assuming this description stays accurate indefinitely.

## Interpreting CI Results

### Success

All checks pass:
```
Build status: SUCCESS
Test status: SUCCESS
Lint status: SUCCESS
```

A green checkmark appears on the PR/commit.

### Failure

One or more checks fail. Check the GitHub Actions log for details:

**Build failure**: Compilation error in Lean code
**Test failure**: One or more tests did not pass
**Lint failure**: Code style violations

### Output Variables

The workflow outputs status variables for each step:
- `build-status`: "SUCCESS" | "FAILURE"
- `test-status`: "SUCCESS" | "FAILURE"
- `lint-status`: "SUCCESS" | "FAILURE"

## Common Failures and Fixes

### Build Failures

| Error | Cause | Fix |
|-------|-------|-----|
| "unknown identifier" | Missing import | Add the required import |
| "type mismatch" | Type error | Check types with `#check` |
| "failed to synthesize" | Missing instance | Add instance or import |
| Warning (`--wfail`) or `FAIL C28` | Unused variable, deprecated name, dead tactic | Fix it. For a dead
tactic that is load-bearing, a declaration-scoped `set_option linter.X false in` with a
comment recording why is an accepted resolution |
| `FAIL C28` | A file's warning count exceeds its `scripts/warning-budget.txt` baseline | Fix the warning; the baseline is a ceiling and may only decrease |

### Test Failures

| Error | Cause | Fix |
|-------|-------|-----|
| "#guard failed" | Assertion failed | Fix the logic being tested |
| "example failed" | Proof doesn't type-check | Fix the proof |
| Timeout | Test takes too long | Optimize or skip |

### Lint Failures

| Error | Cause | Fix |
|-------|-------|-----|
| "This line ends with some whitespace" (`lint-style` step) | Whitespace at line end | Run `lake exe lint-style --fix` |
| "Line exceeds 100 chars" | Long line | Break line manually |
| "Non-breaking space" | Wrong space character | Replace with regular space |

## Running CI Locally

Before pushing, verify your changes locally:

```bash
# Build the project (compiler warnings fail, exactly as CI does)
lake build --wfail

# Check the warning budget (C28's half of the gate; needs a quiescent trace store)
python3 scripts/warning-budget.py

# Run tests
lake test

# Run linters
lake lint

# Auto-fix lint issues
lake lint -- --fix

# Check module invariants (full pass, matches the CI step; ~4m37s on a warm cache)
bash scripts/check-module-invariants.sh

# Check copyright headers (strict, live-set form -- the bare form always exits 0)
bash scripts/check-copyright-headers.sh --strict --exclude '*/Boneyard/*' FormalSystem

# Check README health
bash scripts/readme-lint.sh

# Run the text-based style linters (add --fix to repair trailing whitespace)
lake exe lint-style

# Check the generated library root; after adding, moving or deleting a module under
# FormalSystem/, regenerate it with the same command minus --check and commit the result
lake exe mk_all --lib FormalSystem --check

# Check Typst/Lean sync (name resolution, count freshness, machine appendix)
bash scripts/typst-sync-check.sh

# Build the results library and its tests (outside defaultTargets, so `lake build` skips them),
# and check that BimodalLib/INDEX.md is current; drop --check to regenerate it
lake build BimodalLib --wfail
lake build BimodalLibTest --wfail
bash scripts/library-index.sh --check

# If Check 2 (count freshness) is red after adding/removing a .lean file, repair it
# (needs a built library):
bash scripts/typst-sync-check.sh --fix
```

## Branch Protection (Recommended)

To require CI to pass before merging, configure GitHub branch protection:

1. Go to **Settings** → **Branches** → **Branch protection rules**
2. Click **Add rule** for `main`
3. Enable:
   - **Require status checks to pass before merging**
   - Select the "Build, Test, and Lint" check
   - **Require branches to be up to date before merging**

## Future Improvements

### Code Coverage

Code coverage reporting is not currently implemented. There is no production-ready code coverage tool for Lean 4 as of 2026. This will be added when tooling becomes available.

### Documentation Builds

The API documentation is built and deployed by `.github/workflows/docs.yml`, a separate workflow
from `ci.yml`. Its prerequisites are recorded in that file's header: a `lakefile.toml` (the
`leanprover-community/docgen-action` step reads the package name and default targets from it and
has no fallback for a Lean-syntax lakefile), `leanprover/lean-action` running before the docgen
step, the repository's Pages source set to **GitHub Actions**, and a `push` event (the action
builds and deploys only on push). The published site is
<https://benbrastmckie.github.io/BimodalLogic/docs/>.

LaTeX documentation builds could be added as a separate CI job if needed:

```yaml
# Example (not implemented)
- name: Build LaTeX docs
  run: cd latex && latexmk -pdf BimodalReference.tex
```

### Automated Mathlib Updates

The [oliver-butterley/lean-update](https://github.com/oliver-butterley/lean-update) action can automate Mathlib version updates.

## References

- [leanprover/lean-action](https://github.com/leanprover/lean-action) - Official GitHub Action
- [TESTING_STANDARDS.md](TESTING_STANDARDS.md) - Test organization and requirements
- [Lake Documentation](https://lean-lang.org/doc/reference/latest/Build-Tools-and-Distribution/Lake/) - Build system reference
