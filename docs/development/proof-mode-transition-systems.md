# Verifying a transition system against a TM specification

An architecture report. It settles how a transition system is presented to the derivation proof
mode, which proof-mode rules carry the safety and liveness arguments, what a Veil frontend would
involve, and how the work divides with the ModelChecker. The deliverables it names are a first
case study and four follow-on work items.

## Recommendation, in one paragraph

Present a transition system as a **finite TM theory in the derivation context at
`FrameClass.ZTime`**, never as a constructed frame: a `DerivationTree .ZTime Γ σ` whose `Γ` is a
finite list of `□△`-headed axioms describing the state partition, the transition relation, and
any fairness assumption, and whose `σ` is the specification rooted at the present point. Do not
reach for TM⁺. Four properties of the calculus force this shape, and each is checked below: `□`
is the only fact head the carrying table moves into a temporal scope; `△φ` is *definitionally*
`Hφ ∧ (φ ∧ Gφ)`, so one `lcases` yields both the present instance and the `G`-headed persistence
the one-step obligations need; the context is `List Formula`, hence finite, which is exactly the
regime in which `FrameClass.ZTime` has completeness at all; and `ZTime` is the only class with a
decidable validity predicate and a certificate wire format, while `PlusValidZTime` has neither.

## What the calculus fixes before any design choice

Five facts, each read off this tree rather than assumed. They are listed first because together
they leave very little architectural freedom.

### 1. `□` quantifies over histories, `△` over times, and only `□` crosses a scope

`BoxClause` (`FormalSystem/Semantics/TruthClauses.lean`) reads `□φ` at `(M, τ, t)` as
`∀ σ : WorldHistory F, T M σ t φ` — every history, *at the same time*, with no accessibility
restriction. `△φ` is `∀ s, T M τ s φ`: every time, in the one history. So "a property of the
transition structure" is `□△φ`: every run, every point.

That is not merely the natural reading; it is the only axiom head the proof mode can use.
`FormalSystem/Automation/ProofMode/Carrying.lean`'s `carryRules` has eleven rows, and the only
sources are `allFuture`, `allPast`, `box`, `diamond`, `stab`, `dstab`. There is **no `always`
row and no present-inclusive-always row**. An axiom stated `△ψ` or `G'ψ` therefore cannot be
carried into a `G`, `H`, `X` or `△` scope, and `docs/user-guide/proof-mode/modal.md` states the
corresponding refusal explicitly: a bare current fact is rejected for want of a preservation
rule. The three `box`-sourced rows (`necIntoFuture`, `necIntoPast`, `necIntoAlways`) are the
whole of the crossing capability.

### 2. `△` unfolds to the two facts a one-step obligation needs

`docs/user-guide/proof-mode/temporal.md` records that `△φ` **is** `Hφ ∧ (φ ∧ Gφ)` by definitional
equality, and that `lcases` decomposes an `△` fact for exactly that reason. So the route from an
axiom to its uses is short and entirely mechanical:

```
hax : □△ψ
  lmodal_use hax as h        -- modal T:  h : △ψ
  lcases h                   -- defeq:    Hψ, ψ, Gψ
```

The present instance `ψ` discharges an initialization obligation; the `Gψ` half is `allFuture`-
headed, which is carrying-table row 1 (`allKeep`, every frame class) into a further `G` scope and
row 2 (`Discrete.stepKeep`, `ZTime`) into an `X` scope. The `X` row is what a transition axiom
must reach, since the one-step obligations of `linvariant weak` are `A → X A` and `G(A → X A)`.
A `□△`-headed axiom reaches every one of those positions; nothing else in the table does.

### 3. The context is finite, and that is the only regime with completeness at `ZTime`

`Context` (`FormalSystem/Syntax/Context.lean`) is `abbrev Context := List Formula`. Strong completeness at
`FrameClass.ZTime` is not merely unproved but **refuted**:
`FormalSystem/Metalogic/StrongCompleteness.lean` records that the consequence relation is not
compact, and the refutation is machine-checked in
`FormalSystem/Metalogic/DiscreteNonCompactness.lean` as `archWitness`,
`archWitness_finitely_satisfiable`, `archWitness_not_satisfiable`, `notCompactZTime` and
`notStrongCompletenessZTime`. Only weak completeness and its finite-context corollary survive.

