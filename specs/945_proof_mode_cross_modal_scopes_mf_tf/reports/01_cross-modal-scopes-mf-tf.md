# Research Report: Task #945

**Task**: 945 - Proof mode: cross-modal scopes from MF and TF
**Started**: 2026-11-28T09:00:00Z
**Completed**: 2026-11-28T09:55:00Z
**Effort**: Medium — one carrying-table row pair, two new rule modules' worth of content, one
test file, one guide page; no new elaborator and no new tactic syntax.
**Dependencies**: `proof_mode_s5_aware_box_scopes` (task 944) — **satisfied**: status
`completed`, and the `CarryRule` table it was to establish is present in
`FormalSystem/Automation/ProofMode/Carrying.lean` in exactly the asked-for shape (a structure
keyed by `(source, target)` with a `framed : Bool` flag and an `Option Name × Name` TM/TM⁺ rule
pair). The pending-shape caveat in the task description is discharged.
**Sources/Inputs**:
- Codebase: `FormalSystem/Automation/ProofMode/{Carrying,Modal,Temporal,Meta,Rewriting}.lean`,
  `FormalSystem/Theorems/ProofMode/{Modal,ModalTemporalBoolean,PlusModal,PlusRules,PlusTemporal,Temporal,README}.lean/.md`,
  `FormalSystem/Theorems/{Combinators,Interaction}.lean`,
  `Tests/BimodalTest/Automation/ProofMode/{CarryingTest,ModalTest,AxiomAuditTest,ModalTemporalBooleanTest}.lean`,
  `docs/user-guide/proof-mode/{modal-temporal-boolean,temporal,modal}.md`,
  `scripts/{verify-all,readme-lint,typst-sync-check,check-module-invariants}.sh`
- Records: `records/proof-mode-architecture.md`, `records/proof-mode.md` (M1)
- lean-lsp MCP: `lean_run_code` (six compiled probes), `lean_local_search`-free grep sweeps
- No literature source referenced by this task; the Literature Extraction Protocol does not apply.
**Artifacts**: - specs/945_proof_mode_cross_modal_scopes_mf_tf/reports/01_cross-modal-scopes-mf-tf.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The whole capability is two table rows plus four rule declarations per language.** The
  `keeping` machinery added by `proof_mode_s5_aware_box_scopes` already routes every scope
  entry through `carriedFacts`, which looks a rule up in `carryRules` by `(source, target)`.
  Adding `(box, allFuture)` and `(box, allPast)` rows — rule names pointing at TF and its time
  reflection — makes `ltemporal_intro future|past ... keeping [h]` accept a `□` fact and deliver
  `□A` in the body. No elaborator change, no new tactic syntax, and no new `throwError` path.
- **Every DONE-WHEN shape was compiled green during research**, in both languages: TF-shaped
  (`□A ⊢ G□A`), its mirror (`□A ⊢ H□A`), MF-shaped (`□A ⊢ □GA`) and its mirror (`□A ⊢ □HA`),
  each derived inside the mode with `lmodal_intro`/`ltemporal_intro`/`lmodal_use` and no exit to
  raw constructors. Axiom profiles land inside `AxiomAuditTest.lean`'s permitted set, and the
  TM⁺ rows measure `[propext, Quot.sound]` — matching that file's deliberately pinned TM⁺
  asymmetry rather than widening it.
- **MF is not the carrying rule; TF is.** MF (`Axiom.modal_future`, `□φ → □Gφ`) has the wrong
  shape for a `CarryRule` row, which must prove `Γ ⊢ T (S P)` from `Γ ⊢ S P` — i.e. `Γ ⊢ G □P`
  from `Γ ⊢ □P`, which is TF. MF's role is as the source of TF
  (`Combinators.temporalFutureDerived` derives TF from MF + T + modal 4) and as the goal shape
  the DONE-WHEN criterion asks the mode to *reach*, via a `□` scope wrapping a `G` scope.
- **Two declared-scope problems the plan must resolve before it writes a phase.** (1) The one
  file the change centres on — `FormalSystem/Automation/ProofMode/Carrying.lean` — is absent
  from the declared `file_scope`, as are `CarryingTest.lean`, `FormalSystem.lean` and
  `typst/generated/status.typ`; meanwhile `file_scope` lists a new
  `FormalSystem/Automation/ProofMode/ModalTemporalBoolean.lean` that the architecture record
  does not call for. (2) Two `#guard_msgs`-pinned rejection messages in `CarryingTest.lean`
  mechanically enumerate the table's sources per target and therefore **must** change, which
  sits against "the existing acceptance tests must keep passing unchanged" — the same collision
  `proof_mode_s5_aware_box_scopes` already resolved by updating its one pin.
- **Recommended approach**: rows in `Carrying.lean`; TM rules in
  `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` (made TM-only and Perpetuity-free);
  TM⁺ rules in a new `PlusModalTemporalBoolean.lean` carrying the relocated TM⁺ closed schemata,
  re-derived from MF + modal T so the Perpetuity import leaves the rule layer entirely. Zero
  `sorry`, zero new axioms; no deferral anywhere in this plan.

