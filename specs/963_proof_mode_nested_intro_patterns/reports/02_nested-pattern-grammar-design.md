# Research Report: Task #963

**Task**: 963 - proof_mode_nested_intro_patterns
**Started**: 2026-11-29T21:55:00Z
**Completed**: 2026-11-29T22:05:00Z
**Effort**: ~35 min
**Dependencies**: 947, 951, 954 (all completed) — satisfied
**Sources/Inputs**:
- `specs/963_proof_mode_nested_intro_patterns/.decisions.json` (the settled filing route)
- `specs/963_proof_mode_nested_intro_patterns/reports/01_nested-intro-patterns-research.md`
- `FormalSystem/Automation/ProofMode/Boolean.lean` (`introduce`, `casesProof`, syntax block)
- `FormalSystem/Tactic/FormulaSyntax.lean` (`operatorArgs?`, `rigidOperatorArgs?`, `operatorConst?`)
- `FormalSystem/Automation/ProofMode/Meta.lean` (`nameProof`, `assumptionProof`)
- `FormalSystem/Syntax/Formula.lean` (the `Formula` inductive and its derived operators)
- `Tests/BimodalTest/Automation/ProofMode/{BooleanTest,TemporalTest,ErrorTest,AxiomAuditTest,ModalTemporalBooleanTest}.lean`
- `scripts/check-proof-mode-error-coverage.sh`, `scripts/proof-mode-error-coverage-manifest.txt`
- `docs/user-guide/proof-mode/boolean.md`, `records/proof-mode.md` (M1, M4, M6b)
- Seven compiled probes via `lean_run_code` / `run_cmd`
**Artifacts**: - `specs/963_proof_mode_nested_intro_patterns/reports/02_nested-pattern-grammar-design.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The settled route discharges its obligation, and the discharge is measured, not assumed.**
  The route keeps this record Boolean-pure and keeps the `▽` refusal in scope on the grounds that
  "refusing correctly at a Boolean pattern boundary is Boolean-side work." That claim is now
  verified: a predicate naming **only** `and`, `or` and `bot` refuses `▽φ` and changes the verdict
  on **no other** shape that any existing test exercises. No temporal or modal operator is named.
- **The leakage is four times wider than the previous measurement found.** An exhaustive sweep of
  the `Formula` namespace shows **eleven** derived operators besides `and`/`or` that unify as a
  Boolean conjunction or disjunction — not the two (`△`, `▽`) spot-checked before.
- **But exactly one of the eleven is fabricating.** Reading each match's extracted arguments
  separates ten *structurally genuine* projections (whose arguments are real sub-formulas) from
  one degenerate match: `▽φ`'s `or`-match yields `Formula.bot` as its right branch. That is the
  whole of the defect, and it gives an operator-agnostic predicate instead of a blocklist.
- **The predicate must guard the `and`/`or` probes only — extending it to `imp` would break
  pinned tests.** `lintro hbox` on a `◇` goal (`ModalTemporalBooleanTest` P2/P4/P5) matches
  `imp` with `Formula.bot` as its consequent, measured. The scope limit is load-bearing.
- **The grammar's one real design risk is retired.** A recursive `lpat` category declared
  alongside the legacy two-ident `lcases … as h₁ h₂` syntax compiles with **no ambiguity error**,
  and dispatches correctly: the bare two-ident form reaches the legacy elaborator, every
  bracketed form reaches the nested one.
- **No new rule is needed and the grammar absorbs three of the six previously-conjectured error
  sites.** Right-nesting makes `⟨a,b,c⟩` legal against a binary `and`; a one-element tuple is a
  *parse* error by construction; and `_` is meaningful in a disjunction branch. Four genuine
  diagnostic sites remain.

## Context & Scope

Researched: a concrete, Boolean-pure design for nested introduction patterns in `lcases` and
`lintro` — the pattern grammar, the elaboration strategy, the refusal boundary the settled route
keeps in scope, the diagnostic sites the error-coverage gate will demand, and the guide section —
together with a verification that the settled route actually discharges its stated obligation.

Constraints honoured: Boolean-family filing (every file this design touches is a Boolean module,
the Boolean guide page, or a test/manifest file); no rule added that exists only to serve a
pattern; a negative test per new `throwError`; existing acceptance tests unchanged; and no length
or brevity benefit claimed anywhere below.

Not researched: item 4's temporal brief, which the settled route assigns elsewhere; and the phase
decomposition itself, which is the plan phase's work.

## Findings

### Verification of the settled route against its obligation

The route's obligation has four clauses. Each is checked against this phase's own artifacts.

| Obligation clause | Verification |
|---|---|
| Scope must not reach into modal or temporal operators | The design below touches `FormalSystem/Automation/ProofMode/Boolean.lean`, `docs/user-guide/proof-mode/boolean.md`, two test files and the coverage manifest. No modal or temporal source file. Satisfied. |
| Item 4's temporal brief belongs to a separate record | Confirmed as a records-side action, and confirmed *not* to constrain this record: nothing in the design below reads or writes `ltemporalIntro`'s scope kinds or its `keeping` clause. Satisfied, with one finding (below). |
| The revised record must not claim a length benefit | No recommendation below makes a length, brevity or node-count claim. Satisfied. |
| The measured `lcases` defect stays in scope, because refusing correctly at a Boolean pattern boundary is Boolean-side work | **This is the clause that needed verifying rather than accepting.** Measured below: a predicate mentioning only `and`, `or` and `bot` is sufficient to refuse `▽φ`, and changes nothing else any test exercises. The clause holds. |

**Finding, non-blocking**: the route directs item 4 to "a separate temporal-family record", but
`records/proof-mode.md` has no entry it fits. M4 (Linear-time rules) is Until/Since/linearity and
an induction rule; item 4 — the core `ltemporalIntro` accepting every scope kind the chain names,
with `keeping` as the default — belongs to **M1, Bimodal scope core**, whose three filed records
(`proof_mode_s5_aware_box_scopes`, `proof_mode_cross_modal_scopes_mf_tf`,
`proof_mode_always_sometimes_scopes`) are all completed. So the split needs a **new record filed
under M1**, not only an M6b amendment. This neither blocks nor constrains the Boolean-pure work
below, which is why it is reported as a finding rather than returned as a second obstruction.

### The leakage, exhaustively enumerated

`Formula.and` and `Formula.or` are `def`s over the `imp`/`bot` primitives, not constructors, so
`operatorArgs?`'s unification fallback matches any derived operator that unfolds to their shape.
A `run_cmd` sweep over **every** declaration in the `Formula` namespace whose type is
`Formula → Formula` or `Formula → Formula → Formula` found thirteen matching operators — eleven
besides `and` and `or` themselves:

| Unifies as `and` | Unifies as `or` |
|---|---|
| `and`, `iff`, `always`, `before`, `weakPast`, `weakFuture` | `or`, `sometimes`, `co`, `weakUntil`, `weakSince`, `inclusiveUntil`, `inclusiveSince` |

The previous cycle's two spot-checked cases (`always`, `sometimes`) are a sixth of the set. A
pattern grammar that recurses at every interior position reaches all eleven at every depth.

### Why only one of the eleven is a defect

Reading each match's extracted arguments splits the set cleanly:

| Operator | Matched as | Extracted arguments | Genuine? |
|---|---|---|---|
| `always φ` | `and` | `Hφ` / `φ ∧ Gφ` | yes — `△φ` *is* that conjunction |
| `weakPast φ` | `and` | `φ` / `Hφ` | yes |
| `weakFuture φ` | `and` | `φ` / `Gφ` | yes |
| `iff φ ψ` | `and` | `φ → ψ` / `ψ → φ` | yes |
| `before φ ψ` | `and` | `(¬φ) release ψ` / `Fφ` | yes |
| `inclusiveUntil φ ψ` | `or` | `ψ` / `φ ∧ (φ U ψ)` | yes |
| `inclusiveSince φ ψ` | `or` | `ψ` / `φ ∧ (φ S ψ)` | yes |
| `weakUntil φ ψ` | `or` | `ψ U φ` / `Gψ` | yes |
| `weakSince φ ψ` | `or` | `ψ S φ` / `Hψ` | yes |
| `co φ` | `or` | `¬△(Hφ → F Hφ)`-shaped / `Hφ → Gφ` | yes (material implication) |
| **`sometimes φ`** | `or` | `H¬φ → ¬(¬φ ∧ G¬φ)` / **`Formula.bot`** | **no** |

Ten of the eleven name real sub-structure of their own definition: `lcases` on them projects or
splits something that is actually there, which is why `docs/user-guide/proof-mode/temporal.md`
records the `△` case as "not a defect" and why `TemporalTest.lean:408` pins it.

`▽φ` is different in kind. `▽φ` is `(△¬φ) → ⊥`, and the `or` encoding is `A ∨ B := (¬A) → B`, so
the match succeeds only at `B := ⊥`. The two branches it opens are a mangled restatement of the
fact itself and a literal `⊥` — no progress on the left, nothing to use on the right. The
sanctioned elimination is `lsometimes cases`.

**The discriminator this gives.** A match is degenerate exactly when it came through the
unification fallback *and* one extracted argument is `bot`. That is a Boolean-only predicate: it
names `and`, `or` and `bot` and no modal or temporal operator, which is what makes the refusal
Boolean-family work rather than a reach into the temporal family.

```lean
/-- `operatorArgs?`, with the degenerate branch refused. Accept when the formula's SYNTACTIC
head is the operator's own declaration -- the user wrote it -- or when the unification fallback
matched and neither extracted argument is `bot`. -/
private def booleanOperatorArgs? (type : Expr) (operator : Name) (arity : Nat) (formula : Expr) :
    MetaM (Option (Array Expr)) := do
  let formula ← instantiateMVars formula
  if let some name ← operatorConst? type operator then
    if formula.getAppFn.constName? == some name then
      return some formula.getAppArgs
  let some args ← operatorArgs? type operator arity formula | return none
  let some botName ← operatorConst? type `bot | return some args
  if args.any (fun a => a.getAppFn.constName? == some botName) then return none
  return some args
```