The witness set is worth reading closely, because it is not an artefact: it is
`{F p} ∪ {¬Xⁿ p : n ∈ ℕ}` — *eventually `p`, but at no finite step*. That is the canonical
unbounded-liveness configuration. The non-compactness of `ZTime` is therefore the same
phenomenon as the impossibility of getting liveness out of an ever-growing premise set, and it
carries a direct design consequence: **a liveness argument must come through a rule — induction,
or finite well-founded progress — and never from an open-ended theory.** A transition-system
encoding that tried to express "eventually" by accumulating per-step premises would be
unreachable by derivation even where it is semantically sound.

With a finite transition system the theory is finite, the context is a `List Formula`, and the
finite-context corollary applies. This is the single sharpest argument for restricting the first
and second rounds of this work to finite-state systems.

### 4. `ZTime` is categorical, so a history *is* a run

`FormalSystem/ProofSystem/Axioms.lean` (the class commentary preceding `inductive FrameClass` at
line 505) records that `ZTime` is categorical: up to order-and-group isomorphism a `ZTime` frame's
durations are `ℤ`, witnessed by `Semantics.intIso`. And `WorldHistory`
(`FormalSystem/Semantics/PartialHistory.lean`) is a total `PartialHistory`, whose
`respects_task` field (same file, line 169) requires `τ(s) ⇒_{t-s} τ(t)` for *all* pairs of times
in the domain.

So at `ZTime`, with the task relation at duration `n` taken to be the `n`-fold composite of a
transition relation `→`, a world history is precisely a **bi-infinite run** of that transition
system. The correspondence is exact rather than approximate, and it is what makes the theory
presentation semantically honest rather than a convenient re-reading.

### 5. `ZTime` on `Formula` is the only place the tooling exists

`FormalSystem/Metalogic/Decidability/README.md` is explicit about the reach of the one decidability
result this tree has: `Decidable (ValidZTime φ)`, machine-checked as
`FormalSystem.Metalogic.Decidability.Compression.decidableValidZTime`, holds **only** for
`FrameClass.ZTime`, **only** for `φ : FormalSystem.Syntax.Formula` (no stability operator),
**only** with empty premises, and its `Decidable` computes but is not choice-free
(`[propext, Classical.choice, Quot.sound]`). The tableau route's full `isValid φ fc = true ↔ ⊨ φ`
biconditional is not established and the corresponding declarations were retired as vacuous; only
the sound direction (`sound_of_isValid`, `isValid_sound`) is landed.

The same README's sibling for TM⁺ is a refusal: `Decidability/RaySummary/README.md`'s verdict is
that no decision procedure for `PlusValidZTime` is reachable from its presentation, the
`Presented` hypothesis having been refuted as a completeness carrier by a wired probe.

Hence: **TM at `ZTime`**. Choosing TM⁺ would buy `⊡` and cost the decision procedure, the
countermodel certificates, and the ModelChecker channel — the entire other half of the dual
architecture.

## The recommended encoding

A finite transition system is a triple `(S, →, L)`: a finite state set, a transition relation,
and a labelling of states by observations. Encode it as follows, with one state atom `sᵤ` per
`u ∈ S` and one observation atom per observation in the range of `L`.

| Component | TM axiom | Count |
|---|---|---|
| State partition, exhaustive | `□△(⋁_{u ∈ S} sᵤ)` | 1 |
| State partition, exclusive | `□△(sᵤ → ¬sᵥ)` for `u ≠ v` | `|S|·(|S|−1)` |
| Transition relation | `□△(sᵤ → X(⋁_{u → v} sᵥ))` for each `u ∈ S` | `|S|` |
| Observation labelling | `□△(sᵤ → oᵤ)`, `□△(sᵤ → ¬oᵤ')` as `L` dictates | `O(|S|)` |
| Fairness, where assumed | `□△(enabledᵃ → F'takenᵃ)`, i.e. `□(enabledᵃ ↝ takenᵃ)` | one per action |

Three remarks on the table.

**The initial condition is not an axiom.** TM has no object-language constant for a distinguished
time, and `FrameClass.ZTime`'s durations are an abelian group with no definable origin. The
initial condition therefore enters as an *antecedent evaluated at the present point*, and the
specification is correspondingly present-rooted:

- safety: `init → G'safe`, i.e. `init → (safe ∧ G safe)`;
- liveness: `init → F'goal`, or more usually `req ↝ goal` with no `init` at all.