## Context & Scope

The task asks that `□` hypotheses be allowed to cross into temporal scopes: `ltemporal_intro
future|past` should accept a `□A` hypothesis and deliver `□A` (not `A`) in the body, justified by
MF and the derived TF, with past mirrors and TM⁺ versions derived inside
`FormalSystem/Theorems/ProofMode/` rather than imported from `FormalSystem/Theorems/Perpetuity/`.

Constraints taken as binding:

- The dispatch's architecture override: **no `ModalTemporal` module or class**. Rules joining
  Modal and Temporal — including scope rules whose statements name no connective — are filed in
  `ModalTemporalBoolean` (`PlusModalTemporalBoolean` for TM⁺), in its scope-rule section, ahead
  of the formulas.
- `records/proof-mode-architecture.md`, "Where the work sits": the carrying table is **one**
  table, `carryRules` in `FormalSystem/Automation/ProofMode/Carrying.lean`, "keyed by source and
  target operator and shared with the two scope records above" — this task being the second of
  the two. "A row only names its rule, which is filed by the families its statement names."
- The file-layout record set by `proof_mode_split_shared_test_and_guide_files`: one acceptance
  test file per tactic family under `Tests/BimodalTest/Automation/ProofMode/`, one guide page per
  family under `docs/user-guide/proof-mode/`. This task's family files are
  `ModalTemporalBooleanTest.lean` and `modal-temporal-boolean.md`.
- Zero-debt: every tactic assembles native `DerivationTree`/`PlusDerivationTree` constructors
  and proved rules; nothing semantic stands in for a derivation; no `sorry`, no new axiom.
- Out of scope: `always`/`sometimes` targets. The architecture table assigns "`□`-facts crossing
  into `G`, `H` **and always** scopes" to `ModalTemporalBoolean`, but M1's third record,
  `proof_mode_always_sometimes_scopes`, owns the always/sometimes half. This task adds `G` and
  `H` targets only.

## Findings

### Codebase Patterns

**1. The carrying table and its contract.** `FormalSystem/Automation/ProofMode/Carrying.lean`
defines

```lean
structure CarryRule where
  source : Name
  target : Name
  rule   : Option Name × Name   -- (TM, TM⁺); `none` TM slot marks a TM⁺-only row
  framed : Bool                 -- takes the `FrameClass.ZTime ≤ fc` certificate first
```

and the module docstring fixes the contract: "A row with source `S` and target `T` names a rule
proving `Γ ⊢ T (S P)` from `Γ ⊢ S P`, in each language. The scope rule for `T` then removes `T`,
so the body holds `S P` again." The eight existing rows are `(G,G)`, `(G,X)`, `(H,H)`, `(H,Y)`,
`(□,□)`, `(◇,□)`, `(⊡,⊡)`, `(⟐,⊡)`.

Consequence for this task: the row for a `□` fact entering a `G` scope must prove `Γ ⊢ G(□P)`
from `Γ ⊢ □P` — **TF**, not MF. MF (`□φ → □Gφ`) proves a `□`-headed conclusion and does not fit
the row shape at all.

**2. The elaborators already do the work.** `carriedFacts` (Carrying.lean) elaborates each
`keeping` term, looks up `carryRule?` by the goal's target operator and the fact's head
operator, and applies the row's rule. It is called from exactly three places, all of which get
the new capability for free once the rows exist:

| Call site | File | Target passed |
|---|---|---|
| `introduceKeeping` (temporal) | `Automation/ProofMode/Temporal.lean:203` | `allFuture` / `allPast` |
| `eventualityCases` (`ltemporal_cases`, `ladvance`) | `Automation/ProofMode/Temporal.lean:145` | `allFuture` / `allPast` |
| `introduceKeeping` (modal), `possibilityCases` | `Automation/ProofMode/Modal.lean:156,222` | `box` / `stab` |

So the two new rows also let a `□` fact be kept across `ltemporal_cases` and `ladvance` at an
eventuality witness — a bonus the DONE-WHEN criterion does not ask for but which costs nothing
and should be covered by a fixture.

`lstep future|past` passes target `next`/`prev`. No `(□, X)` or `(□, Y)` row is proposed, so
`□` into an adjacent-point scope stays rejected and `CarryingTest.lean:115` is untouched.

**3. TF, its mirror, and why the mirror must be re-derived here.**
`FormalSystem.Theorems.Combinators.temporalFutureDerived : ⊢[fc] □φ → G□φ` is TF, derived in
`FormalSystem/Theorems/Combinators.lean:912` from MF at `□φ`, modal T at `G□φ`, and modal 4.
Combinators imports only `ProofSystem.Derivation`, `ProofSystem.DerivedAxioms` and
`Syntax.Formula` — no Perpetuity edge, so it is freely usable.

