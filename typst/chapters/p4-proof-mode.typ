// ============================================================================
// p4-proof-mode.typ
// Part II chapter -- The Derivation Proof Mode
// Lean name ground truth: FormalSystem/Theorems/ProofMode/ live source and
// records/proof-mode-architecture.md (see ../SYNC-MAP.md). No generated data
// file backs this chapter: the module-map generator
// (scripts/typst-module-map.sh) is hard-coded to the Automation/ tree and
// cannot be pointed at FormalSystem/Theorems/ProofMode/, so this chapter
// states no module-line counts (see the task's completion summary for the
// measurement).
// ============================================================================

#import "../template.typ": *

= The Derivation Proof Mode <sec:proof-mode>

#chapter-header(
  description: [The derivation rules the `FormalSystem/Automation/ProofMode/` tactics implement: the three proof-mode tiers, the scope-safety guarantee, every pure-family, interaction, and frame-class rule, and logical rewriting's congruence step and polarity table.],
  dependencies: [Chapter 3 (proof theory) for the axiom and inference-rule vocabulary these rules are built from; the proof-automation chapter for the tactic surface that implements them.],
)

This chapter states what a derivation-mode tactic actually proves, not how to invoke it: the
reader-facing tactic guide is `docs/user-guide/derivation-proof-mode.md` and its per-family pages
under `docs/user-guide/proof-mode/`. Every rule below is grounded in a named Lean declaration
under `FormalSystem/Theorems/ProofMode/`, checked against live source at the time this chapter
was written.

== The Three Tiers

Proof mode work is organized into three tiers, ordered by what each may use and what it
produces.

#definition("Views")[
  Changes how a formula is written: folds or unfolds a defined operator, or replaces a formula
  by one that is formula-equal to it. The pair `lunfold`/`lfold` are the views-tier tactics. A
  view may use only definitions and formula equalities -- no axiom, no inference rule, no
  object context, and no frame class -- and it produces the same judgment up to definitional
  equality or a cast. Unfolding $diamond.stroked phi.alt$ to $not square.stroked not phi.alt$
  changes no content and can fail only if the formula has the wrong shape; it is not a logical
  step.
]

#definition("Derivation")[
  Builds derivations: scope introduction, case analysis, logical rewriting under an operator,
  and closing leaves. It may use derivation constructors and already-proved derivation rules,
  and it produces a `DerivationTree` (TM) or a `PlusDerivationTree` (TM#super[+]). This chapter's
  subject matter is entirely this tier.
]

#definition("Semantic")[
  Proves truth at a model, a history, and a time. It may use truth clauses, semantic lemmas, and
  derivations composed through soundness, and it produces a proof of a truth judgment. It is a
  separate mode, with its own directory, tactic names, guide and tests, under
  `FormalSystem/Semantics/`.
]

The tiers are ordered, and the order is a one-way relation. Views sit below both other tiers and
may be used by either. The derivation tier does not import the semantic tier. The semantic tier
meets the derivation tier at exactly one module, the soundness adapter: soundness *carries a
derivation to truth*, and nothing in this system carries truth to a derivation. Nothing semantic
stands in for a derivation anywhere in this chapter -- every rule below produces a
`DerivationTree`-shaped object, never a truth-clause witness.

== Scope Safety

A hypothesis keeps its source context in its type. Entering a new derivation scope -- under a
necessity operator, a temporal scope, or an eventuality case -- does not silently weaken an
outer-context hypothesis into the new scope's context: a hypothesis from an outer context is
*rejected* inside the new scope unless it is re-derived there, weakened in explicitly along a
checked inclusion, or supplied through `using`/`keeping`.

This is a guarantee about the *type* of a judgment-typed Lean local, not a runtime check. The
structural operations every pure rule is built from state it directly: `weakening` moves a
derivation from one context to a larger one only along a checked inclusion `Γ ⊆ Δ`, built from
`context_refl`, `context_nil`, `context_cons` and `context_weaken_head`; `substContext`
discharges a context by substituting a derivation for each of its members, rather than by
erasing the context. No rule in this chapter accepts a context mismatch silently.

The reader-facing diagnostic for this guarantee is `lstate`: it prints one row per
judgment-typed local, eliding a hypothesis's object context exactly when it is definitionally
equal to the goal's own context and marking a differing one `(+N)`, where `N` counts the
formulas that would have to be weakened in -- the reason `lexact`/`lapply` reject that
hypothesis inside the new scope. `lstate full` prints the differing source contexts verbatim
instead of their counts. For abstract contexts (a context variable the elaborator cannot
enumerate), the guarantee still holds: the hypothesis is rejected on the same checked-inclusion
footing, never admitted on the strength of an un-checked guess about what it might contain.

== How Rules Are Filed

Rules are filed along two axes. The first is the operator families a rule's own statement
names: *Boolean* ($bot$, $arrow.r$, and the defined $not$, $and$, $or$, $arrow.l.r$, $top$),
*Modal* ($square.stroked$, $diamond.stroked$, and in TM#super[+] also the stability operator
$dot.square$ and its dual $diamond.stroked.dot$), and *Temporal* (the future operators $U$, $F$,
$G$, the past operators $S$, $P$, $H$, and the operators always and sometimes that join both
directions). A rule naming operators of exactly one family lives in that family's module; a rule
whose statement joins two or three families lives in an *interaction* module, named by the
families it joins in the order Modal, Temporal, Boolean, and every interaction module includes
Boolean, whether or not its own statement names a Boolean connective. The second axis is frame
class, written as a suffix on the family or interaction name: a rule that holds only at a frame
class carries that class's certificate as an explicit premise and is filed in a module with that
suffix.

