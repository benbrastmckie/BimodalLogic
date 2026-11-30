/-
Copyright (c) 2026 Benjamin Brast-McKie. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Benjamin Brast-McKie
-/

import FormalSystem.Automation.ProofMode

/-!
# Compact goal-view acceptance tests

`lstate` prints one row per judgment-typed local and then the goal row. The fixtures below pin
every rendering case the view has: an object context elided because it is defeq to the goal's, a
differing context marked `(+N)`, the same state under `lstate full`, a context the elaborator
cannot enumerate, a source context repeating a formula, and a TM⁺ goal.

## Why `(+N)` counts distinct formulas

`N` is the number of distinct formulas in the hypothesis's source context with no defeq match in
the goal's, because `Meta.lean`'s `inclusionProof` proves `List.Subset`, which is insensitive to
repetition. The duplicate-carrying fixture is what makes that a pinned fact rather than an
intention: its three-entry source context repeats one formula, so it renders `(+2)` and not
`(+3)`.

## Why an unenumerable context prints its context rather than a count

On an abstract `Γ`, or a concrete head over an abstract tail, `contextEntries` cannot enumerate
the context, so the obstructing formulas are not known to be absent — only not known to be
present. A `(+0)` there would assert that nothing blocks a hypothesis which is in fact unusable,
so the row falls through to printing the source context verbatim under both arms. The abstract
fixture below pins that, and is the reason the renderer does not catch `contextEntries`'s throw
and substitute an empty context.

## Why some fixtures carry a `have :=` line

A hypothesis whose source context differs from the goal's is by construction one the mode's
contextual rules cannot consume, so the fixture's own proof cannot reference it and
`linter.unusedVariables` would fire (measured). `have := h` keeps the binder referenced without a
linter suppression; it runs after `lstate`, so it never appears in the pinned rendering. The
duplicate-carrying fixture also asserts the rejection itself with `fail_if_success lexact`, which
is exactly the failure the `(+N)` marker explains.
-/

open FormalSystem.Syntax FormalSystem.ProofSystem

namespace BimodalTest.Automation.ProofMode.DisplayTest

variable {fc : FrameClass}

/-! ## A context defeq to the goal's is elided -/

/--
info: h1 : A.box
⊢ △A.box    (Γ = [A.box])
-/
#guard_msgs in
example (A : Formula) : [A.box] ⊢[fc] A.box.always := by
  lstart
  lstate
  ltemporal_intro always using [] keeping [h1] as hk
  lexact hk

/-! ## A differing context is marked, and `lstate full` prints it -/

-- `lmodal_intro` consumes `hA` and then opens a new scope, so `hA`'s source context is strictly
-- larger than the goal's: the one formula of it that would have to be weakened in is the
-- marker's N.

/--
info: hA   : A.box  (+1)
hphi : A
⊢ A    (Γ = [A])
-/
#guard_msgs in
example (A : Formula) : ⊢[fc] A.box.imp A.box := by
  lintro hA
  lmodal_intro necessity using [hA] as hphi
  lstate
  lexact hphi

/--
info: hA   : A.box  (source [A.box])
hphi : A
⊢ A    (Γ = [A])
-/
#guard_msgs in
example (A : Formula) : ⊢[fc] A.box.imp A.box := by
  lintro hA
  lmodal_intro necessity using [hA] as hphi
  lstate full
  lexact hphi

/-! ## A context that cannot be enumerated prints verbatim, never `(+0)` -/

/--
info: h  : A  (source A :: Γ)
hg : A
⊢ A    (Γ = Γ)
-/
#guard_msgs in
example {Γ : Context} (A : Formula)
    (h : (A :: Γ) ⊢[fc] A) (hg : Γ ⊢[fc] A) : Γ ⊢[fc] A := by
  lstate
  have := h
  lexact hg

/-! ## A repeated formula is counted once -/

-- The source context is the `hs` shape from the real gate-one scripts, `[▽□φ, ¬□△φ, ▽□φ]`: three
-- entries, two distinct formulas absent from the goal's context, hence `(+2)`.

/--
info: hs : φ  (+2)
hp : φ
⊢ φ    (Γ = [φ])
-/
#guard_msgs in
example (φ : Formula)
    (hs : [φ.box.sometimes, φ.always.box.neg, φ.box.sometimes] ⊢[fc] φ) :
    ⊢[fc] φ.imp φ := by
  lintro hp
  lstate
  fail_if_success lexact hs
  have := hs
  lexact hp

/-! ## A TM⁺ goal renders the same way -/

/--
info: hsame    : P.stab
hforeign : P.stab  (+1)
⊢ P.stab    (Γ = [P.stab])
-/
#guard_msgs in
example (P : FormalSystem.PlusLanguage.PlusFormula)
    (hsame : FormalSystem.PlusLanguage.PlusDerivationTree fc [P.stab] P.stab)
    (hforeign : FormalSystem.PlusLanguage.PlusDerivationTree fc [P.stab, P.allFuture] P.stab) :
    FormalSystem.PlusLanguage.PlusDerivationTree fc [P.stab] P.stab := by
  lstate
  have := hforeign
  lexact hsame

end BimodalTest.Automation.ProofMode.DisplayTest