The past mirror already exists as `FormalSystem.Theorems.Interaction.temporalPastDerived :
⊢[fc] □φ → H□φ`, but `FormalSystem/Theorems/Interaction.lean` imports
`FormalSystem.Theorems.Perpetuity`. Citing it would import Perpetuity transitively, which this
task forbids. The task's own instruction — derive the mirrors in
`FormalSystem/Theorems/ProofMode/` by `time_reflection` — is both necessary and cheap: the
three-line `time_reflection` + `simp only [reflectTime, reflect_time_all_future,
reflect_time_involution]` shape is exactly `temporalPastDerived`'s and compiles unchanged.

**4. `ModalTemporalBoolean.lean` is currently TM⁺-only and currently imports Perpetuity.**
`FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` (54 lines) sits entirely in the
`FormalSystem.PlusLanguage.ProofMode` namespace and holds six closed TM⁺ schemata —
`boxToFuture`, `boxToPast`, `boxIteration`, `futureIteration`, `pastIteration`,
`boxToStability` — of which the first two are `.ofTMSubst` transfers of
`FormalSystem.Theorems.Perpetuity.boxToFuture`/`boxToPast`. Its consumers:

- `FormalSystem/Automation/ProofMode/Rewriting.lean:212-230` — the finite scope-conversion
  table, whose **TM** slot names `FormalSystem.Theorems.Perpetuity.boxToFuture` directly.
- `FormalSystem/Theorems/ProofMode/PlusTemporal.lean:166,171` — `futureKeep`/`pastKeep` consume
  `futureIteration`/`pastIteration`.
- `FormalSystem.lean:796` — the library root import.

So the TM file this task's new TM rules belong in presently carries a Perpetuity import, and the
Automation layer carries a direct Perpetuity reference in a file outside `file_scope`. Both are
pre-existing, not introduced here; the first is removable within scope, the second is not.

**5. The `□φ → Gφ` / `□φ → Hφ` schemata do not need Perpetuity at all.** Both are two steps
from MF: `impTrans (modal_future A) (modal_t (G A))`. Measured below.

**6. Gates that respond to this change.** `scripts/verify-all.sh` runs twelve checks; the ones a
new module and new declarations touch:

| Gate | What it will want |
|---|---|
| `lake exe mk_all --lib FormalSystem --check` | the new `PlusModalTemporalBoolean` module listed in `FormalSystem.lean` |
| `readme-lint.sh` | a row for the new file in `FormalSystem/Theorems/ProofMode/README.md`, corrected line counts, and a refreshed `Last verified` date (check 4 is gated against `scripts/readme-date-baseline.txt`; refreshing a stamp permanently un-grandfathers that README) |
| `check-copyright-headers.sh --strict`, `check-header-attribution.sh --strict` | header block and `Authors:` line on the new file |
| `typst-sync-check.sh` check 2 | regenerated `typst/generated/status.typ` — `formalsystem-file-count` (currently 809), `formalsystem-line-count`, `tests-line-count` all move |
| `check-module-invariants.sh` C16 (docBlame, gated) | a docstring on every new declaration |
| `check-proof-mode-error-coverage.sh` | nothing, **provided** no new `throwError` path is added. The recommended design adds none. |
| `AxiomAuditTest.lean` `#guard_msgs` rows | unchanged rows stay green; a new representative row is optional, not required |

`typst/generated/automation-module-map.typ` is derived from `FormalSystem/Automation/Tactics/`
and `ProofSearch/` only (`scripts/typst-module-map.sh:61`), so it is unaffected.

**7. The two pinned rejection messages that must change.** `carriedFacts`' rejection text
enumerates the sources accepted at the requested target:

```
`keeping` carries only {", ".intercalate sources}-scoped facts into the {target} scope;
{formula} needs its own preservation rule
```

with `operatorSymbol` mapping `allFuture ↦ "G"`, `allPast ↦ "H"`, `box ↦ "□"`
(`Automation/ProofMode/Meta.lean:79-88`). The pins affected:

| Fixture | Current pinned text | After the rows land |
|---|---|---|
| `CarryingTest.lean:107` | `carries only G-scoped facts into the G scope` | `carries only G, □-scoped facts into the G scope` |
| `CarryingTest.lean:123` | `carries only H-scoped facts into the H scope` | `carries only H, □-scoped facts into the H scope` |
| `CarryingTest.lean:115` | `carries only G-scoped facts into the X scope` | unchanged (target `X` gains no row) |

There is direct precedent: `proof_mode_s5_aware_box_scopes` added the `(◇,□)` row and updated
`ModalTest.lean:129` from a one-symbol to a two-symbol list (`□, ◇-scoped`). The "existing
acceptance tests must keep passing unchanged" requirement is therefore to be read as covering
the *positive* fixtures; a pin whose text is a mechanical read-out of the table is updated with
the table.

### External Resources

No Mathlib declaration is needed: every rule is built from this tree's own calculus. For the
record, the search tools were not consulted beyond local greps, because every premise required
(`Axiom.modal_future`, `Axiom.modal_t`, `DerivationTree.time_reflection`,
`PlusAxiom.modal_future`, `PlusDerivationTree.time_reflection`,
`Formula.reflect_time_all_future`, `Formula.reflect_time_involution`,
`PlusDerivationTree.ofTMSubst`, `ctxMp`, `thmIn`, `impTrans`) is in-tree and was verified by
compilation rather than by name lookup. Evidence tier for this report is therefore **compiled**,
not index-backed; no claim below rests on an empty `lean_local_search` result.