#remark[
  *The purity convention.* A pure family module's rule derives no formula naming a connective of
  another family: purity is a property of a rule's *conclusion*, not of its premises. A rule
  whose premises mention a Boolean implication but whose conclusion is built purely from $G$ and
  $H$ is still a Temporal-family rule; a rule's statement names only the operators of its own
  family precisely in this sense -- a foreign connective may appear freely in what it consumes,
  never in what it produces. The axiom K is filed under Modal with Boolean because its
  conclusion *is* an implication, not merely because the implication appears in it. Each family
  also carries its rules in both polarities: wherever a family has a rule for its universal
  operator, it has the dual rule for its existential one.
]

Each family and interaction is one interface class, extending the classes of the families it
joins, so that the rules proved over the class serve every language that instantiates it. TM and
TM#super[+] are its two existing instances. Before this arrangement, every rule below was proved
twice -- once natively for TM and once again, nearly verbatim, for TM#super[+]. The duplication is
gone: the proof under every section heading below is a *single* Lean declaration, proved once
over the class, reached by both calculi through their own instance modules under
`FormalSystem/Theorems/ProofMode/Instances/`. Two `Plus`-prefixed modules remain by design and
are not rule copies -- `FormalSystem/Theorems/ProofMode/PlusRules.lean` is TM#super[+]'s own
calculus plumbing and instance-field supplier, and
`FormalSystem/Theorems/ProofMode/PlusModal.lean` holds the TM#super[+] possibility and carrying
schemata those fields read -- never a second proof of a rule stated in this chapter.

== The Boolean Family

Every other family's interface class extends `Boolean`, so a language is a `Boolean` instance
first and gains its other families on top. These rules are stated purely over $bot$ and
$arrow.r$ and the derived connectives, and every later rule in this chapter is built from them.

#definition("Context Substitution")[
  $
    (Delta tack.r_(f c) phi.alt quad quad forall psi in Delta, Gamma tack.r_(f c) psi) / (Gamma tack.r_(f c) phi.alt)
  $
  A derivation from context $Delta$ is discharged by supplying a derivation, in context $Gamma$,
  of each member of $Delta$. Grounded in `substContext`, a field of the `Boolean` interface
  class (`FormalSystem/Theorems/ProofMode/Boolean.lean`). Frame restriction: `Base`.
]

#definition("Cut")[
  $
    (Gamma tack.r_(f c) phi.alt quad quad (phi.alt :: Gamma) tack.r_(f c) psi) / (Gamma tack.r_(f c) psi)
  $
  Cut an established assertion into a derivation, discharging it as the head assumption.
  Grounded in `cutIn`. Frame restriction: `Base`.
]

#definition("Assumption, Weakening, Modus Ponens")[
  Three structural fields of the `Boolean` class, used throughout this chapter without further
  citation: `assumption` (an assumption of the current context derives itself), `weakening`
  (move a derivation along a checked context inclusion $Gamma subset.eq Delta$), and
  `modusPonens` (combine $Gamma tack.r_(f c) phi.alt arrow.r psi$ with $Gamma tack.r_(f c)
  phi.alt$ to conclude $Gamma tack.r_(f c) psi$). Frame restriction: `Base`.
]

#definition("Conjunction Introduction and Elimination")[
  $
    (Gamma tack.r_(f c) phi.alt quad quad Gamma tack.r_(f c) psi) / (Gamma tack.r_(f c) phi.alt and psi)
    quad quad quad
    (Gamma tack.r_(f c) phi.alt and psi) / (Gamma tack.r_(f c) phi.alt)
    quad quad quad
    (Gamma tack.r_(f c) phi.alt and psi) / (Gamma tack.r_(f c) psi)
  $
  Grounded in `conjIntro`, `conjElimL` and `conjElimR` (the eliminations additionally need the
  sibling `ConjElim` class, kept separate from `Boolean` because its two closed schemata are the
  only classical suppliers among the conjunction rules). Frame restriction: `Base`.
]

#definition("Deduction and Disjunction Elimination")[
  $
    ((phi.alt :: Gamma) tack.r_(f c) psi) / (Gamma tack.r_(f c) phi.alt arrow.r psi)
    quad quad quad
    (Gamma tack.r_(f c) phi.alt or psi quad quad Gamma tack.r_(f c) phi.alt arrow.r chi quad quad Gamma tack.r_(f c) psi arrow.r chi) / (Gamma tack.r_(f c) chi)
  $
  Grounded in `BooleanTransform.deduction` and `BooleanTransform.orElim`. These two sit in a
  sibling class, `BooleanTransform`, rather than among `Boolean`'s own fields, because they are
  the two Boolean-family operations that *transform a whole derivation* rather than extending
  one, and because their axiom profile is classical
  ($["propext, Classical.choice, Quot.sound"]$) where every other `Boolean` field is
  $["propext"]$ alone -- a rule using neither, such as `conjIntro` above, pays no cost for them.
  Frame restriction: `Base`.
]

== The Modal Family

The Modal family's rules are stated *once*, over a necessity operator given as a parameter: TM
reaches them at $square.stroked$ alone, and TM#super[+] reaches the identical declarations at
both $square.stroked$ and $dot.square$, so three operators are served by one proof each rather
than by six. Below, $op$ stands for an arbitrary necessity operator and $op[Gamma]$ for the
context obtained by applying $op$ to every member of $Gamma$.

#definition("Generalized K (Scope Introduction)")[
  $
    (Gamma tack.r_(f c) phi.alt) / (op[Gamma] tack.r_(f c) op phi.alt)
  $
  Lift the whole object context under the operator: a context of $op$-facts gives an
  $op$-conclusion. Grounded in `scopeIntro` (namespace `Modal`), built from the shared lifting
  combinator `ctxLift`. Instantiated at TM's $square.stroked$ and at TM#super[+]'s
  $square.stroked$ and $dot.square$. Frame restriction: `Base`.
]

