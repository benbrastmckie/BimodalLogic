# Proof-mode sweep: the stability operator

A measured report on what the TM⁺ derivation proof mode does with the laws of `⊡` and `⟐`, and
a list of the rules it is missing. **No verdict.** This report states measurements and names
gaps; it awards the mode nothing and withholds nothing from it.

## What was swept

Nine registered statements of the extended language, each proved a second time in the proof mode
and paired with its registered statement by `reprove`, so a script proving anything else is a
type error. Seven are in `BimodalLib/ProofMode/ModalBoolean/Stability.lean`, two in
`BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean`. The selection and the reason for
each member are stated in those two modules' own docstrings and summarised below.

## Measurements

Every figure in this table is read off the `#reprove_record` and `#compare_record` emitted by
the script itself during `lake build BimodalLib`. Lengths are in the same unit on both sides
that the first gate used: tactic invocations for a script, and for a reference proof the tactic
invocations of the hand proof it is measured against.

Nothing re-checks this table on a later run. The two modules are not in
`scripts/proof-mode-adequacy-sweep.sh`'s measured list and have no row in
`scripts/proof-mode-adequacy-baseline.json`, so the adequacy command neither computes these nine
rows nor ratchets them; reproducing them means reading the records the build emits.

| # | Entry | Outcome | Failure class | Script | Reference | Ratio |
|---|---|---|---|---|---|---|
| S1 | `stabT` | closed by rules | — | 3 | 0 | — |
| S2 | `stabK` | closed by rules | — | 6 | 0 | — |
| S3 | `stabFour` | closed by rules | — | 4 | 0 | — |
| S4 | `stabFive` | closed by rules | — | 4 | 0 | — |
| S5 | `boxStab` (MS) | term escape | `missing_tactic` | 2 | 0 | — |
| S6 | `atomStabOf` (AS) | term escape | `missing_tactic` | 9 | 0 | — |
| S7 | `stabCollapse` | term escape | `missing_tactic` | 5 | 0 | — |
| T1 | `stabAllFuture` (GS) | term escape | `missing_tactic` | 12 | 12 | 1 |
| T2 | `pasteFS` (FS) | term escape | `missing_tactic` | 2 | 0 | — |

Four of nine closed by the mode's own rules. Five required a term-mode escape, each of size 1.
No record carries `automation_too_weak`, and none reports its fragment as `"unregistered"`.

### These figures are not comparable with the first gate's on the length axis

The first gate (`docs/development/proof-mode-adequacy-perpetuity.md`) closed **4 of its 19**
entries with leaf automation — 15 by the rules, 4 with leaf
automation, no term-mode escape, script 148 against hand 82. A TM⁺ sweep gets **none** of that
leaf automation, for the reason measured under *Channels* below, so the two length figures are
not on one scale and a ratio between them would mean nothing.

### A second non-comparability, on the denominator

**Eight of the nine reference proofs have a length of 0 in this unit**, so eight of the nine
rows are a measured loss whatever the script does, and `length_ratio` is null for each. This is
a property of the measurement unit, not a sweep result: a reference proof that is a single axiom
instance (`boxStab`, `pasteFS`, `willImpAllFuture`-shaped entries) or a single bundle citation
(`stabT`, `stabK`, `stabFour`, `stabFive`) invokes no tactic at all, and the unit counts tactic
invocations. The one entry with a non-zero denominator is T1, at exactly 1 — because its escape
repeats the entry's own route, which is the honest cost of the gap rather than the cost of a
one-line citation.

## The missing-rule list

Each item states the rule, the entry that needed it, and the polarity. All five are
**`missing_tactic`** rather than `missing_rule`: in every case the term-level law exists and the
entry module cites it, so what is missing is a scope tactic that reaches it. The mode names each
gap itself, and the message is quoted verbatim.

### 1. A `□`-into-`⊡` preservation rule for the settled scope

- **Rule**: carry a `□`-scoped fact into a `⊡` scope. Proposed description: *`keeping` admits a
  `□`-scoped guarantee into a `⊡` scope, discharging it through the stability bundle's `fromBox`
  field.*
- **Entry that needed it**: S5, `BimodalLib.Theorems.ModalBoolean.boxStab` (MS, `□φ → ⊡φ`).
- **Polarity**: `⊡`.
- **Measured refusal**: `` `keeping` carries only ⊡, ⟐-scoped facts into the ⊡ scope; `A.box`
  needs its own preservation rule ``.
