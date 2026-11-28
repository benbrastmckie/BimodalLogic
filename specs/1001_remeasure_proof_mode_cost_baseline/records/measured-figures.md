# Landed Measured Figures

The one authoritative measurement this task's document edits are written from. Taken by
`scripts/proof-mode-cost-baseline.sh` under the shared `.lake/build-guard.lock`, not by a
scratch-copy `lake env lean` run.

## Provenance of this run

- **Invocation**: `bash scripts/proof-mode-cost-baseline.sh --pin dc5939dfd518c2fa526fe51f241e9cb8f3521e37 --stamp-commit dc5939dfd518c2fa526fe51f241e9cb8f3521e37 --stamp-date 2026-11-28`
- **Exit status**: 0
- **Measured-surface commit**: `dc5939dfd518c2fa526fe51f241e9cb8f3521e37` (the probe-repair commit)
- **Measured-surface head at run time**: identical to the above; surface clean
  (`git status --porcelain` over the four surface paths empty)
- **UTC date**: 2026-11-28
- **Records collected**: 75 (74 `reprove` + 1 `compare`)
- **Toolchain**: Lean v4.33.0-rc1, Mathlib tag `v4.33.0-rc1` (resolved `79d0395a`) — unchanged
- **Library state**: `lake build` green at 3029 jobs, `lake build BimodalLib` green at 3067 jobs,
  both through `.claude/scripts/lake-build-guard.sh`

## Field-set divergence: none

`bash scripts/proof-mode-cost-baseline.sh --check-fields` exits **0** with **25 fields**, and the
measuring run's own in-line check reports "field sets agree between `docs/reference/diagnostics.md`
and the emitted records". The task instructed that a field-set divergence (exit 2) be reported
rather than normalised silently. The honest report is that **there is none**: the emitted key set
is identical old-to-new, 25 fields both sides.

## Per-record diff against the prior on-disk dataset

Prior dataset: `data/proof-mode-diagnostics.jsonl` as found on disk, sidecar
`generation_date: 2026-11-24`, 75 records.

| Quantity | Result |
|---|---|
| Record count | 75 both sides |
| Record keys | identical (zero added, zero removed) |
| Field sets | identical, 25 fields |
| `axioms` changes | **0** |
| `outcome` changes | **0** |
| `script_length` / `hand_proof_length` / `length_ratio` changes | **0** |
| `derivation_size` / `derivation_height` / `built_derivation_size` / `reference_derivation_size` changes | **0** |
| `escape_size` changes | **0** |
| `term_size` changes | **1** — `ProofModeTest.m17`, 93 -> 95 |
| `heartbeats` changes | **41** |

**Divergence from the plan's Scope Hypothesis, stated rather than absorbed.** The plan predicted
66 heartbeat changes, carried from research's diff taken against measured surface `8f1cb6ddc`. The
landed count is **41**. The surface moved between plan authoring and this dispatch: sibling record
945 landed four commits touching the measured surface (+189 / -43 over 7 files, including the
measured rule module `FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean` and a new
`PlusModalTemporalBoolean.lean`), carrying the head from `8f1cb6ddc` to `b728c78a3` before this
task's own probe-repair commit carried it to `dc5939dfd`. Every other bound research predicted
held exactly: 75 records, identical keys and field sets, zero axiom changes, zero outcome
changes, exactly one `term_size` change at `ProofModeTest.m17` (93 -> 95).

## `lintro` ladder (`IntroLadder.i01`..`i16`)

Term size unchanged at every depth. **Exactly one heartbeat cell moved: `n = 9`, 110 -> 109.**

