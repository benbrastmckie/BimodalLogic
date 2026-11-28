# Negative control: the widened gate turns red on an uncovered site

The gate is demonstrated red, not asserted red. Two insertions were made into
`FormalSystem/Tactic/FormulaPositions.lean`, each run through
`bash scripts/check-proof-mode-error-coverage.sh`, and each reverted from a scratchpad copy of
the module's pre-probe contents within this same phase. Neither probe was ever committed.

**Why a scratchpad copy rather than a git discard**: this phase's whole point is to make the
working tree dirty on purpose, and a destructive git operation on a dirty tree is blocked by
`guard-destructive-git.sh`. The module was copied to the scratchpad first (sha256
`fc24e3ae366528ac3e2a7a9b68e3bb545dc7dd2a4710738c424d1c2aece9a30e`) and restored by writing the
saved contents back.

## Control 1 -- a new site in a declaration that carries no sites

Inserted at the head of `planPath`, which carried zero diagnostic sites:

```lean
  if false then throwError "NEGATIVE CONTROL: deliberately uncovered diagnostic site"
```

`bash scripts/check-proof-mode-error-coverage.sh` -- **exit 1**:

```
=== proof-mode diagnostic coverage ===

  total in-scope sites : 171
  COVERED              : 115
  UNREACHABLE          : 54
  DYNAMIC              : 1
  uncovered            : 1

  remaining uncovered sites:
    FormulaPositions.lean#planPath#1 (line 182)

  FAIL: UNREVIEWED DIAGNOSTIC SITE -- FormulaPositions.lean#planPath#1 (line 182) has no row in scripts/proof-mode-error-coverage-manifest.txt. Add a reviewed row and a tagged `#guard_msgs` fixture.

RESULT: FAIL (1 finding(s)) -- every in-scope diagnostic site needs one reviewed row and, when COVERED, a message-asserting `#guard_msgs` expectation.
```

The finding names the full site key: file basename, enclosing declaration, ordinal, and the line
for the reader's convenience (the line is not part of the key).

**Ordinal drift: none here, and that is a property of the declaration chosen, not of the gate.**
`planPath` carried no sites before the insertion, so no sibling ordinal could move. Exactly one
finding resulted, which confirms this phase's Scope Hypothesis -- but it does not exercise the
drift hazard at all, which is why Control 2 was run.

## Control 2 -- a new site at ordinal 1 of a declaration that already carries two

Inserted at the head of `selectOccurrence`, BEFORE both of its existing sites, so every existing
ordinal in that declaration shifts by one:

```lean
  if false then throwError "NEGATIVE CONTROL: drift probe, inserted at ordinal 1"
```

`bash scripts/check-proof-mode-error-coverage.sh` -- **exit 1**:

```
  total in-scope sites : 171
  COVERED              : 113
  UNREACHABLE          : 54
  DYNAMIC              : 1
  uncovered            : 3

  remaining uncovered sites:
    FormulaPositions.lean#selectOccurrence#1 (line 103)
    FormulaPositions.lean#selectOccurrence#2 (line 108)
    FormulaPositions.lean#selectOccurrence#3 (line 110)

  FAIL: scripts/proof-mode-error-coverage-manifest.txt:448: STALE ROW -- FormulaPositions.lean#selectOccurrence#1's recorded message template no longer matches the source. recorded: 'cannot follow path component {name}; no registered positions at {current}' / source: 'NEGATIVE CONTROL: drift probe, inserted at ordinal 1'
  FAIL: scripts/proof-mode-error-coverage-manifest.txt:449: STALE ROW -- FormulaPositions.lean#selectOccurrence#2's recorded message template no longer matches the source. recorded: 'path component {name} is unavailable; available components: {children.map (·.name)}' / source: 'cannot follow path component {name}; no registered positions at {current}'
  FAIL: Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean: a fixture tagged FormulaPositions.lean#selectOccurrence#1 pins a message that does not match the site's template -- the pin and the source disagree
  FAIL: Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean: a fixture tagged FormulaPositions.lean#selectOccurrence#2 pins a message that does not match the site's template -- the pin and the source disagree
  FAIL: UNREVIEWED DIAGNOSTIC SITE -- FormulaPositions.lean#selectOccurrence#3 (line 110) has no row in scripts/proof-mode-error-coverage-manifest.txt. Add a reviewed row and a tagged `#guard_msgs` fixture.
```

**What Control 2 establishes, and what it leaves open.** Ordinal drift on a COVERED row is
caught twice over: once by the recorded-template comparison (the STALE ROW findings, which print
both the recorded and the live template) and once by the tag-versus-template check. Both of those
mechanisms key off something the row records and the gate re-reads.

A non-COVERED row has neither. It records a REASON, which the gate does not parse, and nothing
else about the site's message. Drift that re-points a non-COVERED row therefore produces NO
finding from these mechanisms: it is caught only incidentally, if the drift happens to leave some
other site uncovered. That is exactly the gap Phase 7 closes with an optional recorded template
on non-COVERED rows, and Control 2 is the cheapest place to see it: the two findings naming
`selectOccurrence#1` and `#2` exist only because those two rows are COVERED.

## Restoration

```
$ sha256sum FormalSystem/Tactic/FormulaPositions.lean
fc24e3ae366528ac3e2a7a9b68e3bb545dc7dd2a4710738c424d1c2aece9a30e  FormalSystem/Tactic/FormulaPositions.lean

$ git status --short -- FormalSystem/Tactic/FormulaPositions.lean
(no output -- unmodified)

$ bash scripts/check-proof-mode-error-coverage.sh
  total in-scope sites : 170
  COVERED              : 115
  UNREACHABLE          : 54
  DYNAMIC              : 1
  uncovered            : 0

RESULT: PASS (170 site(s): 115 COVERED, 54 UNREACHABLE, 1 DYNAMIC)
```

The sha256 matches the pre-probe copy exactly, `git status` lists no modification, and the gate is
back to PASS at the same total Phase 5 established. The committed diff for this phase contains
this record only.