This is not a workaround. It is the reason the present-inclusive library is the enabling
dependency for this whole line rather than a convenience: with the strict `G` and `F` alone,
`init → G safe` says nothing about the initial point, and `docs/user-guide/proof-mode/liveness.md`
records that the standard TLA/UNITY rules that speak about the present are outright false for the
strict operators — leads-to is not reflexive and an implication does not give a leads-to.

**Fairness is expressible, and it is a leads-to premise.** A TM formula `□(enabled ↝ taken)` is
exactly a weak-fairness assumption, and because `↝` is `G'(φ → F'ψ)` it is a *single finite*
formula rather than a premise family. This is the one place where TM's lack of quantifiers costs
nothing: fairness in the form the liveness rules consume is already propositional in the state
atoms. Strong fairness (`□△(G'F'enabled → G'F'taken)`) is likewise a single formula, though no
proof-mode rule currently consumes it in that shape — see the gaps below.

**The axioms are `□`-headed for the mechanical reason of §1, not for emphasis.** Dropping the `□`
to a bare `△` makes every one of them uncarryable, and the error the mode raises names the
sources the scope does accept rather than the missing axiom.

### Why a theory and not a constructed frame

The alternative presentation — build the `FrameOver intOrder` from `(S, →, L)` and prove the
specification valid over it semantically — is a real option and should be rejected for this
purpose, with one exception.

Against it: a semantic proof is not a derivation, so it bypasses the proof mode entirely, which
is the thing being evaluated; it does not compose with the proof-mode rule library at all; and it
produces no artefact the ModelChecker channel can consume, since the certificate format refutes a
*consequence* `Γ ⊨ σ`, not a property of a particular frame.

The exception, and it is important: the frame construction is exactly what makes the *theory*
honest. A finite transition system does yield a regular `ZTime` frame, and the following
regularity arguments appear to go through cheaply — but they are **argued here from the stated
definitions and are not machine-checked**, which is why the first follow-on item below is to
discharge them in Lean rather than to cite this paragraph:

- *Compositionality* (`TaskFrame.Interpolates` plus its converse, the biconditional in its own
  documentation; `FormalSystem/Semantics/TaskFrame.lean`) holds by construction when `R w n u` is *defined*
  as the `n`-fold composite.
- *Limit* (`TaskFrame.Limit`, transcribed in `TaskFrame.cone`'s documentation in
  `FormalSystem/Semantics/TaskFrame.lean`,
  `∀ w u, (∀ x, 0 < x → ∃ y, |y| < x ∧ R w y u) → u = w`) is immediate over `ℤ`: take `x = 1`,
  whence `|y| < 1` forces `y = 0`, and `R w 0 u` is the identity by definition of the
  construction.
- *Seriality* (`TaskFrame.Serial`, `FormalSystem/Semantics/TaskFrame.lean`) is
  `∀ w x, 0 ≤ x → (∃ u, R w x u) ∧ (∃ v, R v x w)` — **both directions**. This is a genuine
  constraint on the input: the transition relation must be total *and* co-total. A system with a
  deadlock state or an unreachable-from-anything state needs a stutter self-loop added, and the
  stutter then has to be excluded from liveness reasoning by a fairness axiom. This is the single
  encoding obligation a user must think about.
- *Saturation* (`TaskFrame.Saturation`, `FormalSystem/Semantics/TaskFrame.lean`) asks a directed family of nonempty
  fibers and segments to have nonempty intersection. For a finite state set every such set is a
  nonempty subset of a finite set, a directed family of these has nonempty finite sub-intersections,
  and the whole intersection equals one of them — so it should hold with no further hypothesis.
  Finiteness is doing the work, which is a third reason to start finite.

Together: the theory is what the proof mode consumes, and the frame construction is what
certifies that the theory means the transition system. Both are needed; only the first is a
verification route.

## Which proof-mode rules carry the arguments

Read off `docs/user-guide/proof-mode/liveness.md`,
`docs/user-guide/proof-mode/temporal-ztime.md`, `docs/user-guide/proof-mode/temporal.md`,
`docs/user-guide/proof-mode/modal-temporal-boolean.md` and
`FormalSystem/Automation/ProofMode/{Liveness,Carrying}.lean`, against the library as it now
stands.

### Safety