### Recommendations

**R1. Add exactly two rows to `carryRules`, unframed, naming TF and its time reflection.**

```lean
  { source := `box, target := `allFuture, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxFutureKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxFutureKeep) },
  { source := `box, target := `allPast, framed := false
    rule := (some ``FormalSystem.Theorems.ProofMode.boxPastKeep,
      ``FormalSystem.PlusLanguage.ProofMode.boxPastKeep) },
```

plus the two matching rows in the module docstring's table (`| □ | G | boxFutureKeep, TF | every
class |`, `| □ | H | boxPastKeep, the time reflection of TF | every class |`). Both rows are
unframed: TF holds at `FrameClass.Base`, so no integer-time certificate is involved.
[VERIFIED: PASS — the carried-proof terms the rows produce, and all four DONE-WHEN mode scripts
consuming them, compiled via `lean_run_code`; axiom profiles `[propext, Classical.choice,
Quot.sound]` (TM) and `[propext, Quot.sound]` (TM⁺), both inside `AxiomAuditTest.lean`'s stated
permitted set. The scripts were driven through `ltemporal_intro … using [boxFutureKeep h]`,
which supplies the identical proof term `carriedFacts` builds and feeds it to the identical
`introduceScopeFromProofs` path; the table lookup itself is pure data and was not separately
compiled, since the rows must land in the real `carryRules` first.]

**R2. Put the TM rules in `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean`, scope
rules ahead of formulas, and drop its Perpetuity import.** Measured bodies:

```lean
namespace FormalSystem.Theorems.ProofMode   -- TM

/-! ### Carrying a `□` fact into a temporal scope -/

def boxFutureKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allFuture := ctxMp (thmIn (temporalFuture A)) h

def boxPastKeep {Γ : Context} {A : Formula} (h : Γ ⊢[fc] A.box) :
    Γ ⊢[fc] A.box.allPast := ctxMp (thmIn (temporalPast A)) h

/-! ### MF, TF and their mirrors as formulas -/

def modalFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture.box :=
  .axiom [] _ (Axiom.modal_future A) (FrameClass.base_le fc)

def temporalFuture (A : Formula) : ⊢[fc] A.box.imp A.box.allFuture :=
  FormalSystem.Theorems.Combinators.temporalFutureDerived A

def modalPast (A : Formula) : ⊢[fc] A.box.imp A.allPast.box := by
  have mf := modalFuture (fc := fc) A.reflectTime
  have td := DerivationTree.time_reflection _ mf
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td

def temporalPast (A : Formula) : ⊢[fc] A.box.imp A.box.allPast := by
  have tf := FormalSystem.Theorems.Combinators.temporalFutureDerived (fc := fc) A.reflectTime
  have td := DerivationTree.time_reflection _ tf
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td
```

Declaration order in the file must put the formulas before the scope rules that consume them,
while the *reading* order the architecture asks for (scope rules as "a section of their own ahead
of the formulas") is satisfied by a `/-! ### … -/` section header pair and a module docstring
that leads with the scope rules — the same device `Theorems/ProofMode/Modal.lean` already uses
for its "Persistence through scope entry" section.
[VERIFIED: PASS — all six declarations compiled via `lean_run_code` over imports
`FormalSystem.Theorems.ProofMode.Boolean` + `FormalSystem.Theorems.Combinators`, zero errors;
`#print axioms` reports `[propext]` for `boxFutureKeep`, `boxPastKeep` and `modalPast`.]

**R3. Create `FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean` with the TM⁺
mirrors, and relocate the six existing TM⁺ schemata into it.** Imports
`FormalSystem.Theorems.ProofMode.PlusRules` and `FormalSystem.Theorems.ProofMode.ModalTemporalBoolean`
suffice; `PlusTemporal.lean`'s import of `ModalTemporalBoolean` becomes an import of
`PlusModalTemporalBoolean`. `PlusRules.lean` imports neither `PlusTemporal` nor any
`ModalTemporalBoolean`, so the relocation adds no cycle. Measured bodies for the new mirrors:

```lean
namespace FormalSystem.PlusLanguage.ProofMode

def modalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.allFuture.box) :=
  .axiom [] _ (PlusAxiom.modal_future P) (FrameClass.base_le fc)

def temporalFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allFuture) :=
  .ofTMSubst (fun _ => P)
    (FormalSystem.Theorems.ProofMode.temporalFuture (atom 0))

def temporalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.box.allPast) := by
  have tf := temporalFuture (fc := fc) P.reflectTime
  have td := PlusDerivationTree.time_reflection _ tf
  simp only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_involution] at td
  exact td

def modalPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.allPast.box) := by
  have mf := modalFuture (fc := fc) P.reflectTime
  have td := PlusDerivationTree.time_reflection _ mf
  simp only [PlusFormula.reflectTime, PlusFormula.reflect_time_all_future,
    PlusFormula.reflect_time_involution] at td
  exact td

def boxFutureKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allFuture := ctxMp (thmIn (temporalFuture P)) h

def boxPastKeep {P : PlusFormula} (h : PlusDerivationTree fc Γ P.box) :
    PlusDerivationTree fc Γ P.box.allPast := ctxMp (thmIn (temporalPast P)) h
```

