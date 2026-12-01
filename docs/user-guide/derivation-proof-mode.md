# Derivation proof mode

```lean
import FormalSystem.Automation.ProofMode
```

The commands construct `DerivationTree fc Γ A` or `PlusDerivationTree fc Γ A` values.
They apply constructors and proved derivation transformations; no model, semantic validity,
or completeness argument replaces a derivation. Ordinary Lean tactics remain available.

## Three tiers

The proof mode has three tiers, ordered, and they do not share tactic names.

| Tier | What it does | What it produces |
| --- | --- | --- |
| Views | Changes how a formula is written: folds and unfolds a defined operator, or replaces a formula by an equal one. `lunfold` and `lfold` | The same judgment, up to definitional equality or a cast |
| Derivation | Builds derivations: scopes, cases, logical rewriting under operators, closing leaves | `DerivationTree`, `PlusDerivationTree` |
| Semantic | Proves truth at a model, history and time | A proof of a truth judgment |

Views sit below the other two and may be used by either. The derivation tier does not import
the semantic tier. The pages linked below document the derivation tier; the views tier's pair of
tactics is shared by every family and has its own page,
[Formula views](formula-views.md), which states the tier boundary and lists every registered
row.

## Operator families

Every rule, tactic, test and guide page is filed by the operators its statement names. The
families are Boolean, Modal and Temporal; an interaction is its own module named by the families
it joins, with Boolean always included, and a frame class is a suffix on that name. Module names
list families in the order Modal, Temporal, Boolean. The same names are used for the pure-rule
modules under `FormalSystem/Theorems/ProofMode/`, the tactic modules under
`FormalSystem/Automation/ProofMode/`, the test files under
`Tests/BimodalTest/Automation/ProofMode/`, and the pages below.
`records/proof-mode-architecture.md` is the record that fixes this scheme.

## Pages

- [Boolean tactics and rewriting](proof-mode/boolean.md)
- [Modal tactics](proof-mode/modal.md)
- [Modal congruence and simplification](proof-mode/modal-boolean.md)
- [Contextual temporal rules](proof-mode/temporal.md)
- [Temporal congruence](proof-mode/temporal-boolean.md)
- [Strict leads-to composition](proof-mode/temporal-boolean-progress.md)
- [Present-inclusive leads-to, invariance and progress](proof-mode/liveness.md)
- [Adjacent temporal steps](proof-mode/temporal-ztime.md)
- [Dense density steps](proof-mode/temporal-dense.md)
- [Real-time continuity, gap and separation](proof-mode/temporal-rtime.md)
- [Combining modal and temporal scopes](proof-mode/modal-temporal-boolean.md) — including
  carrying a `□` fact into a `G` or `H` scope
- [Closing propositional leaves](proof-mode/closing.md)
- [Reading the goal compactly](proof-mode/goal-display.md)
- [Language reach](proof-mode/languages.md) — which object languages the interface reaches,
  and the reason for each class a language does not instantiate

## Selecting what a scope captures

Universal introductions, `lstep`, and case commands accept `using [d₁, …]`. Omission selects
matching explicit assumptions; `using []` selects none. Introductions may name body assumptions
with `as h₁ …`; cases require names for the event first, then selected assumptions.
For abstract contexts, supply guarantees explicitly. The source contexts of outer Lean locals
remain in their types: `lexact` and `lapply` reject unavailable assumptions inside a new scope.

`lstate` makes that difference visible. It prints one row per judgment-typed local, eliding a
hypothesis's object context exactly when it is defeq to the goal's and marking a differing one
`(+N)`, where `N` counts the distinct formulas that would have to be weakened in — so `N` is the
reason the hypothesis is rejected here. `lstate full` prints those source contexts verbatim
instead of their counts. The tactic changes no goal; see
[Reading the goal compactly](proof-mode/goal-display.md).

Prefer explicit `using [...]` in reusable proofs: it records exactly what a scope captures.
Omitting it is convenient interactively, but adding a matching modal assumption to the outer
context then changes the selected body assumptions.

G/H are strict: they do not supply A at the present. F/P cases retain an eventual conclusion;
they do not turn eventual assertions into current facts. Until/Since arguments are guard first,
event second. Next/Previous scope introduction and invariance require `ZTime ≤ fc`; the tactics
reuse exact local certificates, decide concrete tags, or expose the certificate as an ordinary Lean goal.
The dense tactics (`FrameClass.Dense ≤ fc`) and the real-time ones (`FrameClass.RTime ≤ fc`)
follow that same reuse/decide/expose policy, over one shared frame-gate helper.
`keeping [...]` also carries a `□` fact into a `G`, `H` or `△` scope, so `lmodal_intro` composed
with a temporal scope reaches `□ G A`, `□ H A` and `□ △ A` without leaving the mode.