| Step | Command | Obligations it leaves |
|---|---|---|
| State the invariant | `linvariant weak future` | `A`, `A → X A`, `G(A → X A)` |
| Initialization | Boolean reasoning from the present instance of the partition axiom | — |
| One-step, present | `lmodal_use` the transition axiom, `lcases` its `△`, then a closed rewrite beneath `X` | — |
| One-step, persistent | `ltemporal_intro future using [] keeping [hax]`, then the present route inside the scope | — |
| Specification | the `A ∧ G A` conclusion of `linvariant weak` **is** `G'A` | — |

Two details make this work rather than nearly work. Closed rewrites beneath `Next`/`Previous` use
`G`/`H` monotonicity at `Base` and so "require no invented successor"
(`docs/user-guide/derivation-proof-mode.md`), which is what lets the disjunction of successor
states be narrowed to the invariant inside the `X`. And `linvariant weak`'s conclusion is already
the present-inclusive always, so no separate bridge from `G A` to `G'A` is needed.

`linvariant weak` takes the integer-time gate; `docs/user-guide/proof-mode/liveness.md` notes it
is the one command in that family that does.

### Liveness

| Step | Command | Obligations it leaves |
|---|---|---|
| One-step progress from a state | `lleadsto of_imp` | `G'(φ → ψ)` |
| Bridge a strict guarantee | `lleadsto of_strict using h` | the present instance `φ → Fψ` |
| Chain | `lleadsto trans using h` | `ψ ↝ χ` |
| Disjunctive source | `lleadsto cases` | one leads-to per disjunct |
| Weaken either end | `lleadsto consequence using h` | `G'(φ' → φ)`, `G'(ψ → ψ')` |
| Terminate the ranking | `lprogress wf using [h₁, …, hₙ]` | none |
| Unbounded step reasoning | `luntil induction h` / `lsince induction h` | one-step premise now and under strict `G`/`H` |

`luntil induction` and `lsince induction` are in the table because the rules exist and are
accepted, not because either has closed a registered statement. The adequacy sweep
(`proof-mode-adequacy-temporal.md`) measures `luntil induction` accepted on the one registered
statement it applies to and unable to close it: its one-step premise needs `X(A ∨ B) → (X A ∨ X B)`, which no rule
supplies, and its strict-`G` obligation needs a plain fact carried into the scope, which no
carrying row admits. `lsince induction` has no registered statement at all. A liveness argument
that depends on either should expect to meet those two gaps.

`lprogress wf` is the finite-family (lattice) rule and is the whole of well-founded progress
available, the object language having no quantifiers. Its family is given **head-greatest**, so
the ranking is literally the list order: `hᵢ` proves `aᵢ ↝ (ψ ∨ aᵢ₊₁ ∨ ⋯ ∨ aₙ ∨ ⊥)`, and the
source of the goal is the family's own `⊥`-terminated disjunction. For a finite transition system
this is a direct fit: rank the states by distance-to-goal and the family is the ranking,
descending.

`lleadsto trans`, `lleadsto consequence` and `lprogress wf` are available only at a calculus
carrying integer-time data, because the tactics obtain the duality `¬F¬A → G A` by projecting
`DiscreteStep.allOfNotEv`; the rules themselves take the duality as a hypothesis and hold at every
frame class. Both TM and TM⁺ supply the instance, so the residual costs this architecture nothing
at `ZTime` — but it is a real constraint on any later move to an abstract frame class.

### What the rule set does not reach

Four gaps, named so that the follow-on work has somewhere to start and so that nothing here is
oversold. They are gaps in the safety and liveness vocabulary this page uses; the two that block
the induction rules above are measured in `proof-mode-adequacy-temporal.md`'s own gap list,
which this list does not repeat.

1. **No carrying row for a present-inclusive or `△`-headed fact.** The library *states* its
   safety and liveness rules in `G'` and `↝`, and the carrying table cannot move a fact of either
   shape into a scope. Every axiom must therefore be re-headed with `□`, and every intermediate
   `G'` or `↝` fact that needs to cross a scope must be re-derived there rather than carried. In a
   long script this is the dominant friction.
2. **No `□`-into-`X` row.** `docs/user-guide/proof-mode/modal-temporal-boolean.md` states the
   limit plainly: an `X` or `Y` target has no `□` row. The route of §2 — strip `□`, `lcases` the
   `△`, carry the resulting `G` — works, but it is three steps where one would do, repeated at
   every step obligation.