The syntactic-head arm is what keeps a literally-written `A ⋁ ⊥` working: its head *is*
`Formula.or`, so it never reaches the unification path.

Measured old-versus-new verdict on every shape that matters:

| Shape | today `and`/`or` | proposed | verdict |
|---|---|---|---|
| `A ⋀ B` (written) | true / false | true / false | unchanged |
| `A ⋁ B` (written) | false / true | false / true | unchanged |
| `A ⋁ ⊥` (written) | false / true | false / true | unchanged |
| `A.iff B` | true / false | true / false | unchanged |
| `△A` (**test-pinned**) | true / false | true / false | unchanged |
| `□A`, `◇A`, `GA` (controls) | false / false | false / false | unchanged |
| `▽A` (**the defect**) | false / **true** | false / **false** | **CHANGED — now refused** |
| `¬¬A` | false / **true** | false / **false** | **CHANGED — now refused** |

Only two shapes change, and they are the two degenerate ones. Every `lcases` call site in the
test tree is on `A.or B`, `A.and B`, `A.always` or a bare atom (the refusal fixture), so no
existing test's verdict moves.

### The scope limit on the predicate — load-bearing, and measured

The predicate must guard the `and`/`or` probes in the cases path **only**. `lintro` probes `imp`,
and the pinned `lintro hbox` scripts on `◇`-shaped goals depend on an `imp` match whose
consequent is `bot`:

| Formula | `imp` match arguments | has `bot` argument |
|---|---|---|
| `◇A` | `□¬A` / `⊥` | yes |
| `¬A` | `A` / `⊥` | yes |
| `▽A` | `△¬A` / `⊥` | yes |

`ModalTemporalBooleanTest.lean` P2 (`⊢ ▽φ → ◇φ`), P4 (`⊢ ◇▽φ → ◇φ`) and P5 (`⊢ ◇▽φ → △◇φ`) all
open a `◇` goal with `lintro`. Extending the degenerate-branch refusal to `imp` would break every
one of them, and would also break `lintro` on any negation goal. The refusal belongs at the
*cases* boundary, not at the implication boundary.

### The pattern grammar

A recursive syntax category, with the legacy `lcases` syntax left untouched beside it:

```lean
declare_syntax_cat lpat
syntax ident : lpat                      -- name this position
syntax "_" : lpat                        -- open this position, name nothing
syntax "⟨" lpat ", " lpat,+ "⟩" : lpat   -- conjunction destructuring, two or more
syntax "(" lpat " | " lpat,+ ")" : lpat  -- disjunction split, two or more

-- unchanged, retained verbatim:
syntax (name := lcases) "lcases" ppSpace colGt term " as " ident ppSpace colGt ident : tactic
-- added:
syntax (name := lcasesNested) "lcases" ppSpace colGt term " as " ppSpace colGt lpat : tactic
-- widened in place (ident -> lpat is a strict generalization of the same slot):
syntax (name := lintro) "lintro" ppSpace colGt lpat : tactic
```

