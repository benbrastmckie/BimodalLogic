# Research Report: Task #963

**Task**: 963 - proof_mode_nested_intro_patterns
**Started**: 2026-11-29T12:30:00Z
**Completed**: 2026-11-29T12:52:00Z
**Effort**: ~25 min (halted at the mandated adequacy-gate checkpoint)
**Dependencies**: 947 (completed), 951 (completed), 954 (completed) — all satisfied
**Sources/Inputs**:
- `docs/development/proof-mode-adequacy-perpetuity.md` (the mandated first read)
- `FormalSystem/Automation/ProofMode/Boolean.lean` (`lcases`, `lintro`, `casesProof`, `introduce`)
- `FormalSystem/Automation/ProofMode/Temporal.lean`, `Modal.lean`
- `docs/user-guide/proof-mode/boolean.md`, `docs/user-guide/proof-mode/temporal.md`
- `scripts/check-proof-mode-error-coverage.sh`, `scripts/proof-mode-error-coverage-manifest.txt`
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean`
- `records/proof-mode.md` (M6b), compiled probes via `lean_run_code`
**Artifacts**: - `specs/963_proof_mode_nested_intro_patterns/reports/01_nested-intro-patterns-research.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The mandated checkpoint fires.** The task description instructs: *FIRST read
  `docs/development/proof-mode-adequacy-perpetuity.md`; if its verdict is RE-PLAN, stop and
  report.* The verdict **is RE-PLAN** — two of three GO clauses fail (148 against 82 in
  aggregate, 4 wins of 19 entries). Research therefore halts at report-and-escalate rather than
  scoping the record as written.
- **This record is named by that verdict, and named favourably.** Of the five records RE-PLAN
  holds, the nested intro-patterns record is the single one the gate says should be
  *strengthened* rather than weakened: "This is the one whose premise the measurement
  **supports**." Its brief is missing-rule item 4 plus the P6 escape story (one intro pattern
  applied three times replaces three term-mode escapes worth 771 elaborated nodes against a
  230-node reference).
- **The strengthening the gate asks for is temporal; the record's architecture filing is
  Boolean-only.** Item 4 asks that the core `ltemporalIntro` accept every scope kind the chain
  names and that `keeping` become the default. The record's ARCHITECTURE line files it under
  Boolean with Boolean modules and states that pattern destructuring "must not reach into modal
  or temporal operators." These cannot both be executed as written. Resolving this is the user's
  call, not research's.
- **Measured: `lcases` already reaches into temporal operators today, by definitional
  unification rather than by design.** With controls, `lcases` on `▽φ` **opens two branches
  instead of refusing** (`▽φ` is `(△¬φ) → ⊥`, which unifies with the `or` encoding
  `A ∨ B = (¬A) → B` at `B := ⊥`), and on `△φ` it projects a conjunction. `Formula.box` and
  `Formula.allFuture` facts refuse correctly. Nesting patterns to arbitrary depth multiplies this
  wrong-success across every interior position.
- **The "add no rule that exists only to serve a pattern" constraint is satisfiable.** Both
  nestings elaborate to rules that already exist: `andFst`/`andSnd` for conjunction projection,
  `orCases` for disjunction splitting, `deductionTheorem` for `lintro`. No new rule is required.
- **The error-coverage gate is green at baseline and keys sites by in-declaration ordinal**, so
  a new `throwError` inserted ahead of an existing one in the same declaration silently
  invalidates that site's manifest row and its `@site` tag.

## Context & Scope

Researched: what nested introduction patterns for `lcases` and `lintro` would require, under the
record's own constraints (Boolean-family filing, no pattern-only rules, a negative test per new
`throwError`, existing acceptance tests unchanged), and whether the mandated adequacy-gate
precondition permits that scoping to proceed.

Constraints honoured: the description's own first instruction was executed before any other
work, and its stop condition was met. Everything below the Findings heading is grounding for the
revision decision, not a plan for the record as currently written.

