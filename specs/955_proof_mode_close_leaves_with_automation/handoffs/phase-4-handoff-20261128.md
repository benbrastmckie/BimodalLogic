# Phase 4 handoff — task 955

- **Phase**: 4, Guide page, index bullet, and close — [COMPLETED]
- **Dispatch**: seq 9, session `sess_1795839149_64c673`

## Immediate next action

None within this task. All four phases are [COMPLETED]; the implementation summary is written and
the full gate set is owed to the once-per-invocation batch close.

## State

- `docs/user-guide/proof-mode/closing.md` — new, 134 lines. Covers the four-step order, the
  opaque-subformula reading and its consequence, the abstract-context degradation, the
  `noncomputable` requirement with its reason, and all three refusal messages quoted verbatim
  with the measured leaf-count timings behind the ceiling.
- `docs/user-guide/derivation-proof-mode.md` — one `## Pages` bullet, placed at the end of the
  list after the family pages (Decision 7: the page is infrastructure, not a family).

Every Lean snippet in the page was verified to compile, including the page's substantive negative
claim that `⊢ A.box.imp A` is refused — that refusal's message was pinned under `#guard_msgs` in
a probe and matched exactly.

## Gates at phase end

See the plan's `#### Scoped Discharge Record (dispatch 9, implement)` for the full account. In
short: the scoped `verify-touched.sh` invocation over this phase's own two paths; both classified
OWED-NOT-PAID (no suite's `input_corpus` reaches `docs/user-guide/**`), recorded in this task's
`records/full-sweep-owed.jsonl`; the `--cost-class free` fallback ran 98 suites, 4 NEW failures,
all four provably outside this task's file scope; every per-check gate at or better than the
recorded baseline.