[VERIFIED: PASS — the whole proposed module compiled as one `lean_run_code` unit over those two
imports, zero errors; `#print axioms` reports `[propext, Quot.sound]` for `boxFutureKeep` and
`boxPastKeep` and `[propext]` for `modalPast`. The `[propext, Quot.sound]` profile is exactly the
TM⁺ figure `AxiomAuditTest.lean`'s module docstring pins as the deliberate TM⁺/TM asymmetry, so
no pinned row widens. Not separately run: `mk_all --check` and `readme-lint.sh`, which need the
file actually on disk.]

**R4. Re-derive the relocated `boxToFuture`/`boxToPast` from MF + modal T instead of
transferring `FormalSystem.Theorems.Perpetuity.boxToFuture`/`boxToPast`.** This is what clears
the Perpetuity edge out of the ProofMode rule layer rather than merely moving it:

```lean
-- TM, in ModalTemporalBoolean.lean
def boxToFuture (A : Formula) : ⊢[fc] A.box.imp A.allFuture :=
  impTrans (modalFuture A)
    (.axiom [] _ (Axiom.modal_t A.allFuture) (FrameClass.base_le fc))

def boxToPast (A : Formula) : ⊢[fc] A.box.imp A.allPast := by
  have h := boxToFuture (fc := fc) A.reflectTime
  have td := DerivationTree.time_reflection _ h
  simp only [Formula.reflectTime, Formula.reflect_time_all_future,
    Formula.reflect_time_involution] at td
  exact td

-- TM⁺, in PlusModalTemporalBoolean.lean
def boxToFuture (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.allFuture) :=
  .ofTMSubst (fun _ => P) (FormalSystem.Theorems.ProofMode.boxToFuture (atom 0))

def boxToPast (P : PlusFormula) : PlusDerivationTree fc [] (P.box.imp P.allPast) :=
  .ofTMSubst (fun _ => P) (FormalSystem.Theorems.ProofMode.boxToPast (atom 0))
```