| n | term size | `5n² + 17n + 41` | residual | heartbeats | prior heartbeats |
|---:|---:|---:|---:|---:|---:|
| 1 | 33 | (63) | (-30) | 20 | 20 |
| 2 | 95 | 95 | 0 | 37 | 37 |
| 3 | 137 | 137 | 0 | 48 | 48 |
| 4 | 189 | 189 | 0 | 58 | 58 |
| 5 | 251 | 251 | 0 | 68 | 68 |
| 6 | 323 | 323 | 0 | 78 | 78 |
| 7 | 405 | 405 | 0 | 89 | 89 |
| 8 | 497 | 497 | 0 | 99 | 99 |
| 9 | 599 | 599 | 0 | **109** | 110 |
| 10 | 711 | 711 | 0 | 120 | 120 |
| 11 | 833 | 833 | 0 | 130 | 130 |
| 12 | 965 | 965 | 0 | 141 | 141 |
| 13 | 1107 | 1107 | 0 | 151 | 151 |
| 14 | 1259 | 1259 | 0 | 162 | 162 |
| 15 | 1421 | 1421 | 0 | 172 | 172 |
| 16 | 1593 | 1593 | 0 | 183 | 183 |

- Fitted term-size law `5n² + 17n + 41`: **holds exactly, residual 0 at every n from 2 to 16**.
  Unchanged. The `n = 1` off-curve row at 33 against 63 is unchanged.
- Heartbeat endpoints 20 (n=1) and 183 (n=16): **unchanged**.
- Slope (183 - 20) / 15 = **10.87**, so "about 10.9 per level" still rounds correctly. Unchanged.
- Per-level deltas: 17, then 11/10/10/10/11/10/10/11/10/11/10/11/10/11 — still linear, no curvature.
- Depth-50 and depth-100 extrapolations (~13,400 and ~51,700 nodes): unchanged, since the law is.

## Nested logical rewrite (`RewriteLadder.rw0`..`rw4`)

Term size unchanged at every depth; the exact +346-per-level law holds. **All five heartbeat cells
moved.**

| d | scope stack | term size | Δ | heartbeats | prior heartbeats | axioms |
|---:|---|---:|---:|---:|---:|---|
| 0 | (current point) | 1543 | — | **108** | 102 | `[propext]` |
| 1 | `□` | 1889 | +346 | **121** | 115 | `[propext]` |
| 2 | `□ G` | 2235 | +346 | **135** | 128 | `[propext]` |
| 3 | `□ G H` | 2581 | +346 | **152** | 143 | `[propext]` |
| 4 | `□ G H □` | 2927 | +346 | **162** | 153 | `[propext]` |

- Per-level heartbeat deltas: **+13, +14, +17, +10** — mean **13.5**. These are no longer
  near-uniform (range 10 to 17), so the document's "Heartbeats are linear too, about +13 per
  level" must be restated as a **mean** rather than a law. The exact +346 term-node law stays
  stated as a law.
- Every row still rests on `[propext]` alone. Unchanged.

## Simplifier

Term sizes unchanged; both heartbeat cells moved.

| row | term size | heartbeats | prior heartbeats | axioms |
|---|---:|---:|---:|---|
| `lsimp only`, 1 rule, 1 reduction | 1061 | **129** | 115 | `[propext, Classical.choice, Quot.sound]` |
| `lsimp only`, 2 rules, 2 reductions | 2413 | **299** | 249 | `[propext, Classical.choice, Quot.sound]` |

- Size ratio 2413/1061 = **2.274**; heartbeat ratio 299/129 = **2.318**. The "roughly doubles in
  both size and heartbeats" claim still holds, now at ~2.3x in both. **No restatement needed.**
- Both axiom sets unchanged.

## Cost per tier

**Only three of the seven heartbeat cells moved** — not all seven, as the plan anticipated. The
three that moved are exactly the three rows that are the same measurements as the rewrite and
simplifier rows above. Every term size and every axiom set is unchanged.

| tier | representative | source record | term size | heartbeats | prior | axioms |
|---|---|---|---:|---:|---:|---|
| Views | `lfold diamond at provider` | `Views.viewFold` | 55 | 33 | 33 | `[propext]` |
| Views | `lfold diamond at provider; lunfold diamond` | `Views.viewFoldUnfold` | 89 | 46 | 46 | `[propext]` |
| Derivation | `lstart; lapply; lexact` | `Compare.scriptMP` (reprove) | 87 | 45 | 45 | `[propext]` |
| Derivation | `lintro; lexact` | `IntroLadder.i01` | 33 | 20 | 20 | `[propext, Classical.choice, Quot.sound]` |
| Derivation | `lrewrite` at depth 0 | `RewriteLadder.rw0` | 1543 | **108** | 102 | `[propext]` |
| Derivation | `lsimp only`, 1 rule | `Simplifier.simp1` | 1061 | **129** | 115 | `[propext, Classical.choice, Quot.sound]` |
| Derivation | `lsimp only`, 2 rules | `Simplifier.simp2` | 2413 | **299** | 249 | `[propext, Classical.choice, Quot.sound]` |