Three properties of this shape, each measured rather than reasoned:

1. **No parser ambiguity.** Both `lcases` alternatives declared together elaborate with no
   ambiguity error, and dispatch correctly — `lcases d as hA hB` reaches the legacy elaborator;
   `⟨hA, hB⟩`, `⟨hA, hB, hC⟩`, `(hA | hB)`, `⟨hA, (hB | _)⟩` and a bare `h` reach the nested one.
2. **`lintro`'s widening is free.** `lpat` subsumes `ident`, so `lintro hA` still parses and no
   second alternative is needed. `lintro ⟨hA, hB⟩` and `lintro _` parse.
3. **Two grammar-level refusals need no diagnostic at all.** `⟨a⟩` cannot parse (the production
   demands `lpat ", " lpat,+`), and `(a)` cannot parse (the production demands a `|`). Both are
   parse errors, so neither needs a `throwError`, a manifest row, or a fixture.

**Why the legacy syntax is retained rather than desugared.** The two-ident form is
*formula*-directed — it destructures whichever of `and`/`or` the fact happens to be — whereas a
nested pattern is *pattern*-directed: `⟨a,b⟩` asserts a conjunction and `(a|b)` asserts a
disjunction. No single nested pattern expresses the legacy form's polymorphism, so it stays its
own alternative over the existing, untouched `casesProof`.

### Elaboration, and why no new rule is needed

Both nestings reduce to rules already in the tree:

- **Conjunction position** — `andFst`/`andSnd` applied to the same proof, then `nameProof` (or,
  for `_`, no `nameProof`). The goal count is unchanged, so recursion is a pure fold over the
  proof term.
- **Disjunction position** — `orCases` against two fresh synthetic mvars, exactly as
  `casesProof`'s `or` arm does today. This *replaces* the main goal with two, so recursion into a
  branch must happen inside that branch's goal, re-reading its judgment under `withContext`.
- **`lintro`** — `Metalogic.Core.deductionTheorem` first, then the same two cases on the
  newly-named antecedent.

So the engine is a depth-first worklist of `(goal, proof, pattern)` items: a conjunction node
pushes two items in the same goal, a disjunction node pushes one item into each of two new goals.
Left-to-right, depth-first ordering reproduces `casesProof`'s current `[leftGoal, rightGoal]`
order, which existing `·`-structured scripts depend on.

Two consequences worth recording in the plan: a nested `|` of depth *d* yields 2^*d* branch
goals, since each `orCases` splits the goal it sits in; and `⟨a, b, c⟩` against `A ∧ B ∧ C`
right-nests as `⟨a, ⟨b, c⟩⟩`, because `and` is right-associated — which is why a flat tuple
against a binary `and` is legal rather than an arity error.

### Diagnostic sites, and the gate they must pass

`scripts/check-proof-mode-error-coverage.sh` re-measured at this dispatch:

```
total in-scope sites : 185
COVERED              : 127
UNREACHABLE          :  57
DYNAMIC              :   1
uncovered            :   0
RESULT: PASS
```

The grammar absorbs three of the six sites the previous cycle conjectured: a flat tuple against a
binary conjunction is legal (right-nesting), a one-element tuple is a parse error, and `_` in a
disjunction branch is *meaningful* — the branch goal still opens, you simply do not name its
assumption, which is what you want when the branch closes by other means. Four genuine sites
remain:

