# Real-time continuity, gap and separation

| Command | Goal | Rule, body and obligations |
| --- | --- | --- |
| `lcontinuity` | `G φ` | CO: the triangle step `△(H φ → F H φ)` and the past-universal claim `H φ` |
| `luntil gap` | `U(φ, ¬φ ∨ K⁺¬φ)` | PU: the unbounded segment `U(φ, ⊤)` and the future gap `F ¬φ` |
| `lsince gap` | `S(φ, ¬φ ∨ K⁻¬φ)` | The past mirror of PU: `S(φ, ⊤)` and `P ¬φ` |
| `lseparate` | `K⁺(K⁺φ ∧ K⁻φ)` | SEP: the current claim `K⁺φ` and the no-last-point premise `¬K⁺(φ ∧ U(¬φ, φ))` |

All four commands are goal-directed. Each reads `φ` off its own conclusion — for `lseparate`,
through the `K⁺`, `∧`, `K⁺` layering — so no formula argument is supplied, and a conclusion of the
wrong shape is refused rather than guessed at.

All four require `FrameClass.RTime ≤ fc`, and the gate follows the same policy as the dense and
adjacent temporal steps: an exact local certificate in scope is reused, a concrete
`FrameClass.RTime` goal is decided, and an abstract frame class with no certificate in scope
leaves `FrameClass.RTime ≤ fc` as an ordinary Lean goal, ahead of the rule's premises. Both
`FrameClass.ZTime` and `FrameClass.Dense` are incompatible concrete tags and are refused, the
refusal being atomic.

All four are available in TM and in TM⁺ under the same syntax, and there are four rules rather
than eight: each is proved once over the real-time interface, and the goal's own instance supplies
the bundle it is applied at. A calculus with no real-time data supplies no instance, so the
command refuses through instance absence rather than through a language test.

## Source and two naming warnings

PU and SEP are Reynolds 1992, printed p.168, axioms of the system US/R. CO is derived over that
basis rather than postulated.

- `Axiom.prior_U_gap` is **not** `Axiom.prior_UZ`. The latter is the integer well-ordering Prior
  axiom `F φ → U(φ, ¬φ)` at `FrameClass.ZTime`: a different statement at a different frame class,
  with a confusingly similar name.
- `Formula.kPlus` is **not** `kplusFormula`.

[Derivation proof mode](../derivation-proof-mode.md)