3. **No rule consuming strong fairness in its natural shape.** `□△(G'F'enabled → G'F'taken)` is
   expressible but there is no proof-mode rule that applies it; only the weak form
   `□(enabled ↝ taken)` is consumable, via `lleadsto trans`. A system whose liveness genuinely
   needs strong fairness is out of reach for now.
4. **No composition from leads-to to an always-eventually conclusion.** `G'F'ψ` from `φ ↝ ψ` plus
   `□△φ` is the standard response-property shape and has no command.

None of the four is a blocker for the case study below; all four are real and should be
re-measured rather than predicted once a second case study exists.

## The smallest worthwhile first case study

A **three-state sequential handshake** at `FrameClass.ZTime` in TM, as one module under
`Tests/BimodalTest/Automation/ProofMode/`.

States `req`, `serving`, `done`; transitions `req → serving`, `serving → done`, `done → done`.
The `done` self-loop is not decoration: it is what makes the relation total, which §"Why a theory"
shows *Seriality* demands in both directions, and it also forces the co-totality question (a
`req` predecessor) into the open where it belongs.

The theory is nine axioms — one exhaustive partition, six exclusivity axioms, three transition
axioms, folded as a `List Formula` — and the two goals are:

- **safety**: `req ∨ serving ∨ done ⊢ G'(req ∨ serving ∨ done)` via `linvariant weak future`;
- **liveness**: `(serving ∨ req ∨ ⊥) ↝ done` via `lprogress wf using [h₁, h₂]` over the
  head-greatest family `[serving, req]`, where `h₁ : serving ↝ (done ∨ req ∨ ⊥)` and
  `h₂ : req ↝ (done ∨ ⊥)`.

Why this one, and not something smaller or larger:

- It is the **smallest instance that exercises the whole intended route**: `□` elimination,
  `lcases` on an `△` fact, a closed rewrite beneath `X`, `keeping` a `□` axiom into a `G` scope,
  `linvariant weak`, `lleadsto of_imp`, and a two-member head-greatest `lprogress wf` family. A
  two-state system would not need the ranking, and without the ranking `lprogress wf` is untested
  on its one distinctive feature.
- It needs **no fairness axiom**, because the system is deterministic. That isolates the encoding
  and the rule route from the fairness question, which should be the *second* case study rather
  than confounded with the first.
- It is small enough that the per-script invocation counts are comparable with the adequacy gates
  in `proof-mode-adequacy-perpetuity.md` and `proof-mode-adequacy-temporal.md`, so the case study
  doubles as a third, differently-shaped data point for the same cost question those reports
  measure. That comparison is the reason to count invocations in the case study rather than only
  to make it compile.
- It has a natural **negative half**: perturb the transition axiom (`serving → X(serving ∨ done)`
  with no fairness) and the liveness goal becomes underivable. That perturbation is the first
  real input to the ModelChecker channel below, which is why the case study should carry it.

## Division of labour with the ModelChecker

This section is the one a consumer of this report depends on, so it states what is exported, in
what form, and what comes back, by name.

### The standing division

Derivations come from this tree; countermodels come from the ModelChecker; **a countermodel is a
diagnostic and never closes a goal** (`records/proof-mode.md`, the refutation-of-unclosed-leaves
milestone). The split is sharper for transition-system work than for the library sweeps, because
the two directions mean different things about the *system* rather than about a formula:

| Outcome | Means | Artefact |
|---|---|---|
| `Γ ⊢ σ` derived | the specification holds of every run of the system | a `DerivationTree .ZTime` term |
| `Γ ⊭ σ` refuted | the specification fails of some run | a labelled bi-lasso, i.e. **a counterexample trace** |

**The tableau cannot grade a `ZTime` leaf, which is what makes the division above incomplete
rather than wrong.** The in-repository tableau's gate bundle — the hypotheses of
`not_valid_of_hasOpen_int`, bundled as `BimodalLib.gatesOK` — holds at `Base`, `Dense` and
`RTime`, and measurably fails at `ZTime`: `regionLabelCheck` and `temporalWitnessCheck` come back
`false` on an open branch there even for a trivially invalid formula. The oracle serves `ZTime`
and refuses every other class. The two deciders therefore divide the four classes exactly between
them, and a `ZTime` leaf is the one case where only the external channel can produce a graded
answer. `docs/user-guide/proof-mode/closing.md` carries the per-class table and the tactics;
`Tests/BimodalLibTest/DiagnoseTest.lean` pins the gate flags, so a change in the `.ZTime` rules
reddens the build rather than silently changing what a verdict means.