#definition("T, 4 and 5")[
  $
    (Gamma tack.r_(f c) op phi.alt) / (Gamma tack.r_(f c) phi.alt)
    quad quad quad
    (Gamma tack.r_(f c) op phi.alt) / (Gamma tack.r_(f c) op (op phi.alt))
    quad quad quad
    (Gamma tack.r_(f c) "dual"_op phi.alt) / (Gamma tack.r_(f c) op ("dual"_op phi.alt))
  $
  T as elimination (`necElim`), and 4 and 5 restated as *scope-carrying* rules at the level of
  judgments rather than as closed implications: a $op$-fact (4) or a dual-of-$op$ fact (5)
  enters an $op$-scope intact instead of being stripped. Grounded in `necElim`, `necKeep` and
  `dualKeep` (namespace `Modal`). This is the S5-aware scope family: at both existing instances
  the operator is S5, so all three members are available at $square.stroked$ and, in
  TM#super[+], at $dot.square$ as well. Frame restriction: `Base`.
]

#definition("Dual Introduction and Dual Consequence")[
  $
    (Gamma tack.r_(f c) phi.alt) / (Gamma tack.r_(f c) "dual"_op phi.alt)
    quad quad quad
    (Gamma tack.r_(f c) op (phi.alt arrow.r psi) quad quad Gamma tack.r_(f c) "dual"_op phi.alt) / (Gamma tack.r_(f c) "dual"_op psi)
  $
  Dual introduction from a current assertion (derived from T), and dual consequence mapping a
  dual assertion through an implication held *under* the operator -- a current-point implication
  does not suffice, because the guarantee is needed at the alternative the dual selects.
  Grounded in `dualIntro` and `dualConsequence` (namespace `Modal`). Frame restriction: `Base`.
]

#definition("The Bridge Rule")[
  $
    (Gamma tack.r_(f c) square.stroked phi.alt) / (Gamma tack.r_(f c) dot.square phi.alt)
  $
  The inclusion a language with *two* necessity operators supplies: a $square.stroked$-fact is
  settled. Stated over the `Stability` bundle, so a language with only one necessity operator
  (TM) has no instance of it; TM#super[+] supplies it. Grounded in `stabFromBox` (namespace
  `Modal`), reading the bundle's `fromBox` field. Frame restriction: `Base`.
]

== The Temporal Family

The Temporal family's rules are stated once over a *direction* given as a parameter: the future
half ($G$, $F$) and the past half ($H$, $P$) are the same structure used twice, so a
direction-symmetric rule below is a single declaration rather than a mirrored pair. Below, $"dir"$
stands for an arbitrary direction, $"all"_"dir"$ for its universal operator ($G$ or $H$) and
$"ev"_"dir"$ for its existential operator ($F$ or $P$).

#definition("Generalized K (Scope Introduction) and Scoped Modus Ponens")[
  $
    (Gamma tack.r_(f c) phi.alt) / ("dir"[Gamma] tack.r_(f c) "all"_"dir" phi.alt)
    quad quad quad
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r psi) quad quad Gamma tack.r_(f c) "all"_"dir" phi.alt) / (Gamma tack.r_(f c) "all"_"dir" psi)
  $
  Scope introduction (lift the context under $"all"_"dir"$) and the contextual form of that
  direction's K distribution. Grounded in `Temporal.scopeIntro` and `Temporal.scopeMp`. Frame
  restriction: `Base`.
]

#definition("Temporal 4")[
  $
    (Gamma tack.r_(f c) "all"_"dir" phi.alt) / (Gamma tack.r_(f c) "all"_"dir" ("all"_"dir" phi.alt))
  $
  A universal guarantee of a direction enters that direction's own scope intact. Grounded in
  `Temporal.allKeep`. Frame restriction: `Base`.
]

#definition("Eventuality Consequence and Temporal Bind")[
  $
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r psi) quad quad Gamma tack.r_(f c) "ev"_"dir" phi.alt) / (Gamma tack.r_(f c) "ev"_"dir" psi)
    quad quad quad
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r "ev"_"dir" psi) quad quad Gamma tack.r_(f c) "ev"_"dir" phi.alt) / (Gamma tack.r_(f c) "ev"_"dir" psi)
  $
  Map an eventuality through an implication that holds throughout the direction (consequence);
  apply an eventual guarantee at an eventuality of the same direction, then collapse the nested
  eventuality (bind). Grounded in `Temporal.evConsequence` and `Temporal.evBind`. Frame
  restriction: `Base`.
]

#definition("Guard and Event Monotonicity, and Introduction, for Until and Since")[
  For a direction's strict binary operator (Until at the future direction, Since at the past),
  written guard-first as $phi.alt #untl psi$ or $phi.alt #snce psi$:
  $
    (Gamma tack.r_(f c) "all"_"dir" (g arrow.r g')quad quad Gamma tack.r_(f c) "op"_"dir" (g, e)) / (Gamma tack.r_(f c) "op"_"dir" (g', e))
    quad quad
    (Gamma tack.r_(f c) "all"_"dir" (e arrow.r e')quad quad Gamma tack.r_(f c) "op"_"dir" (g, e)) / (Gamma tack.r_(f c) "op"_"dir" (g, e'))
  $
  $
    (Gamma tack.r_(f c) "all"_"dir" g quad quad Gamma tack.r_(f c) "ev"_"dir" e) / (Gamma tack.r_(f c) "op"_"dir" (g, e))
  $
  Weaken the guard, map the event, and introduce the operator from a persistent guard and an
  eventual event. Grounded in `Temporal.strictGuard`, `Temporal.strictEvent` and
  `Temporal.strictIntro`, each taking the direction's `StrictTense` bundle as a parameter so a
  language built on primitive tenses with no strict operator has no instance of them. Frame
  restriction: `Base`.
]