Not researched (deliberately, as out of scope once the stop condition fired): a concrete pattern
grammar proposal, a phase decomposition, or an elaborator design. Those depend on which way the
Boolean-versus-temporal scope question is resolved.

## Findings

### The adequacy gate's ruling on this record

`docs/development/proof-mode-adequacy-perpetuity.md` § *Verdict* and § *What each downstream
record should change*:

| GO clause | Required | Measured | Verdict |
|---|---|---|---|
| Shorter in aggregate | script < hand | 148 against 82 (1.80× loss) | fails |
| Shorter for a clear majority | > half of 19 | 4 wins, 2 ties, 13 losses | fails |
| No escape longer than its original | escape ≤ original | no entry needs an escape | satisfied |

The gate sets `requires_user_review` on its own return precisely so that none of the five held
records is dispatched on an unrevised plan. The structural cause it identifies is that
**composition, not the rule set, is the binding constraint** — the hand proofs are short because
the library has already factored its own work, and a gate-one script may cite none of it.

The per-record recommendation for this record, quoted:

> **The nested intro-patterns record.** This is the one whose premise the measurement *supports*,
> and it should be strengthened rather than weakened. Item 4 above is its brief: `keeping` should
> be the default, the core form should accept every scope kind the chain names, and the P6 escape
> story shows that one intro pattern applied three times replaces three term-mode escapes.

Item 4 in full (§ *Missing-rule list*): the plain core `ltemporalIntro` was assigned to P7 and
failed twice — `ltemporal_intro future using []` leaves `⊢[fc] φ` with an **empty** context, and
the `△`/`▽` scope kinds do not exist in the core form at all. The refusal
``expected `future` or `past` `` is live at `FormalSystem/Automation/ProofMode/Modal.lean:322`
and `TemporalZTime.lean:255`. Seven of the eight Perpetuity entries rest on the `keeping` form,
and `ltemporalIntroKeeping` (`Temporal.lean:447`) was the one declaration admitted from the
excluded merge solely to make the gate measurable.

