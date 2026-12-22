/-
Copyright (c) 2026 Tanner Duve. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Tanner Duve, Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-! # Rewriting across modal and temporal scopes -/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest

variable {fc : FrameClass} (Γ : Context) (A B C : Formula)

-- The same opaque scoped statement supports fact rewriting and backward goal reconstruction.
example (mapping : Γ ⊢[fc] (A.imp B).allFuture.box)
    (provider : Γ ⊢[fc] (A.or C).allFuture.box) :
    Γ ⊢[fc] ((B.or C).allFuture.box).and ((B.or C).allFuture.box) := by
  lsplit
  · lrewrite mapping at provider as mapped
    lexact mapped
  · fail_if_success lrewrite mapping
    lrewrite ← mapping
    lexact provider

-- Current-point equivalence cannot enter a fresh world/time scope.
example (_localEq : Γ ⊢[fc] (A.imp B).and (B.imp A))
    (provider : Γ ⊢[fc] A.allFuture.box) : Γ ⊢[fc] A.allFuture.box := by
  fail_if_success lrewrite _localEq at provider as leaked
  lexact provider

-- Closed logical equivalences rewrite through conditional Next at Base without an existence gate.
example (provider : Γ ⊢ A.box.next.allFuture) : Γ ⊢ A.box.diamond.next.allFuture := by
  lrewrite (FormalSystem.Theorems.ModalS5.s5DiamondBox A)
  lexact provider

-- The exact same planner composes TM transfers and native stability at arbitrary Plus arguments.
example (Δ : FormalSystem.PlusLanguage.PlusContext)
    (P Q R : FormalSystem.PlusLanguage.PlusFormula)
    (mapping : FormalSystem.PlusLanguage.PlusDerivationTree fc Δ
      ((P.imp Q).allFuture.stab.box))
    (provider : FormalSystem.PlusLanguage.PlusDerivationTree fc Δ
      ((P.or R).allFuture.stab.box)) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc Δ ((Q.or R).allFuture.stab.box) := by
  lrewrite mapping at provider as mapped
  lexact mapped

-- Simp reduces closed modal equivalences, skips growing orientations, and restores on exhaustion.
example (provider : Γ ⊢ A.box.next.allFuture) (boxes : Γ ⊢ (A.and B).box) :
    Γ ⊢ (A.box.and B.box).and A.box.diamond.next.allFuture := by
  lsplit
  · fail_if_success lsimp only [← FormalSystem.Theorems.ModalS5.boxConjIff]
    lsimp only [FormalSystem.Theorems.ModalS5.boxConjIff]
    lexact boxes
  · fail_if_success lsimp only [FormalSystem.Theorems.ModalS5.s5DiamondBox] (maxSteps := 0)
    lsimp only [FormalSystem.Theorems.ModalS5.s5DiamondBox]
    fail_if_success lsimp only [← FormalSystem.Theorems.ModalS5.s5DiamondBox]
    lexact provider

-- Run the fragile scope adapters and exact conditional Next in one compact product fixture.
example (boxMap : Γ ⊢ (A.imp B).box) (futureMap : Γ ⊢ (A.imp B).allFuture)
    (nextMap : Γ ⊢ (A.imp B).next) (future : Γ ⊢ A.allFuture)
    (futureFuture : Γ ⊢ A.allFuture.allFuture) (adjacent : Γ ⊢ A.next) :
    (Γ ⊢ B.allFuture) × (Γ ⊢ B.allFuture.allFuture) × (Γ ⊢ B.next) := by
  constructor
  · lrewrite boxMap at future as mapped
    lexact mapped
  constructor
  · lrewrite futureMap at futureFuture as mapped
    lexact mapped
  · lrewrite nextMap at adjacent as mapped
    lexact mapped

/-! ## Carrying a necessity into a temporal scope

A `□` fact crosses into a `G` or `H` scope by TF and its time reflection, so `lmodal_intro`
composed with a temporal scope reaches both MF-shaped goals without leaving the mode.
-/

-- TF-shaped: a `□` fact enters a `G` scope intact.
example : [A.box] ⊢[fc] A.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hk
  lexact hk

-- The past mirror, by TF's time reflection.
example : [A.box] ⊢[fc] A.box.allPast := by
  lstart hA
  ltemporal_intro past using [] keeping [hA] as hk
  lexact hk

-- MF-shaped, `□ G A`, by composing a `□` scope with a `G` scope. The `using []` is
-- load-bearing: with `using` omitted, `scopedGuarantees` auto-selects every context assumption
-- whose head matches the scope operator, so `hA` would be selected twice and the tactic would
-- report "expected 2 body hypothesis names in the supplied guarantee order".
example : [A.box] ⊢[fc] A.allFuture.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

-- The MF past mirror, `□ H A`.
example : [A.box] ⊢[fc] A.allPast.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro past using [] keeping [hb] as hk
  lmodal_use hk