#definition("Whole-Judgment Time Reflection")[
  $
    (Gamma tack.r_(f c) phi.alt) / (chevron.l S chevron.r [Gamma] tack.r_(f c) chevron.l S chevron.r phi.alt)
  $
  Reflect a derivation together with its whole object context, by the same lifting recursion
  scope introduction uses, over the reflection map instead of a direction operator. Grounded in
  `Temporal.reflectAll` (forward direction) and `Temporal.reflectBack` (recovering a goal from
  its reflection). Frame restriction: `Base`.
]

=== Always and Sometimes

$triangle.stroked.t$ ("always") and $triangle.stroked.b$ ("sometimes") join the future and the
past directions and name no modal operator; $triangle.stroked.t phi.alt$ projects onto the past,
the present and the future, and $triangle.stroked.b phi.alt$ is introduced from a witness in any
of the three and eliminated three ways. They are carried in a sibling capability class,
`TemporalAlways`, rather than among `Temporal`'s own fields, for a measured reason: ten of the
eleven closed schemata the two operators' rules read are classical at TM, and a class field's
axiom profile joins the profile of every rule that resolves the instance -- keeping them out of
`Temporal` itself keeps every other rule in this section at $["propext"]$ alone.

#definition("Always: Scope Introduction, Scoped Modus Ponens, and Use")[
  $
    (Gamma tack.r_(f c) phi.alt) / (triangle.stroked.t [Gamma] tack.r_(f c) triangle.stroked.t phi.alt)
    quad quad
    (Gamma tack.r_(f c) triangle.stroked.t phi.alt) / (Gamma tack.r_(f c) H phi.alt)
    quad quad
    (Gamma tack.r_(f c) triangle.stroked.t phi.alt) / (Gamma tack.r_(f c) phi.alt)
    quad quad
    (Gamma tack.r_(f c) triangle.stroked.t phi.alt) / (Gamma tack.r_(f c) G phi.alt)
  $
  Scope introduction for $triangle.stroked.t$, and its three uses -- in the strict past, at the
  present point, and in the strict future. Grounded in `Temporal.alwaysIntro`,
  `Temporal.alwaysUsePast`, `Temporal.alwaysUseNow` and `Temporal.alwaysUseFuture`.
  `Temporal.alwaysScopeMp` is the companion scoped-distribution rule, in the shape of
  `Temporal.scopeMp` above. Frame restriction: `Base`.
]

#definition("Sometimes: Introduction and Case Elimination")[
  $
    (Gamma tack.r_(f c) phi.alt) / (Gamma tack.r_(f c) triangle.stroked.b phi.alt)
    quad quad
    (Gamma tack.r_(f c) P phi.alt) / (Gamma tack.r_(f c) triangle.stroked.b phi.alt)
    quad quad
    (Gamma tack.r_(f c) F phi.alt) / (Gamma tack.r_(f c) triangle.stroked.b phi.alt)
  $
  $
    (Gamma tack.r_(f c) triangle.stroked.b phi.alt quad quad Gamma tack.r_(f c) P phi.alt arrow.r chi quad quad Gamma tack.r_(f c) phi.alt arrow.r chi quad quad Gamma tack.r_(f c) F phi.alt arrow.r chi) / (Gamma tack.r_(f c) chi)
  $
  Introduce $triangle.stroked.b$ from a present, past, or future witness, and eliminate a
  $triangle.stroked.b$ fact in past/present/future order. Grounded in `Temporal.evNow`,
  `Temporal.evPast`, `Temporal.evFuture` and `Temporal.evCases`; the elimination is the one
  three-way case rule in this section with real structure, built over the two generic
  right-/left-associated disjunction eliminations (`Temporal.linearCasesR`,
  `Temporal.linearCasesL`) that `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`'s four
  rules below reuse verbatim. Frame restriction: `Base`.
]

=== Until and Since Introduction

Introduction for both strict operators is the single `Temporal.strictIntro` rule stated above,
reached at the future bundle for Until and at the past bundle for Since; it is restated here as
its own subsection because the dispatch that commissioned this chapter names it as a line item
in its own right, not because a second declaration exists.

=== Linearity Cases

Four rules open the three ordered cases linearity licenses: two from a pair of same-direction
eventualities and two from a pair of same-operator Until/Since facts. Each rule's conclusion
names only the temporal operators of its premise pair -- an elimination rule's object-language
implications in its case list are what every elimination rule's cases are, and do not make the
statement a Boolean interaction.

#definition("Eventuality-Pair and Strict-Operator-Pair Case Analysis")[
  $
    (Gamma tack.r_(f c) "ev"_"dir" phi.alt quad quad Gamma tack.r_(f c) "ev"_"dir" psi quad quad "three disjunct branches") / (Gamma tack.r_(f c) chi)
  $
  $
    (Gamma tack.r_(f c) "op"_"dir" (phi.alt, psi) quad quad Gamma tack.r_(f c) "op"_"dir" (chi, theta) quad quad "three disjunct branches") / (Gamma tack.r_(f c) rho)
  $
  Three-way case analysis from two eventualities of the same direction (the shared-witness case,
  the first witness earlier, the second witness earlier), and from two facts of the same strict
  operator, in the same case order. Grounded in the `TemporalLinear` capability class's four
  fields, `futureCases`, `pastCases`, `untilCases` and `sinceCases` -- an INTERFACE only: each
  calculus's own instance module (`FormalSystem/Theorems/ProofMode/Instances/TM.lean`,
  `FormalSystem/Theorems/ProofMode/Instances/Plus.lean`) supplies the field
  from its own existing declaration verbatim, and no field fixes a disjunct order, since an
  elimination rule's premise order is free. A calculus whose time order is not linear supplies
  no `TemporalLinear` instance, so these rules refuse through instance absence rather than
  through a language comparison. Frame restriction: `Base`, and requires a `TemporalLinear`
  instance (linear time).
]

== Modal with Boolean