- The cheapest-views-to-most-expensive-derivation ratio 2413/55 = **43.9**, so "about 44x" is
  unchanged (it is a term-size ratio, and no term size moved).
- The `lintro; lexact` row is still the one cheap row that is not `[propext]`, so the
  "size and foundation are independent axes" reading is unchanged.

## Acceptance corpus (the 48 mirrors)

The 48 mirror records are the five mirror namespaces: `ProofModeTest` (31),
`ProofModeModalTemporalBooleanTest` (6), `ProofModeTemporalBooleanTest` (5),
`ProofModeModalBooleanTest` (4), `ProofModeBooleanTest` (2).

| | landed | prior |
|---|---|---|
| Scripts | 48 | 48 |
| Term size, min / median / max | 15 / 335 / 4437 | 15 / 335 / 4437 |
| Heartbeats, min / median / max | 25 / 80 / **674** | 25 / 80 / 491 |
| Total wall-clock elaboration | **371 ms** | 389 ms |
| Closed by the mode's rules alone | 45 | 45 |
| Closed with a term-mode escape | 3 | 3 |

Axiom sets across the corpus — **all three counts unchanged**:

| axiom set | scripts |
|---|---:|
| `[propext]` | 18 |
| `[propext, Classical.choice, Quot.sound]` | 26 |
| `[propext, Quot.sound]` | 4 |

### Corpus spread, and where size and heartbeats decouple

Three largest by **term size** — all three still from `ProofMode/ModalTemporalBooleanTest.lean`,
so that claim is unchanged:

| record | term size | heartbeats |
|---|---:|---:|
| `ProofModeModalTemporalBooleanTest.m01` | 4437 | 208 |
| `ProofModeModalTemporalBooleanTest.m06` | 3917 | 314 |
| `ProofModeModalTemporalBooleanTest.m05` | 3127 | **674** |

Largest by **heartbeats** is now `m05` at **674**, whose term size is 3127 — the *third* largest,
not the largest. The 4437-node `m01` costs 208 heartbeats, under a third of `m05`'s. Size and
heartbeats therefore visibly decouple at the top of the corpus; at the prior measurement the
heartbeat max was 491.

Smallest at 15 nodes: `ProofModeBooleanTest.m02`, tactics `lrewrite`, `lexact`.

### The three term-mode escapes

| record | `escape_size` | term size |
|---|---:|---:|
| `ProofModeModalBooleanTest.m02` | 1 | 89 |
| `ProofModeTemporalBooleanTest.m02` | 3 | 873 |
| `ProofModeTest.m17` | 1 | **95** (prior 93 — the one `term_size` change in the whole dataset) |

No record in the dataset carries a hand-proof length for any of these three. That is the basis of
the gate-readability caveat the document must now state.

## COMPARE record (`Compare.scriptMP`)

Unchanged in every field:

| | value |
|---|---|
| Script length | 3 tactic invocations |
| Hand-proof length | 3 constructor applications |
| Length ratio | 1.0 |
| `reference_kind` | `hand` |
| Derivation built by the script | 3 nodes, height 1 |
| Reference derivation | 3 nodes, height 1 |

Its paired `reprove` record: term size 87, heartbeats 45, axioms `[propext]`, outcome
`closed_by_rules` — also unchanged.

## Corpus coverage ratio, measured live

`^example` declarations under `Tests/BimodalTest/Automation/ProofModeTest.lean` and
`Tests/BimodalTest/Automation/ProofMode/*.lean`, measured at this surface by two independent
classifications that agree:

