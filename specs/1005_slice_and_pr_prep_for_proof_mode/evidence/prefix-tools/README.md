# Prefix tools

The scripts that materialised and built each stack prefix of `.slice-plans/proof-mode.json`. They
ran from a scratch directory and carry its absolute paths; they are kept as a record of the
method, not as a maintained tool.

- `prefix.py` resolves each slice with the same `git diff --name-status -z` call and the same
  (status, path) overlay as `slice-series.sh build`, writes one tree per prefix through a private
  index, and fails if any slice sees a rename record, if bash-style assignment and git-glob
  measurement disagree on a slice's paths, if a rename source is left behind, or if the last
  prefix differs from the work ref outside `specs/` and `.slice-plans/`.
- `sync.sh` moves a scratch repository (objects borrowed from the checkout through
  `objects/info/alternates`) to a prefix tree and re-seeds its `.lake/build` from a copy of the
  work ref's build, so that each prefix compiles only what differs.
- `unrooted.py` lists changed modules no library or executable root names yet at that prefix, so
  they can be built explicitly.
- `steps.py` extracts the twelve check steps from the prefix's own workflow file, verbatim.
- `run.sh` runs the compile steps and the check steps and writes one result line per step;
  `go.sh` and `seq.sh` drive it over one prefix or several.