Rules whose conclusion names both a necessity operator and a Boolean connective. The interaction
class, `ModalBoolean`, adds no field of its own: every rule here is *derived* from the necessity
operator's own data, so one proof each serves TM's $square.stroked$, TM#super[+]'s
$square.stroked$, and TM#super[+]'s $dot.square$.

#definition("K and Duality as Formulas")[
  $
    tack.r_(f c) op (phi.alt arrow.r psi) arrow.r (op phi.alt arrow.r op psi)
    quad quad quad
    tack.r_(f c) "dual"_op phi.alt arrow.l.r not op not phi.alt
  $
  K as a closed formula is the operator's own distribution field, named here because its
  conclusion is an implication; duality is the closed equivalence the views tier folds and
  unfolds, both directions reflexivity since the dual *is* defined this way in the signature.
  Grounded in `necKFormula` and `dualDefEquiv`. Frame restriction: `Base`.
]

#definition("Distribution over Conjunction and Disjunction, and the State-Local Collapse")[
  $
    tack.r_(f c) op (phi.alt and psi) arrow.l.r (op phi.alt and op psi)
    quad quad
    tack.r_(f c) "dual"_op (phi.alt or psi) arrow.l.r ("dual"_op phi.alt or "dual"_op psi)
    quad quad
    tack.r_(f c) "dual"_op (op phi.alt) arrow.l.r op phi.alt
  $
  The operator distributes over conjunction; its dual distributes over disjunction; and a dual
  immediately outside a necessity collapses into it -- the S5 equivalence a rewrite seed uses to
  delete a dual in front of a necessity. Grounded in `necConjEquiv` (needs a `ConjElim`
  instance), `dualDisjEquiv` and `dualNecCollapse`. Frame restriction: `Base`.
]

== Temporal with Boolean

Rules whose conclusion names both a temporal operator and a Boolean connective -- a conjoined
eventuality, or a progress guarantee stated as an object-language implication. The interaction
class, `TemporalBoolean`, adds exactly one bundle beyond `Temporal`: the two cross-direction
connecting schemata every existing calculus supplies as a primitive.

#definition("The Connecting Schemata")[
  $
    tack.r_(f c) phi.alt arrow.r G(P phi.alt)
    quad quad quad
    tack.r_(f c) phi.alt arrow.r H(F phi.alt)
  $
  What holds now is past at every strictly future point, and future at every strictly past
  point. These are the only members of this interaction a language *supplies* rather than
  derives; both are primitives of both existing calculi. Grounded in the `Connect` bundle
  (`toPastEv`, `toFutureEv`), applied by `connectForward` and `connectBackward`. Frame
  restriction: `Base`.
]

#definition("Conjoined Eventuality")[
  $
    (Gamma tack.r_(f c) "all"_"dir" phi.alt quad quad Gamma tack.r_(f c) "ev"_"dir" psi) / (Gamma tack.r_(f c) "ev"_"dir" (phi.alt and psi))
  $
  A persistent fact joins an eventuality of the same direction, without exposing the
  eventuality's time. Grounded in `TemporalBoolean.evAnd`, over the closed formula `evAndFormula`.
  Frame restriction: `Base`.
]

#definition("Progress: Composition, Consequence, and Finite-Case Disjunction")[
  $
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r "ev"_"dir" psi) quad quad Gamma tack.r_(f c) "all"_"dir" (psi arrow.r "ev"_"dir" chi)) / (Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r "ev"_"dir" chi))
  $
  $
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt' arrow.r phi.alt) quad quad Gamma tack.r_(f c) "all"_"dir" (psi arrow.r psi') quad quad Gamma tack.r_(f c) "all"_"dir" (phi.alt arrow.r "ev"_"dir" psi)) / (Gamma tack.r_(f c) "all"_"dir" (phi.alt' arrow.r "ev"_"dir" psi'))
  $
  $
    (Gamma tack.r_(f c) "all"_"dir" (phi.alt_1 arrow.r "ev"_"dir" psi) quad quad Gamma tack.r_(f c) "all"_"dir" (phi.alt_2 arrow.r "ev"_"dir" psi)) / (Gamma tack.r_(f c) "all"_"dir" ((phi.alt_1 or phi.alt_2) arrow.r "ev"_"dir" psi))
  $
  Compose two persistent progress guarantees (retaining the second through temporal 4); weaken a
  persistent progress guarantee's source and target; and cover a disjoined source by two
  persistent guarantees sharing a target. Grounded in `TemporalBoolean.progressCompose`,
  `TemporalBoolean.progressConseq` and `TemporalBoolean.progressDisj`. Frame restriction: `Base`.
]

#definition("Leads-To: Current Consequence and Composition")[
  $
    (Gamma tack.r_(f c) phi.alt' arrow.r phi.alt quad quad Gamma tack.r_(f c) "all"_"dir" (psi arrow.r psi') quad quad Gamma tack.r_(f c) phi.alt arrow.r "ev"_"dir" psi) / (Gamma tack.r_(f c) phi.alt' arrow.r "ev"_"dir" psi')
    quad quad
    (Gamma tack.r_(f c) phi.alt arrow.r "ev"_"dir" psi quad quad Gamma tack.r_(f c) "all"_"dir" (psi arrow.r "ev"_"dir" chi)) / (Gamma tack.r_(f c) phi.alt arrow.r "ev"_"dir" chi)
  $
  Strengthen a current leads-to's source and weaken its target under the direction's scope
  (consequence); chain a current leads-to into a persistent one (composition). Grounded in
  `TemporalBoolean.leadsToConseq` and `TemporalBoolean.leadsToCompose`. Frame restriction:
  `Base`.
]

== Modal with Temporal with Boolean