- **Why `missing_tactic`**: `FormalSystem.Theorems.ProofMode.Stability.fromBox` exists, TM⁺
  supplies it over `PlusAxiom.box_stab`, and the rewriter's `crossingSchema` reaches it. No
  scope tactic does.

### 2. A side-condition-bearing introduction rule for `⊡`

- **Rule**: introduce `⊡φ` from `φ` under a hypothesis that `φ` is an atom. Proposed
  description: *a scope tactic that consumes an atom-hood side condition and discharges it
  through `PlusAxiom.atom_stab`.*
- **Entry that needed it**: S6, `BimodalLib.Theorems.ModalBoolean.atomStabOf` (AS, `p → ⊡p`).
- **Polarity**: `⊡`.
- **Measured refusal**: `` `keeping` carries only ⊡, ⟐-scoped facts into the ⊡ scope; `φ` needs
  its own preservation rule ``.
- **Why `missing_tactic`**: `PlusAxiom.atom_stab` exists and the entry cites it. Nothing in the
  mode's rule set is parameterized by a side condition on the formula, which is the shape this
  rule would need.

### 3. A state-locality-bearing introduction rule for `⊡`

- **Rule**: introduce `⊡φ` from `φ` under a hypothesis that `φ` is state-local. Proposed
  description: *a scope tactic that consumes a `PlusFormula.StateLocal` side condition and
  recurses on the formula, as the term-level `stabRigid` does.*
- **Entry that needed it**: S7, `BimodalLib.Theorems.ModalBoolean.stabCollapse` — on the RIGID
  half only. The T half (`⊡φ → φ`) closes by `lmodal_use` alone.
- **Polarity**: `⊡`.
- **Measured refusal**: the same message as item 2, at `φ`.
- **Why `missing_tactic`**: `BimodalLib.Theorems.ModalBoolean.stabRigid` exists and is a
  registered law in its own right. It is item 2's rule generalised from atoms to the
  state-locality fragment, and a single tactic could discharge both.

### 4. A `⊡`-into-`G` preservation rule for the temporal scopes

- **Rule**: carry a `⊡`-scoped fact into a `G` scope. Proposed description: *`keeping` admits a
  `⊡`-scoped guarantee into a `G` scope, discharging it through the US pasting axiom.*
- **Entry that needed it**: T1, `BimodalLib.Theorems.ModalTemporalBoolean.stabAllFuture`
  (GS, `⊡Gφ → G⊡φ` for pure-future `φ`).
- **Polarity**: `⊡`.
- **Measured refusal**: `` `keeping` carries only G, □-scoped facts into the G scope;
  `A.allFuture.stab` needs its own preservation rule ``.
- **Why `missing_tactic`**: `PlusAxiom.untl_paste` exists and the entry derives GS from it. This
  is the only refusal in the sweep that comes from the TEMPORAL scope rather than the modal one,
  which is why GS is in the selection.

### 5. A temporal-into-`⊡` preservation rule for the settled scope

- **Rule**: carry an `F`-scoped fact into a `⊡` scope. Proposed description: *`keeping` admits an
  `F`-scoped guarantee into a `⊡` scope, discharging it through US at the guard `⊤`.*
- **Entry that needed it**: T2, `BimodalLib.Theorems.ModalTemporalBoolean.pasteFS`
  (FS, `F⟐φ → ⟐Fφ` for pure-future `φ`).
- **Polarity**: `⟐`.
- **Measured refusal**: `` `keeping` carries only ⊡, ⟐-scoped facts into the ⊡ scope;
  `A.dstab.someFuture` needs its own preservation rule ``.
- **Why `missing_tactic`**: `PlusAxiom.untl_paste` exists; FS is that axiom at the guard `⊤`.

Items 4 and 5 are the two halves of the same absence seen from the two scopes, and that is the
finding the pasting pair exists to produce: the pasting laws are refused at DIFFERENT scope
sites depending on which operator is principal.

## Channels, measured

Three automated channels could in principle serve a `⊡` leaf. None does, and each refusal was
read at its own site rather than inferred.

### The tableau has no stability modal

`BimodalLib.plusTableauNote` (`BimodalLib/Countermodel/Diagnose.lean`) is the tableau arm's own
statement about an L⁺ leaf, and it is that the arm has none there. The tableau accepts all four
`FrameClass` values; it has no stability modal.

### The countermodel and export chain refuses any leaf whose profile carries `stab`

The gap is named on BOTH sides, in each file's own words:

