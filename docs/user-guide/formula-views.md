# Formula views

```lean
import FormalSystem.Tactic.TemporalFormulaViews
```

A **view** names an equation between two spellings of the same formula. `lunfold` rewrites a
defined operator into its expansion; `lfold` rewrites an expansion back into the operator. Both
directions read the same registered equation, so a fold and an unfold can never disagree about
what an operator means.

Views are the bottom tier of the proof mode. They sit below the derivation tactics and import
none of them — `FormalSystem/Tactic/FormulaViews.lean` carries an
`assert_not_exists` guard, naming the `DerivationTree` of
`FormalSystem/ProofSystem/Derivation.lean`, that fails the build if that ever stops being true — which is what lets a separate semantic mode use the same two tactics.

## The tier boundary

A view uses **definitions and formula equalities only**. No axiom, no derivation rule, no object
context, no frame class. It leaves the judgment unchanged up to definitional equality or a cast,
and the only way it can fail is that the formula has the wrong shape.

That boundary is checkable, and it is checked.
`Tests/BimodalTest/Syntax/FormulaViewsTest.lean` proves theorems whose entire proof is `lunfold`
and `lfold` on goals of the form `p A`, with `p : Formula → Prop` — no derivation, no context, no
frame class anywhere in the statement — and pins each one's `#print axioms` result at
*does not depend on any axioms*.

The elaborator is a separate matter. `FormalSystem.Tactic.FormulaViews.applyView` itself reports
`[propext, Classical.choice, Quot.sound]`: Lean's own metaprogramming baseline, the axioms
`MetaM`, `Expr` manipulation and the rewrite machinery are built on. Those are the axiom profile
of the *tactic*, and they do not enter the proof term the tactic produces. The theorems above are
what the tier certifies.

### What is not a view

Replacing `A` by `B` because an implication or equivalence is **derivable** is logical rewriting,
not a view. It needs a derivation, so it belongs to the derivation tier and is spelled
`lrewrite`. `FormalSystem/Automation/ProofMode/Rewriting.lean`'s `prepareRewriteRule` enforces
the split from the other side: handed an `Eq`-typed rule, it refuses with *formula equalities
belong to named views (lunfold or lfold)*.

## The two tactics

| Form | Effect |
| --- | --- |
| `lunfold op` | Rewrite the first occurrence of `op`'s folded form in the goal into its expansion |
| `lfold op` | Rewrite the first occurrence of `op`'s expansion in the goal back into `op` |
| `lunfold op at h` | The same, at the hypothesis `h` |
| `lfold op at h` | The same, at the hypothesis `h` |
| `lunfold op (occs := 2)` | Rewrite only the second occurrence |
| `lfold op (occs := 1, 2) at h` | Rewrite the first and second occurrences, at `h` |

Occurrences are numbered from 1, and the clause is passed straight through as
`Lean.Meta.Rewrite.Config`'s `occs` field. Two consequences of that follow from `rewrite`'s own
behaviour rather than from anything the views tier adds, and neither is obvious from the
spelling:

* **The index counts occurrences of the *instantiated* pattern.** `rewrite` fixes the pattern's
  metavariables at the first match. On a goal holding both `A.diamond` and `B.diamond` with `A`
  and `B` distinct there is therefore only *one* occurrence of the instantiated pattern, and
  `(occs := 1, 2)` rewrites that one rather than both; addressing both takes two calls. Where the
  repeated subformula is *identical*, `(occs := 1, 2)` does rewrite both.
* **An out-of-range index is not a view-level error.** `rewrite`'s own *Did not find an occurrence
  of the pattern* diagnostic surfaces, wrapped as `view {op} failed to apply:`.

A **named-label** form — `path := [negBody]`, selecting a `FormulaPositions` component — is
deliberately absent. Selecting a position by label means locating the object formula inside the
goal, which is a judgment-level notion belonging to the derivation tier; `applyView` hands the
whole goal or hypothesis to `rewrite` without ever extracting a formula from it. The labelled
form already exists where it belongs, as `lrewrite (path := ...)`.

## Overlapping folds are a consequence of completeness

