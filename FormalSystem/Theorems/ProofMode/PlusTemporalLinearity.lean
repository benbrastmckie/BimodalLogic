/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Theorems.ProofMode.Instances.Plus
import FormalSystem.Theorems.ProofMode.TemporalLinearity

/-!
# Native TM⁺ linearity case analysis

The four TM⁺ mirrors of `TemporalLinearity.lean`'s rules. Each one assembles its three-way
disjunction from the corresponding TM⁺ primitive rather than transferring the TM rule: `U`, `S`,
`F` and `P` linearity are all primitive here (`PlusAxiom.linear_until`,
`PlusAxiom.linear_since`, `PlusAxiom.temp_linearity`, `PlusAxiom.temp_linearity_past`), so each
schema is applied directly and `PlusRules.orElim` discharges the cases.

**Every signature mirrors the TM module's premise order exactly** -- `h₁`, `h₂`, `hTogether`,
`hFirst`, `hSecond`, position for position, with the same arity. That is not cosmetic: the proof
mode's elaborators resolve a rule positionally, so a premise-order drift between the two modules
would surface as an obscure elaboration failure rather than as a readable mismatch here.

Nothing is proved below. The nested-elimination proof is `Temporal.linearCasesR` and
`Temporal.linearCasesL` in `Temporal.lean`, and each rule here is one application of whichever
one reads its own primitive's association, with its three case premises passed in that
primitive's disjunct order.

## Disjunct order of the cited TM⁺ primitives

| Cited constructor | Disjunct order | Association |
| --- | --- | --- |
| `PlusAxiom.temp_linearity` | **TL's order**: second earlier, together, first earlier | right |
| `PlusAxiom.temp_linearity_past` | CN's order: together, first earlier, second earlier | right |
| `PlusAxiom.linear_until` | CN's order, verbatim | right |
| `PlusAxiom.linear_since` | CN's order | **left**: `(A ∨ B) ∨ C` |

`PlusAxiom.temp_linearity` is BX11, the paper's TL verbatim, and is the one place in either
module where TL's order is consumed. It needs no rotation lemma: an elimination rule's premise
list order is free, so `futureLinearityCases` names its premises in CN's order while its body
matches TL's first disjunct to `hSecond`, the second to `hTogether` and the third to `hFirst`.
A future restatement of BX11 in CN order would silently re-associate those three premises, which
is why that matching is stated here and asserted by the TM⁺ future acceptance test's goal order.
In the reduced form below that matching is visible as the ARGUMENT ORDER of the single
`linearCasesR` application: `hSecond`, `hTogether`, `hFirst`.

TL's order therefore never reaches a caller of these rules, in either system.
-/

namespace FormalSystem.PlusLanguage.ProofMode

open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.ProofSystem (FrameClass)
open FormalSystem.Theorems.ProofMode (Temporal)

variable {fc : FrameClass} {Γ : PlusContext}

/-- Three-way ordered case analysis from two future eventualities, in TM⁺.

`PlusAxiom.temp_linearity` is TL-ordered: its first disjunct is `F(FA ∧ B)` (the second witness
earlier), its second `F(A ∧ B)` (together) and its third `F(A ∧ FB)` (the first witness
earlier). It is right-associated, so `Temporal.linearCasesR` reads it, with the case premises
passed in the axiom's own order while the premise list stays in CN's. -/
def futureLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.someFuture)
    (h₂ : PlusDerivationTree fc Γ B.someFuture)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.and B.someFuture)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.someFuture (A.someFuture.and B)).imp C)) :
    PlusDerivationTree fc Γ C :=
  Temporal.linearCasesR Γ _ _ _ C
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.temp_linearity A B) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hSecond hTogether hFirst

/-- The past mirror, in TM⁺.

`PlusAxiom.temp_linearity_past` (BX11') is already CN-ordered and right-associated, so premise
order and disjunct order coincide. -/
def pastLinearityCases {A B C : PlusFormula} (h₁ : PlusDerivationTree fc Γ A.somePast)
    (h₂ : PlusDerivationTree fc Γ B.somePast)
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B)).imp C))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.and B.somePast)).imp C))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.somePast (A.somePast.and B)).imp C)) :
    PlusDerivationTree fc Γ C :=
  Temporal.linearCasesR Γ _ _ _ C
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.temp_linearity_past A B) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Until facts, in TM⁺.

`PlusAxiom.linear_until` (BX7) is the paper's CN right-associated. -/
def untilLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.untl A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.untl C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.untl (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E :=
  Temporal.linearCasesR Γ _ _ _ E
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.linear_until A B C D) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

/-- Three-way ordered case analysis from two Since facts, in TM⁺.

`PlusAxiom.linear_since` (BX7') is LEFT-associated, `(A ∨ B) ∨ C`, so `Temporal.linearCasesL`
is the elimination that reads it -- exactly as in the TM module. -/
def sinceLinearityCases {A B C D E : PlusFormula}
    (h₁ : PlusDerivationTree fc Γ (PlusFormula.snce A B))
    (h₂ : PlusDerivationTree fc Γ (PlusFormula.snce C D))
    (hTogether : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and D)).imp E))
    (hFirst : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (B.and C)).imp E))
    (hSecond : PlusDerivationTree fc Γ ((PlusFormula.snce (A.and C) (A.and D)).imp E)) :
    PlusDerivationTree fc Γ E :=
  Temporal.linearCasesL Γ _ _ _ E
    (ctxMp (thmIn (.axiom [] _ (PlusAxiom.linear_since A B C D) (FrameClass.base_le fc)))
      (andIntro h₁ h₂))
    hTogether hFirst hSecond

end FormalSystem.PlusLanguage.ProofMode