- `BimodalLib/Countermodel/Diagnose.lean`'s `plusTableauNote` fires exactly when
  `(inferenceProfile premises conclusion).stab` holds, and says the channel "has no wire format
  for it on either side: `BimodalTools.CanonicalWire` encodes `Formula` and carries no
  `PlusFormula` encoder".
- `BimodalTools/LeafExport.lean` says the same from its end: "this repository's canonical wire
  codec encodes `Formula` and has no `PlusFormula` encoder, and the oracle's own tag vocabulary
  has no `stab` tag."

### The leaf closer refuses a TM⁺ goal by instance absence

`lclose` (`FormalSystem/Automation/ProofMode/Close.lean`) is gated on `PropositionalClosure`,
and TM⁺ does not instantiate it. The refusal is by instance absence, not by a language
comparison: the closer never reaches a language test.

The count re-derived rather than carried: `docs/user-guide/proof-mode/languages.md`'s interface
table has **14** rows, and its `PlusLanguage/` row reads "**13 of 14 classes.** Everything but
`PropositionalClosure`". So `PropositionalClosure` is the one of fourteen interface classes TM⁺
does not instantiate, and `languages.md`'s own section "`PropositionalClosure` has exactly one
instance, and that is the design" records that as deliberate.

**The library lookup is the single automated step that serves such a leaf**, and `cmStabBox` is
its demonstration: `Tests/BimodalLibTest/DiagnoseTest.lean` pins `lcountermodel` reporting that
row against a `⊡p → □⊡p` leaf, up to a renaming of its atoms.

## Two things that follow

### In the `⊡` cells the semantic grade is the only grade available

A refutation in a `⊡` cell is hand-authored against an explicit model, because neither of the
other two grades is reachable there: the certificate grade needs the export chain, which has no
`PlusFormula` codec, and the gated-tableau grade needs a tableau arm, which has no stability
modal. The five refutations in `FormalSystem/PlusLanguage/PlusNonValidities.lean` are built that
way, over the permissive frame `NF` on `ℤ`.

That is the ground on which **no new refutation was owed** by the near-miss pairing work: the
pairing is a linking job, and the five existing refutations are the whole countermodel side.

### An unclosed leaf here is a gap in the mode's own rules or tactics, with no automation reading

In a TM⁺ sweep every leaf closes by the mode's own rules or not at all, because no leaf is ever
offered to leaf automation in the first place — `lclose` is gated on an instance TM⁺ does not
have. So `automation_too_weak`, of the closed failure-class list in
`BimodalLib/Diagnostics/Record.lean`, is unreachable here and is recorded nowhere in this sweep.
The ambiguity between a rule gap and a designed automation boundary that the first gate had to
record cannot arise.

**But the gap is not always a `missing_rule`**, and collapsing both into "rule gap" would
overstate what was found. Every one of the five items above is `missing_tactic`: the term-level
law exists in each case and the entry module cites it, so what is absent is a scope tactic that
reaches it. A `missing_rule` finding would mean the system lacks the law, and this sweep found
no such case.

## What this report does not claim

- It assigns no verdict, and earns the mode nothing. Four of nine closing by rules is a
  measurement, not a grade.
- The length figures are not comparable with the first gate's, for the two separate reasons
  stated above (leaf automation on one side only; a zero denominator on eight of nine rows).
- A green `assert_no_reference_citation` over these nine scripts certifies that nothing banned
  was cited, and nothing more. `report_reference_descent` measures the transitive question
  separately and reports all nine as **independent**: no script's constant closure reaches its
  own paired statement.

## References

- `BimodalLib/ProofMode/ModalBoolean/Stability.lean` — scripts S1–S7, with the selection reason
  and the verbatim refusal per entry
- `BimodalLib/ProofMode/ModalTemporalBoolean/Stability.lean` — scripts T1–T2
- `BimodalLib/Diagnostics/Record.lean` — the record schema and the closed failure-class list
- `BimodalLib/Countermodel/Diagnose.lean`, `BimodalTools/LeafExport.lean` — the channel refusals
- `FormalSystem/Automation/ProofMode/Close.lean`, `docs/user-guide/proof-mode/languages.md` —
  the `PropositionalClosure` gating and the interface-class table
- `docs/development/proof-mode-adequacy-perpetuity.md` — the first gate, whose unit this report
  reuses and whose figures it does not compare against
- `FormalSystem/PlusLanguage/PlusNonValidities.lean` — the five hand-authored refutations

## Tags

proof-mode · stability · sweep · measurement · missing-rules · no-verdict