A necessity crossing into a strict temporal scope. The interaction class,
`ModalTemporalBoolean`, carries the crossing schemata plus MF as the only members a language
supplies; the three scope rules and the two reach-through formulas are all derived, and derived
over a necessity operator given as a parameter, so the $dot.square$ section of this interaction
is the same declarations at a second crossing bundle. Neither existing calculus supplies a
$dot.square$-into-temporal crossing today, so the $dot.square$ rules are unreachable at both --
an instance absence, not a written-in exception.

#remark[
  The scope-rule section comes first, as `records/proof-mode-architecture.md`'s own
  within-module ordering requires: each statement below names a modal operator and a temporal
  operator and no connective, carrying a fact *into* a scope at the level of judgments. The
  formulas the scope rules apply follow.
]

#definition("Cross-Modal Scope Rules")[
  $
    (Gamma tack.r_(f c) op phi.alt) / (Gamma tack.r_(f c) G (op phi.alt))
    quad quad
    (Gamma tack.r_(f c) op phi.alt) / (Gamma tack.r_(f c) H (op phi.alt))
    quad quad
    (Gamma tack.r_(f c) op phi.alt) / (Gamma tack.r_(f c) triangle.stroked.t (op phi.alt))
  $
  A necessity fact enters a $G$, an $H$, or an $triangle.stroked.t$ scope intact. Grounded in
  `ModalTemporalBoolean.necIntoFuture`, `ModalTemporalBoolean.necIntoPast` and
  `ModalTemporalBoolean.necIntoAlways`, over the `Crossing` bundle's `intoFuture`, `intoPast` and
  `intoAlways` fields. Frame restriction: `Base`.
]

#definition("MF, TF, TR as Formulas, and the Reach-Through Pair")[
  $
    tack.r_(f c) op phi.alt arrow.r op (G phi.alt)
    quad quad
    tack.r_(f c) op phi.alt arrow.r G(op phi.alt)
    quad quad
    tack.r_(f c) op phi.alt arrow.r H(op phi.alt)
  $
  $
    tack.r_(f c) op phi.alt arrow.r G phi.alt
    quad quad quad
    tack.r_(f c) op phi.alt arrow.r H phi.alt
  $
  MF (the necessity reaches under the future scope), TF (the necessity scope-carries into the
  future), TR (TF's time reflection, into the past), and the two reach-through formulas --
  TF followed by T distributed under $G$, and its past mirror. Grounded in
  `necIntoFutureFormula`, `ModalTemporalBoolean.necIntoPastFormula` (TR),
  `ModalTemporalBoolean.necUnderFutureFormula` (MF), and `ModalTemporalBoolean.necToFuture` /
  `ModalTemporalBoolean.necToPast` (the reach-through pair). Frame restriction: `Base`.
]

== Integer-Time Rules

Every rule in this section carries an explicit $"ZTime" lt.eq f c$ hypothesis, or is derived at
`FrameClass.ZTime` outright -- the frame class is a suffix on the family name. "Next" and
"Previous" are not further primitives: each is a direction's strict operator at the empty guard,
which is already what $"Next"$ and $"Prev"$ are in both existing calculi's signatures. Every
rule below is one declaration reaching both directions; the mirror mechanism at the rule layer
is instantiating a rule at the past bundle, not reflection.

#definition("One-Step K Distribution, Necessitation, and Shifted-Context Lifting")[
  $
    tack.r_(f c) "Next"(phi.alt arrow.r psi) arrow.r ("Next" phi.alt arrow.r "Next" psi)
    quad quad quad
    (tack.r_(f c) phi.alt) / (tack.r_("ZTime" lt.eq f c) "Next" phi.alt)
  $
  One-step K distribution as a closed schema, and closed necessitation at the adjacent point,
  checked to exist on integer time. Grounded in `Discrete.stepK` and
  `Discrete.stepNecessitation`; `Discrete.generalizedStepK` is the contextual (shifted-context)
  form, moving a whole derivation to the adjacent point. Frame restriction: `Discrete.stepK` is
  `Base`; the other two require $"ZTime" lt.eq f c$.
]

#definition("Round Trip and One-Step Duality")[
  $
    tack.r_(f c) "Next"("Prev" phi.alt arrow.r.not) arrow.r.not
    quad quad quad
    tack.r_("ZTime" lt.eq f c) not "Next" phi.alt arrow.l.r "Next" not phi.alt
  $
  An adjacent point of the immediate neighbour in the opposite direction is the present point
  (`prevNext`, stated here informally; see `Discrete.roundTrip` for the exact schema), and the
  one-step duality $not "Next" phi.alt arrow.l.r "Next" not phi.alt$. Grounded in
  `Discrete.roundTrip` and `Discrete.stepDual`. Frame restriction: `Base` for the round trip;
  $"ZTime" lt.eq f c$ for the duality.
]

#definition("Backward Induction (Z1) and the Generalizing Induction Rule")[
  $
    (Gamma tack.r_(f c) "all"_"dir" ("all"_"dir" phi.alt arrow.r phi.alt) quad quad Gamma tack.r_(f c) "ev"_"dir" ("all"_"dir" phi.alt)) / (Gamma tack.r_(f c) "all"_"dir" phi.alt)
  $
  Z1 applied in the current context. Grounded in `Discrete.backwardInduction`. The *generalizing*
  Until/Since induction rule -- carrying an arbitrary guard $g$ and conclusion $C$ rather than
  only the invariant's own negation -- is `Discrete.inductionRule` and its contextual wrapper
  `Discrete.induction`; ordinary invariance is recovered as the specialization at $g := top$,
  $e := not phi.alt$, $C := not phi.alt$ (`Discrete.invariantOfInduction`,
  `Discrete.invariant`). This is the one declaration TM's `untilInductionRule` and
  `sinceInductionRule` each reach at their own direction. Frame restriction: $"ZTime" lt.eq f c$.
]

