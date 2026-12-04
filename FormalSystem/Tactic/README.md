# Tactic

The library's layer-0 metaprogramming directory: declarations that must sit strictly upstream of
every other module because of a compilation-unit constraint, not because of a mathematical
dependency.

## Modules

<!-- BEGIN GENERATED: inventory dir=FormalSystem/Tactic -->
| File | Lines | Description |
|------|------:|-------------|
| `Attr.lean` | 104 | Every attribute and named simp set the library uses: `truth_norm`, `reflect_time_norm`, `formula_unfold`, `formula_fold`, `@[tmLemma]` |
| `FormulaPositions.lean` | 192 | Formula occurrence selection, path polarity and scope planning |
| `FormulaSyntax.lean` | 140 | Operator recognition through the connective signature at any formula type; operator building for TM and TM⁺ |
| `FormulaViews.lean` | 225 | The named formula equality table and `lunfold` / `lfold` |
| `Meta.lean` | 118 | Shared `MetaM` plumbing for derivability goals: goal recognition, head-symbol readers, context rebuilding |
| `TemporalFormulaViews.lean` | 85 | Named interval and dual views for TM and TM⁺ |
<!-- END GENERATED -->

## The `Attr.lean` constraint

`Attr.lean` carries **attribute and simp-set declarations only** — no lemmas, no definitions, no
instances. Two facts force this:

1. `register_simp_attr` expands to an `initialize` block plus a `syntax` declaration, and neither
   the attribute nor the simp-set identifier is usable in the compilation unit that declares it.
   The declarations therefore have to live strictly upstream of every tag site and every
   `simp only` call site.
2. `FormalSystem/Init.lean` imports `Attr.lean`, and check C24 asserts that every module in the
   library's closure reaches `Init`. So `Attr.lean` is upstream of the entire library by
   construction — anything heavier placed here would be recompiled by every module in it.

`Attr.lean` imports `Lean` only. It may **not** import `FormalSystem.Init`: `Init` imports it,
and the reverse edge would be a cycle.

Because `Init` carries the declarations on every module's behalf, nothing in the library imports
`Attr.lean` directly. That is the point of the directory: the eleven upward
`import FormalSystem.Automation.{TruthNormAttr,NormalizationAttr,LemmaDB}` lines that `Syntax/`,
`Semantics/`, `ProofSystem/` and `Theorems/` used to carry were deleted outright when these
declarations moved here.

## `Meta.lean` carries no such constraint

`Meta.lean` is ordinary metaprogramming: the shared `MetaM` plumbing for derivability goals —
goal recognition, head-symbol readers, context rebuilding. It imports `FormalSystem.ProofSystem`
and `Lean`, reaches `FormalSystem.Init` in the usual way, needs no C24 exception, and is imported
by name at each of its three consumers (`Automation/Tactics/{Commands,Search}.lean` and
`Metalogic/Decidability/Propositional/Tactic.lean`).

It is in this directory for a different reason from `Attr.lean`: not a compilation-unit
constraint, but the absence of a natural home. Its consumers are spread across `Automation/` and
`Metalogic/`, so leaving it under `Automation/Tactics/` meant relocating `propDecide` into
`Metalogic/Decidability/Propositional/` would merely have traded one `Metalogic -> Automation`
import line for another.

## Formula syntax and views

`FormulaSyntax` and `FormulaPositions` inspect and rebuild formula expressions. `FormulaSyntax`
recognizes an operator at any formula type through the connective signature of
[`Syntax/Connectives.lean`](../Syntax/Connectives.lean): it matches the per-type constant first
and then the `Sig` operator or primitive class at that type, so recognition reaches every type
that has the signature instances, L⋆ among them. An operator the type lacks is an error, not a
failed match. Building a formula still takes a `Language`, which is TM or TM⁺. `FormulaViews`
applies a registered formula-data equation. These modules depend on formula definitions and Lean
metaprogramming. Both derivation and pointed-model clients can import them directly.

### The views tier