The second row is the payoff. A witness family's lassos decode into a bi-infinite
`ℤ → Finset Formula` via `Periodic.unrollOf` (`Decidability/WitnessFamily/README.md`), and under
the encoding above a lasso's state atoms at each index *are* a run of the transition system.
A refutation therefore returns a concrete ultimately-periodic counterexample trace, in the form a
model checker's user expects, with no translation layer invented for the purpose.

### Outward: what this tree exports

Export the consequence, not a frame. A failed goal `Γ ⊢ σ` becomes the query

- `target.premises` = the TS theory `Γ`, each formula in the tag format
  `BimodalTools/CanonicalWire/Cert.lean`'s `encodeFormula` emits,
- `target.conclusions` = `[σ]`,
- `target.time` = the target time, required and never defaulted.

The channel already exists and is exercised. On the receiving side the ModelChecker carries a
standalone Z3 oracle at `oracle/bimodal_logic/` whose CLI reads the same tag vocabulary
(`python -m bimodal_logic.cli check '{"tag": "atom", "name": "p"}'`), and this tree's
`BimodalTools/SentenceExport.lean` already maintains the source-language half of the same wire as
a mechanical conformance channel rather than a read-and-compare.

Fold the premises into the conclusion before sending — `Γ.foldr Formula.imp σ`, which is exactly
the shape `FormalSystem/Metalogic/StrongCompleteness.lean` records the countermodel engines being
fed. The fold is sound here precisely because `Γ` is finite.

**What forces the fold is the oracle's input surface, not the Lean procedure.** The oracle's CLI
takes one positional formula and has no premises input; `target.premises` and
`target.conclusions` appear only on the certificate it returns. On the Lean side the
premise-bearing form exists: `Compression.decidableSemanticConsequenceZTime` covers
`SemanticConsequenceIn FrameClass.ZTime Γ σ` at arbitrary finite `Γ`, with
`Compression.decidableValidZTime` and `Compression.decidableSemanticConsequenceNil` as its
specialisations. So a Lean-side verdict does not need the fold; the export does.

### Inward: what comes back, and how it is checked

The ModelChecker oracle's `serialize_countermodel` emits a `"certificate"` field in the
witness-family wire shape

```json
{"target": {"premises": [...], "conclusions": [...], "time": 0},
 "bx":     [[<formula>, true], [<formula>, false], ...],
 "lassos": [{"back": [<label>, ...], "mid": [<label>, ...], "fwd": [<label>, ...]}, ...]}
```

and that field passes straight to `lake exe check_certificate` on stdin with **no translation
layer**, which decides whether the object is in fact a countermodel. The contract is documented
in `BimodalTools/README.md`'s "Certificate re-verification protocol" section, which is the
authority for the shape on both sides; the field names mirror the Lean structures as an export
contract, so renaming `back`, `mid`, `fwd`, `bx`, `lassos` or `target` is breaking.

What this buys is that **deserialization does not leave the trust base**: the four conditions
`LocalCoherentLab`, `FulfillingLab`, `BoxFaithful` and `Target` are each decidable, their
composition is `decidableCertifies`, and `refutes_of_certifies` is the accepting branch. A
returned trace is re-verified here rather than believed.

### The concrete protocol for a transition-system goal

For a consumer implementing the unclosed-leaf path, in order:

1. A leaf `Γ ⊢ σ` the mode cannot close is first looked up in the countermodel half of the
   library, then decided by the tableau, per the standing precedence.
2. Failing both, serialize it as the `target` above and send it out.
3. On a returned `certificate`, re-verify with `check_certificate`. An accepted certificate is
   reported against the leaf as a counterexample trace; a rejected one is a defect on the
   producing side and is reported as such, not as a refutation.
4. Report the verdict against the leaf and leave the goal open. Nothing in this path closes a
   derivation.

One honest limit: steps 2 and 3 are TM-only, since both the decision procedure and the
certificate conditions are stated for `Formula`. A TM⁺ leaf has no channel, which is the fourth
reason this architecture is sited at TM.

## Veil: what an integration would involve, and the recommendation

