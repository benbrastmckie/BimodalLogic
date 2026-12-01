# ProofMode

Second proofs written in the derivation proof mode, one module per fragment, each paired by
`reprove` with the registered statement it proves. The hand proof stays where it is: a row here
is an *additional* proof of a statement the library already proves, never a replacement, and
`BimodalLib/INDEX.md`'s `## Second proofs` section counts them.

These rows exist to be *measured*. Each carries a diagnostic record saying whether the mode's own
rules closed it, whether leaf automation was needed, whether a term-mode escape was needed, or
whether it did not close — and, in the last three cases, which failure class applies. The lengths
are derived, not asserted; see `docs/reference/diagnostics.md`.

| Path | Description |
|------|-------------|
| `Complete.lean` | Every entry module, and the build invariants over the whole set: the no-citation check, the reporting-only descent partition, and a negative control for each |
| `Boolean/` | Scripts for statements with no modal and no temporal operator |
| `ModalBoolean/` | Scripts for statements whose operators are modal |
| `TemporalBoolean/` | Scripts for statements whose operators are temporal and which name no modal operator |
| `ModalTemporalBoolean/` | Scripts for statements with both families |

## A script may not cite the proof it is measured against

A script that cites its own reference proof is not a second proof, and `reprove X as Y := X`
compiles clean: the command enforces the statement's *type* and nothing about the proof's
provenance, while the reference is unavoidably in scope. `Complete.lean` therefore checks the
elaborated value's `getUsedConstants` set, which separates the two cases, and carries a
deliberately citing declaration asserted to be *rejected* — so a check that silently stopped
firing cannot pass as green.

The ban is a **list of modules**, `bannedNamespaces`, not a single namespace: a script may cite
neither its own paired statement nor any declaration under one of the modules the statements are
drawn from, because citing a lemma that restates the reference is the same evasion as citing the
reference. Two omissions from that list are deliberate and recorded on it:
`FormalSystem.Theorems.Propositional`, because `lleft` and `lright` emit `orIntroL` / `orIntroR`
into an honest script's own value, and `FormalSystem.ProofSystem.DerivedAxioms`, because the
paired-statement ban already covers a script whose statement lives there.

## What each invariant certifies, and what it does not

Two invariants run over the same set of paired scripts, and they answer different questions.

| Invariant | Certifies | Does **not** certify |
|-----------|-----------|----------------------|
| `assert_no_reference_citation` | the author cited nothing banned — **directly** | that the derivation is independent of the reference proof |
| `report_reference_descent` | whether each script's **transitive** closure reaches its paired statement | nothing; it reports and never fails |

The gap between them is the one that matters for a measurement. A script whose tactic emits a
proof-mode rule that itself descends from the registered statement cites nothing directly, passes
the citation check, and is nevertheless a repackaging of the derivation it is measured against.
`report_reference_descent` walks each script's whole constant closure and splits the set in two:

- **independent** — the closure does not reach the paired statement. The length comparison on
  such a row is an adequacy result about the mode's reach.
- **ancestor** — the closure does reach it. The row measures how well the mode *packages* a
  derivation the library already has, which is a smaller and different claim, and it carries no
  brevity conclusion.

An ancestor row is **deliberate**, not a defect: several linear-time rules have no other
registered home, so refusing them would leave those rules unexercised. That is why the descent
command logs and never throws. Its negative control is `assert_reference_descent`, in the same
shape `assert_reference_citation` has: a walk that silently stopped descending would report every
script as independent, and a report would read that as reach.

The walk is bounded by an explicit `descentFuel`, counted in frontier pops. Exhausting it is a
**third reported outcome**, never a collapse into "did not reach" — a silent `false` from an
exhausted walk would read as independence, and so as adequacy.

*Last verified: 2026-12-01*
