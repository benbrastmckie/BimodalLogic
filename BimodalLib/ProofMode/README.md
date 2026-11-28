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
| `Complete.lean` | Every entry module, and the build invariants over the whole set: the no-citation check and its negative control |
| `Boolean/` | Scripts for statements with no modal and no temporal operator |
| `ModalBoolean/` | Scripts for statements whose operators are modal |
| `ModalTemporalBoolean/` | Scripts for statements with both families |

## A script may not cite the proof it is measured against

A script that cites its own reference proof is not a second proof, and `reprove X as Y := X`
compiles clean: the command enforces the statement's *type* and nothing about the proof's
provenance, while the reference is unavoidably in scope. `Complete.lean` therefore checks the
elaborated value's `getUsedConstants` set, which separates the two cases, and carries a
deliberately citing declaration asserted to be *rejected* — so a check that silently stopped
firing cannot pass as green.

*Last verified: 2026-11-28*