Veil is an open-source framework embedded in Lean 4 for verifying transition systems, developed by
the VERSE lab and presented at CAV 2025. A user writes a system and its specification in a small
imperative modelling language heavily inspired by Ivy's relational modelling language; Veil
generates first-order verification conditions, discharges them with SMT solvers, and drops into
interactive Lean where automation fails or higher-order logic is needed. Its VC generator is
proved sound against the semantics of its specification language.

### What a frontend would involve

Four pieces, in dependency order:

1. **A reader for Veil's state signature** — relations and their arities — producing the state
   atom set of the encoding above. Veil's relational language is richer than TM's propositional
   atoms, so this is a *restriction* rather than a translation: only the finite-domain,
   ground-instantiable fragment maps, and the reader must refuse the rest with a stated reason
   rather than approximate it.
2. **A reader for Veil actions**, producing the `□△(sᵤ → X(⋁ sᵥ))` transition axioms by
   grounding each action's transition relation over the finite domain. This is where the
   combinatorial cost lives: the axiom count is linear in the ground state space, which is
   exponential in the relation arities.
3. **A reader for Veil's own specification forms** — invariants and, where present, temporal
   properties — producing the present-rooted `init → G'safe` and `↝` goals.
4. **The totality repair**: Veil actions need not be total, and *Seriality* in both directions is
   non-negotiable for a regular frame, so the frontend must insert stutter self-loops and emit the
   accompanying fairness axioms, reporting both as additions rather than silently.

### Recommendation: do not build it yet, and the criterion is stated

Three reasons, in decreasing order of weight.

**The overlap is exactly the moving part.** Veil's liveness support is in flux on the dimension
where this library has something to offer. The published CAV 2025 material and the repository
README present Veil as a safety verifier with liveness as future work; a February 2026
leanprover-community thread records that liveness reasoning was not yet built in and was planned;
and current material for the pre-release line describes a temporal-property workflow with
`#temporal_check` and `prove_temporal_by` and dedicated liveness example directories. Which of
these the pre-release branch actually carries, and how mature it is, could not be settled from
secondary sources and would have to be read off the branch directly. Building a frontend against
a component in that state would be building against a moving target, and the moving part is the
precise part a TM integration would differentiate itself on.

**The arity wall is structural, not incidental.** TM has no quantifiers. Every Veil relation must
be ground-instantiated, so the honest reach of a frontend is the finite-domain fragment at small
arity — which is the fragment Veil's own SMT backend handles best and least needs help with. The
fragment where TM's contribution would matter (unbounded liveness with fairness, by a ranking
argument) is also the fragment where grounding is least affordable.

**The cheap half of the value is available without a frontend.** The case study above, expressed
directly in TM, tests the whole route for a fraction of the cost. A frontend should follow a
*measured* finding that the route is worth automating, not precede it.

The criterion for revisiting, stated so a later reader need not re-derive it: revisit when
Veil's liveness surface has stabilized on a released line (not a preview branch), **and** at
least two TM-native case studies have been measured, **and** at least one of them needs a
fairness assumption that Veil cannot discharge. Until all three hold, the right artefact is this
report and the interface sketch in it, not code.

## Proposed follow-on work

Four items, in dependency order. Each is scoped so that its done-when is checkable. They are
named rather than numbered so a later reader can cite them.

**The frame-construction lemma** (`lean4`). Construct a `FrameOver intOrder` from a finite state
type with a total and co-total transition relation, with the task relation at duration `n` the
`n`-fold composite, and discharge all four regularity constraints — `TaskFrame.Compositional`,
`.Serial`, `.Limit`, `.Saturation` — together with `FrameOver.IsRegular`. Then prove the
correspondence: a `WorldHistory` of the constructed frame is exactly a bi-infinite run, in both
directions. Done when the four constraints are sorry-free instances and the run correspondence is
a stated biconditional. *This item exists because the regularity arguments in this report are
argued from definitions and are not machine-checked; until it lands, the theory presentation's
semantic adequacy is a conjecture.*

**The handshake case study** (`lean4`). The three-state handshake above, as a module under
`Tests/BimodalTest/Automation/ProofMode/`, with its nine-axiom theory, the
`linvariant weak future` safety script, the `lprogress wf` liveness script over the two-member
head-greatest family, and the perturbed negative variant whose liveness goal is underivable. Done
when both positive scripts compile with no term-mode escape, the negative variant is recorded as
unclosed with its failing leaf named, and per-script invocation counts are recorded on the pattern
the adequacy reports use. Depends on nothing — it can run before the frame-construction lemma,
since a derivation needs no frame.