Because every defined operator has a row, two rows can match the same subterm. `Formula.top`'s
expansion is `imp bot bot`, which also fits `neg`'s fold pattern; `and`'s expansion contains a
`neg` application that `lfold neg` matches. This is a property of a complete registry, not a
defect: a view is selected by **name**, so the caller says which expansion is meant, and the
occurrence clause says which occurrence.

## The registry

Every row is registered by `register_lview_sig op`, which resolves `T.op_expand` at each formula
type of the signature and registers the row once per type that has such an equation. So a row is
declared once *over the signature* rather than once per language, and a view no formula type has
an equation for is an error rather than a silent no-op. `register_lview op equation` takes one
explicit equation and remains available for a row that does not follow the `T.op_expand` naming.

Each expansion equation is filed with the **syntax** of the operator it expands — in
`FormalSystem/Syntax/Formula.lean`, `FormalSystem/PlusLanguage/Formula.lean` or
`FormalSystem/PlusLanguage/TemporalViews.lean` — never beside the registry. Every equation is
`rfl`.

The registrations all live in `FormalSystem/Tactic/TemporalFormulaViews.lean`, not in
`FormulaViews.lean` where the registry is declared. That is forced: `views` is an `initialize`
declaration, and Lean refuses to evaluate an `[init]` declaration in the module that declares it,
so no registration command can run there.

### Rows

60 rows over 34 registration lines. `reflectTime` has no row — it matches the shape of a derived
operator but is a structural recursion over the whole formula tree, so its expansion is not a
one-layer equation — and no primitive constructor has one, because `imp`, `box`, `stab`, `untl`,
`snce`, `bot` and `atom` have nothing to unfold.

| View | `Formula` | `PlusFormula` |
| --- | :---: | :---: |
| `neg`, `top`, `and`, `or`, `iff` | yes | yes |
| `diamond` | yes | yes |
| `dstab` | — | yes |
| `next`, `prev` | yes | yes |
| `someFuture`, `allFuture`, `somePast`, `allPast` | yes | yes |
| `kPlus`, `kMinus` | yes | yes |
| `always`, `sometimes` | yes | yes |
| `weakFuture`, `weakPast`, `co` | yes | — |
| `Will`, `will`, `Could`, `could` | — | yes |
| `release`, `trigger` | yes | yes |
| `weakUntil`, `weakSince` | yes | yes |
| `strongRelease`, `strongTrigger` | yes | yes |
| `before` | yes | yes |
| `inclusiveUntil`, `inclusiveSince` | yes | yes |
| `after` | yes | yes |

That is every defined operator of both languages: 29 of `Formula`'s 30 shape-matched
declarations and 31 of `PlusFormula`'s 32, the one gap in each being `reflectTime`.

## Agreement with the operator tables

What a tactic reads as an operator and what a view folds are kept the same thing by three
compile-time checks in `Tests/BimodalTest/Syntax/FormulaViewsTest.lean`, over
`registeredViews` and `viewIsLinear`:

1. Every non-primitive operator in `FormulaPositions.formulaViewOperators` has a registered row
   at that language's formula type.
2. Every operator in that list is **argument-linear** — each binder of its equation occurs
   exactly once in the right-hand side. This is the mechanical form of `positionChildren`'s
   in-source rationale, *an unregistered wrapper may repeat its arguments*.
3. For every registered row, the head constant `viewHead?` reads off the row's equation is the
   one `FormulaSyntax.operatorConst` resolves for that row's name at that formula type.

The converse of (1) is deliberately **not** asserted: a linear registered row need not have
*positions*. `FormalSystem/Automation/ProofMode/Rewriting.lean`'s `run_elab
validateRewriteAdapters` demands a `Congruence` step for every position label, and `onePosition`
has one only for the sixteen labels `positionNames` defines, so exposing a new operator
positionally requires a new `Congruence` theorem first — work in the derivation tier, which the
views tier may not import. The operators that are linear and registered but positionless are
`kPlus`, `kMinus`, `sometimes`, `release`, `trigger`, and TM⁺'s `Will`, `will`, `Could` and
`could`.

## Related documentation

- [Derivation proof mode](derivation-proof-mode.md) — the tier above, and its `lrewrite`
- [`FormalSystem/Tactic/README.md`](../../FormalSystem/Tactic/README.md) — the layer-0 directory
  this tier lives in
- `records/proof-mode-architecture.md` — the record fixing the tier and family scheme