## Checked rewriting and simplification

`lrewrite rule` accepts a native implication, a native equivalence encoded as the conjunction
of converse implications. Parenthesize applied rules as in `lrewrite (lemma A B)`.
A logical rewrite constructs a derivation through every enclosing constructor.

| Command | Effect |
| --- | --- |
| `lrewrite d` / `lrewrite ← d` | Rewrite the unique applicable occurrence, reconstructing the old goal |
| `lrewrite d (path := [boxBody, futureBody, orLeft])` | Select one explicit occurrence |
| `lrewrite d at h as h'` | Derive a new fact; retain the original object context Γ |
| `lrewrite d (obligations := expose)` | Expose missing scoped evidence or theorem premises as real goals |
| `lsimp only [d₁, ← d₂]` | Deterministic decreasing normalization using only listed rules |
| `lsimp only [d] (maxSteps := 32) at h as h'` | Normalize a fact within an explicit step budget |
| `lunfold view` / `lfold view at h` | Apply a named formula-data equation in either direction |

For positive occurrences, fact rewriting needs A→B while goal rewriting needs B→A.
An implication antecedent flips that direction. Equivalences supply both arrows; implications
remain one-way. Ambiguous logical rewrites report candidate paths instead of choosing silently.

Paths name actual arguments: `impLeft`/`impRight`, `andLeft`/`andRight`, `orLeft`/`orRight`,
`negBody`, `boxBody`, `stabilityBody`, `possibilityBody`, `settledPossibilityBody`,
`futureBody`/`pastBody`, `futureEvent`/`pastEvent`, `nextBody`/`prevBody`, and
`untilGuard`/`untilEvent`/`sinceGuard`/`sinceEvent`. Stability paths require TM⁺.
For derived operators, use `lunfold` or `lfold` with a registered view such as `diamond`,
`next`, `prev`, or TM⁺ `dstab`. Library authors add a premise-free equation with
`register_lview name equation`. A path selects one actual occurrence even when a derived
operator duplicates an operand.

A local A↔B cannot rewrite beneath □ or G. The corresponding scoped guarantee, a closed rule,
or a checked scope conversion is required. Supported conversions are exact scope words;
□→G/H/⊡; and bounded homogeneous □/G/H iteration. Arbitrary mixed-word conversions are explicit.
Closed rewrites beneath Next/Previous use G/H monotonicity at Base, so they require no invented
successor. Rewrite inside an introduction body only with guarantees captured by `using [...]`.

`lsimp` checks the instantiated primitive constructor count before applying each logical
reduction. Registered orientations are fixed; `←` reverses that orientation (or the declaration
orientation for an unregistered rule). Non-decreasing or unavailable frame-gated rules are skipped. No change fails;
budget exhaustion restores the entire original state. Use `(maxAttempts := n)` and `(maxScopes := n)` to set matching and scope budgets.
Node visits and depth also have finite limits.
Set `trace.proofMode.rewrite` or `trace.proofMode.simp` for paths, demands and counters.

Library authors can use `register_lrewrite declaration [reverse]` to validate a closed schema's
telescope and set its orientation. The simplifier considers the rules named in `only`.

## Foundations and scope

Pure rules live in `FormalSystem/Theorems/ProofMode/`; elaborators live in
`FormalSystem/Automation/ProofMode/`. Each pure rule is proved ONCE, over an interface class
stated for a formula type and a derivation family given as parameters — Boolean, Modal and
Temporal for the operator families, the interaction classes that join them, and sibling
capability classes for data a calculus may or may not have. A calculus is a set of instances of
those classes, supplied in its own module under `Instances/`; TM's and TM⁺'s live in
`Instances/TM.lean` and `Instances/Plus.lean`. No elaborator dispatches on which calculus a goal
belongs to: it resolves the goal's own instance, and a command whose capability the goal's
calculus lacks refuses because that instance is absent. TM⁺ rules operate on arbitrary
`PlusFormula` values, including nested stability. TM theorem-schema transfer uses `ofTMSubst`,
not an embedding that would restrict arguments to the TM sublanguage.

The basis is the TM proof theory in §§3.2–3.3 of Brast-McKie's
[The Construction of Possible Worlds](https://benbrastmckie.com/publications/possible_worlds.pdf),
and this repository's pinned native calculi. Contextual rules use deduction, distribution and
closed necessitation; temporal bind/progress use derived transitivity. Integer-time invariance
uses UZ first-failure reasoning, enrichment and Since unfolding. TM⁺ uses its formalized
stability calculus. Every rule retains its source frame restrictions.

This implementation covers the public TM/TM⁺ fragment. Counterfactuals, stored-index languages,
metric syntax, semantic duration reasoning and Veil integration remain separate work.
