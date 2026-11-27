# Inherited Spawn Analysis

The blocker analysis that produced this record lives with its parent:

`specs/960_proof_mode_split_shared_test_and_guide_files/reports/02_spawn-analysis.md`

It establishes the import cycle and rules out both first-pass candidate resolutions. It is NOT
the design research this record owes -- the purity criterion, the proof-device placement rule,
the classification of `gWeaken`, and the resulting import DAG are all still open.

The operator ruling binding this record's scope is in
`specs/960_proof_mode_split_shared_test_and_guide_files/.decisions.json`: design the most
virtuous solution regardless of implementation cost, aiming for an elegant long-term foundation,
because the ruling fixes the import direction for the whole proof-mode tree and fourteen other
open proof-mode records file their work into this layout.
