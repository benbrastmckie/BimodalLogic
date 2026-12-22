# TemporalBoolean

Proof-mode scripts for registered statements whose operators are temporal and which name no
modal operator.

| Path | Description |
|------|-------------|
| `Base.lean` | Scripts for the base frame class: the linearity block in all four `llinearity cases` shapes, and the Until/Since introduction, contraction and expansion rule homes beside them |
| `Connect.lean` | Scripts for the base frame class that are independent of the rules they invoke, so these rows carry the length comparison |
| `Perpetuity.lean` | Scripts for the `Perpetuity` supporting lemmas whose statements are temporal only, which gate one's report assigned here by name: the `△` double-negation pair, the future and past K-distribution pair, and the temporal duality step |
| `ZTime.lean` | Scripts for the integer-time frame class: the one-step expansion pair, the Z1 backward-induction schema, the discreteness witness, the no-blocking-triple schema, and the unfolding table's forward half |

Every entry in this directory carries a **tier**, computed by `report_reference_descent` in
`../Complete.lean` and never asserted by hand: tier I when the script's transitive constant
closure does not reach the statement it is a second proof of (an adequacy result, carrying the
length comparison), tier II when it does (packaging a derivation the library already has,
carrying no brevity conclusion). A tier-II row is deliberate — several linear-time rules were
proved *from* these statements, so these statements are the only registered homes those rules
have. See `../README.md` for what each invariant certifies and `docs/development/proof-mode-adequacy-temporal.md`
for the measurement.

*Last verified: 2026-11-29*