| # | Site | Trigger |
|---|---|---|
| 1 | tuple-against-non-conjunction | `⟨…⟩` at a position whose formula is not a conjunction |
| 2 | alternation-against-non-disjunction | `(… \| …)` at a position whose formula is not a disjunction |
| 3 | degenerate-branch refusal | the `▽`/double-negation case above; message should name `lsometimes cases` as the route for a `▽` fact |
| 4 | duplicate name in one pattern | `⟨x, x⟩`; `nameProof` calls `MVarId.note`, which shadows silently, so without this check the first binding becomes unreachable with no diagnostic. `_` is exempt. |

Sites 1 and 2 can each carry an interpolated message naming the offending position and the
formula found — the manifest already records interpolated templates (for instance
`expected {formulas.size} body hypothesis names in the supplied guarantee order`), so one site
with one template and one pinned fixture is sufficient per row.

**The ordinal hazard, and the mitigation.** The gate's site key is
`(source file, enclosing declaration, occurrence ordinal, message template)`, where the ordinal
is the 1-based index within the enclosing declaration in source order. `casesProof` currently
holds two sites — ordinal 1 UNREACHABLE (shadowed by `adaptProof`), ordinal 2 COVERED
(`lcases expected an object conjunction or disjunction`). Inserting a site ahead of either one
shifts that site's key and silently invalidates both its manifest row and its `@site` tag. Since
the design keeps `casesProof` untouched and puts the pattern layer in new `private def`s, no
existing ordinal moves.

Note that `FormalSystem/Tactic/` is *also* in the gate's scope, so placing
`booleanOperatorArgs?`'s refusal inside `FormulaSyntax.lean` would add an in-scope site there
too. Returning `none` from `booleanOperatorArgs?` and throwing in the Boolean pattern layer keeps
every new site in one file.

### The guide section

`docs/user-guide/proof-mode/boolean.md` is 50 lines with two `##` sections; its command table
line 12 currently reads `` `lsplit`, `lcases d as h₁ h₂` ``. The DONE WHEN clause's "section in
the basic guide page" lands as a third `##` section after *Named assertions and composition*,
covering: the pattern grammar, `_`, right-nesting of flat tuples, the branch-goal multiplication,
and the `▽` refusal with its pointer to `lsometimes cases`. The table row needs the nested form
added beside the two-ident one.

### Recommendations

- **Adopt the recursive `lpat` category beside the retained legacy `lcases` syntax, and widen
  `lintro`'s `ident` slot to `lpat` in place.**
  `[VERIFIED: PASS — compiled grammar prototype via lean_run_code: both `lcases` alternatives
  declared together elaborate with no ambiguity error; `lcases _ as hA hB` dispatches to the
  legacy elaborator while `⟨hA, hB⟩`, `⟨hA, hB, hC⟩`, `(hA | hB)`, `⟨hA, (hB | _)⟩` and a bare
  `h` dispatch to the nested one; `lintro hX`, `lintro ⟨hA, hB⟩` and `lintro _` all parse]`
- **Refuse the degenerate match with `booleanOperatorArgs?` as given above, guarding the `and`
  and `or` probes only.**
  `[VERIFIED: PASS — compiled probe via run_cmd compares the proposed predicate against
  `operatorArgs?` on ten shapes: `▽A` and `¬¬A` change from `or`-matching to refused; `A ⋀ B`,
  `A ⋁ B`, `A ⋁ ⊥`, `A.iff B`, the test-pinned `△A`, and the `□A`/`◇A`/`GA` controls are all
  unchanged. Every `lcases` call site in the test tree is on `A.or B`, `A.and B`, `A.always` or a
  bare atom, so no existing test's verdict moves]`
- **Do not extend the degenerate-branch refusal to `lintro`'s `imp` probe.**
  `[VERIFIED: FAIL if extended — compiled probe via run_cmd: `◇A`, `¬A` and `▽A` each match
  `imp` with `Formula.bot` as the consequent, so the refusal would reject the `lintro hbox` step
  in `ModalTemporalBooleanTest` P2/P4/P5 and `lintro` on any negation goal; revised to: scope the
  predicate to the `and`/`or` probes in the cases path, leaving `introduce` on plain
  `operatorArgs?`]`
- **Put the pattern parser, the pattern engine and all four diagnostics in new `private def`s;
  leave `casesProof` and `introduce` bodies untouched.**
  `[VERIFIED: PASS — `bash scripts/check-proof-mode-error-coverage.sh` → RESULT: PASS, 185 sites,
  127 COVERED / 57 UNREACHABLE / 1 DYNAMIC, 0 uncovered, re-measured this dispatch as the
  baseline the change must preserve; the ordinal keying is read from the script's § THE SITE KEY
  and `casesProof`'s two existing rows in the manifest]`
