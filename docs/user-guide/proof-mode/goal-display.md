# Reading the goal compactly

## What `lstate` does

`lstate` prints a compact view of the current native derivation goal: one row per judgment-typed
local hypothesis, then the goal's own conclusion and object context. It changes no goal and
assigns nothing — it only logs the view, so it can be inserted anywhere in a script and removed
again without consequence.

| Command | Effect |
| --- | --- |
| `lstate` | Print one row per judgment-typed local, eliding a context defeq to the goal's and marking a differing one `(+N)` |
| `lstate full` | The same view, with every differing source context printed verbatim instead of its count |

A named proof-mode hypothesis is an ordinary Lean local whose type carries its own source object
context, so Lean's own goal display prints that context once per hypothesis. In a deep script
that is most of the display: at the deepest goal state of the `ModalTemporalBoolean` perpetuity
scripts, eight judgment-typed locals and the goal take 412 characters across 9 lines, with a
widest line of 91 columns. The same state under `lstate` is 195 characters across 9 lines, widest
line 28.

## The elision rule

A hypothesis's object context is elided **exactly when it is defeq to the goal's**. Nothing else
is elided, and a differing context is never silently dropped.

```lean
h1 : A.box
⊢ △A.box    (Γ = [A.box])
```

`h1` sits at the goal's own context, so its context is elided and the row is just its name and
conclusion. The goal row closes the view, and its `(Γ = …)` is the context every elided row is
read against.

## What `(+N)` means

When a hypothesis's context differs from the goal's, the row is marked with a count:

```lean
hA   : A.box  (+1)
hphi : A
⊢ A    (Γ = [A])
```

`N` is the number of **distinct** formulas in the hypothesis's source context with no match in the
goal's — exactly the set that would have to be weakened in for the hypothesis to be usable here.
That is the same set the mode's context-inclusion construction has to supply, so `N` is the reason
`lexact` or `lapply` rejects that hypothesis inside the current scope, not a decoration. `hA` above
was consumed by `lmodal_intro`, which then opened a new scope; its one outer assumption is the one
formula standing between it and the goal's context.

The count is over distinct formulas because the inclusion the mode proves is a list *subset*,
which is insensitive to repetition. A source context that repeats a formula therefore contributes
it once: the three-entry context `[▽□φ, ¬□△φ, ▽□φ]` against a goal at `[φ]` renders `(+2)`, not
`(+3)`.

## Getting the context back

`lstate full` replaces every count with the context it counted, so nothing the compact arm elides
is out of reach:

```lean
hA   : A.box  (source [A.box])
hphi : A
⊢ A    (Γ = [A])
```

## A context that cannot be enumerated prints verbatim

An abstract `Γ`, or a concrete head over an abstract tail, cannot be enumerated, so the obstructing
formulas are not known to be absent — only not known to be present. There is no honest count to
print, and a `(+0)` would assert that nothing blocks a hypothesis that is in fact unusable. Such a
row falls through to the `full` rendering under **both** arms:

```lean
h  : A  (source A :: Γ)
hg : A
⊢ A    (Γ = Γ)
```

## What the view shows and what it skips

A row exists for every local whose type is a native judgment in the goal's own language and at a
frame class defeq to the goal's — that is, for exactly the hypotheses the mode's contextual rules
could consume. Locals of any other type, and implementation-detail locals, are skipped. TM and TM⁺
goals render the same way; a TM⁺ goal's rows are its `PlusDerivationTree` locals.

Row names are padded to the widest name in the view, so the rows read as a table.

## Where to look

- Renderer and tactic: `FormalSystem/Automation/ProofMode/Display.lean`
- Acceptance fixtures: `Tests/BimodalTest/Automation/ProofMode/DisplayTest.lean`
- What a scope captures, and why a source context stays in a hypothesis's type:
  [the scope-selection section](../derivation-proof-mode.md#selecting-what-a-scope-captures)