#definition("One-Step Contraction and Expansion, and Adjacent-Point Persistence")[
  $
    tack.r_(f c) ("Next" e or "Next"(g and (g #untl e))) arrow.r (g #untl e)
    quad quad quad
    tack.r_("ZTime" lt.eq f c) (g #untl e) arrow.r ("Next" e or "Next"(g and (g #untl e)))
  $
  $
    (Gamma tack.r_(f c) "all"_"dir" phi.alt quad quad Gamma tack.r_(f c) "Next" psi) / (Gamma tack.r_(f c) "Next" phi.alt)
  $
  One-step contraction (holds at every frame class) and its converse, one-step expansion (gated
  at integer time); and adjacent-point persistence, moving a persistent fact under an existing
  one-step witness. Grounded in `Discrete.contractRule`, `Discrete.expandCases`,
  `Discrete.stepOfAll`, and `Discrete.stepKeep` for the variant that retains the fact through
  temporal 4. Frame restriction: `Base` for contraction and `stepOfAll`; $"ZTime" lt.eq f c$ for
  expansion and `stepKeep`.
]

== Dense-Time Rules

Every rule here carries an explicit $"Dense" lt.eq f c$ hypothesis. Density is direction-symmetric
and names no second operator, so the interface bundle, `DenseStep`, needs only a direction's
`Tense` -- neither its strict bundle nor the opposite direction.

#definition("DN (Density)")[
  $
    (Gamma tack.r_("Dense" lt.eq f c) "all"_"dir" ("all"_"dir" phi.alt)) / (Gamma tack.r_("Dense" lt.eq f c) "all"_"dir" phi.alt)
  $
  A doubly universal claim of a direction is already universal -- $G G phi.alt arrow.r G phi.alt$
  at the future bundle and $H H phi.alt arrow.r H phi.alt$ at the past one, from the one
  declaration `Dense.allCollapse`. The past mirror is not a separate schema derived by
  native time reflection at the rule layer; reflection does that work once, per field, in each
  calculus's own instance module. Frame restriction: $"Dense" lt.eq f c$.
]

== Real-Time Rules

Every rule here carries an explicit $"RTime" lt.eq f c$ hypothesis. Only one of the four real-time
principles is direction-symmetric; continuity and separation each name both directions (or both
strict operators) at once and so are whole-language fields rather than per-direction ones.

#definition("The Reynolds Gap Principle (PU and Its Past Mirror)")[
  $
    (Gamma tack.r_("RTime" lt.eq f c) phi.alt #untl top quad quad Gamma tack.r_("RTime" lt.eq f c) F not phi.alt) / (Gamma tack.r_("RTime" lt.eq f c) phi.alt #untl (not phi.alt or K^+ not phi.alt))
  $
  An unbounded $phi.alt$-segment with a gap in a direction has a definable endpoint, where
  $K^+ psi := not(not psi #untl top)$ (and its past mirror $K^-$ for Since). PU at the future
  bundle and its past mirror at the past one, from the one declaration `RTime.gapRule`, cited by
  Reynolds 1992, p.168. Frame restriction: $"RTime" lt.eq f c$.
]

#definition("Continuity (CO) and Separation (SEP)")[
  $
    (Gamma tack.r_("RTime" lt.eq f c) triangle.stroked.t (H phi.alt arrow.r F (H phi.alt)) quad quad Gamma tack.r_("RTime" lt.eq f c) H phi.alt) / (Gamma tack.r_("RTime" lt.eq f c) G phi.alt)
  $
  $
    (Gamma tack.r_("RTime" lt.eq f c) K^+ phi.alt quad quad Gamma tack.r_("RTime" lt.eq f c) not K^+ (phi.alt and (phi.alt #untl phi.alt))) / (Gamma tack.r_("RTime" lt.eq f c) K^+ (K^+ phi.alt and K^- phi.alt))
  $
  CO: an $triangle.stroked.t$-scoped step premise together with a past-universal claim gives the
  future-universal claim. SEP: a $K^+$-claim with no last $phi.alt$-point separates into $K^+$
  and $K^-$. There is no past mirror of SEP to state. Grounded in `RTime.continuityRule` and
  `RTime.separationRule`. *Purity exception, stated rather than hidden*: both conclusions name
  Boolean connectives internal to the source axioms' own statements, not an interaction this
  module introduces, and the architecture record's frame-class table files PU and SEP at
  `TemporalRTime` rather than at a Temporal-with-Boolean interaction for exactly this reason.
  Frame restriction: $"RTime" lt.eq f c$.
]

== Frame Restrictions

#figure(
  table(
    columns: 3,
    stroke: none,
    align: (left, left, left),
    table.hline(),
    table.header([*Rule group*], [*Module*], [*Frame certificate*]),
    table.hline(),
    [Boolean family], [`FormalSystem/Theorems/ProofMode/Boolean.lean`], [`Base`],
    [Modal family], [`FormalSystem/Theorems/ProofMode/Modal.lean`], [`Base`],
    [Temporal family (incl. always/sometimes, linearity)], [`FormalSystem/Theorems/ProofMode/Temporal.lean`, `FormalSystem/Theorems/ProofMode/TemporalLinearity.lean`], [`Base`],
    [Modal with Boolean], [`FormalSystem/Theorems/ProofMode/ModalBoolean.lean`], [`Base`],
    [Temporal with Boolean], [`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean`], [`Base`],
    [Modal with Temporal with Boolean], [`FormalSystem/Theorems/ProofMode/TemporalBoolean.lean` (`ModalTemporalBoolean` section)], [`Base`],
    [Integer-time (Next/Previous, induction, unfolding)], [`FormalSystem/Theorems/ProofMode/TemporalZTime.lean`], [$"ZTime" lt.eq f c$ (necessitation, duality, induction, expansion, `stepKeep`); `Base` elsewhere in the module],
    [Dense-time (DN)], [`FormalSystem/Theorems/ProofMode/TemporalDense.lean`], [$"Dense" lt.eq f c$],
    [Real-time (PU, CO, SEP)], [`FormalSystem/Theorems/ProofMode/TemporalRTime.lean`], [$"RTime" lt.eq f c$],
    table.hline(),
  ),
  caption: [Every rule group this chapter states, by the frame-class certificate it carries. A
  module mixing certificates (Integer-Time Rules) is one row with the mix stated inline, rather
  than split across rows the architecture record itself keeps in one module.],
)

== Logical Rewriting

Logical rewriting fits the same division as the rest of this chapter: each operator position
supplies exactly one *congruence step*, and composing steps is generic machinery that knows
nothing about any particular operator.

#definition("Congruence Step")[
  A position is a `Step`: a constructor context `wrap` it plugs a formula into, a scope `demand`
  under which a replacement at that position must hold, and a polarity `flips`. Each step
  carries a closed transfer theorem,
  $
    "demand"(phi.alt arrow.r psi) arrow.r cases(
      "wrap" phi.alt arrow.r "wrap" psi & "if not flips",
      "wrap" psi arrow.r "wrap" phi.alt & "if flips",
    )
  $
  and closed monotonicity of its own demand. Grounded in `Step`
  (`FormalSystem/Theorems/ProofMode/Congruence/Basic.lean`), together with the closed
  implication kit `Kit` composition is built from. A step belongs to its own operator's family
  class -- `necKFormula`'s own family data projects directly into a `Step` via
  `Necessity.toStep`, and the Temporal family's `Tense.toStep` and `StrictTense.guardStep`/
  `StrictTense.eventStep` do the same for $G$/$H$ and for Until/Since.
]

#definition("Composition")[
  $
    "comp"("outer", "inner") = cases(
      "wrap" := x |-> "outer.wrap"("inner.wrap" x),
      "demand" := x |-> "outer.demand"("inner.demand" x),
      "flips" := "outer.flips" "xor" "inner.flips",
    )
  $
  Positions compose outermost first: the composite demand is the nested demand, and the
  composite polarity is the exclusive-or of the two polarities. Composition uses only the kit's
  closed implication transitivity and the outer demand's monotonicity, so it is uniform across
  every polarity pairing. Grounded in `Step.comp` and `Step.identity` (the empty path). The
  equivalences a simplifier is seeded with (`lsimp`) are *interaction* rules and live in the
  interaction's own module -- they are not a further congruence primitive.
]

A representative row set, one or two positions per family, rather than an exhaustive
position-by-position enumeration (the full per-family inventory is
`FormalSystem/Theorems/ProofMode/Congruence/Boolean.lean`,
`FormalSystem/Theorems/ProofMode/Congruence/Modal.lean` and
`FormalSystem/Theorems/ProofMode/Congruence/Temporal.lean`):

#figure(
  table(
    columns: 4,
    stroke: none,
    align: (left, left, left, left),
    table.hline(),
    table.header([*Family*], [*Position*], [*Demand*], [*Polarity (`flips`)*]),
    table.hline(),
    [Boolean], [implication antecedent, $x |-> x arrow.r C$], [identity], [true],
    [Boolean], [implication consequent, $x |-> C arrow.r x$], [identity], [false],
    [Modal], [necessity body, $x |-> op x$], [$op$], [false],
    [Temporal], [$G$/$H$ body, $x |-> "all"_"dir" x$], [$"all"_"dir"$], [false],
    [Temporal], [Until/Since guard, $x |-> x #untl e$], [$G$], [false],
    [Temporal], [Until/Since event, $x |-> g #untl x$], [$G$], [false],
    [Temporal], [one-step (Next/Previous), $x |-> "Next" x$], [`Next` (narrow)], [false],
    table.hline(),
  ),
  caption: [Representative congruence positions, grounded in `tmImpLeft`/`tmImpRight`
  (Boolean), `tmBox`/`Step.necessity` (Modal), and `tmFuture`/`tmUntilGuard`/`tmUntilEvent`/
  `DiscreteStep.toStep` (Temporal). Every row in this project but the implication antecedent is
  monotone; the antecedent is the only antitone position any family here supplies.],
)

== Open Questions

This mode's known reach gaps, kept in a discoverable place rather than scattered inline. None of
them is an open *architectural* decision -- `records/proof-mode-architecture.md`'s own "Open
decisions" section reads "None" -- and none is a rule this chapter was asked to state and could
not ground: every rule named above resolved to a live declaration under
`FormalSystem/Theorems/ProofMode/`.

The gaps below are *tactic-reach* gaps, measured by `docs/development/proof-mode-adequacy-temporal.md`'s
adequacy sweep, not gaps in the rule set this chapter states:

- No carrying row currently admits a plain, unscoped fact into a $G$ or $H$ scope (distinct from
  the modal-into-temporal crossing this chapter states in full); a follow-up row is proposed for
  `FormalSystem/Automation/ProofMode/Carrying.lean`.
- No rule currently splits "Next" over a disjunction ($"Next"(phi.alt or psi) arrow.r ("Next" phi.alt or "Next" psi)$)
  or merges it over a conjunction as a fact; both are valid on integer time. The missing merge is
  the whole of one measured script-length loss (25 invocations against 14), and the missing split
  is what leaves the Until induction rule below without a statement it can close.
- The generalizing Until/Since induction rule this chapter states
  (`Discrete.inductionRule`/`Discrete.induction`) is measured on neither side. The Until side has
  one registered statement it applies to and cannot close it, for want of the "Next"-over-
  disjunction split above; the Since side has no registered statement of its own in the theorem
  library the adequacy sweep measures against. Both halves of the family are named here and
  neither is yet exercised by a registered statement.

A speculative or unsettled claim elsewhere in this chapter is marked inline at the point it
occurs; none remained unmarked at the time this chapter was written.