[VERIFIED: PASS — compiled via `lean_run_code`; the TM pair reports `[propext]`, the TM⁺ pair
reports `[propext, Quot.sound]`, which is **bit-for-bit the profile the current
Perpetuity-transferred declarations report** (measured separately:
`#print axioms FormalSystem.PlusLanguage.ProofMode.boxToFuture` → `[propext, Quot.sound]`,
same for `boxToPast`). The replacement is therefore a drop-in with no foundational change, and
`Rewriting.lean`'s TM⁺ slot keeps working untouched.]

**R5. Do not create `FormalSystem/Automation/ProofMode/ModalTemporalBoolean.lean`.** The
declared `file_scope` names it, but `records/proof-mode-architecture.md`'s "Where the work sits"
table assigns the carrying mechanism to **one shared** table — "one carrying table, `carryRules`
in `FormalSystem/Automation/ProofMode/Carrying.lean`, keyed by source and target operator and
shared with the two scope records above" — and adds "a row only names its rule, which is filed
by the families its statement names". This task adds no tactic, no syntax and no elaborator, so
a tactic-side interaction module would be an empty file whose only content duplicates a row that
belongs in the shared table. The architecture's own sentence is the authority; `file_scope` is
descriptive and anticipated, not validated (see `state-management.md`, File Scope).
[No compiled gate applicable]

**R6. Extend the task's `file_scope` before implementation, and say so in the plan.** The
following paths must be writable for the change to land green, and are not currently declared:

| Path | Why required |
|---|---|
| `FormalSystem/Automation/ProofMode/Carrying.lean` | holds `carryRules`; the two rows and the docstring table rows go here (R1) |
| `Tests/BimodalTest/Automation/ProofMode/CarryingTest.lean` | two `#guard_msgs` pins mechanically enumerate the table and change (Finding 7) |
| `FormalSystem.lean` | new module import; `mk_all --lib FormalSystem --check` is a gated CI step |
| `typst/generated/status.typ` | `formalsystem-file-count` / line counts move; `typst-sync-check.sh` check 2 is gated. Regenerate with `scripts/typst-status-counts.sh`, never by hand |
| `FormalSystem/Theorems/ProofMode/PlusTemporal.lean` | its `ModalTemporalBoolean` import follows the relocated `futureIteration`/`pastIteration` (R3) |
| `scripts/readme-date-baseline.txt` | if the two ProofMode READMEs' `Last verified` stamps are refreshed, `readme-lint.sh` check 4 un-grandfathers them |
| `docs/user-guide/proof-mode/temporal.md` | line 42-44 states the carrying rule is chosen "G into G or X, and H into H or Y" — stale once `□` into G/H exists |

Both of the already-declared `ProofMode/README.md` files need their inventory rows and line
counts updated, which `file_scope` does cover.
[No compiled gate applicable]

**R7. Acceptance-test shape, in `ModalTemporalBooleanTest.lean` (the declared family file).**
Eight fixtures, all compiled in research as the scripts shown:

1. TM, TF-shaped: `[A.box] ⊢[fc] A.box.allFuture` —
   `lstart hA; ltemporal_intro future using [] keeping [hA] as hk; lexact hk`
2. TM, past mirror: `[A.box] ⊢[fc] A.box.allPast` — `ltemporal_intro past … keeping [hA]`
3. TM, MF-shaped: `[A.box] ⊢[fc] A.allFuture.box` —
   `lstart hA; lmodal_intro necessity using [] keeping [hA] as hb;
   ltemporal_intro future using [] keeping [hb] as hk; lmodal_use hk`
4. TM, MF past mirror: `[A.box] ⊢[fc] A.allPast.box`
5-6. TM⁺ copies of 1 and 3 over `PlusDerivationTree fc [P.box] …`
7. A nesting fixture: `[A.box] ⊢[fc] A.box.box.allFuture`, the `(□,□)` row composed with the new
   `(□,G)` row, which exercises that the two scope records' rows compose
8. **Negative**: a bare current fact still cannot cross —
   `example : [A] ⊢ A.allFuture := by lstart hA; ltemporal_intro future using [] keeping [hA] as hA`,
   pinned with the post-change text ``error: `keeping` carries only G, □-scoped facts into the G
   scope; A needs its own preservation rule``

Note the `using []` in fixtures 3-6: with `using` omitted, `scopedGuarantees` auto-selects every
context assumption whose head matches the scope operator, so `lmodal_intro necessity keeping
[hA]` on context `[A.box]` selects `hA` twice and fails with "expected 2 body hypothesis names in
the supplied guarantee order". This was hit and fixed during research and is a trap the plan
should name explicitly.
[VERIFIED: PASS — fixtures 1-7 compiled green with the proposed rule bodies supplied through
`using`; fixture 8's *current* text was re-measured green under `#guard_msgs` in
`lean_run_code`, confirming the baseline. Its replacement text is read off `operatorSymbol`'s
`` `box => "□" `` row and `carryRule?`'s target filter rather than compiled, because the row must
land before that message can be produced.]

**R8. Guide update: one new section in `docs/user-guide/proof-mode/modal-temporal-boolean.md`.**
The page currently covers only nested *rewriting* across modal and temporal scopes. Add a
"Carrying a necessity into a temporal scope" section with fixture 1 and fixture 3 as its two
examples, state that the rule is TF in the future direction and its time reflection in the past,
and state the limit: a bare current fact and an `X`/`Y` target are still rejected. The page is
already listed in `docs/user-guide/derivation-proof-mode.md:45`, so the index needs no new
bullet — only, if anything, a word in the mode's capability summary.
[No compiled gate applicable]

**R9. Phase the work as four phases, each independently green.** (1) TM rules +
`ModalTemporalBoolean.lean` made TM-only, Perpetuity-free. (2) `PlusModalTemporalBoolean.lean`
with the TM⁺ mirrors and the relocated schemata, plus the `FormalSystem.lean` and
`PlusTemporal.lean` import moves. (3) The two `carryRules` rows, the docstring table, and the
two `CarryingTest.lean` pin updates. (4) Acceptance fixtures, both READMEs, the guide page, and
the `status.typ` regeneration. Phases 1 and 2 are build-only; the capability first becomes
observable at phase 3, which is also where the pinned messages move — keeping the pin change in
the same commit as the row that causes it.
[No compiled gate applicable]

## Decisions

- **TF, not MF, is the carrying rule.** Settled by the `CarryRule` contract (`Γ ⊢ T (S P)` from
  `Γ ⊢ S P`). MF enters as the derivation source of TF and as the goal shape the mode must
  reach, not as a row.
- **No `Automation/ProofMode/ModalTemporalBoolean.lean`.** Settled against the declared
  `file_scope` by `records/proof-mode-architecture.md`'s single-shared-carrying-table sentence
  (R5).
- **The past mirrors are re-derived locally by `time_reflection`, not cited from
  `Theorems/Interaction.lean`.** `Interaction.lean` imports `Theorems.Perpetuity`; the task
  forbids that edge. The local derivation is three lines and was compiled.
- **`ModalTemporalBoolean.lean` becomes TM-only; the TM⁺ content moves to
  `PlusModalTemporalBoolean.lean`.** Settled by the dispatch's binding architecture note
  ("`PlusModalTemporalBoolean` for TM⁺") and by the `Plus`-prefix convention every other module
  pair in the directory already follows.
- **`boxToFuture`/`boxToPast` are re-derived from MF + modal T.** Settled on a measurement: the
  re-derivation reports the identical axiom profile, so clearing the Perpetuity edge costs
  nothing. Without this, the relocation would carry the forbidden import into the new file.
- **The two `CarryingTest.lean` pins are updated, not worked around.** Settled by precedent:
  `proof_mode_s5_aware_box_scopes` updated `ModalTest.lean:129` the same way when it added the
  `(◇,□)` row. The alternative — suppressing the source list in the message — would delete a
  diagnostic the error-coverage manifest already records as covered.
- **`always`/`sometimes` targets are out of scope**, deferred to
  `proof_mode_always_sometimes_scopes`, M1's third record.
- **No `sorry`, no new axiom, no deferral.** Every declaration this report proposes was compiled
  to completion during research. Nothing is left for a follow-up task.

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| The relocation of six TM⁺ declarations could break `Rewriting.lean`'s scope-conversion table, which names them by fully-qualified name | The names and namespace are unchanged — only the defining file moves. `Rewriting.lean` needs no edit as long as `PlusModalTemporalBoolean` is in the import closure of `Automation/ProofMode/Rewriting.lean`, which it is via `PlusTemporal` → `Automation/ProofMode/Temporal.lean`. Verify with a scoped build of `FormalSystem.Automation.ProofMode` at the end of phase 2. |
| Import cycle from the new module | Checked by inspection: `PlusRules.lean` imports `PlusLanguage.Substitution`, `GeneralizedNecessitation`, `Propositional.Core`, `TemporalDerived` — none of which reach `PlusTemporal` or any `ModalTemporalBoolean`. The proposed module compiled standalone over `PlusRules` + `ModalTemporalBoolean`. Repo-wide acyclicity is still only argued, not measured; the phase-2 build is the measurement. |
| `typst/generated/status.typ` drift fails CI silently at the end | Regenerate with `scripts/typst-status-counts.sh` as the last step of phase 4 and re-run `scripts/typst-sync-check.sh --counts-only`. Do not hand-edit. |
| Territory collision with task 1001, dispatched this same cycle | 1001's `file_scope` is `docs/development/proof-mode-cost-baseline.md`, `specs/evidence/proof-mode-cost-baseline/*`, `scripts/proof-mode-cost-baseline.sh` — **no overlap** with any path above. But 1001's cost probe carries a deliberate second copy of `AxiomAuditTest.lean`'s mirrors, so if this task adds an audit row, 1001 may need the matching probe row. Treat an unexplained failure in `specs/evidence/proof-mode-cost-baseline/cost-probe.lean` as possibly 1001's in-flight edit, per the dispatch's concurrency note. |
| The `using`-omitted auto-selection trap (R7) silently doubles a guarantee and produces a confusing name-count error | Named explicitly in R7; every multi-scope fixture is written with `using []`. |
| `readme-lint.sh` check 4 un-grandfathering: refreshing a README stamp permanently removes its baseline exemption | Refresh both ProofMode READMEs' `Last verified` dates and, if `readme-lint.sh` then reports a new finding, add the row to `scripts/readme-date-baseline.txt` in the same phase. |
| A reviewer reads "the existing acceptance tests must keep passing unchanged" literally and rejects the two pin updates | The plan states the collision, the precedent, and the exact before/after text up front, so the change is a declared consequence rather than a discovered deviation. |

## Tactic Survey Results

The survey was run only where a proof obligation actually existed — the four
`time_reflection` mirrors. Everything else in this task is term-level construction from named
rules, where no tactic choice arises.

| Goal | Tactic | Result | Premises/Config |
|---|---|---|---|
| `⊢[fc] □A → H□A` from `time_reflection` of TF at `A.reflectTime` | `simp only [...] at td; exact td` | success | `[Formula.reflectTime, Formula.reflect_time_all_future, Formula.reflect_time_involution]` |
| `⊢[fc] □A → □HA` from `time_reflection` of MF at `A.reflectTime` | `simp only [...] at td; exact td` | success | same three lemmas |
| TM⁺ `□P → H□P` | `simp only [...] at td; exact td` | success | `[PlusFormula.reflectTime, PlusFormula.reflect_time_all_future, PlusFormula.reflect_time_involution]` |
| TM⁺ `□P → □HP` | `simp only [...] at td; exact td` | success | same three Plus lemmas |
| `⊢[fc] □A → GA` (the Perpetuity replacement) | term mode, `impTrans` | success | `modalFuture A`, `Axiom.modal_t A.allFuture` — no tactic needed |

Notes: `reflect_time_norm` exists as a named simp set
(`FormalSystem/Syntax/Formula.lean:760-762`) and would also discharge these, but the explicit
three-lemma `simp only` is what `Theorems/Interaction.lean:132` and
`Theorems/Combinators.lean` already use for this exact shape, so it is preferred for
consistency and for insensitivity to later additions to the set. No `aesop`, `omega` or `decide`
is applicable to a `DerivationTree`-valued goal, and none was tried. `lean_hammer_premise` was
not consulted: every premise was already named by the task description or found by grep, and all
were confirmed by compilation.

## Context Extension Recommendations

- **Topic**: The relationship between a task's declared `file_scope` and the files a mechanical
  CI gate forces it to touch.
  **Gap**: `file_scope` is set at task creation and is explicitly descriptive, but three of this
  repository's gates (`mk_all --check`, `typst-sync-check.sh` check 2, `readme-lint.sh` check 4)
  make a *generated or aggregated* file a mandatory co-edit of any new Lean module. No context
  file enumerates that set, so each task rediscovers it — this task's `file_scope` omits all
  three, as did the need to add `typst/generated/status.typ` in the two predecessor tasks (both
  of which did declare it).
  **Recommendation**: add `context/project/lean4/patterns/new-module-gate-checklist.md` — a
  short, checkable list of the co-edits a new `.lean` file under `FormalSystem/` forces
  (`FormalSystem.lean` import, directory `README.md` row + line count + date stamp,
  `typst/generated/status.typ` regeneration, copyright header, `Authors:` line, docstring per
  declaration for C16 docBlame), each with its gate name and the command that re-measures it.

- **Topic**: `#guard_msgs` pins whose text is a mechanical read-out of a registry.
  **Gap**: `context/project/lean4/patterns/plan-authoring-gate-collisions.md` covers gate
  collisions generally, but not this specific recurring shape: a diagnostic that enumerates a
  table's contents, pinned by `#guard_msgs`, so that *adding a row anywhere* changes a test
  fixture in a different file. It has now bitten two consecutive tasks in this record chain.
  **Recommendation**: add a short subsection to that file naming the pattern, the three
  currently-affected pins (`CarryingTest.lean:107,115,123`, `ModalTest.lean:129`), and the
  settled resolution (update the pin in the same commit as the row; do not suppress the
  enumeration).

## Appendix

### Compiled probes run (all via `lean_run_code`)

1. TM rule block — `modalFuture`, `temporalFuture`, `temporalPast`, `modalPast`,
   `boxFutureKeep`, `boxPastKeep`, `boxToFutureLocal`. Result: green;
   `[propext]` on all four printed.
2. TM⁺ rule block — `modalFuture`, `temporalFuture`, `temporalPast`, `modalPast`,
   `boxFutureKeep`, `boxPastKeep`. Result: green; `[propext, Quot.sound]` on the two keeps,
   `[propext]` on `modalPast`.
3. TM end-to-end — `tfShaped`, `trShaped` green at
   `[propext, Classical.choice, Quot.sound]`; `mfShaped`/`mrShaped` initially failed with
   "expected 2 body hypothesis names in the supplied guarantee order" (the omitted-`using`
   auto-selection trap).
4. TM end-to-end, corrected — `mfShaped`, `mrShaped`, `nested` all green at
   `[propext, Classical.choice, Quot.sound]`.
5. TM⁺ end-to-end — `plusTf`, `plusMf`, `plusMr` green at `[propext, Quot.sound]`; plus a
   `#guard_msgs` re-measurement of the current bare-current-fact rejection message, which
   passed, fixing the baseline text.
6. Proposed `PlusModalTemporalBoolean.lean` as one compilation unit over
   `PlusRules` + `Combinators`, including the Perpetuity-free `boxToFuture`/`boxToPast`;
   green after replacing TM's `impTrans` (which has no TM⁺ counterpart) with a transfer of the
   TM schema.
7. Baseline measurement of the current declarations:
   `#print axioms FormalSystem.PlusLanguage.ProofMode.{boxToFuture, boxToPast, boxIteration}` →
   `[propext, Quot.sound]` for all three.

### Grep sweeps

- `modal_future` across the tree — confirmed MF is a single axiom constructor
  (`Axiom.modal_future`, `PlusAxiom.modal_future`, `StarAxiom.modal_future`) with no separate TF
  constructor (`Metalogic/Soundness.lean:94` states this explicitly).
- `temporalFutureDerived` / `temporalPastDerived` — located TF at
  `Theorems/Combinators.lean:912` and its mirror at `Theorems/Interaction.lean:132`, and
  confirmed the latter's file imports `Theorems.Perpetuity`.
- `boxToFuture|boxToPast|boxIteration|futureIteration|pastIteration|boxToStability` — located
  every consumer of the current `ModalTemporalBoolean.lean` content (Finding 4).
- `carries only|preservation rule|no carrying rule` — located the three pinned rejection
  fixtures and the error-coverage manifest row.
- `ModalTemporalBoolean` repo-wide — confirmed no `PlusModalTemporalBoolean` exists anywhere, in
  source, tests, docs or records.

### References

- `records/proof-mode-architecture.md` — "Operator families", "Interactions", "Where the work
  sits" (the single-shared-carrying-table sentence)
- `records/proof-mode.md` — M1 "Bimodal scope core", and the M1 record chain
  `proof_mode_s5_aware_box_scopes` → `proof_mode_cross_modal_scopes_mf_tf` →
  `proof_mode_always_sometimes_scopes`
- `FormalSystem/Theorems/ProofMode/README.md` — module inventory and the "Where a relocated
  closed schema now lives" table
- `Tests/BimodalTest/Automation/ProofMode/AxiomAuditTest.lean` — the permitted axiom sets and
  the pinned TM⁺/TM asymmetry
- `scripts/verify-all.sh` — the twelve-check gate list