`FormulaViews` is the whole views tier: the `View` row type, the `views` environment extension,
the `register_lview` and `register_lview_sig` commands, `viewHead?`, and the two tactics
`lunfold` and `lfold`. It uses definitions and formula equalities only -- no axiom, no
derivation rule, no object context, no frame class -- which the
`assert_not_exists` guard at the top of the file enforces mechanically, naming the
`DerivationTree` of [`ProofSystem/Derivation.lean`](../ProofSystem/Derivation.lean). Logical rewriting, where `A` is replaced by `B` because an implication or
equivalence is *derivable*, is not a view; it stays in the derivation tier as `lrewrite`.

`register_lview_sig op` is the registration form to use. It resolves `T.op_expand` at each
formula type of `signatureFormulaTypes` and registers the row once per type that has such an
equation, so a row is declared once over the signature rather than once per language; a view no
formula type has an equation for is an error rather than a silent no-op. `register_lview` takes
one explicit equation and remains available for a row that does not follow the `T.op_expand`
naming.

Each expansion equation is filed with the *syntax* of the operator it expands -- in
[`Syntax/Formula.lean`](../Syntax/Formula.lean),
[`PlusLanguage/Formula.lean`](../PlusLanguage/Formula.lean) or
[`PlusLanguage/TemporalViews.lean`](../PlusLanguage/TemporalViews.lean) -- never beside the
registry. Every row is registered from `TemporalFormulaViews`, not from `FormulaViews` itself:
`views` is an `initialize` declaration and Lean refuses to evaluate an `[init]` declaration in
the module that declares it, so no registration command can run in the declaring module. That
is the same compilation-unit restriction `Attr.lean` is subject to above, in a different guise.

Both tactics take an optional occurrence clause, `lunfold op (occs := 2)` or
`lfold op (occs := 1, 2) at h`, threaded into the `Lean.Meta.Rewrite.Config` the underlying
`rewriteTarget` / `rewriteLocalDecl` calls already accept. Omitting it leaves the configuration
at its default, so every pre-existing call site parses and behaves exactly as before. Two
properties of `rewrite` carry over: the clause indexes occurrences of the *instantiated* pattern,
so on `A.diamond` beside `B.diamond` with distinct `A` and `B` there is only one such occurrence
and two calls are needed; and an out-of-range index raises no view-level error, because
`rewrite`'s own "Did not find an occurrence of the pattern" diagnostic surfaces through the
`view {name} failed to apply:` wrapper instead.

The registry is readable from outside as `registeredViews (env : Environment) : Array View`,
beside `viewIsLinear (row : View) : MetaM Bool`, which is true when every binder of a row's
equation occurs exactly once in its right-hand side. Together they let a consumer check the
registry against a table of its own rather than re-derive the row set.
[`Tests/BimodalTest/Syntax/FormulaViewsTest.lean`](../../Tests/BimodalTest/Syntax/FormulaViewsTest.lean)
uses them for three compile-time agreements: every non-primitive operator
`FormulaPositions.formulaViewOperators` reads has a registered row at that formula type; every
such operator is argument-linear; and for every row, the head constant `viewHead?` reads off its
equation is the one `FormulaSyntax.operatorConst` resolves for that row's name. The converse --
that a linear registered row has *positions* -- is deliberately not asserted, because widening
`formulaViewOperators` would fail `run_elab validateRewriteAdapters` in the derivation tier until
a `Congruence` theorem exists per new position label.

A *named-label* form (`path := [negBody]`) is deliberately absent. Selecting a position by label
means locating the object formula inside the goal, which is a judgment-level notion living in the
derivation tier; the views tier hands the whole subject to `rewrite` without ever extracting a
formula. The labelled form already exists where it belongs, as `lrewrite (path := ...)`.

Because the registry is complete, two rows can match the same subterm -- `Formula.top`'s body
`imp bot bot` also fits `neg`'s fold pattern, and `and`'s expansion contains a `neg` application.
This is a consequence of completeness, not a defect: a view is selected by *name*, so the caller
says which expansion is meant, and the occurrence clause picks which occurrence.

## Related Documentation

- [FormalSystem README](../README.md)
- [`FormalSystem/Init.lean`](../Init.lean) — the module that imports `Attr.lean` on the whole
  library's behalf
- [`FormalSystem/Automation/`](../Automation/README.md) — the tactics and proof search that
  *read* these attributes
- [`ORGANISATION.md`](../../ORGANISATION.md) — the layer table this directory sits at the bottom of

---

*Last verified: 2026-12-03*