- **Budget four new diagnostic sites, not six**: tuple-against-non-conjunction,
  alternation-against-non-disjunction, degenerate-branch refusal, duplicate name. Each needs a
  manifest row with a reviewed DISPOSITION and a Tier-A `#guard_msgs` fixture in `ErrorTest.lean`
  tagged `-- @site: Boolean.lean#<declaration>#<ordinal>`.
  `[VERIFIED: PASS — the two absorbed-into-grammar cases are parse errors in the prototype
  (`⟨a⟩` and `(a)` have no production), confirmed by the prototype's accepted-form list above;
  the duplicate-name site is required because `nameProof` calls `MVarId.note`, which shadows]`
- **Add a third `##` section to `docs/user-guide/proof-mode/boolean.md` and extend its command
  table row, naming the `▽` refusal and `lsometimes cases`.**
  `[No compiled gate applicable]`
- **Keep the no-new-rule constraint as written; it is satisfiable.** Conjunction nesting reduces
  to `andFst`/`andSnd` + `nameProof`, disjunction nesting to `orCases`, `lintro` nesting to
  `deductionTheorem` followed by either.
  `[No compiled gate applicable]`
- **File item 4 as a new record under M1, not as an M6b amendment.** M4 is Until/Since and
  linearity; item 4 extends M1's scope chain, whose three filed records are completed.
  `[No compiled gate applicable]`

## Decisions

- Verified the settled route's obligation against a compiled measurement rather than accepting
  its claim: the clause asserting that a correct `▽` refusal is "Boolean-side work" is the one
  that needed checking, and a predicate naming only `and`, `or` and `bot` establishes it.
- Replaced the previous cycle's spot-check of two operators with a closed enumeration of the
  `Formula` namespace, then read each match's arguments — which is what turned a would-be
  per-operator blocklist into a single operator-agnostic predicate.
- Chose a syntactic-head-plus-degenerate-branch predicate over a head-only (rigid) discriminator.
  A head-only check would refuse `△A` and so break `TemporalTest.lean:408`, and would also
  remove `lcases` on an `iff` fact, which is measured working today.
- Retained the legacy two-ident `lcases` syntax as its own alternative rather than desugaring it,
  because its formula-directed polymorphism has no single nested-pattern equivalent — and because
  leaving `casesProof` untouched keeps its two existing coverage ordinals stable.
- Pushed two malformed-pattern cases into the grammar (`⟨a⟩`, `(a)` unparseable) and ruled `_`
  meaningful in a disjunction branch, reducing the conjectured six diagnostic sites to four.
- Produced no phase decomposition: that is the plan phase's work, and the design above is what it
  needs.

## Risks & Mitigations

- **Risk**: the `bot`-argument test is a structural proxy, and a future derived operator could
  unfold to a genuine disjunction one branch of which is literally `⊥`. **Mitigation**: the
  syntactic-head arm already exempts anything the user writes as `or`; for a derived operator the
  refusal is the conservative direction, and the sweep in this report is reproducible as a
  regression probe if the operator set grows.
- **Risk**: `¬¬A` also changes from matching to refused. No test exercises it, but a user script
  outside the test tree might. **Mitigation**: name the double-negation case in the guide section
  alongside `▽`, and in the refusal message, so the change is discoverable from the diagnostic.
- **Risk**: 2^*d* branch goals for nested disjunctions makes a deep pattern expensive and its
  failure modes hard to read. **Mitigation**: state the multiplication in the guide section, and
  keep the engine's goal ordering depth-first left-to-right so `·` structure matches the pattern's
  own shape.
- **Risk**: a new diagnostic appended to the pattern layer later shifts a sibling's ordinal within
  that same new declaration. **Mitigation**: one diagnostic per `private def` where the four sites
  are naturally separable, and re-run `scripts/check-proof-mode-error-coverage.sh` in the same
  phase as any site addition.