| module | positive | guarded | total |
|---|---:|---:|---:|
| `BooleanTest.lean` | 9 | 6 | 15 |
| `CarryingTest.lean` | 13 | 5 | 18 |
| `ErrorTest.lean` | 0 | 65 | 65 |
| `ModalBooleanTest.lean` | 4 | 0 | 4 |
| `ModalTemporalBooleanTest.lean` | 14 | 1 | 15 |
| `ModalTest.lean` | 14 | 5 | 19 |
| `TemporalBooleanProgressTest.lean` | 15 | 8 | 23 |
| `TemporalBooleanTest.lean` | 6 | 0 | 6 |
| `TemporalTest.lean` | 22 | 11 | 33 |
| `TemporalZTimeTest.lean` | 12 | 3 | 15 |
| **TOTAL** | **109** | **104** | **213** |

Three further `.lean` files under those paths carry no `^example` at all:
`ProofModeTest.lean` (now a pure import aggregator), `AxiomAuditTest.lean`, `CloseTest.lean`.

**The ratio is 48 of 109**, not the 48 of 97 the recorded decision's wording anticipated. The
route is unchanged — keep the 48-mirror cohort, state the ratio honestly, name the unmirrored
modules — but the denominator is a live measurement that moved: the plan recorded 200 examples
(97 positive / 103 guarded) across 13 modules, and sibling record 945's landed fixtures carried
that to 213 (109 positive / 104 guarded). The denominator is therefore measured here rather than
carried.

**Unmirrored modules with positive scripts** (76 positive scripts in total, none of them
measured by the probe): `CarryingTest.lean` (13), `ModalTest.lean` (14),
`TemporalBooleanProgressTest.lean` (15), `TemporalTest.lean` (22), `TemporalZTimeTest.lean` (12).

**A stale attribution inside the mirrored set, recorded rather than repaired.** 31 of the 48
mirrors carry the probe's own source comment `-- source: ProofModeTest.lean`, and that module is
now a pure import aggregator with zero `^example` declarations: the test-suite split redistributed
its fixtures into the `ProofMode/` subdirectory modules. The 48 measured scripts are the probe's
own copies and still elaborate, so no figure above is affected; but for 31 of them the probe's
source attribution no longer resolves to a live fixture location. Re-attributing those 31 is
outside this task's scope and is recorded as a follow-up.

## Row-count reconciliation

- **75 emitted records = 74 `#reprove_record` + 1 `#compare_record`.** Verified independently of
  the enumeration: `grep -c '^#reprove_record'` on the probe returns 74, `grep -c '^#compare_record'`
  returns 1, and the emitted dataset's own sidecar reports `records_by_stage:
  {reprove: 74, compare: 1}`.
- **74 reprove records = 48 acceptance-script mirrors + 16 `lintro` ladder + 5 nested rewrite +
  2 simplifier + 2 views + 1 `Compare.scriptMP`.** Verified by grouping the emitted dataset's own
  record keys by namespace, not by re-reading the evidence README's enumeration:
  `ProofModeTest` 31 + `ProofModeModalTemporalBooleanTest` 6 + `ProofModeTemporalBooleanTest` 5 +
  `ProofModeModalBooleanTest` 4 + `ProofModeBooleanTest` 2 = 48; `IntroLadder` 16;
  `RewriteLadder` 5; `Simplifier` 2; `Views` 2; `Compare` 2 (one reprove, one compare).
- **The 48 mirrors are 48 of the 109 positive acceptance scripts at the measured surface**, with
  the five unmirrored modules named above.
- The pre-existing "73 records" claim in `specs/evidence/proof-mode-cost-baseline/README.md` and
  in `scripts/proof-mode-cost-baseline.sh`'s header comment is wrong by one: it omits
  `Compare.scriptMP`'s own reprove record from the enumeration.

## Determinism contract: deferred, with the reason

The plan ordered the two-run `--json` `cmp` here, before the document's pin was updated. `--json`
also runs the script's Stage 1 staleness gate, so at this point both runs exit **3** with empty
output and `cmp` passes **vacuously**. The check is therefore moved to Phase 5, after the pin is
updated, where it can actually measure something.