-- The TM⁺ copies of the TF- and MF-shaped fixtures.
example (P : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [P.box] P.box.allFuture := by
  lstart hP
  ltemporal_intro future using [] keeping [hP] as hk
  lexact hk

example (P : FormalSystem.PlusLanguage.PlusFormula) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [P.box] P.allFuture.box := by
  lstart hP
  lmodal_intro necessity using [] keeping [hP] as hb
  ltemporal_intro future using [] keeping [hb] as hk
  lmodal_use hk

-- The `(□,□)` row composes with the new `(□,G)` row: the goal is `G(□□A)`, so the new row
-- carries the fact into the `G` scope and the modal row then carries it into the `□` scope.
example : [A.box] ⊢[fc] A.box.box.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hk
  lmodal_intro necessity using [] keeping [hk] as hb
  lexact hb

-- The eventuality-witness path the rows also unlock: `eventualityCases` passes the same
-- `allFuture` target to `carriedFacts`, so a `□` fact is keepable across `ltemporal_cases`.
example : [A.box, B.someFuture] ⊢[fc] (B.and A.box).someFuture := by
  lstart hA hB
  ltemporal_cases hB using [] keeping [hA] as hB hA
  lsplit
  · lexact hB
  · lexact hA

-- A bare current fact still cannot cross: the `G` target accepts only `G`- and `□`-headed
-- sources, and a bare `A` is neither.
/--
error: `keeping` carries only G, □-scoped facts into the G scope; A needs its own preservation rule
-/
#guard_msgs in
example : [A] ⊢ A.allFuture := by
  lstart hA
  ltemporal_intro future using [] keeping [hA] as hA

/-! ## The perpetuity principles as proof-mode scripts

Each of `perpetuity1` … `perpetuity6` is re-derived here by a short proof-mode script. The
scripts use only axioms, native constructors and general proof-mode rules: no script cites
anything under `FormalSystem/Theorems/Perpetuity/`, and none uses `lrewrite` or `lsimp`, both of
which are outside the rule set the adequacy gate reads.

The two capabilities every script rests on are the `(□, △)` carrying row and the `△` scope rule
`generalizedAlwaysK`. Neither is a restatement of a principle: the carrying row's schema is
`⊢ □P → △□P` and the scope rule lifts an arbitrary context, so nothing in the construction states
`□φ → △φ`.

Script length against the reference proof it replaces, measured at the time of writing (the
reference figure is the declaration's own body in `FormalSystem/Theorems/Perpetuity/`, and where
that body is a one-line composition the closure it rests on is given too):

| Principle | Script | Reference body | Reference closure |
| --- | --- | --- | --- |
| `perpetuity1` | 3 | 38 | — |
| `perpetuity2` | 5 | 28 | + `perpetuity1` 38 |
| `perpetuity3` | 4 | 30 | + `boxToBoxPast` 22 |
| `perpetuity4` | 8 | 56 | + `perpetuity3` 30 |
| `perpetuity5` | 13 | 5 | + `persistence` 115 + `perpetuity4` 56 |
| `perpetuity6` | 43 (29 tactic) | 97 | ~573 across `Perpetuity/` |

`perpetuity5` is the one row where the script is **longer** than the reference body: that body is
the single composition `impTrans (perpetuity4 φ) (persistence φ)`, and the script is shorter than
its closure (13 against 176) while being longer than the 5 lines the composition itself occupies.
Recorded as measured rather than reported selectively.
-/

-- P1, `⊢ □φ → △φ`. The `△` scope over a body closed by modal T, with the `(□, △)` carrying row
-- supplying the `△□φ` premise. No declaration in this construction states `□φ → △φ`.
example : [A.box] ⊢[fc] A.always := by
  lstart hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

-- P2, `⊢ ▽φ → ◇φ`. `◇φ` is `¬□¬φ`, so `lintro` opens the boxed negation and the `▽` fact is
-- refuted by building `△¬φ` from it — P1's shape at `¬φ`, contraposed inside the mode rather
-- than by citing P1.
example : [A.sometimes] ⊢[fc] A.diamond := by
  lstart hs
  lintro hbox
  lapply hs
  ltemporal_intro always using [] keeping [hbox] as hk
  lmodal_use hk

-- P3, `⊢ □φ → □△φ`. A `□` scope composed with an `△` scope: the `(□, □)` row carries the fact
-- into the modal scope and the new `(□, △)` row then carries it into the temporal one. This is
-- the evidence that the two scope records' rows compose.
example : [A.box] ⊢[fc] A.always.box := by
  lstart hA
  lmodal_intro necessity using [] keeping [hA] as hb
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

-- P4, `⊢ ◇▽φ → ◇φ`. Both `◇`s open by `lintro`; the inner `¬▽¬`-shaped double negation is
-- discharged by a second `lintro`/`lapply` pair rather than by a bridge lemma.
example : [A.sometimes.diamond] ⊢[fc] A.diamond := by
  lstart hd
  lintro hbox
  lapply hd
  lmodal_intro necessity using [] keeping [hbox] as hb
  lintro hnot
  lapply hnot
  ltemporal_intro always using [] keeping [hb] as hk
  lmodal_use hk

-- P5, `⊢ ◇▽φ → △◇φ`. P4's shape is consumed as a sub-step inside the mode, not as a cited
-- lemma: `lhave` re-derives `◇φ` by the same eight lines, the `(◇, □)` row lifts it to `□◇φ`,
-- and the `(□, △)` row carries that into the `△` scope.
example : [A.sometimes.diamond] ⊢[fc] A.diamond.always := by
  lstart hd
  lhave hdia : A.diamond
  · lintro hbox
    lapply hd
    lmodal_intro necessity using [] keeping [hbox] as hb
    lintro hnot
    lapply hnot
    ltemporal_intro always using [] keeping [hb] as hk
    lmodal_use hk
  lhave hbox : A.diamond.box
  · lmodal_intro necessity using [] keeping [hdia] as hk
    lexact hk
  ltemporal_intro always using [] keeping [hbox] as hk
  lmodal_use hk

-- P6, `⊢ ▽□φ → □△φ`. The remaining principle, and the one whose route was reasoned rather than
-- compiled before implementation. The script proves the contraposed chain `¬□△φ → ¬▽□φ` inside
-- the mode and then turns it round with `Propositional.impOfNegImpNeg` — the double
-- contraposition, named from `Propositional` because `Perpetuity/` carries a same-shaped
-- `doubleContrapose` this script may not cite.
--
-- Inside the chain: the `□` scope whose body turns `¬▽¬φ` into `△φ` by `alwaysMp` against
-- `alwaysNecessitation (doubleNegation φ)` yields `◇▽¬φ` from the assumption; P5's own script is
-- then re-run at `¬φ` as a sub-step (not cited) to reach `△◇¬φ`; and `alwaysMp` against
-- `alwaysNecessitation` of `⊢ ◇¬φ → ¬□φ` — modal K over `notNotIntro`, contraposed, assembled
-- inline from `Axiom.modal_k_dist` and `DerivationTree.necessitation` rather than as a new named
-- rule — pushes that to `△¬□φ`, contradicting `▽□φ`.
--
-- No new pure rule was added: the two bridging schemata are inline terms, not declarations. No
-- `lrewrite` and no `lsimp`.
example : [A.box.sometimes] ⊢[fc] A.always.box := by
  lstart h
  lhave hchain : (A.always.box).neg.imp (A.box.sometimes).neg
  · lintro hn
    lintro hs
    lapply hs
    lhave hd : A.neg.sometimes.diamond
    · lintro hb
      lapply hn
      lmodal_intro necessity using [hb] as hb
      lexact (FormalSystem.Theorems.ProofMode.alwaysMp
        (FormalSystem.Theorems.Combinators.thmIn
          (FormalSystem.Theorems.alwaysNecessitation _
            (FormalSystem.Theorems.Propositional.doubleNegation A)))
        (FormalSystem.Theorems.Combinators.ctxMp
          (FormalSystem.Theorems.Combinators.thmIn
            (FormalSystem.Theorems.Propositional.doubleNegation A.neg.neg.always)) hb))
    lhave hp5 : A.neg.diamond.always
    · lhave hdia : A.neg.diamond
      · lintro hbox
        lapply hd
        lmodal_intro necessity using [] keeping [hbox] as hb
        lintro hnot
        lapply hnot
        ltemporal_intro always using [] keeping [hb] as hk
        lmodal_use hk
      lhave hbx : A.neg.diamond.box
      · lmodal_intro necessity using [] keeping [hdia] as hk
        lexact hk
      ltemporal_intro always using [] keeping [hbx] as hk
      lmodal_use hk
    lexact (FormalSystem.Theorems.ProofMode.alwaysMp
      (FormalSystem.Theorems.Combinators.thmIn
        (FormalSystem.Theorems.alwaysNecessitation _
          (FormalSystem.Theorems.Propositional.contraposition
            (FormalSystem.Theorems.Combinators.mp
              (DerivationTree.necessitation _
                (FormalSystem.Theorems.Combinators.notNotIntro A))
              (DerivationTree.axiom [] _ (Axiom.modal_k_dist A A.neg.neg)
                (FrameClass.base_le fc)))))) hp5)
  lhave hrev : (A.box.sometimes).imp (A.always.box)
  · lexact (FormalSystem.Theorems.Propositional.impOfNegImpNeg _ _ _ hchain)
  lapply hrev
  lexact h

end BimodalTest.Automation.ProofMode.ModalTemporalBooleanTest