The P6 escape story (§ *P6's escape variant*): three raw term-mode escapes elaborating to 271,
339 and 161 nodes — 771 total against a 230-node reference. All three fall to one pattern applied
three times: take the scope operator off the fact with `ltemporal_intro … using`, then hand the
propositional leaf to `lclose`.

### The scope conflict this creates

The dispatched description's ARCHITECTURE line files this record at tier Derivation, **under
Boolean, modules Boolean**, and states: *"A rule's statement names only the operators of the
family or interaction it is filed under: pure family modules contain no implication, and an
interaction with Boolean is its own module. Pattern destructuring is a Boolean-family feature; it
must not reach into modal or temporal operators."*

Item 4's brief is entirely about a temporal tactic (`ltemporal_intro`), its scope kinds, and its
`keeping` clause — all in `FormalSystem/Automation/ProofMode/Temporal.lean`, `Modal.lean` and
`TemporalZTime.lean`, none of them Boolean modules. The description separately notes this record
"runs alongside the linear-time rules, which edit the temporal family files and **not**
Basic.lean," which the item-4 brief would directly violate.

So the strengthening the gate recommends cannot be absorbed into this record without either
(a) re-filing it as a Boolean + temporal record and accepting the module-territory overlap with
the linear-time rules record, or (b) splitting item 4 off into its own temporal-family record and
keeping this one Boolean-pure. `records/proof-mode.md`'s M6b entry (lines 310-318) carries no
temporal scope either, so the record file would need the same amendment.

### Codebase Patterns

**`lcases` today** (`FormalSystem/Automation/ProofMode/Boolean.lean:234`):

```
syntax (name := lcases) "lcases" ppSpace colGt term " as " ident ppSpace colGt ident : tactic
```

Exactly two `ident`s, no pattern grammar. `casesProof` (line 168) probes the source formula with
`operatorArgs? … `and 2` first, then `` `or 2 ``, and otherwise throws
`lcases expected an object conjunction or disjunction`:

- **`and` branch** — builds `andFst`/`andSnd` applications over the same proof and names both via
  `nameProof`. The goal count is unchanged, so recursion here is structurally simple: project,
  then recurse on each projection.
- **`or` branch** — builds two fresh synthetic mvars, applies `orCases`, and replaces the main
  goal with **two** goals. Nesting disjunction patterns therefore multiplies goals: depth *d* of
  nested `|` yields 2^*d* branch goals.

**`lintro` today** (line 219, `introduce` at line 93 region): takes exactly one `ident`, requires
an `imp` goal (else `lintro expected an object-language implication`), applies
`Metalogic.Core.deductionTheorem`, and names the antecedent in the single body goal. A nested
`lintro` pattern is therefore exactly `deductionTheorem` followed by the `casesProof` logic on the
newly named antecedent — no new rule.

**Guide pages**: `docs/user-guide/proof-mode/boolean.md:12,24` is the "basic guide page" the DONE
WHEN clause names. `docs/user-guide/proof-mode/temporal.md:164-176` already documents the `△`/`▽`
behaviour as a known caveat.

### The temporal-operator leakage, measured

The record forbids pattern destructuring from reaching into modal or temporal operators. Compiled
probes (`lean_run_code`, `import FormalSystem.Automation.ProofMode`,
`open FormalSystem.Syntax FormalSystem.ProofSystem`) show the existing single-level `lcases`
already does, for two temporal operators:

| Fact under `lcases h as hl hr` | Measured outcome |
|---|---|
| `Formula.box A` (control) | refuses — `lcases expected an object conjunction or disjunction` |
| `Formula.allFuture A` (control) | refuses — same message |
| `△A` (`always`) | **proceeds** — conjunction projection, refusal absent, one branch goal left |
| `▽A` (`sometimes`) | **proceeds** — two branch goals opened, refusal absent |

The controls establish that the probe does refuse genuine non-and/or operators, so the two
proceeding cases are definitional-unification matches, not a blanket permissiveness. `△φ` *is* the
conjunction `Hφ ∧ (φ ∧ Gφ)`, which the guide records as "not a defect"; `▽φ` is
`(△¬φ) → ⊥`, matching `A ∨ B = (¬A) → B` at `B := ⊥`, which the guide records as succeeding
**wrongly**, with `lsometimes cases` as the sanctioned elimination.

Consequence for nesting: a pattern grammar that recurses at every interior position reaches this
wrong-success at every depth, not just at the top level, and does so silently. Any revision that
keeps the Boolean-purity clause needs to say what a pattern does when an interior position's
formula is `▽` — refuse, or inherit today's wrong success.

### The error-site obligation, and a keying hazard

`scripts/check-proof-mode-error-coverage.sh` is green at baseline, measured this dispatch:

```
total in-scope sites : 185
COVERED              : 127
UNREACHABLE          : 57
DYNAMIC              : 1
uncovered            : 0
RESULT: PASS
```

Every new `throwError` under `FormalSystem/Automation/ProofMode/` needs, in the same change, a
`scripts/proof-mode-error-coverage-manifest.txt` row with a reviewed DISPOSITION and a Tier-A
fixture in `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean` tagged
`-- @site: <basename>#<declaration>#<ordinal>`. An unlisted site FAILS as an unreviewed
diagnostic site; the remedy is a reviewed row plus a fixture, never an exemption.

**The hazard**: the site key is `(source file, enclosing declaration, occurrence ordinal, message
template)`, and the ordinal is "the 1-based index of the site within its enclosing declaration,
in source order" (the script's own § THE SITE KEY, lines 65-80; enumeration at lines 348-445).
A new `throwError` inserted *before* an existing one in the same declaration therefore shifts that
existing site's ordinal, invalidating both its manifest row and its `@site` tag. `casesProof`
currently holds two sites — ordinal 1 UNREACHABLE (shadowed by `adaptProof`), ordinal 2 COVERED
(`lcases expected an object conjunction or disjunction`) — so it is directly exposed.

Candidate malformed-pattern error sites a nested grammar would need (each one a manifest row plus
a `#guard_msgs` fixture):

1. Pattern arity mismatch against a conjunction (e.g. a flat 3-ary pattern against a binary `and`,
   unless right-nesting is defined to absorb it).
2. `⟨_, _⟩` shape against a disjunction formula.
3. `(_ | _)` shape against a conjunction formula.
4. A nested position whose formula is neither `and` nor `or` (a position-naming variant of the
   existing top-level message).
5. An anonymous/skip pattern in a disjunction *branch* position, if refused — a skip is meaningful
   for a conjunct (do not name it) and not obviously meaningful for a branch.
6. A duplicated name within one pattern.

### Recommendations

- **Stop this dispatch at report-and-escalate; do not plan the record as written.** The
  description's own first instruction mandates it and its stop condition is met.
  `[No compiled gate applicable]`
- **Put the record's revision decision to the user as the choice between two filings** — absorb
  item 4 into this record and re-file it as Boolean + temporal (accepting module-territory
  overlap with the linear-time rules record), or split item 4 into its own temporal-family record
  and keep this one Boolean-pure. `records/proof-mode.md`'s M6b entry needs the same amendment
  either way. `[No compiled gate applicable]`
- **Whichever filing is chosen, the revised DONE WHEN should name the `▽` interior-position
  behaviour explicitly.** `lcases` on `▽φ` opens two nonsense branches today (measured above);
  a nested grammar reaches that at every depth. `[VERIFIED: PASS — compiled probe via
  `lean_run_code`: `Formula.box`/`Formula.allFuture` controls refuse with
  `lcases expected an object conjunction or disjunction`; `△A` and `▽A` both proceed, `▽A`
  opening two branch goals]`
- **House the pattern parser and its diagnostics in their own `private def`(s), not inside
  `casesProof`/`introduce`.** The coverage gate keys sites by in-declaration ordinal, so a site
  appended to an existing declaration is safe only at the end; a new declaration shifts nothing.
  `[VERIFIED: PASS — `bash scripts/check-proof-mode-error-coverage.sh` → RESULT: PASS, 185 sites,
  0 uncovered, establishing the baseline the change must preserve; keying read from the script's
  § THE SITE KEY and its enumeration code]`
- **Keep the no-new-rule constraint as written; it is satisfiable.** Conjunction nesting reduces
  to `andFst`/`andSnd` + `nameProof`, disjunction nesting to `orCases`, and `lintro` nesting to
  `deductionTheorem` followed by either. `[No compiled gate applicable]`
- **Flag the disjunction-nesting goal blow-up in the revised record.** `orCases` splits the main
  goal, so depth *d* of nested `|` yields 2^*d* branch goals; the cost baseline already records
  `lintro` nesting as exactly quadratic in term size. `[No compiled gate applicable]`

## Decisions

- Executed the description's mandated first read before any codebase work, and honoured its stop
  condition rather than treating it as advisory.
- Continued past the stop condition only as far as *grounding for the revision decision* —
  current `lcases`/`lintro` shape, the temporal-leakage measurement, the gate obligations — and
  deliberately produced no pattern grammar, elaborator design or phase decomposition, since each
  depends on how the Boolean-versus-temporal filing is resolved.
- Verified the temporal-leakage claim with compiled probes and controls rather than citing
  `docs/user-guide/proof-mode/temporal.md` alone, because it is load-bearing for the
  strengthening recommendation.
- Re-derived the dependency position rather than trusting the description: 947, 951 and 954 are
  all `completed` in `specs/state.json`, so sequencing is satisfied and the adequacy verdict is
  the only obstruction.

## Risks & Mitigations

- **Risk**: the record is revised to absorb item 4, and then edits `Temporal.lean` concurrently
  with the linear-time rules record, which the description says "runs alongside" it and which
  edits the temporal family files. **Mitigation**: if item 4 is absorbed, add an explicit
  dependency edge rather than running the two in the same batch; 951 and 949 are already
  `completed`, so the live collision is with whatever still edits those files.
- **Risk**: a nested grammar inherits the `▽` wrong-success at interior positions, turning one
  documented caveat into a silent class of nonsense branches. **Mitigation**: make the interior
  refusal an explicit DONE WHEN clause with its own `#guard_msgs` fixture.
- **Risk**: new diagnostics inserted into `casesProof` shift ordinal-2's key and break a
  currently-COVERED row with no obvious connection to the change. **Mitigation**: separate
  declarations for the pattern layer, as recommended above; re-run
  `scripts/check-proof-mode-error-coverage.sh` in the same phase.
- **Risk**: the revision is written against the gate's *favourable* language about this record
  without registering that the gate's overall verdict is RE-PLAN and that composition, not the
  rule set, is the measured binding constraint. **Mitigation**: the revised record should not
  claim a length benefit; the gate's own instruction to the two rule-adding records is to restate
  the benefit as coverage, and the same caution applies to any length claim here.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This dispatch halted at the mandated adequacy-gate
  checkpoint before any proof goal was under investigation; the compiled work done was two
  elaborator-behaviour probes and one gate run, reported under Findings rather than as a tactic
  survey.

## Context Extension Recommendations

- **Topic**: a stop-condition checkpoint mandated inside a task description, encountered by a
  research dispatch.
- **Gap**: nothing in `context/formats/report-format.md` or the research-agent contract says how a
  dispatch should terminate when the description's *own* first instruction is a conditional stop
  that fires. The conservative reading taken here — report, escalate via `user_decision`, and
  produce grounding but no plan input — was inferred rather than looked up.
- **Recommendation**: a short section in `context/standards/user-decision-contract.md`, or a
  sibling note under `context/patterns/`, naming the description-embedded stop condition as a
  first-class case and fixing the expected status (`blocked`), the expected
  `user_decision` shape, and how much work past the stop is in scope.

## Appendix

Searches and probes used:

- `grep -rn "lcases" --include=*.lean FormalSystem/` — located the sole syntax declaration and
  the `casesProof` elaborator.
- `grep -n "^(##|Verdict)" docs/development/proof-mode-adequacy-perpetuity.md` — section map,
  then full reads of § Verdict, § P6's escape variant, § Missing-rule list, § What each downstream
  record should change.
- `grep -n "lcases\|lintro" scripts/proof-mode-error-coverage-manifest.txt` — existing rows for
  `introduce#1`, `casesProof#1`, `casesProof#2`.
- `lean_run_code` ×4 — temporal-leakage probes with `Formula.box` / `Formula.allFuture` controls.
  Two earlier attempts failed on namespace and notation scope (`open FormalSystem` rather than
  `open FormalSystem.Syntax FormalSystem.ProofSystem`; `⊥` and `□` not in scope at that import),
  corrected by reading `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean:45-49`.
- `bash scripts/check-proof-mode-error-coverage.sh` — baseline PASS, 185 sites.
- `specs/state.json` read for the status of 947 / 951 / 954 / 963 / 964 / 965 / 952.

References:

- `docs/development/proof-mode-adequacy-perpetuity.md`
- `docs/user-guide/proof-mode/boolean.md`, `docs/user-guide/proof-mode/temporal.md`
- `records/proof-mode.md` § M6b, § Filed records
- `FormalSystem/Automation/ProofMode/Boolean.lean:93-250`
- `scripts/check-proof-mode-error-coverage.sh:60-90`
