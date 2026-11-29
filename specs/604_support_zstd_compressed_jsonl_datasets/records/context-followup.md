# Follow-up: compressed-dataset context file belongs to another repository

The research report for this task recommended authoring a context file at
`context/project/lean4/patterns/compressed-dataset-io.md`. That file is **not** authored here,
and the reason is a siting constraint rather than a scope judgment.

## Why not here

`.claude-extensions.json` resolves the lean extension's `source_dir` to
`/home/benjamin/.config/nvim/agent-system/extensions/lean` — a different repository, whose source
store is not on this filesystem. `agent-system/extensions/` does not exist in this repository at
all (verified: `ls agent-system/extensions/` → No such file or directory). Per
`rules/source-store-deploy-boundary.md`'s **Task Siting** subsection, a task whose declared edit
target is a source-store path must be created in the repository whose local filesystem actually
contains that `source_dir`. Writing the file under `.claude/**` here would be wiped by the next
deploy and would mask the divergence rather than fix it.

## What the follow-up task should carry

The two measured facts worth recording in that context file, both established by this task:

### 1. Lean can pipe through `zstd`, and deliberately does not

Compiled `IO.Process` read and write probes both exited 0, so a Lean executable *can* stream a
compressed dataset. Nothing does, and nothing should: every `IO.FS` reader under `BimodalTools/`
and `Tests/BimodalToolsTest/` was enumerated and none reads a large dataset. The roadmap gate
clause "with the Lean executables reaching compressed data" is therefore discharged by an
**absence**, not by work — there is no Lean-side reader for compressed bytes to reach. A future
reader of that gate should read the clause as satisfied by that finding rather than skipped.

### 2. A single zstd frame is neither seekable nor appendable

`zstd -l data/bmlogic-c7.jsonl.zst` reports 1 frame, 0 skips, 152 MiB → 16.1 GiB, 108.705x,
XXH64. Two consequences that shape every design decision around it:

- **Generators keep writing plain `.jsonl`.** Writing `.jsonl.zst` directly from
  `dataset_generator` is technically proven but was rejected: the non-appendable single frame
  would destroy the checkpoint plus append-mode resume that carried the 9-hour c7 run to
  completion. Compression runs *after* validation passes instead.
- **A `.jsonl.zst` artifact means COMPLETE, never resumable.** `detect_resume` in
  `scripts/run_dataset_generation.sh` now says so explicitly and refuses to regenerate over one
  without `--force-compressed-overwrite`, because resume is structurally impossible rather than
  merely inadvisable.

### 3. `zstd` refuses to read a symbolic link without `-f`

Not in the research report; discovered during implementation. `zstd -dcq -- <symlink>` prints
`Warning : <path> is a symbolic link, ignoring` and exits 1, even for `-dc` where no output file
exists. Any resolve-and-stream helper that reads through a symlink layer therefore needs
`-dcqf`. Python's `zstandard` route has no such restriction, since `open()` follows symlinks, so
the asymmetry lives in the CLI alone.

## Where the implementation lives

- `scripts/lib/dataset_io.py` — `resolve_dataset_path`, `dataset_exists`, `open_dataset`,
  `count_records`
- `scripts/run_dataset_generation.sh`, `scripts/export-training-data.sh` — the inline shell
  counterpart (`dataset_resolve`, `dataset_stream`, `dataset_scan`)