- **Risk**: the plan reads the gate's favourable language about this record as licence to claim a
  brevity benefit. **Mitigation**: the gate's measured finding is that composition, not the rule
  set, is the binding constraint; no recommendation above claims otherwise, and the plan should
  state the benefit as destructuring capability, not as script length.

## Tactic Survey Results

- Not applicable (no tactic survey performed). This is elaborator and syntax research, not proof
  search: no proof goal was under investigation. The compiled work was seven probes — three
  operator-matching sweeps, one argument-extraction read, one predicate comparison, one `imp`
  scope-limit measurement, and one grammar prototype — plus one run of the error-coverage gate.
  All are reported under Findings.

## Context Extension Recommendations

- **Topic**: destructuring a deeply embedded object language whose connectives are `def`s over a
  smaller primitive set.
- **Gap**: nothing under `context/project/lean4/` records that `operatorArgs?`-style
  definitional matching makes every derived operator a potential match for every other operator
  it unfolds into, nor the two-tier read (syntactic head first, unification second) that lets a
  tactic distinguish "the user wrote this operator" from "this operator happens to unfold to that
  shape". The eleven-operator sweep in this report was the cheapest way to discover it, and the
  next tactic that probes an operator will need the same discovery.
- **Recommendation**: a short pattern file, `context/project/lean4/patterns/derived-operator-matching.md`,
  naming the two-tier read, the degenerate-`⊥` signature of the `A ∨ B := (¬A) → B` encoding, and
  the reproducible namespace-sweep probe that bounds the leak set.

## Appendix

Compiled probes (`lean_run_code`, `run_cmd`):

1. `lcases` on an `A.iff B` fact — succeeds, projecting the two implication directions.
2. Head-constant and `and`/`or`-unification verdicts for `and`, `or`, `iff`, `always`,
   `sometimes`, `box`, `diamond`; plus `operatorConst?` for `sometimes` and `always`.
3. Exhaustive `Formula`-namespace sweep over every `Formula → Formula` and
   `Formula → Formula → Formula` declaration — thirteen unifying operators found.
4. Extracted arguments for each of the eleven leaking operators — isolating `sometimes` as the
   only one yielding `Formula.bot`.
5. Grammar prototype: `declare_syntax_cat lpat` plus both `lcases` alternatives and the widened
   `lintro`; nine accepted forms, no ambiguity error.
6. `booleanOperatorArgs?` versus `operatorArgs?` across ten shapes — two changed, eight unchanged.
7. `imp`-probe arguments for `◇A`, `¬A`, `▽A` — all three with a `bot` consequent, establishing
   the predicate's scope limit.

Shell measurements:

- `bash scripts/check-proof-mode-error-coverage.sh` — RESULT: PASS, 185 sites, 0 uncovered.
- `grep -rn "lcases\|lintro" --include=*.lean Tests/` — every call site, to establish which
  formula shapes the pinned tests exercise.
- `grep -n "casesProof\|introduce" scripts/proof-mode-error-coverage-manifest.txt` — the existing
  rows and their ordinals.

References:

- `FormalSystem/Automation/ProofMode/Boolean.lean:31-44` (`introduce`), `:168-200` (`casesProof`),
  `:215-250` (syntax and `elab_rules`)
- `FormalSystem/Tactic/FormulaSyntax.lean:38-48` (`operatorConst?`), `:105-124` (`operatorArgs?`),
  `:126-143` (`rigidOperatorArgs?`)
- `FormalSystem/Automation/ProofMode/Meta.lean:184-187` (`nameProof`)
- `FormalSystem/Syntax/Formula.lean:78-110` (the inductive), `:461-512`, `:686` (derived operators)
- `Tests/BimodalTest/Automation/ProofMode/TemporalTest.lean:393-410` (the pinned `△` behaviour)
- `Tests/BimodalTest/Automation/ProofMode/ModalTemporalBooleanTest.lean:190-232` (`lintro` on `◇`)
- `Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean:18-42` (the `@site` convention)
- `scripts/check-proof-mode-error-coverage.sh:65-90` (§ THE SITE KEY)
- `docs/user-guide/proof-mode/boolean.md`, `docs/user-guide/proof-mode/temporal.md:164-176`
- `records/proof-mode.md:181-197` (M1), `:229-278` (M4), `:310-318` (M6b)