**A carrying row for the present-inclusive always** (`lean4`). Decide whether `G'`/`△` gains a
carrying source row, by the same standard the eleven existing rows meet: a proved rule
`Γ ⊢ T (S P)` from `Γ ⊢ S P` for each target, filed by the operators its statement names. Done
when either the rows exist with tests, or a reasoned refusal is recorded naming what fails and
where a user is to go instead. *Gap 1 above is the dominant friction in a long
transition-system script, and this item is its resolution.*

**The transition-system export path** (`lean4`). Wire the outward half of the channel for a
transition-system goal: fold a finite theory into the `target` shape, emit via the
`encodeFormula` tag format, and accept a returned `certificate` through `check_certificate`,
reporting an accepted certificate as a counterexample trace against the leaf and a rejected one
as a producing-side defect. Done when a round trip is exercised end to end on the negative half
of the case study and the trace's state atoms are read back as a run. Depends on the handshake
case study for its test input, and is the concrete contract the unclosed-leaf refutation work
consumes.

A Veil frontend is deliberately **not** proposed. The criterion for proposing one is stated in the
Veil section above.

## Provenance

- **Surface read**: the development line's working tree at the time of writing.
- **Toolchain**: Lean v4.33.0-rc1 (`lean-toolchain`), Mathlib tag `v4.33.0-rc1`.
- **Nothing in this report was compiled.** No Lean build, probe or script was run. Every claim
  about this tree is a citation of a declaration, docstring, guide page or README read at the
  paths given, and every claim that goes beyond such a citation — the four regularity arguments
  of §"Why a theory", the encoding's axiom table, the case study's expected scripts — is a
  derivation from those sources, marked as such where it is load-bearing. The
  frame-construction lemma exists to replace the regularity arguments with machine-checked
  instances, and the handshake case study to replace the expected scripts with compiled ones.
- **External sources** for the Veil section are secondary and were not read against the
  repository itself: the CAV 2025 paper and the VERSE lab's `verse-lab/veil` repository, its
  Reservoir listing, and a February 2026 leanprover-community thread. The disagreement between
  them about liveness support is reported rather than resolved, and resolving it is named in the
  revisit criterion. The two ModelChecker-side citations in §"Division of labour with the
  ModelChecker" — the Z3 oracle at `oracle/bimodal_logic/` and its `serialize_countermodel`
  function — were checked against the ModelChecker repository at the paths given: both exist
  there, with `serialize_countermodel` defined at `oracle/bimodal_logic/serialization.py:83`.

## References

* `docs/user-guide/derivation-proof-mode.md` — the mode's three tiers, scope selection and limits
* `docs/user-guide/proof-mode/liveness.md` — present-inclusive leads-to, invariance and progress
* `docs/user-guide/proof-mode/temporal-ztime.md` — adjacent temporal steps and the induction family
* `docs/user-guide/proof-mode/modal-temporal-boolean.md` — carrying a `□` fact into a temporal scope
* `FormalSystem/Automation/ProofMode/Carrying.lean` — the carrying table, the eleven rows
* `FormalSystem/Semantics/TaskFrame.lean` — the frame constraints as bare-relation predicates
* `FormalSystem/Semantics/PartialHistory.lean` — `PartialHistory`, `respects_task`, `WorldHistory`
* `FormalSystem/Metalogic/StrongCompleteness.lean` — the per-class completeness programme
* `FormalSystem/Metalogic/DiscreteNonCompactness.lean` — the `ZTime` non-compactness witness
* `FormalSystem/Metalogic/Decidability/README.md` — the reach of `decidableValidZTime`
* `FormalSystem/Metalogic/Decidability/WitnessFamily/README.md` — certificates and bi-lassos
* `BimodalTools/README.md` — the certificate re-verification protocol, the authority for the wire
* `records/proof-mode.md` — the milestone record this report discharges
* [Veil: A Framework for Automated and Interactive Verification of Transition Systems](https://ilyasergey.net/assets/pdf/papers/veil-cav25.pdf) — CAV 2025
* [`verse-lab/veil`](https://github.com/verse-lab/veil) — the implementation
