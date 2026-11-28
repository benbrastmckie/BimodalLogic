#!/usr/bin/env bash
# check-module-invariants.sh
#
# Phase-gate harness for the Lean source tree. Turns "the reorganization did not
# break anything" into a single command with a non-zero exit on any failure.
#
# Checks:
#   B0  Boneyard exclusion self-test (the single archive must be found and excluded)
#   B1  `Boneyard` appears in neither lakefile.toml nor the root aggregator
#       FormalSystem.lean -- the archive is outside the build description
#   B2  No live .lean under FormalSystem/, Tests/, BimodalTools/ or BimodalLib/ imports
#       `Boneyard.*`
#   B3  No .lean under FormalSystem/ imports `BimodalTools.*` or `BimodalLib.*`, and the
#       library root names neither -- both splits are one-way. The converse directions
#       (BimodalTools -> FormalSystem, BimodalLib -> FormalSystem) are sanctioned and
#       deliberately ungated.
#   C1  `lake build` exits 0
#   C2  `#print axioms` for the four flagship theorems matches the recorded baseline
#       The baseline also pins both of the sliced subtree's LIMIT families -- the finite-width
#       refutation and the finite-carrier one. A refutation whose axiom set changed silently
#       would be a different claim about a different foundation, and the finite-carrier witness is
#       `⊡`-free, so its axiom set is what a claim about the BASE language rests on. The
#       finite-carrier module's `θ_eq_ofFormula` is deliberately absent: it is proved by `decide`
#       and depends on no axioms at all, so `#print axioms` reports no `depends on axioms` line for
#       it and a baseline line would never match.
#   C3  ZERO structural `sorry`, asserted BY CONTENT (never by line number)
#   C4  Every `import FormalSystem.*` / `import BimodalTest.*` resolves to a real file
#   C5  Every module-shaped `FormalSystem.*` path in non-specs markdown resolves
#   C6  Known-unreachable live modules still compile (rot guard); also reports how
#       many declarations and lines those modules carry outside the build graph
#   C7  Live inventory (informational, never asserted)
#   C8  Aggregator convention: sibling `X.lean` beside `X/`, no `X/X.lean`
#       Walked parents: FormalSystem/, FormalSystem/Metalogic/, FormalSystem/Syntax/,
#       FormalSystem/Semantics/
#   C9  Zero task-number citations under FormalSystem/, lakefile.toml, README.md,
#       and scripts/
#   C10 Zero references to the pre-relocation docs/latex/typst paths
#   C11 Every import inside Boneyard/ resolves, or is waived
#   C12 Every slash-shaped source path in docs/ + README.md resolves
#   C13 Every relative markdown link in docs/ + README.md resolves
#   C14 Documented axiom/sorry counts match the tree -- in docs/, README.md AND
#       FormalSystem/**/*.lean docstrings; and the axiom set of every declaration
#       C2 does not cover matches its baseline, including every subject of a
#       SORRY-FREE claim in FormalSystem/Metalogic.lean
#   C15 Every paper-anchor citation in live scope resolves against the pinned
#       record (manifest row, or an explicit KNOWN-ANCHORS row); and, as a second
#       independent assertion, every docs/theorem-index.md row carries its anchor
#       (or the literal `Paper: —` plus a reason) at the declaration itself
#   C16 Batteries env_linter batch (simpNF, docBlame, unusedArguments, ...) has no
#       finding beyond scripts/nolints.json's grandfathered baseline; dupNamespace
#       reported via a live textual (namespace-nesting) approximation, never gated
#   C17 Dead-declaration scan: base identifiers with zero occurrences outside their
#       own declaring line, across FormalSystem/ + Tests/ + repo-wide markdown +
#       typst/**/*.typ + scripts/*.sh. Comment-aware, and excludes three classes
#       reachable without naming them (`instance`, simp-set-attributed,
#       FormalSystem/Examples/); Boneyard-only-referenced rows are split out as a
#       sub-count (REPORTED, never gated -- see the full counting rule at the check)
#   C18 Duplicated prose across README.md, FormalSystem/README.md,
#       FormalSystem/Metalogic/README.md and FormalSystem/Metalogic.lean, at two
#       granularities: whole paragraphs, and sentences of 15+ words
#       (REPORTED, not gated)
#   C19 Docstring-coverage floor (90%), G-12 heuristic refined with a /-!
#       section-comment credit (REPORTED, not gated; 90% floor, never fails)
#   C20 file.lean:NNN citations: tier 1 gates any that is out of range or lands
#       on a blank line (repo-wide); tier 2 reports any at all in
#       publication-facing scope, gated by ENFORCE_C20=1; a third assertion gates any
#       citation that NAMES a declaration but lands outside that declaration's span
#       (the wrong-declaration defect a shifted citation produces and tier 1 cannot
#       see), against a recorded baseline, and prints the name-less residual
#   C21 Every declaration named in FormalSystem/MainResults.lean is axiom-pinned by
#       C2 or C14 -- a subset assertion over the two existing baselines, NOT a third
#       baseline
#   C22 The two deliberately-duplicated `allAxiomNames` lists agree
#   C23 Naming regressions: zero live `lemma`, no Uppercase_x name outside the two
#       recorded classes, no new outer-shadows-inner bare-declaration pair. Computed
#       by EXTENDING C16's namespace walker, not by a fourth scanner
#   C24 Every module in the FormalSystem root closure transitively imports
#       FormalSystem.Init, via `lake exe checkInitImports` -- the root file is the
#       single place repository-wide linter options and tactic imports are
#       inherited from, so a module with no path to it silently opts out
#   C25 Every `lean_exe` root declared in lakefile.toml compiles -- the root list
#       is scraped at run time, so a newly declared executable is covered the day
#       it is added and there is no list to forget
#   C25N Every `lean_exe` root is named PascalCase(target)Main; no other live module ends in Main
#   C26 No live `def`/`abbrev` name carries a non-trailing underscore, and every
#       in-source `nolint` attribute is on scripts/nolint-attribute-allowlist.txt --
#       both read from the SOURCE TEXT, never an imported environment
#   C27 Every live `#check`/`#eval`/`#print`/`#reduce`/`dbg_trace` line in
#       FormalSystem/ is on scripts/debug-artifact-allowlist.txt with an exact
#       per-file count and a reason; comment-aware (docstring usage blocks are
#       documentation), unlike cslib's plain pre-pr-check.sh grep
#   C28 No file's compiler-warning count exceeds its scripts/warning-budget.txt
#       baseline, measured build-free from Lake's own trace store so the check
#       runs under --no-build exactly as it does in a full pass -- C16's
#       env_linter is a declaration linter and never sees a compiler warning,
#       so the two checks cover disjoint sets
#   C29 Every live `set_option linter.* false` under FormalSystem/, Tests/ and
#       scripts/ carries a `--` comment block directly above it -- above any
#       stacked `set_option ... in` -- whose text names the linter it disables;
#       matched on COMMENT-MASKED text, so a suppression quoted in a docstring or
#       commented out is not one. No companion allow-list: the reason lives at the
#       site, where it moves with the code it covers
#   C30 Zero blanket linter suppressions and zero unscoped heartbeat budgets: every live
#       `set_option linter.X v` and every `set_option <...maxHeartbeats...> N` under
#       FormalSystem/, Tests/ and scripts/ is declaration-scoped (`... in`), the one
#       exception being the long-file baseline `set_option linter.style.longFile N`
#       (N > 0). Comment-masked like C29; zero baseline, no allow-list
#   C31 Every `[key]` cited inside a `## References` / `### References` block of a live
#       .lean docstring under FormalSystem/, BimodalTools/ and Tests/ resolves in the
#       repository-root references.bib; bib entries cited by no .lean and no .typ file
#       are REPORTED, never gated
#   C32 Every relative markdown link inside a live .lean comment under FormalSystem/,
#       BimodalTools/ and Tests/ resolves on disk relative to the citing file; a
#       path-shaped target filter keeps inline mathematics (`[z_0, z_1](x, y)`) out
#   C33 The repository-root FormalSystem.lean is byte-for-byte what
#       `lake exe mk_all --lib FormalSystem` would generate: one sorted `import` line per
#       .lean file under FormalSystem/, nothing else; scanned build-free, so it runs under
#       --no-build and therefore in CI
#   C34 No constraint-independence claim over a bundling class. C34a (enforced): a
#       `Constraints consumed:` marker omitting a constraint sits over no binder that
#       supplies it, unless it DELEGATES to a declaration carrying the identical list
#       and no such binder, or RE-EXPORTS one field of the class as its whole proof
#       term with a marker naming exactly that field. C34b (enforced): every
#       bracketed-binder declaration whose docstring reads as a constraint claim
#       carries a marker line. Bracketed-binder
#       only, so an `IsRegular`-CONCLUDING declaration is out of scope; comment-masked,
#       so the marker's own explanatory prose is not a self-failure. An ungated census
#       of the binder population prints at every run
#   C35 scripts/lean-citation-manifest.json is byte-current: every fully qualified
#       declaration name in scripts/lean-citation-seeds.txt still resolves to exactly one
#       declaration, at the file, keyword line and span the committed manifest records.
#       C20's live scope is this repository's own files, so a cross-repository citation
#       table was read by nothing and drifted by +38 lines; this check reads a GENERATED
#       view instead. Build-free, so it runs under --no-build and therefore in CI
#   C36 NON-VACUITY with a COVERAGE-LIMIT GUARD, in the vocabulary of Beer, Ben-David,
#       Eisner and Rodeh (2001). C36a (every mode): every `def Certifies` / `def
#       PlusCertifies` under FormalSystem/Metalogic/Decidability/ has a `witness` row in
#       scripts/certificate-witness-inventory.txt whose declaration exists, states the
#       predicate on a CLOSED term (an existence theorem is not a witness) and is
#       axiom-pinned by C2 or C14; every `coverage-limit` row -- a refutation recording
#       what the lasso-based class provably cannot certify -- exists and is pinned too; a
#       row naming a vanished declaration FAILS as stale. C36b (full mode only): each
#       witness row's INTEREST EXPRESSION evaluates `true` against the built library, so
#       every claimed clause kind is in the closure AND occupies a label of the witness --
#       the clause AFFECTS the verdict, and the class is not inhabited by ANTECEDENT
#       FAILURE alone. An ungated census prints at every run
#   C37 CLAUSE-SHAPE CHECK: every def/abbrev/structure/class under the three certificate
#       roots (PlusWitnessFamily/, PlusSlicedCertificate/, WitnessFamily/) whose
#       COMMENT-MASKED body contains a biconditional has a reviewed row in
#       scripts/clause-shape-allowlist.txt with verdict INTENDED | RESIDUAL | OUT-OF-SHAPE
#       and a reason anchor that still resolves on the tree; an unlisted hit FAILS as
#       unreviewed, a row with no hit FAILS as stale, a row whose anchor is gone FAILS --
#       which is what turns a RESIDUAL row's reflexivity or residue declaration vanishing
#       into a visible FAIL rather than a silent pass. The verdict is the recorded human
#       judgement; the check asserts existence of hit, row and anchor, never the verdict.
#       An ungated census (hits per root, verdict counts, reflexive-relation roster)
#       prints at every run. Build-free, so it runs under --no-build and therefore in CI
#   C38 PURITY of the ModalTemporalBoolean scope rules: every declaration of
#       FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean and
#       PlusModalTemporalBoolean.lean is classified, by its RESULT TYPE alone (never a
#       comment or docstring heading), as a closed schema (empty context) or a contextual
#       rule (non-empty context); no contextual rule's CONCLUSION may name a Boolean-family
#       connective (`.imp`/`.and`/`.or`/`.iff`/`.neg`/`.top`/`.bot` or their notation forms),
#       while a closed schema is unconstrained and a premise is never read. Build-free, so
#       it runs under --no-build and therefore in CI. An `C38_FILES` env override points the
#       scan at scratch copies instead, for a territory-safe negative test; the override
#       mode never prints a `PASS` line. Anti-silence (exit 2, not suppressed by
#       ENFORCE_C38=0): zero files read, zero spans, zero contextual rules classified, an
#       unclassifiable judgment-shaped result type, or a misjudged fixture
#   C9D Task-number citations under docs/ (enforced)
#   INV Every `<!-- BEGIN GENERATED: inventory -->` block in the tree is current
#
# Every filesystem traversal excludes the archive via `-not -path '*/Boneyard/*'`.
# The archive was consolidated into a single tree at `Boneyard/`; the
# former second archive at `Metalogic/WeakCanonical/Kamp/Boneyard/` (63 files /
# 29,256 lines) now lives at `Boneyard/Kamp/KampWeakCanonical/`. B0 asserts the
# directory count is exactly 1, so a second archive reappearing anywhere under
# `FormalSystem/` fails the gate instead of silently splitting the counts again --
# which is what happened before, and is why the name glob (not a path prefix) is
# what the traversals filter on.
#
# Usage:
#   bash scripts/check-module-invariants.sh            # all checks
#   bash scripts/check-module-invariants.sh --no-build # skip C1/C2/C6/C16/C24/C25/C36b (fast structural pass)
#   bash scripts/check-module-invariants.sh --emit-inventory          # rewrite generated inventory blocks
#   bash scripts/check-module-invariants.sh --emit-inventory --check  # fail if a rewrite would change a byte
#
# Companion files:
#   scripts/module-invariants-manifest.txt   known-unreachable live modules (C6)
#   scripts/module-invariants-allowlist.txt  pre-existing unresolved md paths (C5)
#   scripts/boneyard-import-waivers.txt    unrepairable archived imports (C11)
#   scripts/markdown-slash-path-allowlist.txt  hypothetical slash paths (C12)
#   scripts/markdown-link-allowlist.txt        link-syntax-illustration files (C13)
#   docs/reference/paper-definitions-of-record.md       pinned paper anchors + known-anchor rows (C15)
#   scripts/nolints.json                       grandfathered env_linter findings (C16)
#   scripts/c16-roots-baseline.txt             per-root/module/linter env_linter ceilings over every other lakefile root (C16)
#   scripts/c16-roots-unmeasurable.txt         lakefile roots the C16 root sweep cannot currently measure, with reasons
#   scripts/nolint-attribute-allowlist.txt     reviewed in-source nolint attributes (C26)
#   scripts/debug-artifact-allowlist.txt       allow-listed live debug directives (C27)
#   scripts/warning-budget.txt                 per-file compiler-warning baseline (C28)
#   scripts/c20-declaration-baseline.txt       recorded wrong-declaration citations still to repair (C20)
#   scripts/c20-residual-baseline.txt          per-citer residual/unverifiable ceilings (C20)
#   references.bib                             the single bibliography every block-scoped key resolves in (C31)
#   scripts/certificate-witness-inventory.txt  interesting-witness and coverage-limit rows per certificate class (C36)
#   scripts/clause-shape-allowlist.txt         reviewed biconditional clauses under the certificate roots, with verdicts (C37)

set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT" || exit 1

MANIFEST="scripts/module-invariants-manifest.txt"
ALLOWLIST="scripts/module-invariants-allowlist.txt"
WAIVERS="scripts/boneyard-import-waivers.txt"
SLASH_ALLOWLIST="scripts/markdown-slash-path-allowlist.txt"
LINK_ALLOWLIST="scripts/markdown-link-allowlist.txt"

# scripts/lib/ is on sys.path for the python passes below; keep the tree clean.
export PYTHONDONTWRITEBYTECODE=1

RUN_BUILD=1
[ "${1:-}" = "--no-build" ] && RUN_BUILD=0

# ---------------------------------------------------------------------------
# --emit-inventory: the generated-count owner
#
# Hand-maintained module inventory tables drift the moment a file is added,
# split or renamed, and nothing in the tree noticed: 40 of 72 per-file line
# counts were wrong when this mode was written, and one README listed five files
# that had moved to another directory. Counts are therefore machine-owned. A
# markdown file opts in by wrapping its table in
#
#     <!-- BEGIN GENERATED: inventory dir=FormalSystem/Automation -->
#     ... table ...
#     <!-- END GENERATED -->
#
# and this mode rewrites every column except the hand-written trailing one.
#
# Marker options (all optional except dir=):
#   dir=<path>              directory the inventory covers, repo-relative
#   rows=loose|subdirs|both|totals
#                           which rows to emit (default both); `totals` emits the
#                           live/archived file and line rollup for dir= instead
#                           of a per-file listing. When dir= is the archive itself
#                           -- any path with a `Boneyard` component -- `totals`
#                           emits ARCHIVE-shaped rows instead of live-shaped ones:
#                           archived file count, archived line count, top-level
#                           subdirectory count, and the repository's
#                           archive-directory count (the same figure B0 asserts).
#                           Live-shaped rows would be a category error there: with
#                           dir=Boneyard the "live" and "archived"
#                           sets are the same files, so the block would label
#                           archived code as live.
#   empty=skip|include      whether a subdirectory with no `.lean` members gets a
#                           subdirs row (default skip). The archive's README-only
#                           tombstone subtrees are real inventory entries -- the
#                           code was deleted and the README retained as the
#                           historical record -- so the archive's table sets
#                           `empty=include` and they are listed with a zero count
#                           rather than silently dropped.
#   filter=all|aggregators|non-aggregators
#                           restrict the loose rows; an aggregator is a loose
#                           `X.lean` with a sibling directory `X/` (default all)
#   cols=lines|files-lines  one numeric column (lines) or two (file count then
#                           line count, for directory-shaped tables)
#   desc=yes|no             emit the trailing hand-written column (default yes)
#   link=yes|no             render a subdirectory row as a link to its README
#                           when one exists (default no)
#   sort=name|lines-desc    row order (default name)
#
# The trailing column is HAND-WRITTEN and survives regeneration: rows are keyed
# on the file or directory name, so an existing description is carried across
# verbatim, and a GFM-escaped `\|` inside a cell is preserved as cell content
# rather than read as a cell boundary. A newly-appeared file gets
# `<!-- TODO: add description -->`; a row whose file no longer exists is
# dropped. A row naming a file outside the scanned directory
# (`../FormalSystem.lean`) is kept as a pinned row with its numbers refreshed,
# as long as the path still resolves.
#
# A table that is deliberately NOT generated -- one ordered by the layering rather
# than alphabetically, or carrying no counts at all -- registers itself instead with
#
#     <!-- INVENTORY: hand-maintained (dir=FormalSystem/Semantics) -->
#
# placed immediately above it. Registration buys exemption from generation, never
# from being checked: this mode still asserts that such a table has a row for every
# live file and subdirectory and no row for anything else.
#
# Two modes:
#   --emit-inventory           rewrite every registered block in place
#   --emit-inventory --check   exit non-zero if a rewrite would change a byte
#
# Only --check belongs in CI. The writer is a developer command.
if [ "${1:-}" = "--emit-inventory" ]; then
  EMIT_CHECK=0
  if [ "${2:-}" = "--check" ]; then EMIT_CHECK=1; fi
  export EMIT_CHECK
  python3 - <<'PYEOF'
import os, re, sys

sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_loose_files, live_subdirs, live_files, line_count, classify_lines

CHECK = os.environ.get("EMIT_CHECK") == "1"

BEGIN_RE = re.compile(r'^<!--\s*BEGIN GENERATED:\s*inventory\s*(?P<opts>[^>]*?)\s*-->\s*$')
END_RE = re.compile(r'^<!--\s*END GENERATED\s*-->\s*$')
HAND_RE = re.compile(r'^<!--\s*INVENTORY:\s*hand-maintained\s*\(dir=(?P<dir>[^)\s]+)\)')
SEP_CELL_RE = re.compile(r'^:?-{2,}:?$')
LINK_RE = re.compile(r'^\[(?P<label>.*)\]\((?P<href>[^)]*)\)$')
TODO_DESC = "<!-- TODO: add description -->"


def markdown_targets():
    """Every markdown file the generator is allowed to touch.

    `Boneyard` is deliberately NOT pruned here, although every *source* traversal
    in this harness excludes it by name. The archive's README owns the archive's
    own counts, and pruning it made that README the one README in the tree whose
    numbers were hand-typed and ungated -- which is exactly how three mutually
    disagreeing archive file counts came to ship. Walking it costs nothing on a
    tree with no markers: this walk gains the archive's markdown files, and only
    the ones that actually carry a BEGIN GENERATED or INVENTORY marker do any work.
    """
    out = []
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs
                   if d not in (".git", "specs", ".claude", ".lake", "node_modules")]
        for f in files:
            if f.endswith(".md"):
                out.append(os.path.normpath(os.path.join(root, f)))
    return sorted(out)


def parse_opts(raw):
    opts = {}
    for tok in raw.split():
        if "=" in tok:
            k, v = tok.split("=", 1)
            opts[k] = v
    return opts


def split_row(line):
    body = line.strip()
    if not body.startswith("|"):
        return None
    body = body[1:]
    if body.endswith("|"):
        body = body[:-1]
    return [c.strip() for c in re.split(r"(?<!\\)\|", body)]


def row_key(cell):
    cell = cell.strip()
    m = LINK_RE.match(cell)
    if m:
        cell = m.group("label").strip()
    return cell.strip("`").strip()


def is_separator(cells):
    return bool(cells) and all(SEP_CELL_RE.match(c.replace(" ", "")) for c in cells if c != "")


def is_archive_base(directory):
    """True when `directory` is itself the archive, or lives inside it.

    Tested on the directory NAME, never a path prefix -- the same rule ADR-005
    fixed and B0 asserts. A scan rooted at the archive must not describe its
    contents as live: `live_files` only prunes subdirectories *named* Boneyard,
    so with dir=Boneyard it returns all 168 archived files and would
    label every one of them live.
    """
    parts = os.path.normpath(directory).split(os.sep)
    return "Boneyard" in parts


def archive_dir_count(root="."):
    """Directories named `Boneyard` anywhere under `root` -- the figure B0 asserts.

    Rooted at the repository, not at `FormalSystem`: the archive sits at the
    repository root now, so a walk from the library tree would find none of it
    and the archive README's "Archive directories in the repository" row would
    regenerate as 0 -- turning `INV --check` red for a reason that has nothing
    to do with the inventory being stale.
    """
    n = 0
    for _r, dirs, _f in os.walk(root):
        dirs[:] = [d for d in dirs if d not in (".lake", ".git")]
        n += sum(1 for d in dirs if d == "Boneyard")
    return n


def scan(directory, opts):
    """Return [(key, [numeric cells...], link_target_or_None)] for `directory`."""
    rows = opts.get("rows", "both")
    filt = opts.get("filter", "all")
    cols = opts.get("cols", "lines")
    want_link = opts.get("link", "no") == "yes"
    keep_empty = opts.get("empty", "skip") == "include"

    subdir_names = {os.path.basename(p) for p in live_subdirs(directory)}
    out = []
    if rows == "totals":
        if is_archive_base(directory):
            archived = live_files(directory, ".lean")
            out.append(("Archived `.lean` files", ["{:,}".format(len(archived))], "literal"))
            out.append(("Archived lines",
                        ["{:,}".format(sum(line_count(f) for f in archived))], "literal"))
            out.append(("Top-level subdirectories",
                        ["{:,}".format(len(live_subdirs(directory)))], "literal"))
            out.append(("Archive directories in the repository",
                        ["{:,}".format(archive_dir_count())], "literal"))
            return out
        live = live_files(directory, ".lean")
        archived = [f for f in
                    (os.path.join(r, n)
                     for r, _d, ns in os.walk(directory) for n in ns)
                    if f.endswith(".lean") and (os.sep + "Boneyard" + os.sep) in f]
        code_total = comment_total = 0
        for f in live:
            c, k = classify_lines(f)
            code_total += c
            comment_total += k
        out.append(("Live `.lean` files", ["{:,}".format(len(live))], "literal"))
        out.append(("Live lines of code", ["{:,}".format(code_total)], "literal"))
        out.append(("Live comment lines", ["{:,}".format(comment_total)], "literal"))
        if archived:
            out.append(("Archived `.lean` files", ["{:,}".format(len(archived))], "literal"))
            out.append(("Archived lines",
                        ["{:,}".format(sum(line_count(f) for f in archived))], "literal"))
        return out
    if rows in ("loose", "both"):
        for path in live_loose_files(directory, ".lean"):
            name = os.path.basename(path)
            stem = name[:-len(".lean")]
            is_agg = stem in subdir_names
            if filt == "aggregators" and not is_agg:
                continue
            if filt == "non-aggregators" and is_agg:
                continue
            nums = ["{:,}".format(line_count(path))]
            if cols == "files-lines":
                nums = ["1"] + nums
            out.append((name, nums, None))
    if rows in ("subdirs", "both"):
        for sub in live_subdirs(directory):
            members = live_files(sub, ".lean")
            if not members and not keep_empty:
                continue
            key = os.path.basename(sub) + "/"
            total = sum(line_count(m) for m in members)
            if cols == "files-lines":
                nums = [str(len(members)), "{:,}".format(total)]
            else:
                nums = ["—"]
            link = None
            if want_link and os.path.isfile(os.path.join(sub, "README.md")):
                link = os.path.basename(sub) + "/README.md"
            out.append((key, nums, link))
    return out


def render_block(opts, existing_lines):
    directory = opts.get("dir")
    if not directory:
        raise SystemExit("emit-inventory: BEGIN marker has no dir= option")
    if not os.path.isdir(directory):
        raise SystemExit("emit-inventory: dir=%s does not exist" % directory)
    cols = opts.get("cols", "lines")
    want_desc = opts.get("desc", "yes") != "no"
    ncols = (2 if cols == "files-lines" else 1) + 1 + (1 if want_desc else 0)

    header = None
    sep = None
    descriptions = {}
    order = []
    for ln in existing_lines:
        cells = split_row(ln)
        if cells is None or len(cells) < 2:
            continue
        if is_separator(cells):
            sep = ln.rstrip()
            continue
        if header is None and not order:
            header = ln.rstrip()
            continue
        key = row_key(cells[0])
        if want_desc:
            descriptions[key] = cells[-1].strip() if len(cells) >= ncols else TODO_DESC
        order.append(key)
    if header is None:
        header = "| File | Lines |" + (" Description |" if want_desc else "")
    if sep is None:
        sep = "|------|------:|" + ("-------------|" if want_desc else "")

    scanned = scan(directory, opts)
    scan_keys = {k for k, _, _ in scanned}

    # Pinned rows: an existing row naming a path outside the scan that still
    # resolves (e.g. `../FormalSystem.lean`) is kept, with its numbers refreshed.
    pinned = []
    for key in order:
        if key in scan_keys or key.endswith("/"):
            continue
        resolved = os.path.normpath(os.path.join(directory, key))
        if os.path.isfile(resolved):
            nums = ["{:,}".format(line_count(resolved))]
            if cols == "files-lines":
                nums = ["1"] + nums
            pinned.append((key, nums, None))

    rows = pinned + scanned
    if opts.get("sort") == "lines-desc":
        def size_of(r):
            raw = r[1][-1].replace(",", "")
            return int(raw) if raw.isdigit() else -1
        rows = sorted(rows, key=lambda r: (-size_of(r), r[0]))

    out = [header, sep]
    for key, nums, link in rows:
        if link == "literal":
            # A rollup row: the first cell is a metric name, not a path.
            label = key
        elif link:
            label = "[`%s`](%s)" % (key, link)
        else:
            label = "`%s`" % key
        cells = [label] + nums
        if want_desc:
            cells.append(descriptions.get(key, TODO_DESC))
        out.append("| " + " | ".join(cells) + " |")
    return out


def audit_hand_maintained(target, lines):
    """A table registered as hand-maintained must still be exhaustive.

    Registration buys exemption from *generation* (a deliberate reading order, no
    line counts), never from being checked: the failure mode a hand table has left
    is a file that appeared or moved and never made it into the list.
    """
    problems = []
    for i, ln in enumerate(lines):
        m = HAND_RE.match(ln.strip())
        if not m:
            continue
        directory = m.group("dir")
        j = i
        while j < len(lines) and not lines[j].strip().startswith("|"):
            j += 1
        have = set()
        while j < len(lines) and lines[j].strip().startswith("|"):
            cells = split_row(lines[j])
            if cells and not is_separator(cells):
                have.add(row_key(cells[0]))
            j += 1
        want = {os.path.basename(f) for f in live_loose_files(directory, ".lean")}
        want |= {os.path.basename(d) + "/" for d in live_subdirs(directory)
                 if live_files(d, ".lean")}
        for missing in sorted(want - have):
            problems.append("%s: %s is live but has no row" % (target, missing))
        for phantom in sorted(k for k in have - want if k.endswith((".lean", "/"))):
            problems.append("%s: row `%s` names nothing live" % (target, phantom))
    return problems


changed = []
hand_problems = []
for target in markdown_targets():
    with open(target, encoding="utf-8") as fh:
        lines = fh.read().split("\n")
    hand_problems.extend(audit_hand_maintained(target, lines))
    out = []
    i = 0
    touched = False
    in_fence = False
    while i < len(lines):
        if lines[i].lstrip().startswith("```"):
            in_fence = not in_fence
        m = None if in_fence else BEGIN_RE.match(lines[i])
        if not m:
            out.append(lines[i]); i += 1; continue
        begin = lines[i]
        j = i + 1
        body = []
        while j < len(lines) and not END_RE.match(lines[j]):
            body.append(lines[j]); j += 1
        if j >= len(lines):
            raise SystemExit("emit-inventory: %s has an unterminated BEGIN GENERATED block" % target)
        new_body = render_block(parse_opts(m.group("opts")), body)
        out.append(begin)
        out.extend(new_body)
        out.append(lines[j])
        if new_body != body:
            touched = True
        i = j + 1
    if not touched:
        continue
    changed.append(target)
    if not CHECK:
        with open(target, "w", encoding="utf-8") as fh:
            fh.write("\n".join(out))

if CHECK:
    if hand_problems:
        print("FAIL  INV  %d hand-maintained inventory row problem(s)" % len(hand_problems))
        for m in hand_problems:
            print("            %s" % m)
        if not changed:
            sys.exit(1)
    if changed:
        print("FAIL  INV  %d file(s) carry a stale generated inventory block" % len(changed))
        for t in changed:
            print("            %s" % t)
        print("            run: bash scripts/check-module-invariants.sh --emit-inventory")
        sys.exit(1)
    print("PASS  INV  every generated inventory block is current, "
          "every hand-maintained one is exhaustive")
    sys.exit(0)

if changed:
    print("rewrote %d file(s):" % len(changed))
    for t in changed:
        print("  %s" % t)
else:
    print("no generated inventory block needed a rewrite")
sys.exit(0)
PYEOF
  exit $?
fi


# Enforcement flags. C8/C9/C10 describe end-state invariants that the tree does
# not satisfy until the corresponding reorganization work lands. Each is computed
# and reported from the outset -- so progress is visible at every gate -- but only
# becomes exit-code-affecting once its flag flips to 1. Never flip a flag to 0 to
# make a gate pass; that is what the flag exists to prevent.
ENFORCE_C8=${ENFORCE_C8:-1}   # aggregator convention (enforced)
ENFORCE_C9=${ENFORCE_C9:-1}   # no task-number citations under FormalSystem/ (enforced)
ENFORCE_C10=${ENFORCE_C10:-1} # no stale docs/latex/typst paths (enforced)
# C9D is the C9 rule applied to docs/. The citations that kept it soft (100 in
# docs/development/PHASED_IMPLEMENTATION.md, plus the smaller residue across a dozen
# other files) have been cleared, so this is now enforced from the outset like C9
# itself. Never flip it back to 0; clear any new citation with a durable anchor instead.
ENFORCE_C9_DOCS=${ENFORCE_C9_DOCS:-1} # no task-number citations under docs/ (enforced)
# C16 gates the Batteries env_linter batch (defsWithUnderscore, docBlame, simpNF,
# structureInType, tacticDocs, unusedArguments -- everything `lake exe runLinter`/the
# configured `lintDriver` checks). scripts/nolints.json grandfathers 217 findings, all
# of them `unusedArguments` (the sole permanently-grandfathered category; every other
# category was burned down to genuine conformance rather than suppressed). A clean run
# here therefore means "no NEW finding", not "the tree has zero findings" -- exactly
# CI's own `lake lint` gate. Enforced from the
# outset because nolints.json makes it genuinely green today, unlike C8/C9/C10 above.
ENFORCE_C16=${ENFORCE_C16:-1} # env_linter batch has no un-nolisted finding (enforced)
# C20 tier 2 asks every publication-facing surface to cite declaration names rather
# than file:line. The scope is clean, so this is enforced. Never flip it back to 0 to
# quiet a new citation; remove the citation instead.
ENFORCE_C20=${ENFORCE_C20:-1} # no file:line citations in publication scope (enforced)
# C20's third assertion checks a NAMED file.lean:NNN citation against the span of the
# declaration it names -- the wrong-declaration defect tier 1 cannot see. Its first run found
# some three hundred citations already wrong; they are recorded in
# scripts/c20-declaration-baseline.txt (the scripts/nolints.json model) and everything NOT on
# that baseline is gated, so the assertion ships enforced while the debt is visible and shrinking
# rather than either force-passed or blocking. Never flip it to 0, and never add a baseline key
# to quiet a new failure: repair the citation with `reanchor-lean-citations.py --by-name`.
ENFORCE_C20_DECL=${ENFORCE_C20_DECL:-1} # named citations land in the declaration they name (enforced)
# C20's residual, unverifiable-declaration and unverifiable-filename sub-counts were previously
# printed as TODO/INFO lines that never held the gate hostage. Each is now pinned per citer file
# in scripts/c20-residual-baseline.txt (the scripts/nolints.json model) and gated against an
# increase, enforced from the outset because the baseline pins the current debt in this same
# change. Never flip it to 0, and never regenerate the baseline to absorb a new finding.
ENFORCE_C20_RESIDUAL=${ENFORCE_C20_RESIDUAL:-1} # per-citer residual/unverifiable ceilings (enforced)
# C21 asserts that every result the main-results page advertises has its axiom set pinned by
# one of the two baselines this script already carries. The scope is clean the day the page is
# written, so this is enforced from the outset. Never flip it back to 0 to quiet a new name;
# either pin the declaration in the C14 baseline pair or take it off the page.
ENFORCE_C21=${ENFORCE_C21:-1} # MainResults.lean names are all axiom-pinned (enforced)
# C23 gates the three naming classes this repository burned down: `lemma` declarations,
# Uppercase_x names whose prefix is a real declaration, and outer-shadows-inner base
# identifier collisions. All three are at zero outside their recorded exception sets, so
# this is enforced. Never flip it to 0; add a reasoned entry to the in-scanner exception
# set instead, where the reason is read alongside the name it exempts.
ENFORCE_C23=${ENFORCE_C23:-1} # naming regressions (enforced)
# C24 asserts that every module in the FormalSystem root closure transitively imports
# FormalSystem.Init, the root file repository-wide linter options and tactic imports are meant
# to be inherited from. The adoption work landed in the same change that added this check, so
# it is green from its first run and ships enforced with no soft period -- a soft window here
# would only be a window in which the invariant could regress unnoticed. Never flip it to 0 to
# quiet a failure; add the import at the offending module's own minimal element, or record a
# genuinely-cannot-import module in `exceptions` in scripts/CheckInitImportsMain.lean.
ENFORCE_C24=${ENFORCE_C24:-1} # every module transitively imports FormalSystem.Init (enforced)
# C25 compile-checks every `lean_exe` root declared in lakefile.toml. Those roots sit outside
# both library root closures, so `lake build` never elaborates them and C24's closure walk never
# reaches them -- ProofExtractorMain.lean was failing to elaborate with no gate anywhere able to
# observe it. The repair landed in the same change that added this check, so all thirteen roots
# are green from its first run and it ships enforced with no soft period. Never flip it to 0 to
# quiet a failure; repair the root, or delete the `lean_exe` target if it is genuinely dead.
ENFORCE_C25=${ENFORCE_C25:-1} # every lean_exe root module compiles (enforced)
# C26 asserts, by reading the SOURCE TEXT rather than an imported environment, that no live
# `def` or `abbrev` carries an underscore inside its own name component, and that every in-source
# `nolint` attribute is on scripts/nolint-attribute-allowlist.txt. Both halves exist because
# `defsWithUnderscore` -- the env_linter C16 runs -- has four structural blind spots, each of
# which let the category reopen with every standing gate green. They are recorded in
# docs/development/NAMING_CONVENTION_DEVIATION.md and each is closed by a specific property of
# this check:
#   (1) OUT-OF-CLOSURE MODULES. `runLinter FormalSystem` observes only the FormalSystem library
#       closure. A module reachable only from a `lean_exe` root is never elaborated by it. C26
#       walks the TREE and consults no import closure at all, so such a module is as visible to
#       it as any other file.
#   (2) IN-SOURCE `nolint` ATTRIBUTES. An `attribute [nolint X] foo` produces no finding, so
#       there is nothing for runLinter, CI, a scripts/nolints.json baseline diff or C16 to count
#       -- unlike a JSON entry, which is at least a reviewable line. The second half below turns
#       every such attribute back into a line in a reviewable file.
#   (3) THE UPSTREAM `_1`/`_2`/`_mathlib` HEURISTIC. Mathlib's `isBadNameWithUnderscore` skips
#       any name whose last component ends in `_1`, `_2` or `_mathlib`, on the assumption that
#       such a name is an autogenerated instance. The exemption is invisible at the declaration
#       site. C26 deliberately does NOT inherit that heuristic.
#   (4) `private` DECLARATIONS. An env_linter reads a package by IMPORTING it, and a non-public
#       declaration is not exported to an importing module -- probed directly, the environment of
#       `import FormalSystem` holds zero non-auto private declarations from FormalSystem modules.
#       This is an upstream property of the observation mechanism, which Mathlib shares; it
#       cannot be fixed by configuring runLinter differently. A textual scan has no such blind
#       spot, so `private` declarations are in scope here.
# Ships ENFORCED with no soft window, on the C24/C25 precedent: both halves are green on the tree
# the day the check lands (zero flagged names, zero unlisted attributes), so a soft period would
# only be a window in which the invariant could regress unnoticed. Never flip it to 0 to quiet a
# failure: rename the declaration, or -- for an attribute -- add a reasoned entry to
# scripts/nolint-attribute-allowlist.txt, where the reason is read alongside the name it exempts.
ENFORCE_C26=${ENFORCE_C26:-1} # no snake_case def/abbrev, no unlisted nolint attribute (enforced)
# C27 asserts that every live debug directive in library code is on
# scripts/debug-artifact-allowlist.txt with an exact per-file count and a reason. The allow-list
# is seeded with the tree's own counts the day the check lands, so it ships enforced with no soft
# window, on the C24/C25/C26 precedent; relocating a file's probes to Tests/ lowers or deletes its
# entry in the same change. Never flip it to 0 to quiet a failure: move the probe to the test
# suite, or add a reasoned entry.
ENFORCE_C27=${ENFORCE_C27:-1} # live debug directives all allow-listed with exact counts (enforced)
# C28 asserts that no file's compiler-warning count exceeds its scripts/warning-budget.txt
# baseline. It shipped report-only during the burn-down that introduced it and is now ENFORCED,
# following the pattern MODULE_INVARIANTS.md's "Adding a Check" documents for ENFORCE_C16_ROOTS
# and C8/C9/C10: compute and print from the outset, gate the exit code behind the flag, flip the
# default to 1 once the count reaches its floor. The floor turned out to be 0: the seven
# residual section-variable warnings under DenseModelSurgery/ that an earlier version of this
# note called irreducible have since been cleared, and scripts/warning-budget.txt records
# `Baseline total: 0 warning(s) across 0 file(s)`. NOTE: the scanner's exit-2
# conditions -- an untrustworthy measurement, an observed linter class with no disposition row,
# or a non-zero baseline entry carrying no reason -- are NOT suppressed by ENFORCE_C28=0 and
# fail the harness in every mode.
ENFORCE_C28=${ENFORCE_C28:-1} # compiler-warning budget (enforced)
# C29 asserts that every live `set_option linter.* false` carries a reason comment at its site
# naming the linter it suppresses. It ships ENFORCED with no soft window, on the C24/C25/C26/C27
# precedent: the tree was brought to zero bare suppressions in the same change that added the
# check, so a soft period would only be a window in which the invariant could regress unnoticed.
# Never flip it to 0 to quiet a failure: delete the suppression and fix what it hid, or write the
# reason. NOTE: the scan's anti-silence guards -- an empty walk, or zero matched suppressions
# anywhere -- exit 2, and exit 2 is NOT suppressed by ENFORCE_C29=0.
ENFORCE_C29=${ENFORCE_C29:-1} # every linter suppression carries a reason (enforced)
# C30 asserts that no live linter option or heartbeat budget is set for a whole file or section:
# the only admissible form is the declaration-scoped `set_option ... in`, plus the long-file
# baseline `set_option linter.style.longFile N`, which is a recorded length ceiling rather than a
# suppression (the linter itself checks N stays tight). It ships ENFORCED from a zero baseline with
# no allow-list, on the C29 precedent: the tree was brought to zero in the same change. NOTE: the
# anti-silence guards -- an empty walk, or zero matched scoped `set_option ... in` anywhere --
# exit 2, and exit 2 is NOT suppressed by ENFORCE_C30=0.
ENFORCE_C30=${ENFORCE_C30:-1} # no blanket linter suppression or unscoped heartbeat budget (enforced)
# C31 asserts that every bibkey cited inside a `## References` / `### References` block of a live
# .lean docstring resolves in the repository-root references.bib. The tree is clean the day the
# check lands (the two keys that once dangled were repaired by hand before any gate could see
# them), so it ships ENFORCED with no soft window, on the C24/C25/C26 precedent. Never flip it to
# 0 to quiet a failure: fix the key, or re-point the citation at an entry that is already
# verified -- never invent a references.bib entry to make a key resolve. NOTE: the anti-silence
# guards -- an unreadable references.bib, an empty walk, or zero `References` blocks found -- exit
# 2, and exit 2 is NOT suppressed by ENFORCE_C31=0.
ENFORCE_C31=${ENFORCE_C31:-1} # every References-block bibkey resolves in references.bib (enforced)
# C32 asserts that every relative markdown link inside a live .lean comment resolves on disk,
# relative to the citing file. The tree is clean the day the check lands (the broken links were
# repaired by the docstring sweep that preceded it), so it ships ENFORCED with no soft window, on
# the C31 precedent. Never flip it to 0 to quiet a failure: fix the path, or rewrite the link as
# the normal form's backticked repository-relative path. NOTE: an empty walk exits 2, and exit 2
# is NOT suppressed by ENFORCE_C32=0.
ENFORCE_C32=${ENFORCE_C32:-1} # every relative markdown link in a .lean comment resolves (enforced)
# C33 asserts that the generated library root FormalSystem.lean is byte-current against the
# .lean files under FormalSystem/. The tree is clean the day the check lands (the root was
# regenerated by the same change that collapsed the two-level root), so it ships ENFORCED with
# no soft window, on the C24/C25/C26 precedent. Never flip it to 0 to quiet a failure: run
# `lake exe mk_all --lib FormalSystem` and commit the result. NOTE: a missing or unreadable
# FormalSystem.lean, or an empty walk of FormalSystem/, exits 2, and exit 2 is NOT suppressed by
# ENFORCE_C33=0.
ENFORCE_C33=${ENFORCE_C33:-1} # the generated library root FormalSystem.lean is byte-current (enforced)
# C34 asserts hypothesis honesty over a bundling constraint class, in two halves with two flags.
#
# C34a (STRUCTURAL, enforced) -- a `Constraints consumed:` marker omitting a constraint must not
# sit over a binder that supplies it. It has TWO discharges. DELEGATION: the declaration's code
# names a declaration carrying the identical marker list and mentioning no bundling class, which
# is the corollary-with-a-binder-free-twin arrangement that makes such a claim honest in the first
# place. FIELD RE-EXPORT: the declaration's whole proof term is one field projection off its own
# bound instance, and its marker names exactly that field's constraint -- a re-export of a field
# is not a claim about consumption, and delegation cannot reach one even in principle, since any
# restatement of "the class supplies this field" must name the class. A bare claim over a binder,
# discharged by neither, fails. The tree satisfies this the day the check lands, so it ships
# ENFORCED on the C31/C32/C33 precedent.
#
# C34b (TRIGGER, enforced) -- a bracketed-binder declaration whose docstring reads as a
# constraint claim must carry a marker line. This half is a trigger, never a verdict: its only
# remedy is a marker line, so a false positive costs one line of docstring and never a redesign.
# It shipped soft at 0 for one window, because the residual's honest remedy was a binder-free
# restatement rather than a marker -- the soft-then-enforced ladder C24 and C9D already occupy.
# That residual is now clear and the default is 1; `ENFORCE_C34B=0` still softens it for a local
# investigation. Do not narrow the heuristic to quiet a row.
#
# NOTE: a fixture-self-test failure, an empty walk, zero declaration spans, zero bracketed binder
# sites, or zero markers exits 2, and exit 2 is NOT suppressed by either flag.
ENFORCE_C34A=${ENFORCE_C34A:-1} # no independence claim propped up by a bundling binder (enforced)
ENFORCE_C34B=${ENFORCE_C34B:-1} # every binder-carrying claim carries a marker (enforced)
# C35 asserts that the generated cross-repository citation manifest is byte-current: every name
# in scripts/lean-citation-seeds.txt resolves to exactly one declaration, at the location the
# committed scripts/lean-citation-manifest.json records. It exists because C20's live scope is
# this repository's own files: a consuming repository's adequacy argument cited four declarations
# by `file.lean:NNN`, every one of those citations drifted by exactly +38 lines (a docstring edit
# above the targets), all four landed inside `not_validOn_z1_dense`, and every gate in both
# repositories stayed green. The remedy is to stop trusting a hand-maintained line-numbered view:
# the seed list carries names, the manifest is generated, and this check fails here the moment a
# rename or a docstring sweep on this side invalidates it. The tree is clean the day the check
# lands (the manifest was generated by the same change), so it ships ENFORCED with no soft window,
# on the C31/C32/C33 precedent. Never flip it to 0 to quiet a failure: run
# `python3 scripts/export-lean-citations.py` and commit the regenerated manifest. NOTE: a missing
# seed list or manifest, an empty seed list, zero declarations found, or zero entries compared
# exits 2, and exit 2 is NOT suppressed by ENFORCE_C35=0.
# The gate's coverage is now the original seeded set plus the consuming document's §4.1
# `ShiftSet.lean` proof-mapping cluster, seven of whose nine citations turned out to already be
# wrong-declaration when seeded; see docs/reference/transcription-audit-surface.md's "Corrections
# the consuming table owes" for what the consuming side still owes for both drift clusters.
ENFORCE_C35=${ENFORCE_C35:-1} # the generated citation manifest is byte-current (enforced)
# C36 asserts NON-VACUITY of every certificate class, in the published vocabulary of Beer,
# Ben-David, Eisner and Rodeh, "Efficient Detection of Vacuity in Temporal Model Checking" (FMSD
# 18(2), 2001): a condition set is vacuous when some clause does not AFFECT its verdict, the
# degenerate case is ANTECEDENT FAILURE, and an INTERESTING WITNESS is an inhabitant that
# satisfies the set non-vacuously. The defect this guards against is concrete: a certificate
# clause that had collapsed to a triviality type-checked for months, because a vacuously
# satisfiable condition set certifies nothing and nothing in the tree had ever exhibited a
# non-trivial inhabitant of it. C36a runs in every mode and reads source text only; C36b runs
# the interest expressions under RUN_BUILD=1, after C1, exactly as C2 does. The coverage-limit
# rows are the second half: the refutations recording what the lasso-based class cannot certify
# must continue to exist and stay pinned, or that class's coverage will be overstated again.
# Shipped enforced on the C24/C25/C26 precedent: green on the tree the day it was written.
# Anti-silence: a missing or empty inventory, fewer certifying predicates than the tree is known
# to carry, or an unreadable C2/C14 baseline is a BROKEN MATCHER, not a clean tree -- exit 2, and
# exit 2 is NOT suppressed by ENFORCE_C36=0.
ENFORCE_C36=${ENFORCE_C36:-1} # every certificate class carries a pinned interesting witness (enforced)
# C37 makes the COLLAPSING CLAUSE SHAPE impossible to reintroduce silently. Shape (S) is a
# universally quantified biconditional under a reflexive relational guard whose left side does
# not mention the bound variable -- `∀ x, R a x → (P ↔ Ψ(x))` with `R a a` -- so the instance
# `x := a` collapses the clause to a triviality. That shape was landed and exploited in this
# tree once: a certificate condition type-checked for months while certifying nothing. The
# check is enumerate-and-allowlist BY DESIGN, because Shape-(S) membership is a hand judgement
# the archived enumeration itself declined to mechanize: the mechanical assertions are the
# existence of hit, row and anchor; the verdict column is the recorded review. A RESIDUAL
# verdict is a record of a LIVE defect under separate repair -- the (C1') untl/snce conjuncts
# over `trans`, reflexive by the skeleton field `trans_refl`, with the surviving agreement
# recorded by `untl_succ_congr` / `snce_pred_congr` -- and flipping it to INTENDED requires those
# residue declarations to be gone; the anchors are written so that removing either the
# reflexivity or the residue makes the row stale and FAILS. This check never softens to quiet a
# failure: the remedy for an unreviewed hit is a reviewed row, never an exemption. Shipped
# enforced on the C24/C25/C26 precedent. Anti-silence: zero spans, zero hits, a missing or
# empty allowlist, or a misjudged fixture is a BROKEN MATCHER -- exit 2, not suppressed by
# ENFORCE_C37=0.
ENFORCE_C37=${ENFORCE_C37:-1} # every biconditional clause under the certificate roots is reviewed (enforced)
# C38 enforces the purity of the ModalTemporalBoolean scope rules, read off the Lean
# NOTATION of each declaration's own result type rather than off any comment or docstring
# heading -- the task this check exists for explicitly forbids depending on a convention the
# check cannot verify. `Γ ⊢[fc] φ` / `(Plus)DerivationTree <fc> <ident> (…)` is a CONTEXTUAL
# RULE (notation at FormalSystem/ProofSystem/Derivation.lean:346); `⊢[fc] φ` /
# `(Plus)DerivationTree <fc> [] (…)` (line 351) is a CLOSED SCHEMA; anything else that is not
# a judgment at all (e.g. `: Formula`) is ignored. Only a contextual rule's CONCLUSION is
# scanned -- a closed schema (the formulas MF/TF themselves) is free to name `.imp`, since
# those ARE the axiom's own conditional, and a premise is never read, so a scope rule taking
# a boxed implication as a hypothesis (the Modal.lean `diamondConsequence` shape) does not
# trip this gate. The forbidden set is the WHOLE Boolean family, not the literal `.imp`
# token -- `.imp`/`.and`/`.or`/`.iff`/`.neg`/`.top`/`.bot`, their `Formula.`/`PlusFormula.`
# -qualified forms, and the notation characters `→∧∨↔¬⊤⊥` -- because purity in
# records/proof-mode-architecture.md is family-keyed, not connective-keyed.
#
# SCOPE: exactly FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean and
# PlusModalTemporalBoolean.lean, named explicitly rather than walked by a root glob.
# TemporalBoolean.lean is excluded because every one of its twelve declarations is a
# contextual rule concluding `.and`/`.or`/`.imp` BY DESIGN -- widening the check there would
# turn correct content red, not merely add a no-op. ModalBoolean.lean is excluded because
# every judgment-shaped declaration in it is a CLOSED schema concluding `.iff` -- there is no
# contextual rule there for the check to classify today, but gating it anyway would silently
# start enforcing any contextual rule added to that file later, a behavior change this task
# does not ask for. The root list is the one place to widen if a future interaction module
# ever gains a genuinely pure contextual-rule subsection.
#
# BLOCKING from the first commit: the tree is measured green today (the only four contextual
# rules name no connective at all), the immediate siblings C34a/C35/C36/C37 all shipped the
# same way, and the defect this check catches is silent by construction -- an implication
# drifting into a pure scope rule is invisible to review, so a soft gate for a silent defect
# is a report nobody reads.
#
# C38_FILES (space-separated path list, env var, precedent: C20_RESIDUAL_EMIT) overrides the
# two canonical paths above, so a territory-safe negative test can run against scratch
# copies instead of the tracked tree. The anti-silence arm applies to whatever list is in
# effect, and self-test mode NEVER prints a `PASS` line (it prints an `INFO self-test mode`
# line instead), so the override can never be mistaken for a real gate pass. Neither CI nor
# any script in this repository sets C38_FILES.
#
# RECORDED NEGATIVE-TEST OBSERVATION (C25/C26/C33/C35 precedent), run against scratch copies
# under C38_FILES (the two canonical files sit in a concurrent sibling task's declared
# file_scope this cycle, so the usual in-tree seed-and-revert negative test is barred): a
# conclusion-side `.imp` injected into `boxFutureKeep` (TM notation) produced `FAIL  C38`
# naming it with conclusion `Γ ⊢[fc] (A.imp A).box.allFuture`, and the same injection into
# `boxPastKeep` (TM⁺ notation) produced `FAIL  C38` naming it with conclusion
# `PlusDerivationTree fc Γ (P.box.imp P.box.allPast)` -- both runs' C38 python exit was
# confirmed 1 directly (not read off the aggregate script exit alone -- C24's own history is
# exactly a check that printed a failure while handing the shell a 0). A `.imp` injected into
# `boxFutureKeep`'s PREMISE only produced no FAIL line and a confirmed C38 exit of 0,
# establishing the conclusion-keyed criterion empirically rather than merely asserting it. An
# `.and`-only conclusion (no `.imp` anywhere in the span) on `boxFutureKeep` produced `FAIL
# C38` with a confirmed exit of 1, establishing the broad Boolean-family denylist. The tree,
# scanned plain with no override after the scratch copies were deleted, produced `PASS  C38`
# both before this sequence and after. No tracked .lean file was ever written by this
# sequence -- every injection ran against scratch copies, confirmed via `cmp` before each
# injection and never undone by editing a tracked file back. NOTE ON THE AGGREGATE SCRIPT
# EXIT during this observation: `--no-build` exited 1 throughout, under every one of the runs
# above, for a reason independent of C38 -- a concurrent sibling task's own in-flight,
# uncommitted edit (adding further contextual scope rules to this same ModalTemporalBoolean.lean
# and the "Always and sometimes" section to Temporal.lean) staled the generated INV inventory
# block in two README.md files, both inside that sibling's own declared file_scope; the
# unmodified, committed version of this very script fails that same INV check identically
# against the same live tree. The C38-specific exit codes above were each confirmed directly
# against the C38 python pass alone, not inferred from that aggregate number.
#
# NOTE: zero files read, zero declaration spans, zero contextual rules classified, a
# judgment-shaped result type matching none of the four rows above, or a misjudged fixture
# is a BROKEN MATCHER -- exit 2, and exit 2 is NOT suppressed by ENFORCE_C38=0.
ENFORCE_C38=${ENFORCE_C38:-1} # no contextual scope rule's conclusion names a Boolean-family connective (enforced)
export ENFORCE_C34A ENFORCE_C34B
# C16's second half widens the env_linter batch beyond the single `FormalSystem` library root to
# every root declared in lakefile.toml -- the other library root and all fourteen `lean_exe`
# roots -- because `runLinter FormalSystem` observes only the FormalSystem closure and a module
# reachable only from an exe root is invisible to it. That is the same blind spot C26's textual
# scan closes for declared names; this half is what closes it for shapes only ELABORATION can
# judge, above all auto-generated structure-field projections, where whether an underscored name
# is a violation depends on whether the field's type is a Prop.
# PINNED AND ENFORCED FROM THE OUTSET: the widened target's existing debt (231 findings across
# 15 of 17 measurable roots, measured when this baseline was generated -- see the C16 header for
# the full account, including the one root this sweep cannot currently measure) is pinned per
# (root, module, linter) in scripts/c16-roots-baseline.txt and gated against an increase by
# scripts/c16_roots_baseline.py, the scripts/nolints.json model. Never regenerate that baseline
# to make a genuine regression disappear, and never flip this flag to 0 to quiet a new finding.
ENFORCE_C16_ROOTS=${ENFORCE_C16_ROOTS:-1} # env_linter batch over EVERY other lakefile root, pinned ceiling (enforced, local full-mode only -- see C16 header)

FAILURES=0
pass() { printf 'PASS  %-4s %s\n' "$1" "$2"; }
fail() { printf 'FAIL  %-4s %s\n' "$1" "$2"; FAILURES=$((FAILURES + 1)); }
info() { printf 'INFO  %-4s %s\n' "$1" "$2"; }
note() { printf '            %s\n' "$1"; }
# Report a not-yet-enforced check: visible, but does not affect the exit code.
soft() { printf 'TODO  %-4s %s\n' "$1" "$2"; }

# Shared find filter. The archive is excluded by the `*/Boneyard/*` name glob;
# B0 asserts that this pattern matches exactly one directory.
live_lean() {
  find "$@" -name '*.lean' -not -path '*/Boneyard/*'
}

echo "=== Module invariants: $(git rev-parse --short HEAD 2>/dev/null || echo 'no-git') ==="
echo

# ---------------------------------------------------------------------------
# B0: Boneyard exclusion self-test
# ---------------------------------------------------------------------------
mapfile -t BONEYARDS < <(find . -type d -name Boneyard \
                           -not -path './.lake/*' -not -path './.git/*' | sort)
if [ "${#BONEYARDS[@]}" -eq 1 ] && [ "${BONEYARDS[0]}" = "./Boneyard" ]; then
  pass B0 "Boneyard exclusion covers exactly 1 directory, at the repository root"
  for b in "${BONEYARDS[@]}"; do note "$b"; done
else
  fail B0 "expected exactly 1 Boneyard directory at ./Boneyard, found ${#BONEYARDS[@]}"
  for b in "${BONEYARDS[@]}"; do note "$b"; done
fi
# Prove the exclusion is load-bearing -- but in the opposite direction to the one
# this check asserted while the archive lived under FormalSystem/. Back then it
# compared the unfiltered and filtered walks of FormalSystem/ and required the
# filter to remove something. With the archive at the repository root there is
# nothing left under FormalSystem/ to remove, so that comparison would be a
# tautology: it would pass while proving nothing, which is precisely the
# silent-loss-of-scope failure B0 exists to catch. The assertion inverts instead
# -- the archive must be non-empty where it now lives, AND the FormalSystem/ walk
# must find nothing to exclude.
ARCHIVE_LEAN=$(find Boneyard -name '*.lean' 2>/dev/null | wc -l)
ALL_LEAN=$(find FormalSystem -name '*.lean' | wc -l)
LIVE_LEAN=$(live_lean FormalSystem | wc -l)
if [ "$ARCHIVE_LEAN" -gt 0 ] && [ "$ALL_LEAN" -eq "$LIVE_LEAN" ]; then
  note "archive holds $ARCHIVE_LEAN .lean files at ./Boneyard; the FormalSystem/ walk is archive-free ($ALL_LEAN total == $LIVE_LEAN live)"
else
  fail B0 "expected a non-empty ./Boneyard and an archive-free FormalSystem/ walk (archive=$ARCHIVE_LEAN, all=$ALL_LEAN, live=$LIVE_LEAN)"
fi
echo

# ---------------------------------------------------------------------------
# B1: the archive is outside the build description
#
# B0 asserts the archive is excluded from the harness's own walks. B1 asserts
# the stronger property the walks depend on: Lake never hears about the archive
# at all. A `globs`/`lean_lib` entry or a root-aggregator import would put
# archived files back into the build graph regardless of how carefully every
# traversal filters them out, and the `#exit` in each archived file would then
# be the only thing standing between the archive and the build.
# ---------------------------------------------------------------------------
B1_HITS=()
for f in lakefile.toml FormalSystem.lean; do
  [ -f "$f" ] || continue
  while IFS= read -r l; do B1_HITS+=("$f:$l"); done < <(grep -n 'Boneyard' "$f")
done
if [ "${#B1_HITS[@]}" -eq 0 ]; then
  pass B1 "no Boneyard reference in lakefile.toml or the root aggregator"
else
  fail B1 "${#B1_HITS[@]} Boneyard reference(s) in the build description"
  for h in "${B1_HITS[@]}"; do note "$h"; done
fi
echo

# ---------------------------------------------------------------------------
# B2: no live module imports the archive
#
# The converse direction to C11. C11 asks whether archived imports resolve; B2
# asks whether anything LIVE depends on the archive. Matched on the import
# keyword rather than the bare name so a docstring that merely cites an archived
# path -- of which there are many, deliberately -- is not a failure.
# ---------------------------------------------------------------------------
B2_HITS=()
while IFS= read -r l; do
  [ -n "$l" ] && B2_HITS+=("$l")
done < <(grep -rnE '^import[[:space:]]+Boneyard(\.|[[:space:]]*$)' \
           FormalSystem Tests BimodalTools BimodalLib --include='*.lean' 2>/dev/null \
           | grep -v '/Boneyard/')
if [ "${#B2_HITS[@]}" -eq 0 ]; then
  pass B2 "no live module under FormalSystem/, Tests/, BimodalTools/ or BimodalLib/ imports Boneyard.*"
else
  fail B2 "${#B2_HITS[@]} live import(s) of the archive"
  for h in "${B2_HITS[@]}"; do note "$h"; done
fi
echo

# ---------------------------------------------------------------------------
# B3: the published library never depends on the tooling library
#
# `BimodalTools` carries the dataset / ML / benchmark half that used to live under
# `FormalSystem/Automation/` and `FormalSystem/Metalogic/Decidability/TraceExport.lean`. It is a
# `lean_lib` deliberately outside `defaultTargets`, so `lake build` compiles none of it. That
# exclusion only means anything while the dependence runs ONE WAY, and this check is what says
# so: a single `import BimodalTools.X` under `FormalSystem/` would drag the whole tooling tree
# back into the published library's closure and `lake build` would compile it again, silently.
#
# THE CONVERSE DIRECTION IS THE SANCTIONED ONE AND MUST NOT BE GATED. `BimodalTools` imports
# `FormalSystem` freely -- that is how the tooling reaches the syntax, the proof system and the
# decision procedure it exists to exercise, and it is the whole reason the split is a split
# rather than a fork. Do not "fix" the asymmetry below by adding the mirror-image grep; the
# asymmetry IS the invariant.
#
# Modelled on B1 + B2, deliberately, rather than on a new shape:
#   - the B2 half matches on the `import` KEYWORD, so a docstring or README that merely cites a
#     `BimodalTools/...` path -- of which there are several, correctly -- is not a failure;
#   - the B1 half scans the library root for the bare name, where any occurrence at all would
#     put the tooling back into the library root's closure. There is ONE root to scan: the
#     generated repository-root `FormalSystem.lean`. The self-named inner root this loop used to
#     visit as well has been absorbed into it.
# ---------------------------------------------------------------------------
B3_HITS=()
while IFS= read -r l; do
  [ -n "$l" ] && B3_HITS+=("$l")
done < <(grep -rnE '^import[[:space:]]+(BimodalTools|BimodalLib)(\.|[[:space:]]*$)' \
           FormalSystem --include='*.lean' 2>/dev/null)
while IFS= read -r l; do
  [ -n "$l" ] && B3_HITS+=("FormalSystem.lean:$l")
done < <(grep -nE 'BimodalTools|BimodalLib' FormalSystem.lean 2>/dev/null)
if [ "${#B3_HITS[@]}" -eq 0 ]; then
  pass B3 "no module under FormalSystem/ imports BimodalTools.* or BimodalLib.*, and the library root names neither"
else
  fail B3 "${#B3_HITS[@]} FormalSystem -> BimodalTools / BimodalLib dependence(s); both splits are one-way"
  for h in "${B3_HITS[@]}"; do note "$h"; done
  note "the sanctioned directions are BimodalTools -> FormalSystem and BimodalLib -> FormalSystem; move the caller, not the import"
fi
echo

# ---------------------------------------------------------------------------
# C1: build
#
# LOCKED AGAINST CONCURRENT `.lake` WRITERS. The two `lake build` invocations below (and, by
# construction, every later `.lake`-reading check in this script -- C16's second half, C25 --
# since RUN_BUILD gates them identically and this script never releases the lock it takes here)
# race any other guarded build running against this same tree for `.lake` artifacts unless
# serialized. Take an `flock` on `$REPO_ROOT/.lake/build-guard.lock` -- the path
# `.claude/scripts/lake-build-guard.sh` already publishes in its own header as a stable
# convention. An advisory lock is keyed on the path, not on the binary that opened it, so this
# script and the guard exclude each other with no coupling between them: no probe for the
# guard's presence, no hardcoded call into the disposable, regenerated `.claude/` deploy tree,
# and unchanged behavior in a clone with no agent system deployed at all (the lock is simply
# uncontended there). The fd opened below is never closed with `flock -u`; it is held until the
# script's own process exits, which is what lets the later checks inherit the protection for
# free.
#
# REJECTED -- probe for the guard and call it when present: would hardcode a repository
# deliverable's reference into a disposable deploy tree, and would still leave a guard-less
# clone racing exactly as today.
# REJECTED -- refuse to run when concurrency is detected: converts transient, self-resolving
# contention into a hard red a reader must re-attribute against the commit log, which is the
# exact cost this change exists to remove. Bounded waiting turns contention into a slower green
# instead.
# ---------------------------------------------------------------------------
if [ "$RUN_BUILD" -eq 1 ]; then
  BUILD_LOG=$(mktemp)
  LOCK_FILE="$REPO_ROOT/.lake/build-guard.lock"
  mkdir -p "$REPO_ROOT/.lake"
  C1_LOCK_OK=1
  if command -v flock >/dev/null 2>&1; then
    exec {C1_LOCK_FD}<>"$LOCK_FILE"
    if ! flock -n "$C1_LOCK_FD"; then
      note "waiting on the shared build lock ($LOCK_FILE, up to 600s)"
      if ! flock -w 600 "$C1_LOCK_FD"; then
        C1_LOCK_OK=0
      fi
    fi
  else
    echo "check-module-invariants: flock not found on PATH; running lake build unserialized" >&2
  fi
  if [ "$C1_LOCK_OK" -eq 1 ]; then
    if lake build >"$BUILD_LOG" 2>&1; then
      pass C1 "lake build exits 0"
    else
      fail C1 "lake build failed"
      tail -40 "$BUILD_LOG" | while IFS= read -r l; do note "$l"; done
    fi
    if lake build BimodalTest >>"$BUILD_LOG" 2>&1; then
      pass C1 "lake build BimodalTest exits 0"
    else
      fail C1 "lake build BimodalTest failed"
      tail -40 "$BUILD_LOG" | while IFS= read -r l; do note "$l"; done
    fi
  else
    fail C1 "timed out after 600s waiting for the shared build lock ($LOCK_FILE)"
  fi
  rm -f "$BUILD_LOG"
else
  info C1 "skipped (--no-build)"
fi
echo

# ---------------------------------------------------------------------------
# C2: axiom sets for the flagship theorems, and for the certificate stack's pinned goals
#
# The first four rows are the completeness/countermodel flagships. The fourteen that
# follow pin the branching witness-family stack: the histories characterization the whole
# branching device rests on, and the thirteen L-plus declarations that carry the stability
# condition (C5) -- the condition itself, its decision procedure's correctness, the
# agreement case that makes it load-bearing, the certificate producer, the two stability
# targets' ℤ-time non-validities, and the four POSITIVE results the substrate redesign
# bought: a six-condition certificate at non-trivial sharing for each of `Pp -> stab Pp`
# and `Fp -> (not p -> stab Fp)`, plus the refutation -- not merely the absence -- of each
# of the two congruences that used to make such certificates impossible. They are pinned
# here for the same reason the flagships are: a silent `Classical`-free-to-not claim, or a
# new axiom, is a HARD STOP.
#
# FIVE ROWS WERE RETIRED HERE, DELIBERATELY AND VISIBLY. Until the `trans` substrate
# landed, this baseline also pinned `snce_share_congr`, `untl_shift_share_congr`,
# `not_plusCertifies_stabSnce`, `not_plusCertifies_stabSnce_premise` and
# `not_plusCertifies_stabUntl` -- the record that the six-condition L-plus certificate
# class was EMPTY for a stability modal over a tense operator. Those rows carried a second
# purpose beyond axiom pinning: a substrate redesign that repaired (C1') had to make them
# FAIL, and that failure was the signal wanted.
#
# The redesign landed. (C1')'s two temporal clauses now quantify over `trans`, the
# arrival-pruned succession relation, rather than over the `share`-class at a time.
# Succession is strictly finer than state-identity, so the doubled clause reading that
# produced the congruences no longer type-checks, and all five declarations were removed
# from `PlusWitnessFamily/Incompleteness.lean` in the same commit that removed these rows.
# They were NOT silently dropped: their disappearance is the evidence the repair worked.
# `WitnessFamily/Sharing/Agreement.lean`'s `snce_pred_congr` and `untl_succ_congr` record
# how much agreement the clauses still force, and why that residue is semantically forced.
# The last two are the carrier normalizations, for L and for L-plus: the reduction from an
# arbitrary discrete duration carrier to `ℤ`. They are pinned because that reduction is what
# licenses reading a `ℤ`-indexed candidate enumeration as a claim about validity over EVERY
# carrier; an axiom appearing there would silently widen the foundation the whole
# integer-indexed decidability route stands on, in a place no other row would report.
#
# The last four are the time-sliced L-plus certificate's own headlines: the decidable checker,
# the refutation producer, relative completeness for tail-stable sliced models, and the
# embedding of the landed L witness family. They are pinned because the sliced route is the
# only one that reaches a `box-dot`-free ZTime non-validity the finite-carrier class provably
# cannot certify, and because `decidableCertifies` is a DECISION procedure -- an axiom leaking
# into it would make a `Decidable` instance noncomputable in substance while still elaborating,
# which no other check in this script would see.
#
# The last four are the rows C36 (NON-VACUITY) reads: the L-class witness `liveFamily_certifies`,
# the sliced class's INTERESTING WITNESS and the lifted sharing-class witness
# (`PlusSlicedCertificate/Examples.lean`), and the
# compression refutation at `pumpTarget`, which completes the coverage-limit roster beside the
# four Stage-1 refutations pinned above. C36 asserts set membership here rather than printing
# axioms a second time, so an axiom leaking into a witness is reported ONCE, by this check.
#
# Do NOT scrape `lake build` stdout for these -- an incremental build may not
# re-emit them. A dedicated scratch file is compiled against the built library.
# ---------------------------------------------------------------------------
read -r -d '' AXIOM_BASELINE <<'BASELINE'
'FormalSystem.Metalogic.BXCanonical.completeness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.derivable_of_validDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.derivable_of_validZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.Chronicle.countermodel_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.SharingSkeleton.total_eq_thread' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFaithful_share_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusTruth_iff_mem' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusRefutes_of_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFamily_separates' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFaithful_diagonal' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_stabSnce' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCertifies_stabSnce_example' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_snce_share_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_stabUntl' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCertifies_stabUntl_example' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_untl_shift_share_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.untl_trans_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.snce_trans_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.untl_common_succ_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.snce_common_pred_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_hopTarget' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_exists_hopFree_plusCertifies_hopTarget' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_pumpTarget' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_exists_plusCertifies_pumpTarget' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.validZTime_iff_validInt' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.plusValidZTime_iff_plusValidInt' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.decidableCertifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.plusRefutes_of_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.exists_plusSlicedCertificate_of_tailStable_countermodel' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.WitnessFamily.exists_plusSlicedCertificate_of_not_plusValidZTime_ofFormula' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_sliced_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.TotalEdge.certA_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.TotalEdge.certB_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_toSharing_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCompression_fails_at_pumpTarget' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.Presheaf.seamFibreEquiv' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.plusStab_iff_rays' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.seamOmegaEquiv' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.plusStab_iff_omega' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_plusValidZTime_neg_Φ' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.no_finite_width_sat' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_certifies' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_sliced_complete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_finite_width_fmp' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_plusValidZTime_neg_θ' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_finite_carrier_sat' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_ofStep_sat' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_finite_carrier_fmp' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_plusValidZTime_neg_θ'' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_finite_carrier_sat'' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_finite_carrier_fmp_fragment' depends on axioms: [propext, Classical.choice, Quot.sound]
BASELINE

if [ "$RUN_BUILD" -eq 1 ]; then
  AX_SRC=$(mktemp --suffix=.lean)
  cat >"$AX_SRC" <<'LEAN'
import FormalSystem
#print axioms FormalSystem.Metalogic.BXCanonical.completeness
#print axioms FormalSystem.Metalogic.BXCanonical.derivable_of_validDense
#print axioms FormalSystem.Metalogic.BXCanonical.derivable_of_validZTime
#print axioms FormalSystem.Metalogic.BXCanonical.Chronicle.countermodel_dense
#print axioms FormalSystem.Metalogic.Decidability.SharingSkeleton.total_eq_thread
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFaithful_share_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusTruth_iff_mem
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusRefutes_of_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFamily_separates
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.stabFaithful_diagonal
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_stabSnce
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCertifies_stabSnce_example
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_snce_share_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_stabUntl
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCertifies_stabUntl_example
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_untl_shift_share_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.untl_trans_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.snce_trans_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.untl_common_succ_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.snce_common_pred_congr
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_hopTarget
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_exists_hopFree_plusCertifies_hopTarget
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_plusValidZTime_pumpTarget
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.not_exists_plusCertifies_pumpTarget
#print axioms FormalSystem.Semantics.validZTime_iff_validInt
#print axioms FormalSystem.PlusLanguage.plusValidZTime_iff_plusValidInt
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.decidableCertifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.plusRefutes_of_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.exists_plusSlicedCertificate_of_tailStable_countermodel
#print axioms FormalSystem.Metalogic.Decidability.WitnessFamily.exists_plusSlicedCertificate_of_not_plusValidZTime_ofFormula
#print axioms FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_certifies
#print axioms FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_sliced_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.TotalEdge.certA_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.TotalEdge.certB_certifies
#print axioms FormalSystem.Metalogic.Decidability.WitnessFamily.Embedded.liveFamily_toSharing_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily.plusCompression_fails_at_pumpTarget
#print axioms FormalSystem.Semantics.Presheaf.seamFibreEquiv
#print axioms FormalSystem.PlusLanguage.plusStab_iff_rays
#print axioms FormalSystem.PlusLanguage.seamOmegaEquiv
#print axioms FormalSystem.PlusLanguage.plusStab_iff_omega
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_plusValidZTime_neg_Φ
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.no_finite_width_sat
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_certifies
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_sliced_complete
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.NoFiniteWidth.not_finite_width_fmp
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_plusValidZTime_neg_θ
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_finite_carrier_sat
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_ofStep_sat
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_finite_carrier_fmp
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_plusValidZTime_neg_θ'
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.no_finite_carrier_sat'
#print axioms FormalSystem.Metalogic.Decidability.PlusSlicedCertificate.FiniteCarrier.not_finite_carrier_fmp_fragment
LEAN
  # The pretty-printer wraps at a fixed width, and `FormalSystem.` is longer than the
  # namespace it replaced, so a long axiom record now spills onto continuation lines that
  # begin with a space. Rejoin those before grepping, or the record is silently truncated
  # and C2 reports a divergence that is purely cosmetic.
  AX_OUT=$(lake env lean "$AX_SRC" 2>&1 \
    | sed -e ':a' -e '$!N' -e 's/\n / /' -e 'ta' -e 'P' -e 'D' \
    | grep 'depends on axioms')
  rm -f "$AX_SRC"
  if [ "$AX_OUT" = "$AXIOM_BASELINE" ]; then
    pass C2 "all fifty pinned axiom sets match baseline"
    while IFS= read -r l; do note "$l"; done <<<"$AX_OUT"
  else
    fail C2 "axiom sets diverged from baseline -- this is a HARD STOP, not a new baseline"
    note "--- expected ---"
    while IFS= read -r l; do note "$l"; done <<<"$AXIOM_BASELINE"
    note "--- actual ---"
    while IFS= read -r l; do note "$l"; done <<<"$AX_OUT"
  fi
else
  info C2 "skipped (--no-build)"
fi
echo

# ---------------------------------------------------------------------------
# C3: the structural sorry inventory, asserted BY CONTENT
#
# The inventory is ZERO. `FormalSystem/` (excluding `Boneyard/`) contains no
# structural `sorry` at all: the last one, `countermodel_discrete`, was closed
# when the theorem moved from `WeakCanonical/Transfer.lean` to
# `WeakCanonical/GroupModel/CountermodelBase.lean` and was proved there at the
# `Q x_l Z` carrier off `companionChronicle`.
#
# Never assert a line number, and never relax this back to a nonzero count to
# accommodate a new sorry: a new structural sorry is a regression, and this
# check is the gate that says so.
# ---------------------------------------------------------------------------
SORRY_HITS=$(grep -rnE --include='*.lean' \
  '(^[[:space:]]*sorry[[:space:]]*$)|(:=[[:space:]]*sorry[[:space:]]*$)|(\bexact sorry\b)|(<;> sorry)' \
  FormalSystem BimodalTools BimodalLib | grep -v '/Boneyard/')
SORRY_COUNT=$(printf '%s' "$SORRY_HITS" | grep -c . || true)

if [ "$SORRY_COUNT" -ne 0 ]; then
  fail C3 "expected zero structural sorries, found $SORRY_COUNT"
  while IFS= read -r l; do note "$l"; done <<<"$SORRY_HITS"
else
  pass C3 "structural sorry inventory is ZERO across FormalSystem/, BimodalTools/ and BimodalLib/ (Boneyard/ excluded)"
fi
echo

# ---------------------------------------------------------------------------
# C4/C5/C6/C7/C8/C11: graph, markdown, reachability, archive and structure checks
# ---------------------------------------------------------------------------
[ "$RUN_BUILD" -eq 0 ] && export SKIP_BUILD=1
export ENFORCE_C8
python3 - "$MANIFEST" "$ALLOWLIST" "$WAIVERS" <<'PYEOF'
import os, re, sys, subprocess

manifest_path, allowlist_path, waivers_path = sys.argv[1], sys.argv[2], sys.argv[3]
failures = 0
def pas(c, m): print(f"PASS  {c:<4} {m}")
def bad(c, m):
    global failures
    failures += 1
    print(f"FAIL  {c:<4} {m}")
def inf(c, m): print(f"INFO  {c:<4} {m}")
def note(m):   print(f"            {m}")

BONEYARD = os.sep + "Boneyard"

# The Boneyard-excluding walk lives in scripts/lib/live_walk.py and is shared
# with the --emit-inventory generator, so the inventory tables and C7's rollup
# can never disagree about what "live" means.
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402

# The six library roots, and where each one's modules live on disk. `BimodalTools`
# and `BimodalToolsTest` joined when the tooling half left the published library: the
# graph checks below are the ones that would otherwise have lost 25 modules from their
# denominator and kept passing. `BimodalLib` and `BimodalLibTest` are the results library
# and its tests. `srcDir` is "Tests" for the three test libraries and the repository root
# for the three source libraries, mirroring lakefile.toml.
TEST_SRC_ROOTS = ("BimodalTest", "BimodalToolsTest", "BimodalLibTest")
LIB_ROOTS = ("FormalSystem", "BimodalTest", "BimodalTools", "BimodalToolsTest",
             "BimodalLib", "BimodalLibTest")

def mod_to_path(m):
    base = "Tests" if m.split(".")[0] in TEST_SRC_ROOTS else "."
    return os.path.normpath(os.path.join(base, *m.split("."))) + ".lean"

def path_to_mod(p):
    for base in ("Tests/", ""):
        if p.startswith(base):
            return p[len(base):-len(".lean")].replace(os.sep, ".")
    return None

lean_files = (live_files("FormalSystem", ".lean") + live_files("Tests", ".lean")
              + live_files("BimodalTools", ".lean")
              + live_files("BimodalLib", ".lean")
              + [f for f in ("FormalSystem.lean", "BimodalTools.lean", "BimodalLib.lean")
                 if os.path.isfile(f)])
# Longest root first: `BimodalTools` is a prefix of `BimodalToolsTest`, and an
# alternation that offered the short one first would match it and then have to
# backtrack. Sorting removes the dependence on that backtracking entirely.
ROOT_ALT = "|".join(sorted(LIB_ROOTS, key=len, reverse=True))
imp_re = re.compile(r"^import\s+((?:" + ROOT_ALT + r")(?:\.[A-Za-z0-9_]+)*)\s*$", re.M)

graph, texts = {}, {}
for p in lean_files:
    txt = open(p, encoding="utf-8", errors="replace").read()
    texts[p] = txt
    graph[path_to_mod(p)] = imp_re.findall(txt)

# --- C4: dangling imports ---------------------------------------------------
dangling = []
for p in lean_files:
    for i, line in enumerate(texts[p].splitlines(), 1):
        m = imp_re.match(line + "\n")
        if not m:
            continue
        tgt = m.group(1)
        if not os.path.isfile(mod_to_path(tgt)):
            dangling.append((p, i, tgt))
total_imports = sum(len(v) for v in graph.values())
if dangling:
    bad("C4", f"{len(dangling)} dangling import(s) across {total_imports} import lines")
    for p, i, t in dangling:
        note(f"{p}:{i}: import {t}  ->  {mod_to_path(t)} (missing)")
else:
    pas("C4", f"all {total_imports} import lines across the {len(LIB_ROOTS)} library roots resolve")

# --- C5: markdown module paths ---------------------------------------------
allow = set()
if os.path.isfile(allowlist_path):
    for line in open(allowlist_path, encoding="utf-8"):
        line = line.split("#")[0].strip()
        if line:
            allow.add(line)

md_files = []
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs
               if d not in (".git", ".lake", "specs", "Boneyard", "build", "__pycache__")]
    for f in files:
        if f.endswith(".md"):
            md_files.append(os.path.relpath(os.path.join(root, f), "."))

mod_re = re.compile(r"\b(?:" + ROOT_ALT + r"|Boneyard)(?:\.[A-Z][A-Za-z0-9_]*)+")

def resolves(m):
    base = "Tests" if m.split(".")[0] in TEST_SRC_ROOTS else "."
    p = os.path.normpath(os.path.join(base, *m.split(".")))
    return os.path.isfile(p + ".lean") or os.path.isdir(p)

unresolved, used_allow = [], set()
for p in sorted(md_files):
    for i, line in enumerate(open(p, encoding="utf-8", errors="replace"), 1):
        for m in mod_re.findall(line):
            if resolves(m):
                continue
            if m in allow:
                used_allow.add(m)
                continue
            unresolved.append((p, i, m))
if unresolved:
    bad("C5", f"{len(unresolved)} unresolved module path(s) in non-specs markdown")
    for p, i, m in unresolved:
        note(f"{p}:{i}: {m}")
else:
    pas("C5", f"all module-shaped paths in {len(md_files)} markdown files resolve"
              + (f" ({len(used_allow)} allowlisted)" if used_allow else ""))
stale_allow = allow - used_allow
if stale_allow:
    inf("C5", f"{len(stale_allow)} allowlist entr(y/ies) no longer occur; prune them")
    for m in sorted(stale_allow):
        note(m)

# --- reachability (feeds C6 and C7) ----------------------------------------
# Seeds: both library roots plus every lean_exe root, all read from lakefile.toml through the
# shared reader. A missing or unparseable lakefile is a FAILURE, never a silent fallback to the
# library roots alone -- that fallback would shrink the reachable set and hide real rot.
roots = []
for mode in ("lib-roots", "exe-roots"):
    r = subprocess.run([sys.executable, os.path.join("scripts", "lake_targets.py"), mode],
                       capture_output=True, text=True)
    if r.returncode != 0:
        bad("C6", f"cannot read Lake targets from lakefile.toml ({mode}): {r.stderr.strip()}")
    roots += r.stdout.split()
seen, stack = set(), list(roots)
while stack:
    m = stack.pop()
    if m in seen or m not in graph:
        continue
    seen.add(m)
    stack.extend(graph[m])
unreachable = sorted(set(graph) - seen)

# --- C6: unreachable-module rot guard --------------------------------------
# Manifest entries may carry a `broken:` prefix, meaning the module is known not
# to compile. Those are still tracked (so they cannot be forgotten) but are not
# compile-checked -- the rot already happened and is recorded, not re-discovered
# on every run. Removing the prefix is how a repaired module re-enters the gate.
manifest, manifest_broken = [], []
if os.path.isfile(manifest_path):
    for line in open(manifest_path, encoding="utf-8"):
        line = line.split("#")[0].strip()
        if not line:
            continue
        if line.startswith("broken:"):
            manifest_broken.append(line[len("broken:"):].strip())
        else:
            manifest.append(line)
manifest_set = set(manifest) | set(manifest_broken)
unmanifested = [m for m in unreachable if m not in manifest_set]
if unmanifested:
    bad("C6", f"{len(unmanifested)} unreachable live module(s) absent from {manifest_path}")
    for m in unmanifested:
        note(f"{m}  ->  {mod_to_path(m)}")
else:
    pas("C6", f"all {len(unreachable)} unreachable live module(s) are manifested")

phantom = [m for m in manifest_set if m not in graph]
if phantom:
    bad("C6", f"{len(phantom)} manifest entr(y/ies) name a module that does not exist")
    for m in sorted(phantom):
        note(m)

stale_manifest = sorted(m for m in manifest_set if m in seen)
if stale_manifest:
    bad("C6", f"{len(stale_manifest)} manifest entr(y/ies) name a REACHABLE module; "
              f"`lake build` already guards these -- delete the lines")
    for m in stale_manifest:
        note(m)

if manifest_broken:
    inf("C6", f"{len(manifest_broken)} module(s) manifested as known-broken (not compile-checked)")
    for m in manifest_broken:
        note(m)

# --- C6, reporting addition: the SIZE of the out-of-graph population --------
# C6's gate is about ROT -- does a module outside the build graph still compile.
# It never said how much code sits out there. Nothing else reported it either:
# `lake build` cannot see these modules by construction, C7's rollup counts
# FILES not declarations, and C17's textual census barely surfaces them (the
# declarations inside an orphan module reference each other, so they almost
# never reach zero occurrences). The result was that the out-of-graph population
# was invisible at every gate.
#
# This is REPORTING ONLY and deliberately so. A dedicated import-reachability
# check was considered and rejected: the walk above already IS that check, and a
# second one would duplicate it and trip C6's own stale-manifest branch. The one
# genuinely missing thing was the count, so the count is what was added.
#
# The declaration regex is comment-aware (block comments and docstrings skipped),
# matching C17/C19/C23's post-fix behaviour -- a comment-blind count here would
# over-report by the same phantom-declaration margin.
c6_decl_re = re.compile(
    r"^(?:@\[[^\]]*\]\s*)*"
    r"(?:private\s+|protected\s+|noncomputable\s+|scoped\s+|local\s+|mutual\s+)*"
    r"(?:structure|inductive|def|abbrev|theorem|lemma|instance|class)\s+[A-Za-z_]")
c6_mods = c6_decls = c6_lines = 0
c6_lib_mods = c6_lib_decls = c6_lib_lines = 0
for c6_m in sorted(manifest_set):
    c6_p = mod_to_path(c6_m)
    if not os.path.isfile(c6_p):
        continue
    c6_src = open(c6_p, encoding="utf-8", errors="replace").readlines()
    c6_n, c6_depth = 0, 0
    for c6_raw in c6_src:
        c6_inside = c6_depth > 0
        c6_depth = max(0, c6_depth + c6_raw.count("/-") - c6_raw.count("-/"))
        if c6_inside:
            continue
        if c6_decl_re.match(c6_raw.strip()):
            c6_n += 1
    c6_mods += 1
    c6_decls += c6_n
    c6_lines += len(c6_src)
    if c6_m.startswith("FormalSystem"):
        c6_lib_mods += 1
        c6_lib_decls += c6_n
        c6_lib_lines += len(c6_src)
inf("C6", f"{c6_mods} manifested module(s) carry {c6_decls} declaration(s) across "
          f"{c6_lines} line(s) outside the build graph "
          f"({c6_lib_mods} FormalSystem module(s): {c6_lib_decls} declaration(s), "
          f"{c6_lib_lines} line(s))")

if os.environ.get("SKIP_BUILD") != "1":
    broken = []
    for m in manifest:
        if m not in graph:
            continue
        # `lake build <module>` (not `lake env lean <path>`) is the authoritative
        # check: it builds the module's transitive dependencies first, so a
        # missing .olean for an unbuilt sibling is not mistaken for rot.
        r = subprocess.run(["lake", "build", m], capture_output=True, text=True)
        if r.returncode != 0:
            errs = [l for l in (r.stdout + r.stderr).splitlines() if "error:" in l]
            broken.append((m, errs[:4]))
    if broken:
        bad("C6", f"{len(broken)} manifested module(s) no longer compile")
        for m, lines in broken:
            note(m)
            for l in lines:
                note("  " + l)
    else:
        pas("C6", f"all {len(manifest)} manifested module(s) still compile in isolation")
else:
    inf("C6", "compile-check skipped (--no-build)")

# --- C7: live inventory (informational) -------------------------------------
inf("C7", f"{len(lean_files)} live .lean files "
          f"({len(live_files('FormalSystem', '.lean'))} FormalSystem / "
          f"{len(live_files('Tests', '.lean'))} Tests / "
          f"{len(live_files('BimodalTools', '.lean'))} BimodalTools / "
          f"{len(live_files('BimodalLib', '.lean'))} BimodalLib); "
          f"{len(seen)} reachable, {len(unreachable)} unreachable")
counts = {}
for p in live_files("FormalSystem", ".lean"):
    top = os.path.relpath(p, "FormalSystem").split(os.sep)[0]
    if top.endswith(".lean"):
        top = "(loose)"
    counts[top] = counts.get(top, 0) + 1
for k in sorted(counts):
    note(f"{k:<20} {counts[k]:>4}")

# --- C8: aggregator convention ----------------------------------------------
# Convention: a directory `X/` has exactly one sibling aggregator `X.lean`.
# Walked parents: `FormalSystem/`, `FormalSystem/Metalogic/`, `FormalSystem/Syntax/`,
# `FormalSystem/Semantics/` and `BimodalTools/`.
# `BimodalTools` joined when the tooling half left the published library. It is flat today,
# so the walk finds no subdirectory there; the parent is listed anyway so that the first
# subdirectory someone adds under it arrives inside the convention rather than outside it.
# `FormalSystem/Syntax` joined the tuple when the L-minus/L-plus/L-star language family was
# nested under it; that move brought `Syntax/MinusLanguage/`, `Syntax/PlusLanguage/` and
# `Syntax/StarLanguage/` (each arriving with its own sibling aggregator) plus the
# pre-existing `Syntax/SubformulaClosure/` into C8's scope.
# `FormalSystem/Semantics` joined the same way when the language family's semantic modules
# were nested into `Semantics/MinusLanguage/`, `Semantics/PlusLanguage/` and
# `Semantics/StarLanguage/`. Adding a parent re-scopes EVERY existing Lean-bearing
# subdirectory beneath it, not only the newly nested ones: the join also required sibling
# aggregators for the pre-existing `Semantics/Correspondence/`, `Semantics/Extension/`,
# `Semantics/Frames/` and `Semantics/Ultraproduct/`, and surfaced the self-named
# `Semantics/Extension/Extension.lean` allowlisted below.
# The two paragraphs above are the history of how those parents joined, not the layout today:
# the language-extension merge has since moved the whole family out to `FormalSystem/`s own
# root as `MinusLanguage/`, `PlusLanguage/` and `StarLanguage/`. Both parents stay in the
# tuple, because the re-scoping they brought with them is permanent -- every other
# subdirectory beneath them still needs its sibling aggregator.
# The Lake `lean_lib FormalSystem` root needs no exception: it is the repository-root
# `FormalSystem.lean`, the SIBLING of the `FormalSystem/` directory, which is exactly the
# convention this check enforces. The self-named inner root that was once allowlisted here by
# name has been absorbed into it, and its allowlist entry went with it -- a
# self-named root file reappearing under `FormalSystem/` is now a C8 failure, as it should be.
# Allowlisted exception: `Semantics/Extension/Extension.lean`. It is not an aggregator but
# the content module of `thm:extension` (Zorn over the extension order), which happens to
# share its directory's name; the directory's aggregator is the sibling
# `Semantics/Extension.lean`. Renaming it would widen module-path churn for no
# organizational gain.
C8_ALLOW_SELFNAMED = {
    "FormalSystem/Semantics/Extension/Extension.lean",
}
c8_problems = []
for parent in ("FormalSystem", "FormalSystem/Metalogic", "FormalSystem/Syntax",
               "FormalSystem/Semantics", "BimodalTools"):
    if not os.path.isdir(parent):
        continue
    for d in sorted(os.listdir(parent)):
        full = os.path.join(parent, d)
        if not os.path.isdir(full) or d == "Boneyard":
            continue
        # Only Lean-bearing directories participate in the aggregator convention.
        # Asset directories (docs/, latex/, typst/) have no module to aggregate.
        if not live_files(full, ".lean"):
            continue
        sibling = full + ".lean"
        selfnamed = os.path.join(full, d + ".lean")
        if not os.path.isfile(sibling):
            c8_problems.append(f"{full}/ has no sibling aggregator {sibling}")
        if os.path.isfile(selfnamed) and selfnamed not in C8_ALLOW_SELFNAMED:
            c8_problems.append(f"{selfnamed} is a self-named aggregator (use the sibling form)")
if c8_problems:
    if os.environ.get("ENFORCE_C8") == "1":
        bad("C8", f"{len(c8_problems)} aggregator convention violation(s)")
    else:
        print(f"TODO  {'C8':<4} {len(c8_problems)} aggregator convention violation(s) (not yet enforced)")
    for m in c8_problems:
        note(m)
else:
    pas("C8", "every FormalSystem/, Metalogic/, Syntax/, Semantics/ and BimodalTools/ subdirectory has exactly one sibling aggregator")

# --- C11: archive import resolution ----------------------------------------
# The Boneyard is uncompiled, so `lake build` cannot notice when an archived
# file's import goes stale. Without this check the archive rots silently:
# 65 archived import lines were already dangling when the two archives were
# consolidated into one. C11 makes the invariant enforceable -- every archived
# import must resolve to a file on disk, or be named in the waiver file with a
# recorded reason. Shipped enforced from day one, deliberately without an
# ENFORCE_C11 flag: the flags above exist for end-state invariants the tree does
# not yet satisfy, and this one is satisfied at the moment it lands.
#
# C11 has its OWN import regex, deliberately not C4's. C4 matches
# `FormalSystem|BimodalTest`, and archived modules are named `Boneyard.*` now;
# reusing C4's pattern here would match none of them, so C11 would count zero
# archived import lines and print PASS on an empty denominator while the archive
# rotted unobserved. C4's own pattern is left alone on purpose: a LIVE file
# importing `Boneyard.*` is B2's failure, not a C4 resolution question.
#
# Do NOT widen either regex to a bare `^import`: archived files carry
# block-comment continuation lines and fenced code blocks that begin with the
# word `import`, which inflate a naive count by 31 lines and would produce that
# many false failures.
arch_imp_re = re.compile(
    r"^import\s+((?:FormalSystem|BimodalTest|Boneyard)(?:\.[A-Za-z0-9_]+)*)\s*$",
    re.M)

def archive_files(base):
    out = []
    for root, dirs, files in os.walk(base):
        for f in files:
            if f.endswith(".lean"):
                out.append(os.path.join(root, f))
    return sorted(out)

# The archive is a single tree at the repository root (B0 asserts exactly that),
# so the scan is rooted there directly rather than hunting for directories named
# `Boneyard` under the library tree.
archive_lean = archive_files("Boneyard") if os.path.isdir("Boneyard") else []

waived, waiver_reasons = set(), {}
if os.path.isfile(waivers_path):
    for line in open(waivers_path, encoding="utf-8"):
        raw = line.rstrip("\n")
        mod = raw.split("#")[0].strip()
        if mod:
            waived.add(mod)
            waiver_reasons[mod] = raw.split("#", 1)[1].strip() if "#" in raw else ""

arch_dangling, used_waiver, arch_imports = [], set(), 0
for p in archive_lean:
    txt = open(p, encoding="utf-8", errors="replace").read()
    for i, line in enumerate(txt.splitlines(), 1):
        m = arch_imp_re.match(line + "\n")
        if not m:
            continue
        arch_imports += 1
        tgt = m.group(1)
        if os.path.isfile(mod_to_path(tgt)):
            continue
        if tgt in waived:
            used_waiver.add(tgt)
            continue
        arch_dangling.append((p, i, tgt))

if arch_dangling:
    bad("C11", f"{len(arch_dangling)} unwaived dangling import(s) across "
               f"{arch_imports} archived import lines in {len(archive_lean)} archived file(s)")
    for p, i, t in arch_dangling:
        note(f"{p}:{i}: import {t}  ->  {mod_to_path(t)} (missing, not waived)")
    note(f"repair the import, or add `{arch_dangling[0][2]}` to {waivers_path} with a reason")
else:
    pas("C11", f"all {arch_imports} archived import lines in {len(archive_lean)} archived "
               f"file(s) resolve ({len(used_waiver)} waived)")

stale_waivers = waived - used_waiver
if stale_waivers:
    inf("C11", f"{len(stale_waivers)} waiver entr(y/ies) no longer occur; prune them")
    for m in sorted(stale_waivers):
        note(m)

sys.exit(1 if failures else 0)
PYEOF
PY_STATUS=$?
[ "$PY_STATUS" -ne 0 ] && FAILURES=$((FAILURES + 1))
echo

# ---------------------------------------------------------------------------
# INV: generated inventory blocks are current
#
# The CI path runs the --check sub-mode only, never the writer: a stale block is
# a failure a developer resolves with `--emit-inventory`, not something a gate
# silently rewrites underneath them.
# ---------------------------------------------------------------------------
INV_OUT=$(bash "$0" --emit-inventory --check 2>&1)
INV_STATUS=$?
printf '%s\n' "$INV_OUT"
[ "$INV_STATUS" -ne 0 ] && FAILURES=$((FAILURES + 1))
echo


# ---------------------------------------------------------------------------
# C9: no task-number citations under FormalSystem/, lakefile.toml, README.md,
# or scripts/
#
# `.claude/rules/no-task-references-in-deliverables.md` forbids ephemeral
# task-management identifiers in deliverable files. Task numbers are renumbered
# by vault operations and mean nothing to a future reader of a README. Scope
# widened beyond FormalSystem/ to catch the same defect in the other places it
# was slipping past this check: the lakefile's lean_exe comments and
# scripts/*.sh's own comments. specs/** stays excluded -- it is the rule's own
# documented exemption -- and this script's own path is excluded (self-match:
# widening the scan to scripts/ would otherwise catch this file's own header
# examples the moment one is added, the same reason C10 self-excludes below).
#
# The regex also matches an ephemeral `specs/NNN_slug/` PATH citation. The rule
# forbids these for the same reason it forbids "task {N}" -- a task directory is
# renumbered by vault operations and is meaningless to a future reader -- but the
# `tasks?\s+#?[0-9]+` shape structurally cannot see one, so seventeen of them sat
# in live `.lean` files while this check reported zero.
#
# `scripts/check-evidence-probes.sh` is excluded alongside this file: the path it
# names is not a citation but the directory it exists to read, so the rule's
# "use a durable anchor instead" remedy does not apply to it.
# ---------------------------------------------------------------------------
TASK_REFS=$(grep -rniE --include='*.lean' --include='*.md' --include='*.sh' --include='*.toml' \
  '\b(tasks?[[:space:]]+#?[0-9]+|task-[0-9]+)\b|specs/[0-9]{3}_[A-Za-z0-9_]+' \
  FormalSystem lakefile.toml README.md scripts 2>/dev/null \
  | grep -v '/Boneyard/' | grep -v '^scripts/check-module-invariants\.sh:' \
  | grep -v '^scripts/check-evidence-probes\.sh:')
TASK_REF_COUNT=$(printf '%s' "$TASK_REFS" | grep -c . || true)
if [ "$TASK_REF_COUNT" -eq 0 ]; then
  pass C9 "zero task-number citations under FormalSystem/, lakefile.toml, README.md, scripts/"
else
  MSG="$TASK_REF_COUNT task-number citation(s) under FormalSystem/, lakefile.toml, README.md, scripts/ (use a durable anchor instead)"
  if [ "$ENFORCE_C9" -eq 1 ]; then fail C9 "$MSG"; else soft C9 "$MSG (not yet enforced)"; fi
  printf '%s\n' "$TASK_REFS" | head -20 | while IFS= read -r l; do note "$l"; done
  [ "$TASK_REF_COUNT" -gt 20 ] && note "... and $((TASK_REF_COUNT - 20)) more"
fi
echo

# ---------------------------------------------------------------------------
# C10: no references to the pre-relocation asset paths
#
# docs/, latex/ and typst/ live at the project root. `specs/**` legitimately
# records the historical paths and is excluded.
# ---------------------------------------------------------------------------
STALE_PATHS=$(grep -rnE 'FormalSystem/(docs|latex|typst)\b' . \
  --exclude-dir=.git --exclude-dir=.lake --exclude-dir=specs \
  --exclude-dir=build --exclude-dir=__pycache__ 2>/dev/null \
  | grep -v '/Boneyard/' \
  | grep -v '^\./scripts/check-module-invariants\.sh:')
STALE_COUNT=$(printf '%s' "$STALE_PATHS" | grep -c . || true)
if [ "$STALE_COUNT" -eq 0 ]; then
  pass C10 "zero references to FormalSystem/{docs,latex,typst} outside specs/"
else
  MSG="$STALE_COUNT stale reference(s) to FormalSystem/{docs,latex,typst}"
  if [ "$ENFORCE_C10" -eq 1 ]; then fail C10 "$MSG"; else soft C10 "$MSG (not yet enforced)"; fi
  printf '%s\n' "$STALE_PATHS" | head -20 | while IFS= read -r l; do note "$l"; done
  [ "$STALE_COUNT" -gt 20 ] && note "... and $((STALE_COUNT - 20)) more"
fi
echo

# ---------------------------------------------------------------------------
# C12/C13: markdown path and link resolution across docs/ + README.md
#
# C5 matches only DOTTED module names (`FormalSystem.Metalogic.Foo`) via
# `\b(?:FormalSystem|BimodalTest)(?:\.[A-Z][A-Za-z0-9_]*)+`, so the SLASH form
# (`FormalSystem/Metalogic/Foo.lean`) is invisible to it. That blind spot is why a
# source-file table naming six files, four of which did not exist, survived a green
# gate for as long as it did. C12 closes it.
#
# C5's regex is deliberately NOT extended to cover this: adding `Bimodal` to it
# would turn the gate red on occurrences in `FormalSystem/**/README.md` that are a
# separate piece of work. C12 is a distinct check over a distinct path shape.
#
# Both are scoped to `docs/` + `README.md`, and both take a companion allowlist
# FILE rather than hardcoded exclusions, so a future surprise is recorded rather
# than forcing an unrelated edit.
# ---------------------------------------------------------------------------
python3 - "$SLASH_ALLOWLIST" "$LINK_ALLOWLIST" <<'MDPYEOF'
import os, re, subprocess, sys

slash_allow_path, link_allow_path = sys.argv[1], sys.argv[2]
failures = 0
def pas(c, m): print(f"PASS  {c:<4} {m}")
def bad(c, m):
    global failures
    failures += 1
    print(f"FAIL  {c:<4} {m}")
def inf(c, m): print(f"INFO  {c:<4} {m}")
def note(m):   print(f"            {m}")

def read_allowlist(path):
    out = set()
    if os.path.isfile(path):
        for line in open(path, encoding="utf-8"):
            line = line.split("#")[0].strip()
            if line:
                out.add(line)
    return out

# The scope: every markdown file under docs/, plus the front page.
md_files = []
for root, dirs, files in os.walk("docs"):
    dirs[:] = [d for d in dirs if d not in (".git", "__pycache__")]
    for f in files:
        if f.endswith(".md"):
            md_files.append(os.path.normpath(os.path.join(root, f)))
if os.path.isfile("README.md"):
    md_files.append("README.md")
md_files.sort()

# --- C12: slash-shaped source paths ----------------------------------------
# `Logos/` and `Bimodal/` are the two pre-merge tree roots. Neither resolves to
# anything today, so any occurrence is by construction a defect -- which is exactly
# why they are in the pattern.
#
# `Boneyard` is in the alternation because the archive moved to the repository
# root: the citations that used to read `FormalSystem/Boneyard/...` now read
# `Boneyard/...`, and without widening the pattern they would simply stop
# matching and fall out of gate scope entirely -- 40 of them, silently, with the
# board still green. Widening and the move are therefore a single atomic change:
# widened first, the bare `Boneyard/...` citations that already existed would be
# pulled into scope while the archive still sat under `FormalSystem/`, where they
# do not resolve.
slash_re = re.compile(r"\b(?:FormalSystem|Boneyard|Tests|Logos|Bimodal)/[A-Za-z0-9_./-]+")

def slash_resolves(p):
    return (os.path.exists(p) or os.path.isfile(p + ".lean")
            or os.path.isfile(p + ".md") or os.path.isdir(p))

slash_allow = read_allowlist(slash_allow_path)
unresolved, used_slash_allow = [], set()
for f in md_files:
    for i, line in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
        for m in slash_re.findall(line):
            m = m.rstrip("./,:;)")
            if not m or slash_resolves(m):
                continue
            if m in slash_allow:
                used_slash_allow.add(m)
                continue
            unresolved.append((f, i, m))

if unresolved:
    bad("C12", f"{len(unresolved)} unresolved slash-shaped source path(s) in docs/ + README.md")
    for f, i, m in unresolved[:20]:
        note(f"{f}:{i}: {m}")
    if len(unresolved) > 20:
        note(f"... and {len(unresolved) - 20} more")
else:
    pas("C12", f"all slash-shaped source paths in {len(md_files)} markdown files resolve"
               + (f" ({len(used_slash_allow)} allowlisted)" if used_slash_allow else ""))
stale = slash_allow - used_slash_allow
if stale:
    inf("C12", f"{len(stale)} allowlist entr(y/ies) no longer occur; prune them")
    for m in sorted(stale):
        note(m)

# --- C13: relative markdown links ------------------------------------------
link_re = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
link_allow = read_allowlist(link_allow_path)
used_link_allow = set()
broken = []
present = []
for f in md_files:
    if f in link_allow:
        used_link_allow.add(f)
        continue
    d = os.path.dirname(f) or "."
    for i, line in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
        for link in link_re.findall(line):
            if link.startswith(("http://", "https://", "mailto:", "#")):
                continue
            target = link.split("#")[0]
            if not target:
                continue
            full = target if target.startswith("/") else os.path.join(d, target)
            if not os.path.exists(full):
                broken.append((f, i, link))
            else:
                present.append((f, i, link, os.path.normpath(full)))

# A target that exists only because it is gitignored (e.g. the local `data/` tree) resolves in a
# working copy but not in a fresh clone or on CI, so the check would pass locally and fail there.
# Judge such links by what git tracks, not by what happens to be on disk. `git check-ignore` never
# reports a tracked file, so a tracked file under an ignored directory still counts as resolved.
if present:
    try:
        r = subprocess.run(["git", "check-ignore", "--stdin"], text=True, capture_output=True,
                           input="\n".join(sorted({p[3] for p in present})) + "\n")
        ignored = set(r.stdout.splitlines()) if r.returncode in (0, 1) else set()
    except OSError:
        ignored = set()
    for f, i, link, full in present:
        if full in ignored:
            broken.append((f, i, link + "  (exists locally but is gitignored)"))

if broken:
    bad("C13", f"{len(broken)} unresolved relative markdown link(s) in docs/ + README.md")
    for f, i, link in broken[:20]:
        note(f"{f}:{i}: -> {link}")
    if len(broken) > 20:
        note(f"... and {len(broken) - 20} more")
else:
    pas("C13", f"all relative markdown links in {len(md_files) - len(used_link_allow)} "
               f"markdown files resolve"
               + (f" ({len(used_link_allow)} file(s) allowlisted)" if used_link_allow else ""))
stale_links = link_allow - used_link_allow
if stale_links:
    inf("C13", f"{len(stale_links)} link-allowlist entr(y/ies) match no file; prune them")
    for m in sorted(stale_links):
        note(m)

sys.exit(1 if failures else 0)
MDPYEOF
MD_STATUS=$?
[ "$MD_STATUS" -ne 0 ] && FAILURES=$((FAILURES + 1))
echo

# ---------------------------------------------------------------------------
# C14: status-claim tripwires
#
# This is the check that closes the loop the rest of this script leaves open.
# C2 and C3 assert facts about the TREE; nothing asserted that `docs/` agrees
# with them. It has two halves:
#
#   (i)  a content scan for STALE literals -- an axiom count that is not 29, or a
#        table row documenting a non-zero sorry count. This half is cheap and
#        always runs. Its scope is docs/ + README.md + FormalSystem/**/*.lean:
#        the .lean half was added because C14's markdown-only scope is exactly
#        why SIX "42 axiom constructors" claims survived a 42 -> 45 change
#        untouched -- every one of them lived in a Lean docstring, where C14
#        could not see it. Lean doc comments are documentation and are in scope.
#   (ii) `#print axioms` for the two headline theorems that C2's four do not
#        cover, so that the decidability soundness bridge and RTime
#        completeness are pinned by the BUILD rather than by prose. This half
#        reuses C2's scratch-file + `lake env lean` machinery, including the
#        continuation-line rejoin, and skips under --no-build exactly as C2 does.
#
# The stale-literal patterns are deliberately narrow. A broad `[1-9]` scan over
# any line containing "sorry" produces false positives on prose that says the
# count is zero; the table-row shape is what actually carries a documented count.
# ---------------------------------------------------------------------------
C14_FAIL=0

# (i) stale axiom counts. 20 is the constructor count of `inductive Axiom`, per
# `Axiom.minFrameClass` -- exactly the paper's primitive schemata. 45 is the figure from before
# the time-reflection mirrors and modal 4/B became derived theorems (`DerivedAxioms`); 42 is
# the figure in an older `Axioms.lean` docstring, which omitted the RTime (Dedekind-complete)
# layer; 21, 14 and 44 are older figures still.
# Scope note: `FormalSystem` is scanned for `*.lean` only, and Boneyard/ is excluded --
# archived modules are not documentation and are allowed to carry historical figures.
#
# WIDENING (both branches, kept identical so they cannot drift apart): the terminal
# word set gains `schema` (matches `schemata` too, since the pattern has no trailing
# `\b`) alongside `axiom`/`constructor`, and an optional single interposed word (e.g.
# "21 TM axiom schemas") is now tolerated between the count and the terminal word.
STALE_AXIOMS=$(grep -rniE --include='*.md' \
  '\b(14|21|42|44|45)[[:space:]]+([A-Za-z⁺+]+[[:space:]]+)?(axiom|constructor|schema)' \
  docs README.md 2>/dev/null || true)
# The trailing `grep -i axiom` is a PRECISION guard, not a weakening: `.lean` sources
# carry constructor counts for types other than `Axiom` (e.g. `EnrichedFormula`'s 21
# constructors in Automation/Normalization.lean), and a bare "21 constructors" in such
# a docstring is a correct statement about a different type. Requiring the word "axiom"
# somewhere on the line keeps the tripwire aimed at axiom-count claims. The markdown
# half above is deliberately left exactly as it was -- this is a widening of C14's
# scope, not a rewrite of its existing behavior.
#
# A second PRECISION guard (`grep -v -i covers`) was added alongside the first when
# widening exposed a genuine false positive: `Automation/ProofSearch/Core.lean`
# documents that its matcher "covers" 42 of the tree's 45 axiom constructors --
# a correct SUBSET claim, not a stale TOTAL claim, and the word "covers" is what
# distinguishes the two in every case checked at widening time (verified: neither
# guard removes either of this phase's two genuine stale-count fixes).
STALE_AXIOMS_LEAN=$(grep -rniE --include='*.lean' \
  '\b(14|21|42|44|45)[[:space:]]+([A-Za-z⁺+]+[[:space:]]+)?(axiom|constructor|schema)' \
  FormalSystem 2>/dev/null \
  | grep -v '/Boneyard/' | grep -i 'axiom' | grep -v -i 'covers' || true)
STALE_AXIOMS=$(printf '%s\n%s' "$STALE_AXIOMS" "$STALE_AXIOMS_LEAN" | grep -c . >/dev/null \
  && printf '%s\n%s' "$STALE_AXIOMS" "$STALE_AXIOMS_LEAN" | grep . || true)
STALE_AXIOM_COUNT=$(printf '%s' "$STALE_AXIOMS" | grep -c . || true)

# (i) documented non-zero sorry counts, in table-row shape (`... sorries | 7`).
# C3 asserts the real inventory is zero, so any such row is stale by construction.
STALE_SORRIES=$(grep -rniE --include='*.md' \
  'sorr(y|ies)[^|]*\|[[:space:]]*[1-9]' docs README.md 2>/dev/null || true)
STALE_SORRY_COUNT=$(printf '%s' "$STALE_SORRIES" | grep -c . || true)

if [ "$STALE_AXIOM_COUNT" -eq 0 ] && [ "$STALE_SORRY_COUNT" -eq 0 ]; then
  pass C14 "no stale axiom or sorry counts documented in docs/ + README.md + FormalSystem/*.lean"
else
  C14_FAIL=1
  fail C14 "$STALE_AXIOM_COUNT stale axiom count(s), $STALE_SORRY_COUNT documented non-zero sorry count(s)"
  [ "$STALE_AXIOM_COUNT" -gt 0 ] && printf '%s\n' "$STALE_AXIOMS" | head -10 \
    | while IFS= read -r l; do note "$l"; done
  [ "$STALE_SORRY_COUNT" -gt 0 ] && printf '%s\n' "$STALE_SORRIES" | head -10 \
    | while IFS= read -r l; do note "$l"; done
  note "the tree is the authority: C3 asserts zero sorries, Axiom.minFrameClass gives 20 axioms"
fi

# (ii) #print axioms for the theorems C2 does not cover.
# The C14BASE and C14LEAN heredocs below are compared by exact string equality, so they must
# list the same declarations in the same order. Edit them together, appending to both.
#
# The list is long by design. It is the consolidated axiom manifest for the
# consequence / compactness / strong-completeness stack: every declaration in
# Metalogic/{StrongCompleteness,Compactness,DiscreteNonCompactness,DedekindNonCompactness}.lean
# and Metalogic/Conservativity/TMCompletenessReduction.lean that used to carry its own in-file
# `#print axioms` directive now lives here instead. No in-file `#print axioms` directive remains
# anywhere outside FormalSystem/MainResults.lean (the axiom-audit page, pinned by C21): the last
# ones -- on the five termini strongCompletenessBase, strongCompletenessDense, notCompactZTime,
# notCompactRTime and consequence_completeness_rtime, and in Metalogic/{Deterministic/Completeness,
# BXCanonical/Completeness,BXCanonical/CompletenessDedekind}.lean -- were migrated into this pair
# or C2, and C27 fails on any new one. The final seven lines pin the declarations those
# directives covered that neither baseline did: real_lub_of_bddAbove, dedekind_box_dense_mem and
# the five Deterministic completeness termini.
#
# Nine entries carry a STRICT SUBSET of [propext, Classical.choice, Quot.sound], recorded
# literally rather than rounded up: setConsequence_of_not_satisfiable, satisfiableSet_iff_
# finitelySatisfiable, modelExistence_iff_finitelySatisfiable, Conservativity.TMFrag,
# Semantics.plusValidIn_ofFormula_iff, Semantics.galoisClosed_mod,
# StarLanguage.StarDerivationTree and RaySummary.no_bwd_of_idle are [propext], and
# qDepth_qAlpha is [propext, Quot.sound].
# A smaller dependency is not a regression.
#
# The trailing block pins the TM⋆ headline results that `docs/theorem-index.md` carries rows
# for, so those rows are machine-pinned rather than prose-only. `StarLanguage.StarAxiom` is
# deliberately ABSENT: `#print axioms` reports it as `does not depend on any axioms`, which the
# `grep 'depends on axioms'` filter below drops, so it contributes a line to neither heredoc and
# cannot be pinned by this mechanism. Its ledger row is omitted for that reason; do not invent a
# baseline line for it.
#
# The final eight lines of this pair pin the decidability-side declarations that
# `docs/theorem-index.md` carries rows for:
# `FormalSystem.Metalogic.Decidability.exists_witnessFamily_of_not_validZTime`,
# `FormalSystem.Metalogic.Decidability.validZTime_iff_noCertifiedCandidate`,
# `FormalSystem.Metalogic.Decidability.Compression.decidableValidZTime`,
# `FormalSystem.Metalogic.decidableDerivableZTime`,
# `FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hit`,
# `FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hitSig`,
# `FormalSystem.Metalogic.WeakCanonical.mem_hitOf_iff`, and
# `FormalSystem.Metalogic.Decidability.RaySummary.hit_eq_hitOf_of_presented`. The fourth of those
# is the Z-time derivability corollary of `Compression.decidableValidZTime` --
# `Decidable (Derivable FrameClass.ZTime [] φ)` -- and it HAS now landed, in
# `FormalSystem/Metalogic/ZTimeProvability.lean`. The fifth is the seam interface's
# hypothesis-free `⊡` bridge over the realized family triples
# (`FormalSystem/Metalogic/Decidability/RaySummary/SeamMulti.lean`); it pins a profile, not a
# decision procedure. The last three are the realizability device beside that bridge: the
# signature-generic bridge (`RaySummary/Closure.lean`), the characterization of the computable
# realized-triple set `hitOf` of a finite presentation (`RaySummary/HitOf.lean`), and the
# per-model bridge `HitCl = hitOf` under the explicit realization hypothesis `Presented`
# (`RaySummary/Trace.lean`) -- a CONDITIONAL result whose hypothesis is discharged for no
# non-trivial model in this tree; none of the three is a decision procedure. Each matched pair
# of lines sits in this block at the same trailing position on both sides. Any further sibling
# is pinned by a copy of this block's shape: append one more matched pair of lines to both
# heredocs, in the same position, following the exact axiom values `#print axioms` reports for
# it. Three such pairs now follow those eight, and the three `StabCheck` rows they pin --
# `FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_run_of_presented`
# (`RaySummary/Trace.lean`), `...stabCheck_iff_of_presented` and `...decidableStabOfPresented`
# (`RaySummary/StabCheck.lean`) -- are conditional on `Presented`, which the wired probe
# `specs/evidence/seam-gluing-ray-product/presented-not-complete.lean` refutes as a completeness
# carrier on fixture model A for every finite presentation; they pin profiles, not a decision
# procedure.
#
# Three further matched pairs close the same block, for the three remaining
# `docs/theorem-index.md` rows of that band that were carrying a `pinned:C14` cell this pair did
# not yet assert. `...hitPresented_of_presented` (`RaySummary/Trace.lean`) is the Hit-level
# WEAKENING of `Presented` -- equality of the realized family-triple sets rather than of the
# trace sets -- and is satisfiable on fixture model A where `Presented` is refuted, which the
# wired probe `specs/evidence/seam-gluing-ray-product/hit-presented-model-a.lean` establishes
# with the presentation size EXHIBITED as `Nat.card (KType (clSig Fp) k)` -- a count of depth-`k`
# types and nothing else, not a complexity bound of any kind (the four
# `...WeakCanonical...` rows that follow it pin the periodicity, keystone and surgery theorems
# that exhibition rests on). The last two,
# `...presented_modelOf` and `...hitCl_modelOf_eq_hitOf`
# (`RaySummary/Realize.lean`), are the realization theorem and its Hit-level corollary: the
# conditional hypothesis `Presented` DISCHARGED for a model constructed FROM a presentation, for
# `box`/`stab`-free `φ` at ONE seam under the eleven-field bundle `Cons`. They pin profiles and
# are not a decision procedure: neither states `Decidable (PlusValidZTime φ)` in any form, and
# the refutation above still stands for every model NOT so constructed, so the two sit side by
# side rather than one retiring the other.
#
# Three further matched pairs close the same block, for the three `docs/theorem-index.md` rows
# of requirement (C)'s general row. `...RaySummary.exists_hitPresented`
# (`RaySummary/HitComplete.lean`) is the completeness half of the run layer for EVERY regular
# `ℤ`-model, seam, `φ` and `k ≥ 1`: a finite presentation with `Fintype.card Q ≤ sizeBound φ k`
# satisfies the Hit-level hypothesis `HitPresented`, with `sizeBound φ k = N ^ 3 * (4 * P ^ 2 + 1)`
# a COUNT of depth-`k` types (`N`) and of their profiles (`P`) and nothing else -- not a
# complexity bound of any kind. The route is Ramsey over a composing profile of finite words:
# `...WeakCanonical.profile_append_congr` (`RaySummary/Profile.lean`) is the composition law the
# whole argument rests on, and `...WeakCanonical.exists_periodic_subfamily`
# (`RaySummary/Periodic.lean`) is the seam assembly -- every family triple of a colouring with
# `now` exactly at `t` is realized by a bounded bi-ultimately-periodic colouring whose own
# triples all belong to the original's. They pin profiles and are not a decision procedure:
# `Decidable (PlusValidZTime φ)` is stated nowhere, the statement is about ONE seam, and the
# trace-level `Presented` stays refuted as a completeness carrier beside the Hit-level theorem.
#
# Four further matched pairs close the block, for the four `docs/theorem-index.md` rows of the
# requirement (W) anchor layer that carry a `pinned:C14` cell. `FormalSystem.PlusLanguage.box_global`
# (`PlusLanguage/PlusTruth.lean`) is the quantifier collapse -- `□ψ` is a per-model datum on
# every `TaskFrame`, so the requirement's "for every time" quantifier does not exist in this
# semantics. `...anchorCons_anchorCells`, `...anchorCells_ncard_le` and `...anchorConsFin_iff`
# (`RaySummary/AnchorLayer.lean`) are the anchor layer's completeness for EVERY model (no
# presentation, no finiteness, no regularity hypothesis), its cardinality bound on the SET OF
# CELLS (syntactic in `|cl φ|`; not a complexity bound), and the `Finset`-twin bridge. They pin
# profiles and are not a decision procedure: the run layer of (W) is BLOCKED on three named
# obligations (RaySummary README, "(W): what landed and what did not"), and nothing in that
# module states `PlusValidZTime` in any form. One more matched pair, for the run layer's
# frame-scheme row: `...ladderFrame_isRegular` (`RaySummary/RunLayer.lean`) is the regularity
# instance of the frame-scheme constructor -- the regularity part of (W)'s first obligation --
# with an infinite slice and `[Finite Q]` on the object only; it pins a profile and is not a
# decision procedure, and no realization theorem is claimed for the frame it builds. Four more
# matched pairs, for the `docs/theorem-index.md` rows of `RaySummary/LadderModel.lean`:
# `...no_fwd` and `...no_bwd_of_idle` record that `ladderFrame`'s own seriality hypotheses are
# unsatisfiable (the frame has no instances, so `Adm` restricts the CARRIER), and
# `...ladderFrameAdm_isRegular` and `...ladderModel` are the regular frame and the model on the
# admissible carrier, beside `ladderFrame` -- a profile and not a decision procedure: no
# realization theorem is claimed (the stabilization of `ladderModel`'s cells in the counter pair
# is refuted by the wired probe `ladder-cell-refutation.lean`), no index of a ladder cell, no
# complexity bound.
#
# One final matched pair, for the `docs/theorem-index.md` row of
# `FormalSystem/Semantics/Gluing.lean`: `...PartialHistory.convexGlue` and
# `...PartialHistory.gluing_clause` are the paper's Gluing lemma `app:gluing` in full generality
# -- the construction and the `ExistsUnique` clause. The paper's `rmk:choice` lists `app:gluing`
# among its CHOICE-FREE results, so these two rows exist to assert that claim on every build
# rather than leave it to a docstring table. The hazard they guard is concrete and named in
# `Gluing.lean`'s own Implementation Notes: the two backwards-orientation branches of
# `convexGlue`'s `respects_task` field are closed by the OFF-ZERO reflection law
# `TaskFrame.reflection_of_ne`, and the unrestricted `FrameOver.reflection` closes exactly the
# same goals while measuring `Classical.choice`. Substituting one for the other during a later
# cleanup would leave the build green and silently convert a ZF result into a ZFC one; these two
# rows are what makes that substitution fail loudly instead. They pin an axiom profile and claim
# nothing else: no decision procedure, no complexity bound.
#
# Three further matched pairs close the block, for the counter-quotient layer
# (`RaySummary/CounterQuotient.lean`). `...paramsOk_params` is the discharge lemma of the
# parameter conditions (K1)-(K4) at the four parameters the periodicity fixpoint defines, which
# is what keeps the two factorization-side statements that carry those conditions non-vacuous.
# `...AllZero.not_paramsOk_allZero` is the companion exclusion: the same conditions FAIL at the
# all-zero parameter tuple, on the object of the wired probe
# `specs/evidence/seam-gluing-ray-product/ladder-unconstrained-parameter-refutation.lean`, whose
# refutation of the unconstrained quantification is the reason the hypothesis exists -- the pair
# is what makes a later removal of that hypothesis fail loudly rather than silently.
# `...dmax_maximal` pins the maximality of the maximum certified subset: every certified set lies
# inside `Dmax`. They pin axiom profiles and nothing else: no ladder consequence, no decision
# procedure, no complexity bound, and no index of a ladder cell is claimed at any parameters.
#
# Eight further matched pairs sit in the open-modal neighbourhood of the first block, directly
# after the four `FormalSystem.OpenLanguage.*` lines, for the open-future elimination layer
# (`Metalogic/Expressiveness/OpenFutureElimination.lean`). `...ofutP_or_iff` and
# `...opastP_or_iff` are the elimination of a disjunction under the restricted modals for a
# past-determined / future-determined pair; `...ofutP_sepForm_iff` and `...opastP_sepForm_iff`
# are its conjunctive-normal-form version; `...openTruthAt_iff_tr`,
# `...openValidIn_ztime_iff_tr` and `...openValidIn_rtime_iff_tr` are the translation into L+
# and its two validity transfers. `Classical.choice` enters the first six through the case split
# the disjunctive statement forces, and the translation also uses it to choose a separated form,
# as any function defined from an existential must; the eighth, `...ofutP_of_futDet`, needs no
# split and measures the strict subset `[propext, Quot.sound]`, which is not a regression.
#
# WHAT THESE EIGHT LINES DO NOT ASSERT. Five of them pin results that are CONDITIONAL on
# `SeparationOver`, an explicit named hypothesis standing for the separation theorems of Gabbay,
# Hodkinson and Reynolds, Chapter 10, which are cited literature and are NOT formalized in this
# tree. Their presence in this baseline pins axiom profiles and nothing else: no unconditional
# definability claim for the restricted modals is asserted here, the hypothesis itself is
# discharged nowhere, and it is false over the non-Dedekind-complete flows, so nothing here
# reaches the dense or unconstrained classes.
#
# Eight further matched pairs follow those, for the TRANSFER COROLLARIES of the same module --
# the reductions carrying decidability and completeness of open-future-language validity back to
# their L+ counterparts. `...decidableOpenValidInOfTranslation` is the generic decidability
# reduction over an explicit translation function and `...openDecider_correct` its Bool-level
# twin's correctness; `...exists_translation_ztime` and `...exists_translation_rtime` say `tr
# hsep` inhabits that translation slot at the integer resp. Dedekind-complete class;
# `...decidableOpenValidZTimeOfTr` and `...decidableOpenValidRTimeOfTr` are the per-formula
# decidability reductions there; `...openComplete_of_plusComplete_in` is the completeness
# reduction over an abstract derivability relation and `...openValid_of_plusSound` its soundness
# mirror. `Classical.choice` enters the four that mention `tr`, which chooses a separated form;
# the other four measure the strict subset `[propext]`, which is not a regression.
# `...openDecider` itself is deliberately absent: it depends on no axiom at all, and `C14_OUT`
# is built by `grep 'depends on axioms'`, which discards the `does not depend on any axioms`
# line -- so a baseline line for it could never match and a `#print axioms` line for it would be
# a silent no-op.
#
# WHAT THESE EIGHT LINES DO NOT ASSERT. Every one of them pins a REDUCTION whose antecedent is
# undischarged, and they pin axiom profiles and nothing else. No decidability result and no
# completeness result for the open-future language is asserted here at any frame class:
# `Decidable (PlusValidIn FrameClass.ZTime _)` is stated nowhere in this tree, completeness of
# any recursive extension of TM+ is open at every frame class, and `tr` is noncomputable, so no
# decision procedure and no recursive axiomatization of the open-future language follows. The
# four lines mentioning `tr` additionally inherit the undischarged `SeparationOver` hypothesis
# described above, and nothing here reaches the base or dense classes.
#
# Thirteen further matched pairs follow them, for the open-future NON-definability layer
# (`Metalogic/Independence/OpenFutureUndefinable.lean`), which is the negative half of the same
# neighbourhood. `...ofut_pastDet` and `...opast_futDet` are the determinacy facts that confine
# any separator to the past side; `...MarkerGadget.theta_eq_iff`, `...nu_iff_le`, `...run_iff`
# and `...delta_iff` are the marker gadget, which makes the point of evaluation, the closed past
# and backward-run membership definable in L+ at the cost of one atom;
# `...MarkerGadget.deltaProp_pastDet` is past-determinedness of the gap-anchored property;
# `...MarkerGadget.dofut_probe_iff` and `...ofut_neg_probe_iff` are the exactness claim that the
# open-future modal computes that property with no slack;
# `...ofut_not_plusDefinable_of_deltaProp_inexpressible` is the reduction theorem;
# `...colourFibre_isRegular` puts the four-colour clock witness frame in the regular class over
# every temporal order; `...colourFibre_hmarkers` is the enough-worlds condition compiled at that
# frame under its intended valuation `markerModel`, where the two colour bits are read as the two
# probe atoms; and `...colourFibre_ofut_not_plusDefinable_of_deltaProp_inexpressible` is the
# reduction at that frame with the enough-worlds condition supplied by application rather than
# assumed. `Classical.choice` enters the gadget chain through the trichotomy case
# split `theta_eq_iff` turns on; the three lines measuring the strict subset `[propext]` need no
# split and are not a regression.
#
# WHAT THESE THIRTEEN LINES DO NOT ASSERT. The reduction theorem is CONDITIONAL on two explicit
# named hypotheses: `hmarkers`, an enough-worlds condition on the frame, and `hinexpr`, the
# inexpressibility of the gap-anchored past property. `hinexpr` stands for a collapse argument
# derived in prose in the module's own docstring, in the style of Gabbay, Hodkinson and Reynolds
# vol. 1, Lemma 12.4.2, and NOT formalized anywhere in this tree. Their presence in this
# baseline pins axiom profiles and nothing else: no unconditional non-definability claim for the
# open-future modal at the base or dense classes is asserted here, and nothing here bears on the
# integer or real classes, where the elimination layer above gives the positive result.
#
# `hmarkers` is now DISCHARGED at one frame and one valuation, and nowhere else.
# `...colourFibre_hmarkers` compiles it at `colourFibre D` under `markerModel D`, and
# `...colourFibre_ofut_not_plusDefinable_of_deltaProp_inexpressible` is the reduction with that
# discharge applied. That is a strictly weaker statement than the reduction theorem's own
# `hmarkers`, which quantifies over every model of the frame and is, read literally, false at
# every frame: a valuation sending the marker atom to False at every state admits no history
# carrying the marker future. `hinexpr` remains UNDISCHARGED in this tree at every frame,
# `colourFibre` included, so neither new line moves the verdict from conditional to
# unconditional.
#
# Five final matched pairs close this baseline pair, appended last in both heredocs, for the
# `docs/theorem-index.md` rows of
# `FormalSystem/Metalogic/ZTimeSubstitutionBridge.lean` -- the two-step bridge from ℤ-time
# validity of an L formula to TM⁺ theoremhood of every `substPlus` instance of it.
# `...wordOf` is the bi-infinite Z-word read off a task model and a world history over the
# carrier `ℤ`; `...truthAt_iff_intTruth_of_boxFree` says box-free task-frame truth is a datum of
# that word alone; `...validZTime_of_boxFree_intTruth` turns truth on every such word into
# `ValidZTime`; `...plusDerivable_substPlus_of_validZTime` is the bridge itself, composing
# `completeness_ztime` with `plusDerivable_substPlus_nil`; and
# `...plusDerivable_substPlus_of_boxFree_intTruth` is the corollary over the linear fragment.
# `Classical.choice` enters the last three through `completeness_ztime` and the carrier
# normalization `validZTime_iff_validInt` behind them; the first two measure the strict subset
# `[propext]`, which is not a regression and is why their ledger rows must not read `pcq`.
#
# WHAT THESE FIVE LINES DO NOT ASSERT. The `isBoxFree` hypothesis on the last three is
# LOAD-BEARING, not cosmetic: `IntTruth`'s `box` arm is deliberately degenerate (it returns
# `True` at every argument), so without that hypothesis the Z-word-to-`ValidZTime` transfer is
# outright false at `□⊥`. These lines pin axiom profiles and nothing else: no claim that the
# bridge covers box-containing formulas, no ω-word (one-sided) linear semantics, and no
# formalization of any part of [reynolds2001] §§7-15 is asserted anywhere here.
#
# The second block below (soundness onward) is the SORRY-FREE claim set of
# FormalSystem/Metalogic.lean's module docstring. Every declaration that docstring calls
# SORRY-FREE is pinned here or by C2, so no such claim is prose-only: the docstring asserts
# it and this baseline proves it. Adding a SORRY-FREE bullet to Metalogic.lean without
# adding its subject here reintroduces exactly the drift this block exists to prevent.
read -r -d '' C14_BASELINE <<'C14BASE'
'FormalSystem.Metalogic.Decidability.sound_of_isValid' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.completeness_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.strongCompletenessBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.strongCompletenessDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.semantic_deduction_in' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_consequence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_setConsequence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.strongCompleteness_of_compact' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.setConsequence_of_not_satisfiable' depends on axioms: [propext]
'FormalSystem.Metalogic.compact_of_strongCompleteness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.strongCompleteness_iff_compact' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.not_compact_of_witness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.not_strongCompleteness_of_witness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.compact_of_modelExistence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.modelExistence_of_compact' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.compact_iff_modelExistence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.consequence_completeness_base' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.completeness_base' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_base_consequence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.consequence_completeness_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.completeness_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_dense_consequence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.consequence_completeness_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.completeness_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_ztime_consequence' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.sat_ofModel_frame' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.modelExistence_of_satPreserved' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.modelExistenceBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.modelExistenceDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.compactBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.compactDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.truthAt_next_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.truthAt_next_iterate' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.archWitness_finitely_satisfiable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.archWitness_not_satisfiable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.notStrongCompletenessZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.qDepth_qAlpha' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.dedWitness_core' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.dedWitness_not_satisfiable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.dedWitness_finitely_satisfiable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.notStrongCompletenessRTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.modelExistenceRTime_refuted' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.tmMinusComplete_iff_forward' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.tmMinusCompleteBase_iff_forwardBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.tmMinusCompleteZTime_iff_forwardZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.tmMinusCompleteDense_iff_forwardDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.tmMinusCompleteRTime_iff_forwardRTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.qAlpha_step' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.exists_strictMono_qPoints' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.setConsequence_iff_not_satisfiable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.satisfiableSet_iff_finitelySatisfiable' depends on axioms: [propext]
'FormalSystem.Metalogic.modelExistence_iff_finitelySatisfiable' depends on axioms: [propext]
'FormalSystem.Metalogic.soundness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.soundness_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.countermodel_discrete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.notCompactZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.notCompactRTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.MinusLanguage.truthAt_tr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_soundness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_soundness_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_soundness_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_soundness_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_not_derivable_nil_bot' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.minus_not_derivable_nil_bot_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.translate' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.derivable_translate' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.ceb_backward' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.cef_backward' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.ced_backward' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.cec_backward' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.TMFrag' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.tmFrag_sound' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_complete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_complete_base' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_complete_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_complete_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_complete_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmMinus_le_tmFrag' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmMinus_lt_tmFrag_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusExt_le_tmFrag' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusExt_sigmaBase_le_tmFrag' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusExt_sigmaZTime_le_tmFrag' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmMinus_lt_minusExt_sigmaBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmMinus_lt_minusExt_sigmaZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmFrag_chainValidIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusExt_iff_tmFrag_of_chainComplete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.chainComplete_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusExt_iff_tmFrag_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusValidIn_chainValidIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.tmMinusComplete_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.forward_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.boxGlobalFuture' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.boxGlobalPast' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.notBoxGlobalFuture' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.notBoxGlobalPast' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.minusCompactBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.minusCompactDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.plus_soundness_validIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.plusDerivable_ofFormula_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.Fragments.conservative_of_translation' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.Fragments.boolean_conservative' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.Fragments.modal_conservative' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.plusValidIn_ofFormula_iff' depends on axioms: [propext]
'FormalSystem.Metalogic.Decidability.decide' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.galoisClosed_mod' depends on axioms: [propext]
'FormalSystem.Semantics.galoisClosed_of_indicator' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.galoisClosed_sat_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.galoisClosed_isDiscrete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.validOn_nextTop_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.validOn_nextTop_iff_isDiscrete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.sat_rtime_ssubset_mod_axiomSet' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.sat_ztime_ssubset_mod_axiomSet' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.deterministic_not_plusDefinable' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.plus_incomplete_base' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.Kamp.kampPriorExpressiveCompleteness' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.uSExpressivelyCompleteOverPrior' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.consequence_completeness_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.completeness_rtime_engine' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.countermodel_dedekind_dense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.StarLanguage.StarDerivationTree' depends on axioms: [propext]
'FormalSystem.Metalogic.Conservativity.star_soundness_validIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.starDerivable_ofFormula_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.starConservative_of_plusComplete' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.plusIncomplete_of_starNonconservative' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.real_lub_of_bddAbove' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.BXCanonical.dedekind_box_dense_mem' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.detCompletenessBase' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.detCompletenessDense' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.detCompletenessZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.detCompletenessRTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.logicDeterministicEqDeterminedValid' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.OpenLanguage.hnOpen_openValid' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.OpenLanguage.hnStab_refuted_sinkFrame' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.OpenLanguage.hnOpenMirror_openValid' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.OpenLanguage.openValid_reflectTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.OpenLanguage.OpenDerivationTree' depends on axioms: [propext]
'FormalSystem.OpenLanguage.openDerivable_of_plusDerivable' depends on axioms: [propext, Quot.sound]
'FormalSystem.OpenLanguage.plusDerivable_of_openDerivable' depends on axioms: [propext, Quot.sound]
'FormalSystem.OpenLanguage.plusDerivable_openDerivable_iff' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Conservativity.openAxiom_validIn_min' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.openAxiom_reflect_time_validIn_min' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.open_soundness_validIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.openDerivable_ofFormula_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Conservativity.openDerivable_ofPlus_iff' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Deterministic.openValidDetIn_iff_plusValidDetIn_eraseOpen' depends on axioms: [propext]
'FormalSystem.Metalogic.Deterministic.detDerivable_eraseOpen_of_openValidDetIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.ofutP_or_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.opastP_or_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.ofutP_sepForm_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.opastP_sepForm_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.openTruthAt_iff_tr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.openValidIn_ztime_iff_tr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.openValidIn_rtime_iff_tr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.ofutP_of_futDet' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.decidableOpenValidInOfTranslation' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.openDecider_correct' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.exists_translation_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.exists_translation_rtime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.decidableOpenValidZTimeOfTr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.decidableOpenValidRTimeOfTr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.openComplete_of_plusComplete_in' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.openValid_of_plusSound' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.typePair_image_stabClass' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_swap' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_congr_of_update' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.toPlus_abstr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_toPlus_iff' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.pointwise_ztime_of_pointwise_int' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_untl_or_event' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_or_event' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_untl_and_guard' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_and_guard' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.exists_least_above' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_untl' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_untl_strong' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce_strong' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_allFuture' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case1' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case2' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case3' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case4' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case5' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case5_guard_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce_distrib' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case8' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case7' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case6' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepSnce' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepSnce' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isUTyped_sepSnce' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepU' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepU' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isUTyped_sepU' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepMulti' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepMulti' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.uTypes_sepMulti' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.uTypeCount_snce_substLeaf_le' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.untlDepth_lt_of_mem_innerTypes' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sep7' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sep7' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_of_junctionDepth_le_one' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.junctionDepth_sep8Step_snce_le' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sep_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sep' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.sep' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.cnfTruth_cnf' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepFormUS_package' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.sepZ' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.sepZ_sepClauses' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.plusTruthAt_sepZ_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.separationOver_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.trZ' depends on axioms: [propext]
'FormalSystem.Metalogic.Expressiveness.openTruthAt_iff_trZ' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Expressiveness.openValidIn_ztime_iff_trZ' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.ofut_pastDet' depends on axioms: [propext]
'FormalSystem.Metalogic.Independence.opast_futDet' depends on axioms: [propext]
'FormalSystem.Metalogic.Independence.MarkerGadget.theta_eq_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.MarkerGadget.nu_iff_le' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.MarkerGadget.run_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.MarkerGadget.delta_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.MarkerGadget.deltaProp_pastDet' depends on axioms: [propext]
'FormalSystem.Metalogic.Independence.MarkerGadget.dofut_probe_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.MarkerGadget.ofut_neg_probe_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.ofut_not_plusDefinable_of_deltaProp_inexpressible' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.colourFibre_isRegular' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.colourFibre_hmarkers' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.colourFibre_ofut_not_plusDefinable_of_deltaProp_inexpressible' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.HybridLanguage.regFree_invariance' depends on axioms: [propext, Quot.sound]
'FormalSystem.HybridLanguage.recF_defines' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.HybridLanguage.transF_defines' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.QuantLanguage.lifted_invariance' depends on axioms: [propext, Quot.sound]
'FormalSystem.QuantLanguage.qRec_defines' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.QuantLanguage.standard_not_invariant' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.validIn_iff_validDetIn' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Deterministic.valid_iff_valid_deterministic' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.static_iff_uniformDwell' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.static_of_finite' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.static_of_countable' depends on axioms: [propext, Classical.choice, Quot.sound]
'Sierpinski.const_of_isClosed_levelSet' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TimeIndexed.constantHistories_of_lub' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TimeIndexed.qSwitchFrame_not_constantHistories' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.validIn_iff_recurrenceFree' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.plusValidIn_iff_recurrenceFree' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.starValidIn_iff_recurrenceFree' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.t1Space_iff_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.funnel_not_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.funnel_t1Space_coneTopology' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.funnel_serial' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.funnel_compositional' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.funnel_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TaskFrame.exists_mem_image_of_directedFamily' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TaskFrame.exists_mem_image_of_directedFamily_Icc' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TaskFrame.finalTopology_eq_of_surjective_open_history' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.TwoOrigins.frame_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.TwoOrigins.taskFrame_t1_not_t2' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.Hedgehog.frame_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.Hedgehog.taskFrame_t1Space' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.GhostRay.frame_not_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.GhostRay.frame_not_r0Space' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.RationalTwoOrigins.not_rel_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.RationalTwoOrigins.not_rel_completion' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.SeparatingFrame.srel_completion' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.SeparatingFrame.not_srel_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.MetricFrame.finalTopology_eq_nbhdTopology' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.MetricFrame.isRegular' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.reflection_of_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.completion_iff_onePointExtension' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.completion_of_isRegular' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.extension_of_completion' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.completion_of_hasNearest' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.completion_of_finite_domain' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.extension_of_isZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.restrict_isPartialHistory' depends on axioms: [propext]
'FormalSystem.Semantics.PartialHistory.eq_restrict_of_extends' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.PartialHistory.exists_restrict_eq' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.exists_worldHistory_restricting_pair' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.restrict_le_restrict_iff' depends on axioms: [propext]
'FormalSystem.Semantics.StateTopology.voidFrame_compositional' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.StateTopology.voidFrame_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.voidFrame_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.voidFrame_not_serial' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.StateTopology.bumpFrame_serial' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.bumpFrame_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.bumpFrame_saturation' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.bumpFrame_not_compositional' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.prior_UZ_minFrameClass_sharp' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.z1_minFrameClass_sharp' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.not_derivable_base_prior_UZ' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.not_derivable_base_z1' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.prior_UZ_validIn_iff_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Independence.z1_validIn_iff_ztime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.exists_witnessFamily_of_not_validZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.validZTime_iff_noCertifiedCandidate' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.Compression.decidableValidZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.decidableDerivableZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hitSig' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.mem_hitOf_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.hit_eq_hitOf_of_presented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_run_of_presented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.stabCheck_iff_of_presented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.decidableStabOfPresented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.hitPresented_of_presented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.presented_modelOf' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.hitCl_modelOf_eq_hitOf' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.exists_hitPresented' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.exists_periodic_subfamily' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.profile_append_congr' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.box_global' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.anchorCons_anchorCells' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.anchorCells_ncard_le' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.kTypeOf_listSeg_replicate_eventually_periodic_bounded' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.kTypeOf_listSeg_replicate_eventually_periodic' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.segZ_const_of_kTypeOf_eq_replicate' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.WeakCanonical.inFamily_of_shrink_run' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.anchorConsFin_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.ladderFrame_isRegular' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.no_fwd' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.no_bwd_of_idle' depends on axioms: [propext]
'FormalSystem.Metalogic.Decidability.RaySummary.ladderFrameAdm_isRegular' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.ladderModel' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.cellAt_const_of_kappa_eq_of_covered' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.cellAt_ladder_eq_of_worldTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.cellAt_const_of_kappa_eq_of_covered_at_time' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.exists_kappa_collision_cellAt_ne_at_K4_clip_pre' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.realizes_of_certAdm_cohBi' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.exists_dovetail_chain' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.PartialHistory.convexGlue' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.PartialHistory.gluing_clause' depends on axioms: [propext, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.paramsOk_params' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.AllZero.not_paramsOk_allZero' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.Decidability.RaySummary.dmax_maximal' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.HistMorphism.plus_invariance' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.HistMorphism.plusValidOn' depends on axioms: [propext, Quot.sound]
'FormalSystem.Semantics.TwoWayBounded.exists_preimage_step_neg' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.FrameOver.translationProduct_twoWayBounded' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TwoWayBounded.exists_histMorphism_of_isZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TwoWayBounded.plus_invariance_of_isZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.NamingRules.plusTruthAt_congr_of_fresh' depends on axioms: [propext]
'FormalSystem.Metalogic.NamingRules.plusTruthAt_clockAnte' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.NamingRules.clock_irr_sound' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.NamingRules.irr_sound' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.marker_mono' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.marker_agree_add' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.omega_limit' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.int_marker_add_le' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.intOrder_omega_cofinal' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.int_marker_exists_gt' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.stg_step' depends on axioms: [propext, Quot.sound]
'FormalSystem.PlusLanguage.omega_chain' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.gle_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.bigAnd_iff' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcN_plusValidInt' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcN_plusValidZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcN_reflectTime_plusValidZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.int_marker_bracket' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcU_plusValidInt' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcU_plusValidZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.PlusLanguage.lcU_reflectTime_plusValidZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TwoWayBounded.exists_histMorphism_of_isZTime_of_constraints' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.TwoWayBounded.plus_invariance_of_isZTime_of_constraints' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.exists_orientedForest_cover_of_constraints' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Semantics.StateTopology.SeparatingFrame.exists_nonSaturated_base_orientedForest_cover' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.wordOf' depends on axioms: [propext]
'FormalSystem.Metalogic.truthAt_iff_intTruth_of_boxFree' depends on axioms: [propext]
'FormalSystem.Metalogic.validZTime_of_boxFree_intTruth' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.plusDerivable_substPlus_of_validZTime' depends on axioms: [propext, Classical.choice, Quot.sound]
'FormalSystem.Metalogic.plusDerivable_substPlus_of_boxFree_intTruth' depends on axioms: [propext, Classical.choice, Quot.sound]
C14BASE

if [ "$RUN_BUILD" -eq 1 ]; then
  C14_SRC=$(mktemp --suffix=.lean)
  cat >"$C14_SRC" <<'C14LEAN'
import FormalSystem
#print axioms FormalSystem.Metalogic.Decidability.sound_of_isValid
#print axioms FormalSystem.Metalogic.completeness_rtime
#print axioms FormalSystem.Metalogic.strongCompletenessBase
#print axioms FormalSystem.Metalogic.strongCompletenessDense
#print axioms FormalSystem.Metalogic.semantic_deduction_in
#print axioms FormalSystem.Metalogic.soundness_consequence
#print axioms FormalSystem.Metalogic.soundness_setConsequence
#print axioms FormalSystem.Metalogic.strongCompleteness_of_compact
#print axioms FormalSystem.Metalogic.setConsequence_of_not_satisfiable
#print axioms FormalSystem.Metalogic.compact_of_strongCompleteness
#print axioms FormalSystem.Metalogic.strongCompleteness_iff_compact
#print axioms FormalSystem.Metalogic.not_compact_of_witness
#print axioms FormalSystem.Metalogic.not_strongCompleteness_of_witness
#print axioms FormalSystem.Metalogic.compact_of_modelExistence
#print axioms FormalSystem.Metalogic.modelExistence_of_compact
#print axioms FormalSystem.Metalogic.compact_iff_modelExistence
#print axioms FormalSystem.Metalogic.consequence_completeness_base
#print axioms FormalSystem.Metalogic.completeness_base
#print axioms FormalSystem.Metalogic.soundness_base_consequence
#print axioms FormalSystem.Metalogic.consequence_completeness_dense
#print axioms FormalSystem.Metalogic.completeness_dense
#print axioms FormalSystem.Metalogic.soundness_dense_consequence
#print axioms FormalSystem.Metalogic.consequence_completeness_ztime
#print axioms FormalSystem.Metalogic.completeness_ztime
#print axioms FormalSystem.Metalogic.soundness_ztime_consequence
#print axioms FormalSystem.Metalogic.sat_ofModel_frame
#print axioms FormalSystem.Metalogic.modelExistence_of_satPreserved
#print axioms FormalSystem.Metalogic.modelExistenceBase
#print axioms FormalSystem.Metalogic.modelExistenceDense
#print axioms FormalSystem.Metalogic.compactBase
#print axioms FormalSystem.Metalogic.compactDense
#print axioms FormalSystem.Metalogic.truthAt_next_iff
#print axioms FormalSystem.Metalogic.truthAt_next_iterate
#print axioms FormalSystem.Metalogic.archWitness_finitely_satisfiable
#print axioms FormalSystem.Metalogic.archWitness_not_satisfiable
#print axioms FormalSystem.Metalogic.notStrongCompletenessZTime
#print axioms FormalSystem.Metalogic.qDepth_qAlpha
#print axioms FormalSystem.Metalogic.dedWitness_core
#print axioms FormalSystem.Metalogic.dedWitness_not_satisfiable
#print axioms FormalSystem.Metalogic.dedWitness_finitely_satisfiable
#print axioms FormalSystem.Metalogic.notStrongCompletenessRTime
#print axioms FormalSystem.Metalogic.modelExistenceRTime_refuted
#print axioms FormalSystem.Metalogic.tmMinusComplete_iff_forward
#print axioms FormalSystem.Metalogic.tmMinusCompleteBase_iff_forwardBase
#print axioms FormalSystem.Metalogic.tmMinusCompleteZTime_iff_forwardZTime
#print axioms FormalSystem.Metalogic.tmMinusCompleteDense_iff_forwardDense
#print axioms FormalSystem.Metalogic.tmMinusCompleteRTime_iff_forwardRTime
#print axioms FormalSystem.Metalogic.qAlpha_step
#print axioms FormalSystem.Metalogic.exists_strictMono_qPoints
#print axioms FormalSystem.Metalogic.setConsequence_iff_not_satisfiable
#print axioms FormalSystem.Metalogic.satisfiableSet_iff_finitelySatisfiable
#print axioms FormalSystem.Metalogic.modelExistence_iff_finitelySatisfiable
#print axioms FormalSystem.Metalogic.soundness
#print axioms FormalSystem.Metalogic.soundness_dense
#print axioms FormalSystem.Metalogic.soundness_ztime
#print axioms FormalSystem.Metalogic.soundness_rtime
#print axioms FormalSystem.Metalogic.WeakCanonical.countermodel_discrete
#print axioms FormalSystem.Metalogic.notCompactZTime
#print axioms FormalSystem.Metalogic.notCompactRTime
#print axioms FormalSystem.MinusLanguage.truthAt_tr
#print axioms FormalSystem.Metalogic.minus_soundness
#print axioms FormalSystem.Metalogic.minus_soundness_dense
#print axioms FormalSystem.Metalogic.minus_soundness_ztime
#print axioms FormalSystem.Metalogic.minus_soundness_rtime
#print axioms FormalSystem.Metalogic.minus_not_derivable_nil_bot
#print axioms FormalSystem.Metalogic.minus_not_derivable_nil_bot_ztime
#print axioms FormalSystem.Metalogic.Conservativity.translate
#print axioms FormalSystem.Metalogic.Conservativity.derivable_translate
#print axioms FormalSystem.Metalogic.Conservativity.ceb_backward
#print axioms FormalSystem.Metalogic.Conservativity.cef_backward
#print axioms FormalSystem.Metalogic.Conservativity.ced_backward
#print axioms FormalSystem.Metalogic.Conservativity.cec_backward
#print axioms FormalSystem.Metalogic.Conservativity.TMFrag
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_sound
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_complete
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_complete_base
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_complete_dense
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_complete_ztime
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_complete_rtime
#print axioms FormalSystem.Metalogic.Conservativity.tmMinus_le_tmFrag
#print axioms FormalSystem.Metalogic.Conservativity.tmMinus_lt_tmFrag_ztime
#print axioms FormalSystem.Metalogic.Conservativity.minusExt_le_tmFrag
#print axioms FormalSystem.Metalogic.Conservativity.minusExt_sigmaBase_le_tmFrag
#print axioms FormalSystem.Metalogic.Conservativity.minusExt_sigmaZTime_le_tmFrag
#print axioms FormalSystem.Metalogic.Conservativity.tmMinus_lt_minusExt_sigmaBase
#print axioms FormalSystem.Metalogic.Conservativity.tmMinus_lt_minusExt_sigmaZTime
#print axioms FormalSystem.Metalogic.Conservativity.tmFrag_chainValidIn
#print axioms FormalSystem.Metalogic.Conservativity.minusExt_iff_tmFrag_of_chainComplete
#print axioms FormalSystem.Metalogic.Conservativity.chainComplete_dense
#print axioms FormalSystem.Metalogic.Conservativity.minusExt_iff_tmFrag_dense
#print axioms FormalSystem.Metalogic.Conservativity.minusValidIn_chainValidIn
#print axioms FormalSystem.Metalogic.Conservativity.tmMinusComplete_dense
#print axioms FormalSystem.Metalogic.Conservativity.forward_dense
#print axioms FormalSystem.Metalogic.Conservativity.boxGlobalFuture
#print axioms FormalSystem.Metalogic.Conservativity.boxGlobalPast
#print axioms FormalSystem.Metalogic.Conservativity.notBoxGlobalFuture
#print axioms FormalSystem.Metalogic.Conservativity.notBoxGlobalPast
#print axioms FormalSystem.Metalogic.Conservativity.minusCompactBase
#print axioms FormalSystem.Metalogic.Conservativity.minusCompactDense
#print axioms FormalSystem.Metalogic.Conservativity.plus_soundness_validIn
#print axioms FormalSystem.Metalogic.Conservativity.plusDerivable_ofFormula_iff
#print axioms FormalSystem.Metalogic.Conservativity.Fragments.conservative_of_translation
#print axioms FormalSystem.Metalogic.Conservativity.Fragments.boolean_conservative
#print axioms FormalSystem.Metalogic.Conservativity.Fragments.modal_conservative
#print axioms FormalSystem.PlusLanguage.plusValidIn_ofFormula_iff
#print axioms FormalSystem.Metalogic.Decidability.decide
#print axioms FormalSystem.Semantics.galoisClosed_mod
#print axioms FormalSystem.Semantics.galoisClosed_of_indicator
#print axioms FormalSystem.Semantics.galoisClosed_sat_dense
#print axioms FormalSystem.Semantics.galoisClosed_isDiscrete
#print axioms FormalSystem.Semantics.validOn_nextTop_iff
#print axioms FormalSystem.Semantics.validOn_nextTop_iff_isDiscrete
#print axioms FormalSystem.Metalogic.Independence.sat_rtime_ssubset_mod_axiomSet
#print axioms FormalSystem.Metalogic.Independence.sat_ztime_ssubset_mod_axiomSet
#print axioms FormalSystem.Metalogic.Independence.deterministic_not_plusDefinable
#print axioms FormalSystem.Metalogic.Independence.plus_incomplete_base
#print axioms FormalSystem.Metalogic.Expressiveness.Kamp.kampPriorExpressiveCompleteness
#print axioms FormalSystem.Metalogic.Expressiveness.uSExpressivelyCompleteOverPrior
#print axioms FormalSystem.Metalogic.consequence_completeness_rtime
#print axioms FormalSystem.Metalogic.BXCanonical.completeness_rtime_engine
#print axioms FormalSystem.Metalogic.BXCanonical.countermodel_dedekind_dense
#print axioms FormalSystem.StarLanguage.StarDerivationTree
#print axioms FormalSystem.Metalogic.Conservativity.star_soundness_validIn
#print axioms FormalSystem.Metalogic.Conservativity.starDerivable_ofFormula_iff
#print axioms FormalSystem.Metalogic.Conservativity.starConservative_of_plusComplete
#print axioms FormalSystem.Metalogic.Conservativity.plusIncomplete_of_starNonconservative
#print axioms FormalSystem.Metalogic.BXCanonical.real_lub_of_bddAbove
#print axioms FormalSystem.Metalogic.BXCanonical.dedekind_box_dense_mem
#print axioms FormalSystem.Metalogic.Deterministic.detCompletenessBase
#print axioms FormalSystem.Metalogic.Deterministic.detCompletenessDense
#print axioms FormalSystem.Metalogic.Deterministic.detCompletenessZTime
#print axioms FormalSystem.Metalogic.Deterministic.detCompletenessRTime
#print axioms FormalSystem.Metalogic.Deterministic.logicDeterministicEqDeterminedValid
#print axioms FormalSystem.OpenLanguage.hnOpen_openValid
#print axioms FormalSystem.OpenLanguage.hnStab_refuted_sinkFrame
#print axioms FormalSystem.OpenLanguage.hnOpenMirror_openValid
#print axioms FormalSystem.OpenLanguage.openValid_reflectTime
#print axioms FormalSystem.OpenLanguage.OpenDerivationTree
#print axioms FormalSystem.OpenLanguage.openDerivable_of_plusDerivable
#print axioms FormalSystem.OpenLanguage.plusDerivable_of_openDerivable
#print axioms FormalSystem.OpenLanguage.plusDerivable_openDerivable_iff
#print axioms FormalSystem.Metalogic.Conservativity.openAxiom_validIn_min
#print axioms FormalSystem.Metalogic.Conservativity.openAxiom_reflect_time_validIn_min
#print axioms FormalSystem.Metalogic.Conservativity.open_soundness_validIn
#print axioms FormalSystem.Metalogic.Conservativity.openDerivable_ofFormula_iff
#print axioms FormalSystem.Metalogic.Conservativity.openDerivable_ofPlus_iff
#print axioms FormalSystem.Metalogic.Deterministic.openValidDetIn_iff_plusValidDetIn_eraseOpen
#print axioms FormalSystem.Metalogic.Deterministic.detDerivable_eraseOpen_of_openValidDetIn
#print axioms FormalSystem.Metalogic.Expressiveness.ofutP_or_iff
#print axioms FormalSystem.Metalogic.Expressiveness.opastP_or_iff
#print axioms FormalSystem.Metalogic.Expressiveness.ofutP_sepForm_iff
#print axioms FormalSystem.Metalogic.Expressiveness.opastP_sepForm_iff
#print axioms FormalSystem.Metalogic.Expressiveness.openTruthAt_iff_tr
#print axioms FormalSystem.Metalogic.Expressiveness.openValidIn_ztime_iff_tr
#print axioms FormalSystem.Metalogic.Expressiveness.openValidIn_rtime_iff_tr
#print axioms FormalSystem.Metalogic.Expressiveness.ofutP_of_futDet
#print axioms FormalSystem.Metalogic.Expressiveness.decidableOpenValidInOfTranslation
#print axioms FormalSystem.Metalogic.Expressiveness.openDecider_correct
#print axioms FormalSystem.Metalogic.Expressiveness.exists_translation_ztime
#print axioms FormalSystem.Metalogic.Expressiveness.exists_translation_rtime
#print axioms FormalSystem.Metalogic.Expressiveness.decidableOpenValidZTimeOfTr
#print axioms FormalSystem.Metalogic.Expressiveness.decidableOpenValidRTimeOfTr
#print axioms FormalSystem.Metalogic.Expressiveness.openComplete_of_plusComplete_in
#print axioms FormalSystem.Metalogic.Expressiveness.openValid_of_plusSound
#print axioms FormalSystem.Metalogic.Expressiveness.typePair_image_stabClass
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_swap
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_congr_of_update
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.toPlus_abstr
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_toPlus_iff
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.pointwise_ztime_of_pointwise_int
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_untl_or_event
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_or_event
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_untl_and_guard
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_and_guard
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.exists_least_above
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_untl
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_untl_strong
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce_strong
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_snce_allFuture
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case1
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case2
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case3
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case4
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case5
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case5_guard_iff
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_neg_snce_distrib
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case8
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case7
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_case6
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepSnce
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepSnce
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isUTyped_sepSnce
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepU
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepU
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isUTyped_sepU
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepMulti
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sepMulti
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.uTypes_sepMulti
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.uTypeCount_snce_substLeaf_le
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.untlDepth_lt_of_mem_innerTypes
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sep7
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sep7
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_of_junctionDepth_le_one
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.junctionDepth_sep8Step_snce_le
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sep_iff
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.isSeparated_sep
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.sep
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.cnfTruth_cnf
#print axioms FormalSystem.Metalogic.Expressiveness.SeparationZ.usTruth_sepFormUS_package
#print axioms FormalSystem.Metalogic.Expressiveness.sepZ
#print axioms FormalSystem.Metalogic.Expressiveness.sepZ_sepClauses
#print axioms FormalSystem.Metalogic.Expressiveness.plusTruthAt_sepZ_iff
#print axioms FormalSystem.Metalogic.Expressiveness.separationOver_ztime
#print axioms FormalSystem.Metalogic.Expressiveness.trZ
#print axioms FormalSystem.Metalogic.Expressiveness.openTruthAt_iff_trZ
#print axioms FormalSystem.Metalogic.Expressiveness.openValidIn_ztime_iff_trZ
#print axioms FormalSystem.Metalogic.Independence.ofut_pastDet
#print axioms FormalSystem.Metalogic.Independence.opast_futDet
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.theta_eq_iff
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.nu_iff_le
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.run_iff
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.delta_iff
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.deltaProp_pastDet
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.dofut_probe_iff
#print axioms FormalSystem.Metalogic.Independence.MarkerGadget.ofut_neg_probe_iff
#print axioms FormalSystem.Metalogic.Independence.ofut_not_plusDefinable_of_deltaProp_inexpressible
#print axioms FormalSystem.Metalogic.Independence.colourFibre_isRegular
#print axioms FormalSystem.Metalogic.Independence.colourFibre_hmarkers
#print axioms FormalSystem.Metalogic.Independence.colourFibre_ofut_not_plusDefinable_of_deltaProp_inexpressible
#print axioms FormalSystem.HybridLanguage.regFree_invariance
#print axioms FormalSystem.HybridLanguage.recF_defines
#print axioms FormalSystem.HybridLanguage.transF_defines
#print axioms FormalSystem.QuantLanguage.lifted_invariance
#print axioms FormalSystem.QuantLanguage.qRec_defines
#print axioms FormalSystem.QuantLanguage.standard_not_invariant
#print axioms FormalSystem.Metalogic.Deterministic.validIn_iff_validDetIn
#print axioms FormalSystem.Metalogic.Deterministic.valid_iff_valid_deterministic
#print axioms FormalSystem.Semantics.FrameOver.static_iff_uniformDwell
#print axioms FormalSystem.Semantics.FrameOver.static_of_finite
#print axioms FormalSystem.Semantics.FrameOver.static_of_countable
#print axioms Sierpinski.const_of_isClosed_levelSet
#print axioms FormalSystem.Semantics.TimeIndexed.constantHistories_of_lub
#print axioms FormalSystem.Semantics.TimeIndexed.qSwitchFrame_not_constantHistories
#print axioms FormalSystem.Semantics.validIn_iff_recurrenceFree
#print axioms FormalSystem.Semantics.plusValidIn_iff_recurrenceFree
#print axioms FormalSystem.Semantics.starValidIn_iff_recurrenceFree
#print axioms FormalSystem.Semantics.FrameOver.t1Space_iff_limit
#print axioms FormalSystem.Semantics.StateTopology.funnel_not_limit
#print axioms FormalSystem.Semantics.StateTopology.funnel_t1Space_coneTopology
#print axioms FormalSystem.Semantics.StateTopology.funnel_serial
#print axioms FormalSystem.Semantics.StateTopology.funnel_compositional
#print axioms FormalSystem.Semantics.StateTopology.funnel_saturation
#print axioms FormalSystem.Semantics.TaskFrame.exists_mem_image_of_directedFamily
#print axioms FormalSystem.Semantics.TaskFrame.exists_mem_image_of_directedFamily_Icc
#print axioms FormalSystem.Semantics.TaskFrame.finalTopology_eq_of_surjective_open_history
#print axioms FormalSystem.Semantics.StateTopology.TwoOrigins.frame_saturation
#print axioms FormalSystem.Semantics.StateTopology.TwoOrigins.taskFrame_t1_not_t2
#print axioms FormalSystem.Semantics.StateTopology.Hedgehog.frame_saturation
#print axioms FormalSystem.Semantics.StateTopology.Hedgehog.taskFrame_t1Space
#print axioms FormalSystem.Semantics.StateTopology.GhostRay.frame_not_limit
#print axioms FormalSystem.Semantics.StateTopology.GhostRay.frame_not_r0Space
#print axioms FormalSystem.Semantics.StateTopology.RationalTwoOrigins.not_rel_saturation
#print axioms FormalSystem.Semantics.StateTopology.RationalTwoOrigins.not_rel_completion
#print axioms FormalSystem.Semantics.StateTopology.SeparatingFrame.srel_completion
#print axioms FormalSystem.Semantics.StateTopology.SeparatingFrame.not_srel_saturation
#print axioms FormalSystem.Semantics.StateTopology.MetricFrame.finalTopology_eq_nbhdTopology
#print axioms FormalSystem.Semantics.StateTopology.MetricFrame.isRegular
#print axioms FormalSystem.Semantics.FrameOver.reflection_of_limit
#print axioms FormalSystem.Semantics.PartialHistory.completion_iff_onePointExtension
#print axioms FormalSystem.Semantics.PartialHistory.completion_of_isRegular
#print axioms FormalSystem.Semantics.PartialHistory.extension_of_completion
#print axioms FormalSystem.Semantics.PartialHistory.completion_of_hasNearest
#print axioms FormalSystem.Semantics.PartialHistory.completion_of_finite_domain
#print axioms FormalSystem.Semantics.PartialHistory.extension_of_isZTime
#print axioms FormalSystem.Semantics.PartialHistory.restrict_isPartialHistory
#print axioms FormalSystem.Semantics.PartialHistory.eq_restrict_of_extends
#print axioms FormalSystem.Semantics.PartialHistory.exists_restrict_eq
#print axioms FormalSystem.Semantics.PartialHistory.exists_worldHistory_restricting_pair
#print axioms FormalSystem.Semantics.PartialHistory.restrict_le_restrict_iff
#print axioms FormalSystem.Semantics.StateTopology.voidFrame_compositional
#print axioms FormalSystem.Semantics.StateTopology.voidFrame_limit
#print axioms FormalSystem.Semantics.StateTopology.voidFrame_saturation
#print axioms FormalSystem.Semantics.StateTopology.voidFrame_not_serial
#print axioms FormalSystem.Semantics.StateTopology.bumpFrame_serial
#print axioms FormalSystem.Semantics.StateTopology.bumpFrame_limit
#print axioms FormalSystem.Semantics.StateTopology.bumpFrame_saturation
#print axioms FormalSystem.Semantics.StateTopology.bumpFrame_not_compositional
#print axioms FormalSystem.Metalogic.Independence.prior_UZ_minFrameClass_sharp
#print axioms FormalSystem.Metalogic.Independence.z1_minFrameClass_sharp
#print axioms FormalSystem.Metalogic.Independence.not_derivable_base_prior_UZ
#print axioms FormalSystem.Metalogic.Independence.not_derivable_base_z1
#print axioms FormalSystem.Metalogic.Independence.prior_UZ_validIn_iff_ztime
#print axioms FormalSystem.Metalogic.Independence.z1_validIn_iff_ztime
#print axioms FormalSystem.Metalogic.Decidability.exists_witnessFamily_of_not_validZTime
#print axioms FormalSystem.Metalogic.Decidability.validZTime_iff_noCertifiedCandidate
#print axioms FormalSystem.Metalogic.Decidability.Compression.decidableValidZTime
#print axioms FormalSystem.Metalogic.decidableDerivableZTime
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hit
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_hitSig
#print axioms FormalSystem.Metalogic.WeakCanonical.mem_hitOf_iff
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.hit_eq_hitOf_of_presented
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.plusStab_iff_forall_run_of_presented
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.stabCheck_iff_of_presented
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.decidableStabOfPresented
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.hitPresented_of_presented
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.presented_modelOf
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.hitCl_modelOf_eq_hitOf
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.exists_hitPresented
#print axioms FormalSystem.Metalogic.WeakCanonical.exists_periodic_subfamily
#print axioms FormalSystem.Metalogic.WeakCanonical.profile_append_congr
#print axioms FormalSystem.PlusLanguage.box_global
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.anchorCons_anchorCells
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.anchorCells_ncard_le
#print axioms FormalSystem.Metalogic.WeakCanonical.kTypeOf_listSeg_replicate_eventually_periodic_bounded
#print axioms FormalSystem.Metalogic.WeakCanonical.kTypeOf_listSeg_replicate_eventually_periodic
#print axioms FormalSystem.Metalogic.WeakCanonical.segZ_const_of_kTypeOf_eq_replicate
#print axioms FormalSystem.Metalogic.WeakCanonical.inFamily_of_shrink_run
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.anchorConsFin_iff
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.ladderFrame_isRegular
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.no_fwd
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.no_bwd_of_idle
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.ladderFrameAdm_isRegular
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.ladderModel
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.cellAt_const_of_kappa_eq_of_covered
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.cellAt_ladder_eq_of_worldTime
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.cellAt_const_of_kappa_eq_of_covered_at_time
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.exists_kappa_collision_cellAt_ne_at_K4_clip_pre
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.realizes_of_certAdm_cohBi
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.exists_dovetail_chain
#print axioms FormalSystem.Semantics.PartialHistory.convexGlue
#print axioms FormalSystem.Semantics.PartialHistory.gluing_clause
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.paramsOk_params
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.AllZero.not_paramsOk_allZero
#print axioms FormalSystem.Metalogic.Decidability.RaySummary.dmax_maximal
#print axioms FormalSystem.Semantics.HistMorphism.plus_invariance
#print axioms FormalSystem.Semantics.HistMorphism.plusValidOn
#print axioms FormalSystem.Semantics.TwoWayBounded.exists_preimage_step_neg
#print axioms FormalSystem.Semantics.FrameOver.translationProduct_twoWayBounded
#print axioms FormalSystem.Semantics.TwoWayBounded.exists_histMorphism_of_isZTime
#print axioms FormalSystem.Semantics.TwoWayBounded.plus_invariance_of_isZTime
#print axioms FormalSystem.Metalogic.NamingRules.plusTruthAt_congr_of_fresh
#print axioms FormalSystem.Metalogic.NamingRules.plusTruthAt_clockAnte
#print axioms FormalSystem.Metalogic.NamingRules.clock_irr_sound
#print axioms FormalSystem.Metalogic.NamingRules.irr_sound
#print axioms FormalSystem.PlusLanguage.marker_mono
#print axioms FormalSystem.PlusLanguage.marker_agree_add
#print axioms FormalSystem.PlusLanguage.omega_limit
#print axioms FormalSystem.PlusLanguage.int_marker_add_le
#print axioms FormalSystem.PlusLanguage.intOrder_omega_cofinal
#print axioms FormalSystem.PlusLanguage.int_marker_exists_gt
#print axioms FormalSystem.PlusLanguage.stg_step
#print axioms FormalSystem.PlusLanguage.omega_chain
#print axioms FormalSystem.PlusLanguage.gle_iff
#print axioms FormalSystem.PlusLanguage.bigAnd_iff
#print axioms FormalSystem.PlusLanguage.lcN_plusValidInt
#print axioms FormalSystem.PlusLanguage.lcN_plusValidZTime
#print axioms FormalSystem.PlusLanguage.lcN_reflectTime_plusValidZTime
#print axioms FormalSystem.PlusLanguage.int_marker_bracket
#print axioms FormalSystem.PlusLanguage.lcU_plusValidInt
#print axioms FormalSystem.PlusLanguage.lcU_plusValidZTime
#print axioms FormalSystem.PlusLanguage.lcU_reflectTime_plusValidZTime
#print axioms FormalSystem.Semantics.TwoWayBounded.exists_histMorphism_of_isZTime_of_constraints
#print axioms FormalSystem.Semantics.TwoWayBounded.plus_invariance_of_isZTime_of_constraints
#print axioms FormalSystem.Semantics.exists_orientedForest_cover_of_constraints
#print axioms FormalSystem.Semantics.StateTopology.SeparatingFrame.exists_nonSaturated_base_orientedForest_cover
#print axioms FormalSystem.Metalogic.wordOf
#print axioms FormalSystem.Metalogic.truthAt_iff_intTruth_of_boxFree
#print axioms FormalSystem.Metalogic.validZTime_of_boxFree_intTruth
#print axioms FormalSystem.Metalogic.plusDerivable_substPlus_of_validZTime
#print axioms FormalSystem.Metalogic.plusDerivable_substPlus_of_boxFree_intTruth
C14LEAN
  C14_OUT=$(lake env lean "$C14_SRC" 2>&1 \
    | sed -e ':a' -e '$!N' -e 's/\n / /' -e 'ta' -e 'P' -e 'D' \
    | grep 'depends on axioms')
  rm -f "$C14_SRC"
  if [ "$C14_OUT" = "$C14_BASELINE" ]; then
    pass C14 "every pinned declaration matches its axiom baseline (the consequence/compactness stack plus every SORRY-FREE claim in Metalogic.lean)"
    while IFS= read -r l; do note "$l"; done <<<"$C14_OUT"
  else
    C14_FAIL=1
    fail C14 "axiom sets diverged from baseline -- this is a HARD STOP, not a new baseline"
    note "--- expected ---"
    while IFS= read -r l; do note "$l"; done <<<"$C14_BASELINE"
    note "--- actual ---"
    while IFS= read -r l; do note "$l"; done <<<"$C14_OUT"
  fi
else
  info C14 "#print axioms half skipped (--no-build); the content scan above still ran"
fi
echo

# ---------------------------------------------------------------------------
# C15: paper-anchor integrity
#
# WHY THIS EXISTS: 30 dangling paper-anchor citations accumulated in this tree
# across six paper editing waves, and not one of them was caught at write time.
# `lem:fibers` alone was cited 17 times after the paper deleted its `\label`.
# Nothing in this script asserted that a `def:`/`thm:`/`lem:`/`cor:`/`app:`/`rmk:`
# citation names an anchor that actually exists.
#
# RESOLUTION SOURCE IS THE RECORD, NOT THE PAPER. docs/reference/paper-definitions-of-record.md
# is this repository's citation source of record (that is the record's own charter),
# and the paper lives in a different repository this one cannot see from CI. Resolving
# against the live .tex would make this check go red whenever the author edits the
# paper -- an event this repository does not control and cannot fix by editing itself.
# So a citation resolves if EITHER:
#
#   (a) it has a row in the record's machine-readable MANIFEST (a pinned anchor), or
#   (b) it has a row in the record's KNOWN-ANCHORS block, whose status is either
#       LIVE-UNPINNED (live in the paper, deliberately not pinned) or DANGLING
#       (retired, commented out, or never existed).
#
# Every anchor is therefore a RECORDED DECISION. An anchor with no row is either a
# typo or an undocumented citation, and both are defects.
#
# SCOPE is deliberate: specs/** is excluded (task artifacts routinely quote anchors
# that were live when they were written, and rewriting history is not the goal), and
# Boneyard/ is excluded (archived modules are frozen). What remains is
# live, load-bearing scope: FormalSystem/ (non-Boneyard), Tests/, typst/, docs/,
# and README.md.
#
# THE RECORD ITSELF IS THE RESOLUTION SOURCE, NOT A CITER: its own prose walks through
# anchors from unrelated math (illustrative "what would an unpinned anchor look like"
# commentary) and changelog shorthand (e.g. `def:BLplus-*`) that name no MANIFEST or
# KNOWN-ANCHORS row. Those are not citations to resolve, they are the resolution data
# itself, so the record file is excluded from the C15_CITED walk below. Every other
# file (the decision records included) stays in scope: a decision record citing a
# dangling or unknown anchor is still a real defect.
# ---------------------------------------------------------------------------
C15_RECORD="docs/reference/paper-definitions-of-record.md"
if [ ! -f "$C15_RECORD" ]; then
  fail C15 "record not found: $C15_RECORD (C15 cannot resolve any anchor without it)"
else
  C15_KNOWN=$(mktemp)
  # (a) manifest rows: anchor_id is field 1; strip the `#SubAnchor` suffix so that
  # `def:frame#Saturation` registers its parent `def:frame` too.
  sed -n '/<!-- MANIFEST:BEGIN -->/,/<!-- MANIFEST:END -->/p' "$C15_RECORD" \
    | grep -v '<!--' | grep -v '^```' | grep -v '^#' | grep -v '^[[:space:]]*$' \
    | cut -d'|' -f1 | sed 's/#.*//' >> "$C15_KNOWN"
  # (b) known-anchor rows
  sed -n '/<!-- KNOWN-ANCHORS:BEGIN -->/,/<!-- KNOWN-ANCHORS:END -->/p' "$C15_RECORD" \
    | grep -v '<!--' | grep -v '^```' | grep -v '^#' | grep -v '^[[:space:]]*$' \
    | cut -d'|' -f1 >> "$C15_KNOWN"
  sort -u -o "$C15_KNOWN" "$C15_KNOWN"

  C15_CITED=$(mktemp)
  # `--include` restricts the walk to documentation-bearing file types; `--exclude-dir`
  # drops the archive (and the record itself -- see the SCOPE note above: it is the
  # resolution source, not a citer). Both are needed: `-h -o` discards the path, so a
  # post-hoc path filter is not available on this pipeline.
  grep -rhoE '\b(def|thm|lem|cor|app|rmk):[A-Za-z0-9][A-Za-z0-9_-]*' \
    --include='*.lean' --include='*.md' --include='*.typ' --exclude-dir=Boneyard \
    --exclude="$(basename "$C15_RECORD")" \
    FormalSystem Tests BimodalTools BimodalLib typst docs README.md 2>/dev/null \
    | sort -u > "$C15_CITED" || true

  C15_UNKNOWN=$(comm -23 "$C15_CITED" "$C15_KNOWN")
  C15_UNKNOWN_COUNT=$(printf '%s' "$C15_UNKNOWN" | grep -c . || true)
  if [ "$C15_UNKNOWN_COUNT" -eq 0 ]; then
    C15_TOTAL=$(grep -c . "$C15_CITED" || true)
    pass C15 "all $C15_TOTAL paper-anchor citation(s) resolve against $C15_RECORD"
  else
    fail C15 "$C15_UNKNOWN_COUNT paper-anchor citation(s) resolve to nothing in $C15_RECORD"
    printf '%s\n' "$C15_UNKNOWN" | head -15 | while IFS= read -r a; do
      [ -z "$a" ] && continue
      loc=$(grep -rlF "$a" --include='*.lean' --include='*.md' --include='*.typ' \
              FormalSystem Tests BimodalTools BimodalLib typst docs README.md 2>/dev/null \
              | grep -v '/Boneyard/' | head -2 | tr '\n' ' ')
      note "$a  <- $loc"
    done
    note "fix the citation, or record the anchor in the record's KNOWN-ANCHORS block"
    note "(status LIVE-UNPINNED if it resolves in the paper, DANGLING if it does not)"
  fi
  rm -f "$C15_KNOWN" "$C15_CITED"
fi

# ---------------------------------------------------------------------------
# C15, second assertion: every theorem-index row is anchored at its declaration
#
# `docs/theorem-index.md` is the repository's single per-theorem ledger, and its
# Paper-label column is only as good as the declaration sites it claims to describe.
# This asserts the round trip: for every row, the named declaration's own `/--` doc
# comment carries a `Paper:` line whose value is either the row's anchor or the
# literal `—` followed by a one-clause reason. `—` is a satisfied cell, not a gap:
# compactness, non-compactness, consequence completeness, the conservativity bridge
# and the expressiveness results are the formalization's own and have no paper
# counterpart to cite.
#
# Structurally INDEPENDENT of the anchor-resolution loop above, and reported
# separately, so that a failure here is never confused with an unresolved anchor and
# neither half can make the other unrunnable.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys

INDEX = "docs/theorem-index.md"
def pas(m): print("PASS  C15  %s" % m)
def bad(m): print("FAIL  C15  %s" % m)
def note(m): print("            %s" % m)

if not os.path.isfile(INDEX):
    bad("theorem index not found: %s (the per-theorem ledger is the second assertion's input)" % INDEX)
    sys.exit(1)

ROW = re.compile(r'^\| (?P<label>.+?) \| (?P<stmt>.+?) \| `(?P<name>FormalSystem\.[^`]+)` \| '
                 r'`(?P<file>[^`]+)` \| (?P<fc>.+?) \| (?P<ax>.+?) \|$')
# `inductive` is in this alternation because the ledger carries rows for type
# declarations, not only for theorems: a derivation-tree type is a headline result in
# exactly the way its soundness theorem is. Widening the alternation can only let a row
# that previously reported "no such declaration" be found and then still be required to
# carry its `Paper:` line -- it cannot silence an existing failure.
#
# The captured identifier class is Unicode (`\w` over `str`), not ASCII: this tree names
# declarations with Greek letters, and an ASCII-only class truncates such a name at its
# first non-ASCII character, so the base name never matches and a landed declaration is
# reported as "no such declaration". The same one-way-safety argument applies -- a wider
# identifier class can only surface a row that was previously invisible, which must then
# still carry its own `Paper:` line to pass.
DECL = re.compile(r'^\s*(?:@\[[^\]]*\]\s*)?(?:private\s+|protected\s+|noncomputable\s+)*'
                  r'(?:theorem|lemma|def|abbrev|instance|inductive)\s+((?:[^\W\d]|[.\'])[\w.\']*)')

rows = []
for line in open(INDEX, encoding="utf-8"):
    m = ROW.match(line.rstrip("\n"))
    if m:
        rows.append((m.group("label").strip().strip("`"), m.group("name"), m.group("file")))

problems = []
cache = {}
for label, name, path in rows:
    if not os.path.isfile(path):
        problems.append("%s: File cell names a path that does not exist (%s)" % (name, path))
        continue
    if ":" in path:
        problems.append("%s: File cell carries a line number (%s); cite declaration names" % (name, path))
        continue
    if path not in cache:
        cache[path] = open(path, encoding="utf-8", errors="replace").read().split("\n")
    lines = cache[path]
    # A declaration match inside a block comment is not a declaration: module
    # docstrings in this tree quote their own theorem statements in ```lean fences.
    code = []
    depth = 0
    for l in lines:
        code.append(depth == 0)
        depth += l.count("/-") - l.count("-/")
        if depth < 0:
            depth = 0
    base = name.split(".")[-1]
    i = None
    for k, l in enumerate(lines):
        if code[k] and DECL.match(l) and DECL.match(l).group(1) == base:
            i = k
            break
    if i is None:
        problems.append("%s: no such declaration in %s" % (name, path))
        continue
    j = i - 1
    while j >= 0 and lines[j].strip().startswith("@["):
        j -= 1
    if j < 0 or not lines[j].strip().endswith("-/"):
        problems.append("%s: has no doc comment to carry its Paper: line" % name)
        continue
    k = j
    while k >= 0 and not lines[k].lstrip().startswith("/--"):
        k -= 1
    block = "\n".join(lines[max(k, 0):j + 1])
    pm = re.search(r'^\s*Paper: (.+)$', block, re.M)
    if not pm:
        problems.append("%s: doc comment carries no `Paper:` line" % name)
        continue
    val = pm.group(1).strip()
    if label == "—":
        if not val.startswith("— ("):
            problems.append("%s: index row has no paper label, so the site must read "
                            "`Paper: — (reason)`; it reads `%s`" % (name, val))
    elif val != "`%s`" % label:
        problems.append("%s: index row cites `%s` but the site reads %s" % (name, label, val))

if not rows:
    bad("theorem index has no parseable rows; the second assertion cannot run")
    sys.exit(1)
if problems:
    bad("%d of %d theorem-index row(s) are not anchored at their declaration" % (len(problems), len(rows)))
    for p in problems[:15]:
        note(p)
    if len(problems) > 15:
        note("... and %d more" % (len(problems) - 15))
    note("every row must carry `Paper: <anchor>` or `Paper: — (reason)` in the")
    note("declaration's own /-- block; `—` is a satisfied cell, not a gap")
    sys.exit(1)
pas("all %d theorem-index row(s) carry their anchor (or `Paper: —`) at the declaration" % len(rows))
sys.exit(0)
PYEOF
C15B_STATUS=$?
[ "$C15B_STATUS" -ne 0 ] && FAILURES=$((FAILURES + 1))
echo

# ---------------------------------------------------------------------------
# C20: file.lean:NNN citations -- two tiers
#
# WHY THIS EXISTS: a `Foo.lean:123` citation is a pointer that rots the moment
# anything above line 123 is edited, and nothing noticed. Measured when this check
# was written: 1,354 such citations in live scope, of which 118 point at a line that
# does not exist or at a blank line. The standing convention is to cite the
# DECLARATION NAME, never file:line -- a name survives every edit that a line number
# does not.
#
# Two tiers, because the two halves have very different costs:
#
#   Tier 1 (GATED, repo-wide live scope). A citation whose target line is out of
#   range, or lands on a blank line, is provably wrong. Machine-detectable, so
#   machine-fixable, so gated everywhere.
#
#   Tier 2 (reported; gated only under ENFORCE_C20=1). ANY file:line citation in
#   publication-facing scope -- README.md, docs/, typst/, every README.md under
#   FormalSystem/, and the aggregators and top-level modules of FormalSystem/,
#   Metalogic/ and Semantics/. These are the surfaces a paper reader and doc-gen4
#   actually land on. `FormalSystem/Metalogic/WeakCanonical/**` is deliberately
#   EXCLUDED from tier 2: its ~1,080 citations are internal proof-engineering
#   navigation notes between files a referee never opens, and gating them would turn
#   a documentation nicety into a thousand-site refactor with real regression risk.
#   They are still covered by tier 1.
#
# A citation whose filename resolves to several live files, or to none, is reported
# as unverifiable rather than failed: the check will not guess which file was meant.
# Neither is an expected steady state -- the per-citer ceiling in the FOURTH ASSERTION
# below gates this category too. An ambiguous basename is fixed by qualifying
# the path until it is unique (`ProofSystem/Axioms.lean:NNN`, not `Axioms.lean:NNN`).
# A file outside the live tree (anything under `Boneyard/`, or a Mathlib source) is
# cited by its path WITHOUT a line number plus the declaration name or a quoted
# comment marker; such a citation carries no `:NNN`, so C20 does not read it, and it
# cannot rot when the archive or a Mathlib bump reflows the target.
#
# THIRD ASSERTION (gated under ENFORCE_C20_DECL=1): the declaration-span cross-check.
# Tier 1 detects a citation pointing at NOTHING. It cannot detect one pointing at the WRONG
# declaration, and that is what a shifted citation almost always does: the re-anchoring tool was
# once run twice over one batch, every citation into the batch moved by twice its delta, and tier
# 1 PASSED, because a doubly shifted citation still lands on some non-blank line. So when the
# citing sentence NAMES a declaration -- `` `foo` (`Bar.lean:12`) `` -- the cited line must fall
# inside that declaration. The reading lives in scripts/lib/lean_citations.py, which
# scripts/reanchor-lean-citations.py --by-name imports too, so the gate and its repair tool can
# never disagree; this block passes it the SAME `CITE` and `resolve` tiers 1 and 2 use.
#
#   * "The declaration at that line" is a SPAN, not the keyword line: from the opening line of
#     the declaration's own `/--` doc comment (walking back past `@[...]` lines, as C15's second
#     assertion does) to the line before the next declaration's span. The exact-`theorem`-line
#     reading was rejected on evidence: PriorExpressivenessDense.lean cites two lines of
#     Kamp/KPlusFaithful.lean for two named theorems, where the first line is the closing `-/`
#     of the first theorem's doc comment and the second is inside the second one's. Both are
#     correct, and both are pinned below as a regression case that must keep resolving. (The
#     line numbers are deliberately not written here: this file is a citer the re-anchoring
#     tool reads, and a `file.lean:NNN` in a comment is a citation it would rewrite.)
#   * A citation PASSES when any name in its sentence is declared in the target file with a span
#     containing the line; FAILS when the names standing immediately before it resolve in the
#     target file and none does; is UNVERIFIABLE (INFO, never failed, never guessed) when those
#     names are declared nowhere in the target file -- an inductive constructor, a structure
#     field, a local binder -- or only ambiguously; and is RESIDUAL when it carries no name.
#   * THE BASELINE. The first run of this assertion found 300-odd named citations already
#     pointing at the wrong declaration -- whole files whose citations sit a constant 12, 27 or
#     35 lines above their targets, stale since before any tool re-anchored anything, and
#     invisible to tier 1 throughout. They are recorded in scripts/c20-declaration-baseline.txt,
#     one `citer|target|names` key per line, on the scripts/nolints.json precedent: the assertion
#     gates every mismatch that is NOT on the baseline, so a new wrong citation -- above all a
#     fresh double shift of citations that were right -- fails the day it appears, while the
#     recorded debt is burned down by `reanchor-lean-citations.py --by-name`. The key carries no
#     line number on purpose: a legitimate re-anchoring pass moves a baselined citation's number
#     without making it any more wrong. A baseline key that no longer fails is reported for
#     pruning. Never add a key to quiet a new failure: fix the number, name the declaration the
#     line is actually in, or drop the line number and cite the name alone.
#   * The residual -- citations carrying no name, which nothing but tier 1 can check -- is
#     still printed as a TODO line at every gate; see the FOURTH ASSERTION below for how it
#     is gated alongside the two UNVERIFIABLE categories above.
#
# FOURTH ASSERTION (gated under ENFORCE_C20_RESIDUAL=1): per-citer ceilings on the three
# previously un-gated sub-counts -- the residual (no declaration name), the
# unverifiable-declaration (the target file does not declare the named thing, or declares it
# ambiguously), and the unverifiable-filename (the cited filename is itself ambiguous or
# resolves to no live file) categories. Each is pinned per CITER FILE in
# scripts/c20-residual-baseline.txt (the scripts/nolints.json model: `<count> <citer-path>
# <category>` rows, generated by the `C20_RESIDUAL_EMIT=1` emit mode so the generator and the
# gate can never disagree about the key shape). A (path, category) pair whose live count
# exceeds its baseline entry fails, as does a pair with a non-zero live count that is absent
# from the baseline entirely (a file newly introducing the defect class). A pair whose live
# count is below its baseline entry is reported for pruning and never fails. No line number is
# recorded, deliberately: an unrelated edit above a citation would otherwise manufacture a new
# finding. Never add or regenerate a baseline row to quiet a new failure: name the declaration,
# qualify the ambiguous path, or drop the line number and cite the name alone.
# ---------------------------------------------------------------------------
export ENFORCE_C20 ENFORCE_C20_DECL ENFORCE_C20_RESIDUAL
python3 - <<'PYEOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
import lean_citations as lc  # noqa: E402

ENFORCE = os.environ.get("ENFORCE_C20") == "1"
ENFORCE_DECL = os.environ.get("ENFORCE_C20_DECL") == "1"
DECL_BASELINE = os.path.join("scripts", "c20-declaration-baseline.txt")

def pas(m): print("PASS  C20  %s" % m)
def bad(m): print("FAIL  C20  %s" % m)
def inf(m): print("INFO  C20  %s" % m)
def soft(m): print("TODO  C20  %s" % m)
def note(m): print("            %s" % m)

CITE = re.compile(r'\b((?:[A-Za-z0-9_]+/)*[A-Za-z0-9_]+\.lean):(\d+)\b')

live = []
for root, dirs, fs in os.walk("."):
    dirs[:] = [d for d in dirs if d not in (".git", ".lake", "Boneyard", "__pycache__", "specs")]
    for f in fs:
        if f.endswith(".lean"):
            live.append(os.path.normpath(os.path.join(root, f)))
by_base = {}
for p in live:
    by_base.setdefault(os.path.basename(p), []).append(p)

def resolve(ref):
    """Return (path, None) when the citation names exactly one live file."""
    if "/" in ref:
        c = [p for p in live if p == ref or p.endswith(os.sep + ref.replace("/", os.sep))]
    else:
        c = by_base.get(ref, [])
    if len(c) == 1:
        return c[0], None
    return None, ("ambiguous" if len(c) > 1 else "unresolved")

SCAN_ROOTS = ["FormalSystem", "BimodalTools", "BimodalLib", "docs", "typst", "Tests", "scripts",
              "README.md"]
SELF = os.path.join("scripts", "check-module-invariants.sh")
files = []
for r in SCAN_ROOTS:
    if os.path.isfile(r):
        files.append(r)
        continue
    for root, dirs, fs in os.walk(r):
        dirs[:] = [d for d in dirs if d not in ("Boneyard", ".lake", "__pycache__")]
        for f in fs:
            if f.endswith((".lean", ".md", ".typ", ".sh")):
                files.append(os.path.normpath(os.path.join(root, f)))
files = sorted(f for f in files if f != SELF)

WEAKCANON = os.path.join("FormalSystem", "Metalogic", "WeakCanonical") + os.sep

def publication_scope(p):
    """The surfaces a paper reader or doc-gen4 lands on."""
    if p.startswith(WEAKCANON):
        return False
    if p == "README.md" or p.startswith("docs" + os.sep) or p.startswith("typst" + os.sep):
        return True
    if os.path.basename(p) == "README.md" and p.startswith("FormalSystem" + os.sep):
        return True
    d = os.path.dirname(p)
    return p.endswith(".lean") and d in ("FormalSystem",
                                         os.path.join("FormalSystem", "Metalogic"),
                                         os.path.join("FormalSystem", "Semantics"))

cache = {}
wrong, unverifiable, pub = [], [], []
total = 0
for p in files:
    for i, l in enumerate(open(p, encoding="utf-8", errors="replace").read().split("\n"), 1):
        for ref, num in CITE.findall(l):
            total += 1
            if publication_scope(p):
                pub.append((p, i, ref, num))
            target, why = resolve(ref)
            if target is None:
                unverifiable.append((p, i, ref, num, why))
                continue
            if target not in cache:
                cache[target] = open(target, encoding="utf-8", errors="replace").read().split("\n")
            tl = cache[target]
            n = int(num)
            if n < 1 or n > len(tl):
                wrong.append((p, i, ref, num, "line %s does not exist; %s has %d lines"
                              % (num, target, len(tl))))
            elif tl[n - 1].strip() == "":
                wrong.append((p, i, ref, num, "line %s of %s is blank" % (num, target)))

status = 0
if wrong:
    bad("tier 1: %d of %d file.lean:NNN citation(s) point at a line that does not exist "
        "or is blank" % (len(wrong), total))
    for p, i, ref, num, why in wrong[:15]:
        note("%s:%d  ->  %s:%s  (%s)" % (p, i, ref, num, why))
    if len(wrong) > 15:
        note("... and %d more" % (len(wrong) - 15))
    note("replace each with the declaration name at the intended site")
    status = 1
else:
    pas("tier 1: all %d resolvable file.lean:NNN citation(s) land on a real, non-blank line"
        % (total - len(unverifiable)))

if unverifiable:
    inf("%d citation(s) name a filename that is ambiguous or resolves to no live file "
        "(not checkable, not failed; qualify the path, or cite a non-live target by name "
        "without a line number)" % len(unverifiable))
    for p, i, ref, num, why in unverifiable[:5]:
        note("%s:%d  ->  %s:%s  (%s)" % (p, i, ref, num, why))

if pub:
    msg = ("tier 2: %d file.lean:NNN citation(s) in publication-facing scope across %d file(s) "
           "(cite the declaration name instead)" % (len(pub), len({p for p, _, _, _ in pub})))
    if ENFORCE:
        bad(msg)
        status = 1
    else:
        soft(msg + " (not yet enforced)")
    seen = {}
    for p, i, ref, num in pub:
        seen[p] = seen.get(p, 0) + 1
    for p in sorted(seen, key=lambda x: -seen[x])[:10]:
        note("%4d  %s" % (seen[p], p))
    if not ENFORCE:
        note("set ENFORCE_C20=1 to make this exit-code-affecting once the scope is clean")
else:
    pas("tier 2: zero file.lean:NNN citations in publication-facing scope")

# --- third assertion: a NAMED citation must land inside the declaration it names -------------
lib_bad = lc.self_test()
if lib_bad:
    bad("declaration-span fixture self-test: %d fixture(s) misjudged" % len(lib_bad))
    for k, want, got in lib_bad:
        note("fixture %s: expected %s, got %s" % (k, want, got))
    sys.exit(1)

spans = {}
verdicts = {lc.PASS: 0, lc.FAIL: 0, lc.UNVERIFIABLE: 0, lc.RESIDUAL: 0}
conts = inside = 0
mismatched, unnamed, residual = [], [], []
for p in files:
    plines = open(p, encoding="utf-8", errors="replace").read().split("\n")
    for idx, l in enumerate(plines):
        for ref, n, _s, _e, is_cont, col, pos, size in lc.grouped_anchors(l, CITE):
            target, _why = resolve(ref)
            if target is None:
                continue
            if target not in spans:
                if target not in cache:
                    cache[target] = open(target, encoding="utf-8",
                                         errors="replace").read().split("\n")
                spans[target] = lc.decl_spans(cache[target])
            verdict, chain, wanted = lc.judge(plines, idx, col, n, pos, size, spans[target], CITE)
            if is_cont:
                conts += 1
            else:
                verdicts[verdict] += 1
            if verdict == lc.PASS:
                inside += 1
            if verdict == lc.FAIL:
                mismatched.append((p, idx + 1, ref, n, chain, wanted, target))
            elif verdict == lc.UNVERIFIABLE and not is_cont:
                unnamed.append((p, idx + 1, ref, n, chain))
            elif verdict == lc.RESIDUAL and not is_cont:
                residual.append((p, idx + 1, ref, n))

def key(p, target, chain):
    return "%s|%s|%s" % (p.replace(os.sep, "/"), target.replace(os.sep, "/"), ",".join(chain))

baseline = {}
if os.path.isfile(DECL_BASELINE):
    for bl in open(DECL_BASELINE, encoding="utf-8"):
        bl = bl.strip()
        if bl and not bl.startswith("#"):
            baseline[bl] = baseline.get(bl, 0) + 1
seen = {}
new_fail = []
for row in mismatched:
    k = key(row[0], row[6], row[4])
    seen[k] = seen.get(k, 0) + 1
    if seen[k] > baseline.get(k, 0):
        new_fail.append(row)
stale = sorted(k for k in baseline if baseline[k] > seen.get(k, 0))
on_baseline = len(mismatched) - len(new_fail)

# The pinned regression case for the span definition (see the header): both must resolve.
PIN_CITER = os.path.join("FormalSystem", "Metalogic", "Expressiveness", "PriorExpressivenessDense.lean")
PIN_TARGET = os.path.join("FormalSystem", "Metalogic", "Expressiveness", "Kamp", "KPlusFaithful.lean")
pin_bad = [r for r in mismatched if r[0] == PIN_CITER and r[6] == PIN_TARGET
           and set(r[4]) & {"prior_hasFaithfulDedekindINF_dense", "prior_hasFaithfulDedekindSUP_dense"}]

named = inside + len(mismatched)          # continuations included, unlike tier 1's total
if new_fail or pin_bad:
    msg = ("declaration span: %d named file.lean:NNN citation(s) land outside the declaration "
           "they name and are not on %s" % (len(new_fail), DECL_BASELINE))
    if ENFORCE_DECL:
        bad(msg)
        status = 1
    else:
        soft(msg + " (not enforced: ENFORCE_C20_DECL=0)")
    for p, i, ref, n, chain, wanted, target in new_fail[:15]:
        note("%s:%d  ->  %s:%d  names %s%s" % (
            p, i, ref, n, "/".join("`%s`" % c for c in chain),
            ", declared at line %d (span %d-%d)" % (wanted.line, wanted.start, wanted.end)
            if wanted else ""))
    if len(new_fail) > 15:
        note("... and %d more" % (len(new_fail) - 15))
    for r in pin_bad:
        note("PINNED REGRESSION CASE no longer resolves: %s:%d -> %s:%d" % (r[0], r[1], r[2], r[3]))
    note("fix the number (python3 scripts/reanchor-lean-citations.py --by-name --files <target>),")
    note("or name the declaration the line is really in, or cite the name with no line number")
else:
    pas("declaration span: all %d named citation(s) land inside a declaration they name, or "
        "are on the recorded baseline" % named)
    note("(%d inside the named declaration's span, %d on %s; %d `:NNN` continuation(s) read)"
         % (inside, on_baseline, DECL_BASELINE, conts))
if on_baseline:
    soft("declaration span: %d recorded mismatch(es) on %s still to repair (--by-name, or by hand where it reports SKIPPED)"
         % (on_baseline, DECL_BASELINE))
if stale:
    inf("declaration span: %d baseline key(s) no longer fail; prune them from %s"
        % (len(stale), DECL_BASELINE))
    for k in stale[:10]:
        note(k)
if unnamed:
    inf("declaration span: %d citation(s) name something the target file does not declare "
        "(a constructor, a field, a binder) or declares ambiguously -- not checkable, not failed"
        % len(unnamed))
soft("declaration span: %d of %d file.lean:NNN citations carry no declaration name "
     "(residual; only tier 1 can check them)" % (verdicts[lc.RESIDUAL], total))
if os.environ.get("C20_DECL_PRINT_KEYS") == "1":
    for row in sorted(mismatched):
        print("KEY   " + key(row[0], row[6], row[4]))

# --- fourth assertion: per-citer ceilings on the residual, unverifiable-declaration and ------
# --- unverifiable-filename sub-counts (see the FOURTH ASSERTION header comment above) --------
RESIDUAL_BASELINE = os.path.join("scripts", "c20-residual-baseline.txt")
ENFORCE_RESIDUAL = os.environ.get("ENFORCE_C20_RESIDUAL") == "1"


def _norm(path):
    return path.replace(os.sep, "/")


residual_counts, unverifiable_decl_counts, unverifiable_file_counts = {}, {}, {}
for row in residual:
    k = _norm(row[0])
    residual_counts[k] = residual_counts.get(k, 0) + 1
for row in unnamed:
    k = _norm(row[0])
    unverifiable_decl_counts[k] = unverifiable_decl_counts.get(k, 0) + 1
for row in unverifiable:
    k = _norm(row[0])
    unverifiable_file_counts[k] = unverifiable_file_counts.get(k, 0) + 1

live_rows = {}
for k, c in residual_counts.items():
    live_rows[(k, "residual")] = c
for k, c in unverifiable_decl_counts.items():
    live_rows[(k, "unverifiable-decl")] = c
for k, c in unverifiable_file_counts.items():
    live_rows[(k, "unverifiable-file")] = c

if os.environ.get("C20_RESIDUAL_EMIT") == "1":
    for (k, cat), c in sorted(live_rows.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        print("%d %s %s" % (c, k, cat))

residual_baseline = {}
if os.path.isfile(RESIDUAL_BASELINE):
    for bl in open(RESIDUAL_BASELINE, encoding="utf-8"):
        bl = bl.strip()
        if not bl or bl.startswith("#"):
            continue
        parts = bl.split()
        if len(parts) != 3:
            continue
        cnt, bpath, bcat = parts
        residual_baseline[(bpath, bcat)] = int(cnt)

residual_fail = []
for (k, cat), c in live_rows.items():
    base = residual_baseline.get((k, cat), 0)
    if c > base:
        residual_fail.append((k, cat, c, base))
residual_prune = [(bpath, bcat, base, live_rows.get((bpath, bcat), 0))
                   for (bpath, bcat), base in residual_baseline.items()
                   if live_rows.get((bpath, bcat), 0) < base]

if residual_fail:
    msg = ("residual ceiling: %d (path, category) pair(s) exceed their pinned ceiling in %s"
           % (len(residual_fail), RESIDUAL_BASELINE))
    if ENFORCE_RESIDUAL:
        bad(msg)
        status = 1
    else:
        soft(msg + " (not enforced: ENFORCE_C20_RESIDUAL=0)")
    for k, cat, c, base in sorted(residual_fail)[:15]:
        note("%s  %s: live %d > baseline %d -- name the declaration, qualify the ambiguous "
             "path, or drop the line number and cite the name alone" % (k, cat, c, base))
    if len(residual_fail) > 15:
        note("... and %d more" % (len(residual_fail) - 15))
else:
    pas("residual ceiling: no (path, category) pair exceeds its pinned ceiling in %s"
        % RESIDUAL_BASELINE)
if residual_prune:
    inf("residual ceiling: %d baseline row(s) exceed their live count; prune them from %s"
        % (len(residual_prune), RESIDUAL_BASELINE))
    for bpath, bcat, base, live in sorted(residual_prune)[:10]:
        note("%d %s %s  (live %d)" % (base, bpath, bcat, live))

sys.exit(status)
PYEOF
C20_STATUS=$?
[ "$C20_STATUS" -ne 0 ] && FAILURES=$((FAILURES + 1))
echo
# ---------------------------------------------------------------------------
# The lakefile root scrape: ONE site, two consumers.
#
# C25 compile-checks every `lean_exe` root; C16's second half lints every root of either kind.
# Both read the list from here rather than each reading `lakefile.toml` for itself, so a newly
# declared target is covered by both the day it is added. The reading itself is delegated to
# scripts/lake_targets.py, the same reader C6's reachability walk, C25N and CI's exe-root step
# use, which applies Lake's omitted defaults (a lean_lib's roots default to its name). The two
# lists come from the `[[lean_exe]]` and `[[lean_lib]]` tables respectively, so they are disjoint
# by construction rather than by filtering.
# ---------------------------------------------------------------------------
LAKE_TARGETS_ERR=""
LAKE_EXE_ROOTS=$(python3 scripts/lake_targets.py exe-roots 2>&1) \
  || { LAKE_TARGETS_ERR="$LAKE_EXE_ROOTS"; LAKE_EXE_ROOTS=""; }
LAKE_LIB_ROOTS=$(python3 scripts/lake_targets.py lib-roots 2>&1) \
  || { LAKE_TARGETS_ERR="${LAKE_TARGETS_ERR:+$LAKE_TARGETS_ERR; }$LAKE_LIB_ROOTS"; LAKE_LIB_ROOTS=""; }
if [ -n "$LAKE_TARGETS_ERR" ]; then
  # Structural, so it fires under --no-build too: every consumer below would otherwise see an
  # empty root list, and only the build-mode consumers treat that as a failure.
  fail LAKE "cannot read Lake targets from lakefile.toml: $LAKE_TARGETS_ERR"
fi

# ---------------------------------------------------------------------------
# C16: environment linters (defsWithUnderscore, docBlame, simpNF, structureInType,
# tacticDocs, unusedArguments, ...) via the configured lintDriver
#
# `lake exe runLinter FormalSystem` runs Batteries' full env_linter suite -- the same
# one `lintDriver := "batteries/runLinter"` wires into `lake lint`/CI -- and reads
# scripts/nolints.json unconditionally, filtering out every declaration recorded
# there before deciding pass/fail. nolints.json grandfathers 217 findings, all of them
# `unusedArguments` -- the sole permanently-grandfathered category, on the measured
# evidence recorded in docs/development/NAMING_CONVENTION_DEVIATION.md. A clean run
# here therefore means "no NEW finding since the grandfather baseline", mirroring CI's
# own `lake lint` gate exactly -- this is the local equivalent of that check. Never
# regenerate nolints.json to make a genuine regression disappear: `--update` rewrites
# the file wholesale from current findings and would grandfather the regression along
# with everything else. To retire a category, fix it and remove its rows with a `jq`
# filter, then prove the removal with a green `lake exe runLinter FormalSystem`.
#
# `dupNamespace` is deliberately NOT part of this batch (it is a separate Lean-core
# text linter, not a Batteries @[env_linter], and never appears in runLinter's
# output regardless of its true count). Isolating it via the REAL linter requires
# `lake lint --builtin-only --lint-only .dupNamespace`, which forces Lake to
# rebuild the ENTIRE default target under different linter options on every
# single invocation (confirmed during this check's own development: roughly ten
# minutes, and OOM-killed once) -- unsustainable for a routinely-run script.
#
# Instead, dupNamespace's condition is checked TEXTUALLY below, reporting-only:
# it fires when a declaration's own name repeats a component of its enclosing
# `namespace`, so a plain scan tracking `namespace`/`section`/`end` nesting and
# flagging any `structure`/`inductive`/`def`/`abbrev`/`theorem`/`instance`/`class`
# whose name (plus, for a `structure`/`class`, its auto-generated field
# projections and `.mk` constructor) repeats an open segment reproduces the real
# linter's verdict closely, in milliseconds, with no build. This is intentionally
# an approximation (it will miss `to_additive`-style generated names, and
# multi-line/attribute-heavy declarations are best-effort) -- acceptable because
# this half is reporting-only. For a cheap cross-check against the REAL linter,
# `lake env lean <file>` re-elaborates a single file against the existing oleans in
# roughly two seconds, runs `dupNamespace` for real, and writes no oleans -- a
# different route entirely from the ~10-minute full-rebuild
# `lake lint --builtin-only --lint-only .dupNamespace` path described above, and the
# one to reach for when this scanner's verdict on a file needs confirming. A
# HARDCODED count was deliberately
# rejected here: this script exists in part to catch hand-typed numbers drifting
# from the tree (see C14), so freezing dupNamespace's count would be the same
# defect class in miniature.
#
# THE LINTER TARGET, AND WHY IT IS NO LONGER JUST `FormalSystem`.
#
# `runLinter <Module>` observes a package by IMPORTING it, so `runLinter FormalSystem` sees
# exactly the FormalSystem library closure and nothing else. Every `lean_exe` root sits outside
# that closure, and so does the `BimodalTest` library root -- the same structural gap C25 exists
# to close for compilation, unclosed for linting. It is not hypothetical: 20 live
# `defsWithUnderscore` findings sit in an out-of-closure module today (auto-generated
# projections of one `structure` whose fields are snake_case and data-valued), and
# `runLinter FormalSystem` reports 0 in the same breath.
#
# MEASURED BEFORE DECIDING, AND RE-MEASURED SINCE. `lake exe runLinter <Module>` accepts any
# module name, library root or exe root alike. The sweep below covers every root declared in
# lakefile.toml, minus `FormalSystem` (the enforced first half already covers it). The per-root,
# per-module, per-linter counts are no longer hand-recorded here -- a dated snapshot living
# beside a check that exists because such snapshots drift is the defect class C14 exists to
# catch, in miniature. The live figures print at every gate (below); the PINNED CEILING lives in
# scripts/c16-roots-baseline.txt, generated and compared by scripts/c16_roots_baseline.py, on the
# scripts/nolints.json model. A module reachable from two roots is counted once per root in that
# baseline, so its total is a per-root sum, not a count of distinct declarations.
#
# ZERO ROOTS ARE CURRENTLY UNMEASURABLE: every root `lake exe runLinter` can reach -- including
# `BimodalToolsTest` -- imports and lints cleanly (`lake exe runLinter BimodalToolsTest` reports
# "-- Linting passed"). scripts/c16-roots-unmeasurable.txt retains its header documenting the
# format and the sweep's anti-silence exit-2 guard for any root that becomes unmeasurable in the
# future, but currently lists no excused row, and scripts/c16_roots_baseline.py's refusal to
# generate or compare a baseline that would paper over a crashed root as "0 findings" remains in
# place as a standing safeguard regardless.
#
# PINNED AND ENFORCED FROM THE OUTSET (ENFORCE_C16_ROOTS, see that flag's own comment), on the
# same reasoning C20's residual ceiling and C12-C15 already ship flagless with: the baseline
# pins the existing debt in the same change that starts gating it, so there is no burndown this
# change would otherwise be holding the gate hostage to. The first half above -- `runLinter
# FormalSystem` against scripts/nolints.json -- stays enforced and unchanged; this half neither
# relaxes it nor depends on it.
#
# `BimodalTools` NEEDED NO EDIT HERE, unlike almost every other check in this file. The
# enforced half is scoped to the FormalSystem closure BY CONSTRUCTION -- `runLinter <Module>`
# observes a package by importing it -- and the tooling library is deliberately outside that
# closure, so widening the enforced half would mean linting `BimodalTools` against
# scripts/nolints.json, which is a burndown this split does not own. The widened half below
# reads its root list from lakefile.toml at run time, so it picked up `BimodalTools` and
# `BimodalToolsTest` the moment those targets were declared. Recorded because "C16 was not
# widened" otherwise reads as an omission.
#
# BOTH C16 HALVES SIT INSIDE `if [ "$RUN_BUILD" -eq 1 ]`, so they run only when this script is
# invoked without `--no-build`. `.github/workflows/ci.yml`'s "Check module invariants" step
# invokes this script in full mode (no `--no-build`), so CI executes both halves on every push
# and pull request -- the same invocation a local full-mode run (`bash
# scripts/check-module-invariants.sh`) exercises. A LOCAL `--no-build` run skips both halves,
# same as any other `RUN_BUILD`-gated check in this file; that is an invocation choice, not a
# CI coverage gap.
# ---------------------------------------------------------------------------
if [ "$RUN_BUILD" -eq 1 ]; then
  C16_LOG=$(mktemp)
  if lake exe runLinter FormalSystem >"$C16_LOG" 2>&1; then
    pass C16 "env_linter batch (defsWithUnderscore, docBlame, simpNF, structureInType, tacticDocs, unusedArguments) has no un-nolisted finding"
  else
    MSG="env_linter batch reports new finding(s) beyond scripts/nolints.json's grandfathered baseline"
    if [ "$ENFORCE_C16" -eq 1 ]; then fail C16 "$MSG"; else soft C16 "$MSG (not yet enforced)"; fi
    grep -m1 '^-- Found ' "$C16_LOG" | while IFS= read -r l; do note "$l"; done
    tail -20 "$C16_LOG" | while IFS= read -r l; do note "$l"; done
    note "run 'lake exe runLinter --update FormalSystem' only after confirming every new finding is intentional -- --update grandfathers everything currently reported, including a genuine regression"
    note "WARNING: --update rewrites scripts/nolints.json WHOLESALE, keeping only findings reported for the root(s) named on that invocation and silently discarding grandfathered entries for every other root (observed: 914 -> 237 lines) -- running it against a single root such as FormalSystem drops the baseline for BimodalTools and any other declared root"
    note "prefer the non-destructive fix instead: an in-source '@[nolint unusedArguments]' (or the relevant linter name) attribute plus a matching entry in scripts/nolint-attribute-allowlist.txt"
    note "if --update is still wanted, back up scripts/nolints.json first and diff the result before staging"
  fi
  rm -f "$C16_LOG"
else
  info C16 "env_linter batch skipped (--no-build)"
fi

# C16, second half: the same env_linter batch over EVERY root declared in lakefile.toml, pinned
# to scripts/c16-roots-baseline.txt and gated via ENFORCE_C16_ROOTS -- see that flag's own
# comment and the CI-invocation note in this check's header above. The root list comes
# from the single scrape site above, so a newly declared target is covered the day it is added.
# scripts/c16_roots_baseline.py owns BOTH the per-(root, module, linter) parse and the ceiling
# comparison, so this block and that script can never disagree about what a finding is.
if [ "$RUN_BUILD" -eq 1 ]; then
  C16R_DIR=$(mktemp -d)
  C16R_COUNT=0
  while IFS= read -r C16R_ROOT; do
    [ -n "$C16R_ROOT" ] || continue
    [ "$C16R_ROOT" = "FormalSystem" ] && continue   # the enforced half above already covers it
    C16R_COUNT=$((C16R_COUNT + 1))
    # BUILD BEFORE LINTING, and this is load-bearing rather than defensive. `lake exe runLinter
    # <Module>` builds the runLinter EXECUTABLE, not the module it is handed: the module is read
    # back from its .olean at run time. An out-of-closure root's olean is stale here by
    # construction -- C1's `lake build` cannot reach it and C25's builds run later in this script
    # -- so without this line the sweep silently lints the PREVIOUS state of exactly the modules
    # it exists to cover. Measured, not theorised: a deliberate snake_case seed in an
    # out-of-closure module was invisible to this sweep and visible to the same runLinter command
    # run by hand a moment later, after C25 had rebuilt the olean. `lake build` is a no-op once
    # the root is current, so C25 pays nothing for this.
    lake build "$C16R_ROOT" >/dev/null 2>&1 || true
    lake exe runLinter "$C16R_ROOT" >"$C16R_DIR/${C16R_ROOT}.log" 2>&1 || true
  done <<< "$LAKE_EXE_ROOTS"$'\n'"$LAKE_LIB_ROOTS"
  if [ "$C16R_COUNT" -eq 0 ]; then
    fail C16 "no non-FormalSystem root read from lakefile.toml -- the lakefile is missing or its shape changed"
  else
    C16R_OUT=$(python3 scripts/c16_roots_baseline.py --log-dir "$C16R_DIR" 2>&1)
    C16R_STATUS=$?
    case "$C16R_STATUS" in
      0)
        pass C16 "env_linter batch over every other lakefile root is at or below its pinned ceiling (scripts/c16-roots-baseline.txt)"
        printf '%s\n' "$C16R_OUT" | while IFS= read -r l; do note "$l"; done
        ;;
      1)
        MSG="env_linter batch over the other lakefile roots reports finding(s) above the pinned ceiling in scripts/c16-roots-baseline.txt"
        if [ "$ENFORCE_C16_ROOTS" -eq 1 ]; then fail C16 "$MSG"; else soft C16 "$MSG (not yet enforced)"; fi
        printf '%s\n' "$C16R_OUT" | head -20 | while IFS= read -r l; do note "$l"; done
        note "these roots are outside the FormalSystem closure, so \`runLinter FormalSystem\` reports 0 on them by construction"
        note "fix the finding, or -- if genuinely acceptable -- run 'python3 scripts/c16_roots_baseline.py --log-dir DIR --update' and justify the diff in the same commit"
        ;;
      2)
        fail C16 "env_linter batch over the other lakefile roots: measurement could not be trusted -- never a silent pass (ENFORCE_C28=0 precedent)"
        printf '%s\n' "$C16R_OUT" | while IFS= read -r l; do note "$l"; done
        ;;
      *)
        fail C16 "scripts/c16_roots_baseline.py exited with unexpected status $C16R_STATUS"
        printf '%s\n' "$C16R_OUT" | while IFS= read -r l; do note "$l"; done
        ;;
    esac
  fi
  rm -rf "$C16R_DIR"
else
  info C16 "env_linter batch over the other lakefile roots skipped (--no-build)"
fi
# dupNamespace, and the C23 naming-regression assertions: one live textual pass over the tree,
# sharing the namespace walk. Runs regardless of --no-build (no build needed). Exits non-zero
# only for C23; dupNamespace itself stays reporting-only.
python3 - <<'PYEOF'
import os, re, sys

def live_lean_files(base):
    out = []
    for root, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d != "Boneyard"]
        for f in files:
            if f.endswith(".lean"):
                out.append(os.path.join(root, f))
    return sorted(out)

def strip_comments(lines):
    """(started-inside-a-block-comment, comment-stripped text) per line.

    The same helper C17 uses. A declaration-shaped line inside a `/- ... -/`
    block or after a `--` is not a declaration: before this, 196 such phantoms
    were counted tree-wide, inflating every denominator built from this regex.
    """
    depth, inside, code = 0, [], []
    for raw in lines:
        inside.append(depth > 0)
        out, i, n = [], 0, len(raw)
        while i < n:
            if depth == 0 and raw.startswith("--", i):
                break
            if raw.startswith("/-", i):
                depth += 1; i += 2; continue
            if depth > 0 and raw.startswith("-/", i):
                depth -= 1; i += 2; continue
            if depth == 0:
                out.append(raw[i])
            i += 1
        code.append("".join(out))
    return inside, code

ns_open_re = re.compile(r"^namespace\s+([A-Za-z_][A-Za-z0-9_'.]*)")
section_re = re.compile(r"^section(?:\s+[A-Za-z_][A-Za-z0-9_']*)?\s*$")
end_re = re.compile(r"^end(?:\s+([A-Za-z_][A-Za-z0-9_'.]*))?\s*$")
decl_re = re.compile(
    r"^(?:@\[[^\]]*\]\s*)*"
    r"(?:private\s+|protected\s+|noncomputable\s+|scoped\s+|local\s+|mutual\s+)*"
    r"(structure|inductive|def|abbrev|theorem|instance|class)\s+"
    r"([A-Za-z_][A-Za-z0-9_'.]*)"
)
field_re = re.compile(r"^[A-Za-z_][A-Za-z0-9_']*\s*:")

findings = []
for path in (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
             + live_lean_files("BimodalLib")):
    stack, frames = [], []
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    n_lines = len(lines)
    inside_c, code = strip_comments(lines)
    i = 0
    while i < n_lines:
        raw = lines[i]
        if inside_c[i]:
            i += 1
            continue
        line = code[i].strip()
        m = ns_open_re.match(line)
        if m:
            segs = m.group(1).split(".")
            stack.extend(segs)
            frames.append(len(segs))
            i += 1
            continue
        if section_re.match(line):
            frames.append(0)
            i += 1
            continue
        if end_re.match(line):
            if frames:
                n = frames.pop()
                if n:
                    stack = stack[:-n] if n <= len(stack) else []
            i += 1
            continue
        m = decl_re.match(line)
        if m and stack:
            kind, ident = m.group(1), m.group(2)
            if ident.startswith("_root_."):
                combined = ident[len("_root_."):].split(".")
            else:
                combined = stack + ident.split(".")
            seen, dup = set(), None
            for s in combined:
                if s in seen:
                    dup = s
                    break
                seen.add(s)
            if dup:
                findings.append((path, i + 1, ident, dup))
                if kind in ("structure", "class") and ident == dup:
                    j, field_count, in_doc = i + 1, 0, False
                    while j < n_lines:
                        body_raw = lines[j]
                        stripped_body = body_raw.strip()
                        if stripped_body == "":
                            j += 1; continue
                        if not body_raw[:1].isspace():
                            break
                        if in_doc:
                            if "-/" in stripped_body:
                                in_doc = False
                            j += 1; continue
                        if stripped_body.startswith("/--"):
                            if "-/" not in stripped_body[3:]:
                                in_doc = True
                            j += 1; continue
                        if field_re.match(stripped_body):
                            field_count += 1
                        j += 1
                    findings.append((path, i + 1, f"{ident}.mk", dup))
                    for _ in range(field_count):
                        findings.append((path, i + 1, f"{ident}.<field>", dup))
        i += 1

if not findings:
    print("PASS  C16  dupNamespace: zero declaration(s) with a repeated namespace component (live textual check)")
else:
    print(f"INFO  C16  dupNamespace: {len(findings)} declaration(s) with a repeated namespace component (live textual check, approximate; never affects FAILURES)")
    for p, l, ident, dup in findings[:20]:
        print(f"            {p}:{l}: {ident} (duplicated component: {dup})")
    if len(findings) > 20:
        print(f"            ... and {len(findings) - 20} more")

# --- C23 additions: the three naming-regression assertions -------------------
# These reuse the namespace walk above rather than adding a fourth scanner, with the
# five corrections a naive reuse needs: `lemma` in the declaration keyword set; an
# identifier class that survives `?`, `'` and unicode suffixes (a bare
# `[A-Za-z0-9_'.]*` truncates `asAnd?` to `asAnd` and manufactures ~30 false
# positives); `private` declarations excluded; `/- ... -/` and `/-! ... -/` blocks
# skipped; and structure-member namesakes never flagged -- which the
# outer-shadows-inner test gives for free, since neither namespace is a prefix of
# the other for `Syntax.Atom.beq_refl` vs `Syntax.Formula.beq_refl`.

DECL2 = re.compile(
    r"^\s*(?:@\[[^\]]*\]\s*)?(?:(private)\s+|protected\s+|noncomputable\s+|scoped\s+"
    r"|local\s+|partial\s+|unsafe\s+)*"
    r"(theorem|lemma|def|abbrev|instance|structure|inductive|class|opaque)\s+"
    r"([^\s\(\{\[:]+)")
LEMMA = re.compile(r"^\s*(?:@\[[^\]]*\]\s*)?(?:private |protected |noncomputable |scoped "
                   r"|local )*lemma\s")
UPPER = re.compile(r"^[A-Z][A-Za-z0-9']*_")
# The recorded leave-alone classes. A tense-operator prefix is one of the paper's own
# operators, not a namespace: `F_until_equiv_valid` is a fact about `F`, and
# `F.until_equiv_valid` would invent a namespace `F` that does not and should not exist.
TENSE_PREFIX = re.compile(r"^(F|P|G|H|A|FF|HF)_")
# Two documented classes populate UPPER_ALLOW; every entry below falls into exactly one.
#
# Class (a) -- no-such-prefix: the prefix names no live declaration, so dot-namespacing it
# would invent a namespace with nothing in it.
#   "CAggOdSwap_clause_iff", "CAggOdSwap_clause_iff_faithful", "O_zero_correct"
#
# Class (b) -- live-prefix, unwritable dot-form: the prefix IS live, but the dot-form still
# cannot be written, for two independent obstacles.
#   "NM_nonneg" -- `NM` is a live `abbrev` in both PlusWitnessFamily/Decide.lean and
#   WitnessFamily/Sharing/Decide.lean, so class (a) does not apply here. `NM_nonneg` is ALSO a
#   field of the `SharingWindow` structure (WitnessFamily/Sharing/Window.lean:105), and
#   structure fields cannot contain dots, so `S.NM.nonneg` is not a legal rename target for the
#   field. And even for the *theorem* of the same name, `S.NM.nonneg` would resolve `nonneg`
#   against the type of `S.NM`, which is `Int`, where no `Int.nonneg` exists. The sharpest site
#   is PlusWitnessFamily/Decide.lean's `NM_nonneg := S.NM_nonneg`, where the structure field and
#   the theorem of the same name occur in one expression -- any rename must split the two in
#   place, not just relabel a call site. Recorded rather than done blind, same as the
#   `insertEnv` SHADOW_ALLOW entry above: the blast radius is 26 occurrences across 5 files.
#
# The three recorded auto-exemption classes were each checked against NM_nonneg and miss:
#   - `NM_` does not match TENSE_PREFIX (F/P/G/H/A/FF/HF only).
#   - `NM` IS live, so class (a) above does not apply.
#   - `nonneg` is not itself a live base name, so the name-capture auto-exemption
#     (`n.split("_", 1)[1] not in LIVE_BASES` below) does not fire.
# Introducing a live `nonneg` declaration to make that auto-exemption fire would be a non-fix,
# not a resolution: it manufactures a name rather than resolving the actual collision.
#
# Class (c) -- live-prefix, relation-verdict naming: the prefix is a live `def` of a RELATION
# (`Rlad`, the deadline ladder of `RaySummary/RunLayer.lean`), and the three names are branching
# verdicts about that relation in the naming shape the wired probe collection uses for the same
# kind of fact (`Rbad_fwd`, `Rbad_bwd_infinite`, `Rok_bwd`, `Rok_fwd_infinite` in
# `b2b-frame-constructor-branching.lean`, outside this scan). `Rlad.fwd` is writable but would
# read as a projection of a relation and would break parity with the ninth wired probe
# `deadline-ladder-branching.lean`, which cites `Rlad_fwd`/`Rlad_bwd`/`Rlad_slice_infinite` by
# these names; recorded rather than renamed, like `NM_nonneg` above. The same class holds
# `RladAdm_fwd`/`RladAdm_bwd` (`RaySummary/LadderModel.lean`): `RladAdm` is the live `def` of
# the same relation restricted to the admissible carrier, the two names are its branching
# verdicts in exactly `Rlad_fwd`/`Rlad_bwd`'s shape (each is that lemma pulled back along
# `Subtype.val`), and the twelfth wired probe `ladder-cell-refutation.lean` cites them by these
# names.
#   "Rlad_fwd", "Rlad_bwd", "Rlad_slice_infinite", "RladAdm_fwd", "RladAdm_bwd"
UPPER_ALLOW = {"CAggOdSwap_clause_iff", "CAggOdSwap_clause_iff_faithful", "O_zero_correct",
               "NM_nonneg", "Rlad_fwd", "Rlad_bwd", "Rlad_slice_infinite",
               "RladAdm_fwd", "RladAdm_bwd"}

decls2 = []      # (ns, base, private, path, line)
lemmas = []
for path in (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
             + live_lean_files("BimodalLib")):
    stack, frames, depth = [], [], 0
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    # This loop used to carry its own comment tracker: a per-line `/-`/`-/`
    # count plus a `--` prefix test. That handled a whole-line comment but not
    # a trailing one, and not a declaration sharing a line with a closed block
    # comment. It is replaced by the shared `strip_comments` pass above, which
    # C17, C19 and this scan now all use -- one definition of "is this line
    # really code", rather than three that can drift apart. Verified before
    # adoption: all three C23 assertions and the dupNamespace line above print
    # byte-identical output under the old tracker and the new pass.
    inside_c, code = strip_comments(lines)
    for i, raw in enumerate(lines, 1):
        if inside_c[i - 1]:
            continue
        line = code[i - 1].strip()
        if not line:
            continue
        m = ns_open_re.match(line)
        if m:
            segs = m.group(1).split(".")
            stack.extend(segs); frames.append(len(segs)); continue
        if section_re.match(line):
            frames.append(0); continue
        if end_re.match(line):
            if frames:
                n = frames.pop()
                if n:
                    stack = stack[:-n] if n <= len(stack) else []
            continue
        if LEMMA.match(code[i - 1]):
            lemmas.append((path, i))
        m = DECL2.match(line)
        if m:
            name = m.group(3)
            if "." in name:
                continue                       # already dot-qualified: not a bare declaration
            decls2.append((".".join(stack), name, m.group(1) is not None, path, i))

c23_fail = []

# (1) zero live `lemma` declarations
if lemmas:
    print(f"FAIL  C23  {len(lemmas)} live `lemma` declaration(s); the convention is `theorem`")
    for p, l in lemmas[:10]:
        print(f"            {p}:{l}")
    c23_fail.append("lemma")
else:
    print("PASS  C23  zero live `lemma` declarations (both C17 and C19 can see every declaration)")

# (2) no new Uppercase_x name outside the recorded leave-alone classes.
#
# THIRD EXEMPTION, and it is not a style preference: dot-namespacing `Prefix_rest` when a live
# declaration is already called `rest` CAPTURES that name. Declaring `Prefix.rest` puts `rest`
# in scope, as `Prefix.rest`, inside every other `Prefix.*` declaration -- so a sibling whose
# body mentions the standalone `rest` silently resolves to the wrong declaration. Measured, not
# theorised: renaming `BurgessR3Maximal_burgessR3` to `BurgessR3Maximal.burgessR3` made
# `BurgessR3Maximal.extension_fails`'s reference to the standalone `burgessR3` resolve to the
# theorem instead of the definition, and the build failed with an application type mismatch.
# Thirteen of the fifty-one candidate renames had this shape and were left underscored.
LIVE_BASES = {n for _, n, _, _, _ in decls2}
upper_bad = [(ns, n, p, l) for ns, n, priv, p, l in decls2
             if UPPER.match(n) and not TENSE_PREFIX.match(n) and n not in UPPER_ALLOW
             and n.split("_", 1)[1] not in LIVE_BASES]
if upper_bad:
    print(f"FAIL  C23  {len(upper_bad)} Uppercase_x name(s) outside the recorded leave-alone classes")
    for ns, n, p, l in upper_bad[:10]:
        print(f"            {p}:{l}: {n} (use `{n.split('_',1)[0]}.{n.split('_',1)[1]}`)")
    c23_fail.append("Uppercase_x")
else:
    print("PASS  C23  no Uppercase_x name outside the tense-operator, no-such-prefix,\n            live-prefix and name-capture classes")

# (3) no new outer-shadows-inner bare-declaration pair
by_base = {}
for ns, n, priv, p, l in decls2:
    if priv or not ns:
        continue
    by_base.setdefault(n, []).append((ns, p, l))
# Pairs that are accepted and recorded, with the reason, rather than renamed.
SHADOW_ALLOW = {
    # structure-member namesakes on distinct types: legitimate dot-notation
    "isValid",
    # a deliberate, documented duplication -- `ProofExtractorMain.lean` is a `lean_exe` root
    # with its own `main` and cannot import the leaf module holding the canonical list.
    # C22 asserts the two lists agree, which is the only thing worth checking about them.
    "allAxiomNames",
    # (the frozen-module exemption is applied by path below, not by name)
    # two genuinely different operations sharing a name; resolving it needs a per-site
    # arity analysis across 14 files, recorded as follow-up rather than done blind
    "insertEnv",
}
# SCOPED, REMOVABLE EXEMPTION. Declarations under this path are owned by a separate,
# in-flight workstream that has the module md5-pinned, so the outer member of any pair
# rooted there cannot be renamed from here -- and renaming the inner member alone would
# leave the two base identifiers colliding, which is the thing C17 actually trips over.
# Such a pair is therefore neither fixable nor meaningfully half-fixable right now.
# DELETE THIS EXEMPTION once that workstream lands, and resolve whatever it reports.
FROZEN_PREFIX = os.path.join("FormalSystem", "Metalogic", "Decidability", "Verified",
                             "Termination") + os.sep

# Pairs accepted and recorded by the EXACT (base, outer namespace, inner namespace) triple that
# was measured, rather than by bare name like SHADOW_ALLOW above. The difference matters: a
# SHADOW_ALLOW entry disables its base name's whole shadow bucket tree-wide and forever, so an
# unrelated future collision on that same name would never be reported again. This set instead
# records exactly the pairs below -- a new, unmeasured pair on one of these same base names from
# an unlisted namespace is still reported as FAIL, because its triple is not in this set.
SHADOW_PAIR_ALLOW = {
    # decidableValidZTime: the shadowing IS the sub-namespacing deliberately chosen to avoid a
    # genuine environment clash with the outer declaration in BiLasso/Assembly.lean. Collapsing
    # it (renaming the inner one out from under Decidability.Compression) would recreate the
    # clash it exists to avoid, not resolve one.
    ("decidableValidZTime", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.Compression"),

    # cohWindowLo / cohWindowHi: one mirrored window API (declared once, outer, in
    # BiLasso/Decide.lean) realized per witness family. The fan-out below is the three families
    # -- PlusSharingWitnessFamily, SharingWitnessFamily, SharingWindow -- not three independent
    # naming decisions. Same precedent as the existing isValid SHADOW_ALLOW entry:
    # structure-member namesakes on distinct types, reached only by dot-notation.
    ("cohWindowLo", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily"),
    ("cohWindowLo", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.SharingWitnessFamily"),
    ("cohWindowLo", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.SharingWindow"),
    ("cohWindowHi", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily"),
    ("cohWindowHi", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.SharingWitnessFamily"),
    ("cohWindowHi", "FormalSystem.Metalogic.Decidability",
     "FormalSystem.Metalogic.Decidability.SharingWindow"),

    # mem_verts: two outers (SharingWitnessFamily, SharingWindow), each mirrored in its own
    # FwdWalk and BwdWalk sub-namespace -- a fully regular 2x2 grid. The regularity is itself the
    # evidence that this is a mirrored API rather than a collision. Same isValid precedent.
    ("mem_verts", "FormalSystem.Metalogic.Decidability.SharingWitnessFamily",
     "FormalSystem.Metalogic.Decidability.SharingWitnessFamily.FwdWalk"),
    ("mem_verts", "FormalSystem.Metalogic.Decidability.SharingWitnessFamily",
     "FormalSystem.Metalogic.Decidability.SharingWitnessFamily.BwdWalk"),
    ("mem_verts", "FormalSystem.Metalogic.Decidability.SharingWindow",
     "FormalSystem.Metalogic.Decidability.SharingWindow.FwdWalk"),
    ("mem_verts", "FormalSystem.Metalogic.Decidability.SharingWindow",
     "FormalSystem.Metalogic.Decidability.SharingWindow.BwdWalk"),

    # coverLeft / coverRight: one Johnstone covering-family API, declared once, outer, for the
    # interval site Int(D) in Presheaf/Site.lean and mirrored for the twisted-arrow category
    # Tw(BD+) in Presheaf/Duration.lean's Tw namespace. The mirror is the content: the paper's
    # lem:interval-twisted-arrow says the isomorphism Tw(BD+) = Int(D) carries the one coverage
    # to the other, and Tw.toTr_coverLeft / Tw.toTr_coverRight assert exactly that the inner pair
    # is carried to the outer pair -- the only thing worth checking about them. The inner names
    # are pinned by that module's recorded Challenge statements, and Site.lean's own note asks the
    # categorical packaging to share the site's vocabulary. Same cohWindowLo precedent above.
    ("coverLeft", "FormalSystem.Semantics.Presheaf",
     "FormalSystem.Semantics.Presheaf.Tw"),
    ("coverRight", "FormalSystem.Semantics.Presheaf",
     "FormalSystem.Semantics.Presheaf.Tw"),
    # `plus_invariance` in FormalSystem.Semantics (Frames/TranslationProduct.lean: L⁺ truth
    # invariance along the translation product's OWN projection, for lifted models) and the same
    # base name in FormalSystem.Semantics.HistMorphism (HistoryMorphism.lean: L⁺ truth
    # invariance along an ARBITRARY history-lifting morphism). The namesake is the content: the
    # inner one is the abstract form of the outer one, `FrameOver.translationProductProj` is the
    # instance at which the two coincide, and that they agree there is the only thing worth
    # checking about them. The inner name is pinned by its own recorded Challenge statement, and
    # the outer one is cited by name from three theorem-index rows and the translation-product
    # module docstring. Same Tw/Presheaf precedent as the pair above.
    ("plus_invariance", "FormalSystem.Semantics",
     "FormalSystem.Semantics.HistMorphism"),
}

shadow = []
for base, rows in by_base.items():
    if base in SHADOW_ALLOW:
        continue
    for a in rows:
        for b in rows:
            if a is b:
                continue
            if b[0].startswith(a[0] + "."):
                if a[1].startswith(FROZEN_PREFIX) or b[1].startswith(FROZEN_PREFIX):
                    continue
                if (base, a[0], b[0]) in SHADOW_PAIR_ALLOW:
                    continue
                shadow.append((base, a, b))
if shadow:
    print(f"FAIL  C23  {len(shadow)} outer-shadows-inner bare-declaration pair(s)")
    for base, a, b in shadow[:10]:
        print(f"            {base}: outer {a[0]} ({a[1]}:{a[2]})")
        print(f"            {' ' * len(base)}  inner {b[0]} ({b[1]}:{b[2]})")
    if len(shadow) > 10:
        print(f"            ... and {len(shadow) - 10} more")
    c23_fail.append("shadowing")
else:
    print("PASS  C23  no outer-shadows-inner bare-declaration pair outside the recorded set")

if c23_fail:
    print("            C17's dead-declaration census keys on the last dot-segment, so any two")
    print("            declarations sharing a base name mask each other and neither can ever be")
    print("            reported dead. That is the tooling ground these three assertions protect.")
    sys.exit(1)
PYEOF
C23_STATUS=$?
if [ "$C23_STATUS" -ne 0 ] && [ "$ENFORCE_C23" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C17: dead-declaration scan (reporting-only)
#
# Numbering note: the review's own text calls this check "C16", which collides
# with this file's C16 (the environment-linter batch above). The delegation's
# mapping supersedes the review's label: C17 = D-16 (this check), C18 = E-13
# (paragraph duplication, below).
#
# For each declaration in scope (below) in non-Boneyard FormalSystem/**/*.lean,
# the BASE identifier (the last dot-segment of its name -- e.g. `c0` for
# `Chronicle.c0`, matching how dot notation and an `open` namespace actually
# reference it) is tokenised and counted across the occurrence corpus (below).
# A declaration whose base identifier occurs nowhere else -- not even on
# another line of its own file -- is reported as a candidate dead declaration.
#
# --- THE COUNTING RULE ------------------------------------------------------
#
# The census was triaged once, in full, rather than being left to grow: it had
# reached four figures and had never been read. That triage found that only
# about a fifth of it was explicable by any known false-positive mechanism, and
# it produced the six filters below. They exist so the number this check prints
# is the number that MATTERS -- a row that survives them is a row a reader can
# actually act on.
#
# DECLARATION SCOPE excludes three classes, each reachable by a mechanism that
# does not mention the declaration's name, which is precisely what a textual
# scan cannot see:
#
#   1. `instance` declarations -- found by typeclass resolution, never by name.
#   2. Declarations carrying `simp` or any attribute registered via
#      `register_simp_attr` -- reached through a simp set. The attribute names
#      are DISCOVERED by scanning the tree for `register_simp_attr`, never
#      hardcoded, so a simp set added tomorrow is covered the day it lands.
#   3. Declarations under FormalSystem/Examples/ -- their contract is to be
#      READ, not called. Nothing calling them is the intended state, so a
#      census row for one is never actionable.
#
# The DECLARATION REGEX is comment-aware (see `strip_comments`), which is the
# fourth filter and the only one that fixes a mis-parse rather than a
# mis-classification: a wrapped prose line such as `lemma premises. -/` is not
# a declaration. Nearly two hundred such phantoms were being counted, inflating
# both the census and the denominator it is read against. C19 and the C16
# dupNamespace scan share the same helper for the same reason.
#
# The OCCURRENCE CORPUS is every `.lean` file in FormalSystem/ and Tests/, every
# `.md` file in the repo (excluding .git/.lake/specs/Boneyard/build/__pycache__,
# the same scope C5 already uses for markdown), and -- the fifth filter -- every
# `typst/**/*.typ` and `scripts/*.sh` file. Twelve declarations were reported
# dead solely because their only reference lived in one of those two corpora;
# seven of the twelve are the axiom baselines THIS SCRIPT pins in its own C2 and
# C14 heredocs, so acting on that report would have broken the gates it sits
# beside.
#
# The corpus is widened here and deliberately NEVER narrowed. Restricting it to
# code (stripping comments from the occurrence side, dropping markdown) was
# measured and rejected: it roughly doubles the census, because several hundred
# declarations are referenced only from prose. Reporting a documented-but-
# uncalled declaration as dead is less actionable, not more.
#
# The sixth filter is a SPLIT, not an exclusion. `Boneyard/` is excluded from
# every other walk in this script, so a declaration whose only remaining
# consumer is archived looks identical to one with no consumer at all. It is
# not the same case: retiring it is a decision about the archive with its own
# C11 waiver consequences, not a deletion. Those rows are counted in the
# headline and ALSO reported as a sub-count beneath it.
#
# --- WHAT THIS CHECK STILL CANNOT SEE ---------------------------------------
#
# Reporting-only and deliberately approximate, same spirit as C16's
# dupNamespace check. Blind spots that remain, stated so they are not
# rediscovered as surprises:
#
#   - `to_additive`-generated names.
#   - Same-named declarations in different namespaces: a shared base name like
#     `mk` or `toString` can never register as dead. For a census that must
#     never gate, under-reporting is the safe direction of error -- which is
#     also the reasoning behind the two exclusions below.
#   - ACCEPTED BLIND SPOT, from filter 1: a genuinely unused `instance` is now
#     invisible here. Accepted on the same under-report-rather-than-over-report
#     ground.
#   - ACCEPTED BLIND SPOT, from filter 2: a genuinely unused simp lemma is now
#     invisible here too, and that population is not small -- roughly a hundred
#     and fifty rows left the census through this filter when it landed. It is
#     NOT silently absorbed: it is handed off to the unused-simp-lemma
#     burn-down effort, which owns it. Neither effort should assume the other
#     covers it. A simp lemma is reached by a mechanism this scan structurally
#     cannot observe, so the right instrument is one that reads the simp set,
#     not a token count.
#
# No ENFORCE_C17 flag -- reporting-only per the delegation, and an unused
# enforcement flag invites a later unreviewed flip. A textual census with a
# known false-positive rate must never affect the exit code.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re

def live_lean_files(base):
    out = []
    for root, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d != "Boneyard"]
        for f in files:
            if f.endswith(".lean"):
                out.append(os.path.join(root, f))
    return sorted(out)

def prose_files():
    out = []
    for root, dirs, files in os.walk("."):
        dirs[:] = [d for d in dirs
                   if d not in (".git", ".lake", "specs", "Boneyard", "build", "__pycache__")]
        for f in files:
            if f.endswith(".md"):
                out.append(os.path.relpath(os.path.join(root, f), "."))
    return sorted(out)

decl_re = re.compile(
    r"^(?:@\[[^\]]*\]\s*)*"
    r"(?:private\s+|protected\s+|noncomputable\s+|scoped\s+|local\s+|mutual\s+)*"
    r"(structure|inductive|def|abbrev|theorem|lemma|instance|class)\s+"
    r"([A-Za-z_][A-Za-z0-9_'.]*)"
)
token_re = re.compile(r"[A-Za-z_][A-Za-z0-9_']*")

def strip_comments(lines):
    """(started-inside-a-block-comment, comment-stripped text) per line.

    The declaration side of this scan is comment-AWARE; the occurrence side
    deliberately is not (see the corpus note below). Without this, a wrapped
    prose line such as `lemma premises. -/` parses as a declaration named
    `premises`, which is then reported dead because nothing else mentions it --
    196 such phantoms were counted before this was added, both inflating the
    census and inflating the denominator it is read against.
    """
    depth, inside, code = 0, [], []
    for raw in lines:
        inside.append(depth > 0)
        out, i, n = [], 0, len(raw)
        while i < n:
            if depth == 0 and raw.startswith("--", i):
                break
            if raw.startswith("/-", i):
                depth += 1; i += 2; continue
            if depth > 0 and raw.startswith("-/", i):
                depth -= 1; i += 2; continue
            if depth == 0:
                out.append(raw[i])
            i += 1
        code.append("".join(out))
    return inside, code

lean_files = (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
              + live_lean_files("BimodalLib"))

# The simp sets are DISCOVERED, never hardcoded: every attribute registered with
# `register_simp_attr` anywhere in the live tree joins the exclusion set the day
# it is added, so a future simp set never has to be remembered here.
simp_attr_re = re.compile(r"\s*register_simp_attr\s+([A-Za-z_][A-Za-z0-9_']*)")
simp_attrs = {"simp"}
for path in lean_files:
    try:
        for line in open(path, encoding="utf-8", errors="replace"):
            m = simp_attr_re.match(line)
            if m:
                simp_attrs.add(m.group(1))
    except OSError:
        continue

attr_inline_re = re.compile(r"^((?:@\[[^\]]*\]\s*)+)")
attr_name_re = re.compile(r"[A-Za-z_][A-Za-z0-9_']*")
EXAMPLES_DIR = os.path.join("FormalSystem", "Examples") + os.sep

scanned = 0                      # every real declaration, before any exclusion
skip_instance = skip_simp = skip_examples = 0
declarations = []
for path in lean_files:
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    inside, code = strip_comments(lines)
    for i in range(1, len(lines) + 1):
        if inside[i - 1]:
            continue
        line = code[i - 1].strip()
        m = decl_re.match(line)
        if not m:
            continue
        scanned += 1
        # Attributes: the inline `@[...]` prefix on the declaration line itself,
        # plus any attribute-only lines immediately above it.
        attrs = ""
        am = attr_inline_re.match(line)
        if am:
            attrs += am.group(1)
        j = i - 2
        while j >= 0 and code[j].strip().startswith("@[") and code[j].strip().endswith("]"):
            attrs += " " + code[j].strip()
            j -= 1
        attr_names = set(attr_name_re.findall(attrs))
        # The three indirect-reachability exclusions. Each names a mechanism that
        # reaches a declaration WITHOUT mentioning it, which is exactly what a
        # textual scan cannot see; see the header block above for what each costs.
        if m.group(1) == "instance":
            skip_instance += 1
            continue
        if attr_names & simp_attrs:
            skip_simp += 1
            continue
        if path.startswith(EXAMPLES_DIR):
            skip_examples += 1
            continue
        declarations.append((m.group(2).split(".")[-1], path, i))

# Tests/ is not part of C17's declaration scope but IS a legitimate reference
# site (tests routinely call library declarations by name), so it is included
# in the occurrence corpus -- excluding it would misreport every
# test-only-referenced declaration as dead.
occurrence_files = list(lean_files) + prose_files()
for root, dirs, files in os.walk("Tests"):
    for f in files:
        if f.endswith(".lean"):
            occurrence_files.append(os.path.join(root, f))

# Two more reference corpora, both load-bearing and both previously invisible.
#
#   typst/**/*.typ  -- the reference manual cites library declarations by name.
#   scripts/*.sh    -- THIS script pins declaration names in the C2 and C14
#                      `#print axioms` heredocs. Twelve declarations were
#                      reported dead solely because their only non-declaring
#                      reference lived in one of these two places; seven of the
#                      twelve are the axiom baselines C2/C14 assert against, so
#                      acting on that report would have broken the gates.
#
# The corpus is widened here and deliberately never narrowed. Stripping comments
# from the OCCURRENCE side (so only code counts) was measured and rejected: it
# takes the census to 1827, because 818 declarations are referenced only from
# prose. A census that reports a documented-but-uncalled declaration as dead is
# less actionable, not more.
for root, dirs, files in os.walk("typst"):
    dirs[:] = [d for d in dirs if d not in (".git", ".lake", "build", "__pycache__")]
    for f in files:
        if f.endswith(".typ"):
            occurrence_files.append(os.path.join(root, f))
for f in sorted(os.listdir("scripts")) if os.path.isdir("scripts") else []:
    if f.endswith(".sh"):
        occurrence_files.append(os.path.join("scripts", f))

occurrences = {}
for path in occurrence_files:
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    for i, line in enumerate(lines, 1):
        for tok in set(token_re.findall(line)):
            occurrences.setdefault(tok, set()).add((path, i))

# `Boneyard/` is excluded from every other walk in this script, so a declaration
# whose ONLY remaining consumer is archived looks identical to one with no
# consumer at all. It is not the same case: retiring it is a C11-waiver decision
# about the archive, not a deletion. It is therefore reported as a sub-count
# BENEATH the headline rather than folded into it or silently dropped. The
# Boneyard side is comment-stripped, so an archived file that merely mentions a
# name in prose does not count as its consumer.
bone_occ = set()
for root, dirs, files in os.walk("Boneyard"):
    for f in files:
        if not f.endswith(".lean"):
            continue
        try:
            blines = open(os.path.join(root, f), encoding="utf-8",
                          errors="replace").readlines()
        except OSError:
            continue
        _, bcode = strip_comments(blines)
        for bline in bcode:
            bone_occ.update(token_re.findall(bline))

dead = []
for base, decl_file, decl_line in declarations:
    other = occurrences.get(base, set()) - {(decl_file, decl_line)}
    if not other:
        dead.append((base, decl_file, decl_line))
bone_only = [d for d in dead if d[0] in bone_occ]

if not dead:
    print("PASS  C17  zero dead declaration(s) (base-identifier token scan)")
else:
    print(f"INFO  C17  {len(dead)} of {len(declarations)} in-scope declaration(s) have zero other occurrences (dead-declaration scan, approximate; never affects FAILURES)")
    print(f"            scope: {scanned} real declaration(s) "
          f"- {skip_instance} instance - {skip_simp} simp-set-attributed "
          f"- {skip_examples} under FormalSystem/Examples/ = {len(declarations)}")
    print(f"            of those {len(dead)}, {len(bone_only)} ARE referenced from "
          f"Boneyard/ -- the only consumer is archived, which is a")
    print( "            retirement decision about the archive, not a dead declaration")
    for base, f, l in dead[:20]:
        print(f"            {f}:{l}: {base}")
    if len(dead) > 20:
        print(f"            ... and {len(dead) - 20} more")
PYEOF
echo

# ---------------------------------------------------------------------------
# C18: paragraph duplication across the top-level READMEs (reporting-only)
#
# D-16/E-13's "C16" label collision note above applies to this check too --
# C18 is the delegation's mapping for E-13.
#
# Scope (confirmed to exist at implementation time, per the Scope Hypothesis):
# README.md, FormalSystem/README.md, FormalSystem/Metalogic/README.md, and
# FormalSystem/Metalogic.lean (an aggregator whose presence C8 governs).
# Paragraphs (blank-line-delimited blocks) are whitespace-normalised (all
# runs of whitespace, including newlines, collapsed to a single space) and
# pooled across all four files; any normalised paragraph appearing more than
# once -- within one file or across files -- is reported. Markdown headers
# and horizontal rules are excluded (they are structure, not prose), and
# paragraphs under 40 normalised characters are excluded to keep the census
# aimed at substantial copy-paste duplication rather than short, legitimately
# repeated phrases. A second pass, at sentence granularity, follows it; see the
# comment there for why the paragraph pass alone is not enough. No ENFORCE_C18
# flag -- reporting-only per the delegation.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import re

FILES = [
    "README.md",
    "FormalSystem/README.md",
    "FormalSystem/Metalogic/README.md",
    "FormalSystem/Metalogic.lean",
]

def paragraphs(path):
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        return []
    paras, cur, start = [], [], None
    for i, line in enumerate(text.split("\n"), 1):
        if line.strip() == "":
            if cur:
                paras.append((start, "\n".join(cur)))
                cur, start = [], None
        else:
            if start is None:
                start = i
            cur.append(line)
    if cur:
        paras.append((start, "\n".join(cur)))
    return paras

def normalize(p):
    return re.sub(r"\s+", " ", p).strip()

occ = {}
for path in FILES:
    for lineno, raw in paragraphs(path):
        norm = normalize(raw)
        if len(norm) < 40:
            continue
        if re.match(r"^#{1,6}\s", norm) or re.match(r"^[-*_]{3,}$", norm):
            continue
        occ.setdefault(norm, []).append((path, lineno))

dups = [(norm, locs) for norm, locs in occ.items() if len(locs) > 1]
if not dups:
    print("PASS  C18  zero duplicated paragraph(s) across the four top-level READMEs")
else:
    print(f"INFO  C18  {len(dups)} duplicated paragraph(s) across the four top-level READMEs (never affects FAILURES)")
    for norm, locs in dups[:20]:
        loc_str = ", ".join(f"{f}:{l}" for f, l in locs)
        print(f"            {loc_str}: {norm[:80]!r}")
    if len(dups) > 20:
        print(f"            ... and {len(dups) - 20} more")

# --- sentence granularity -------------------------------------------------
#
# The paragraph pass is the right detector for wholesale copy-paste, and it is
# retained above unchanged. It is structurally blind to the duplication these
# four surfaces actually accumulate: a claim copied as a SENTENCE into a block
# with different bounds -- a `/-!` docstring bullet in `Metalogic.lean` against a
# markdown paragraph in `README.md`, each with different surrounding text. No
# normalised paragraph is byte-identical, so the paragraph pass reported PASS
# while two such duplicates stood. This second pass shingles on sentence
# boundaries instead.
#
# A "sentence" here is a run ending at `. `, `.\n` or end-of-block; a shingle is
# reported only at 15 words or more, which is long enough that an identical run
# is a copied claim rather than a coincidence of ordinary English.

SENT_SPLIT = re.compile(r"(?<=[.!?])\s+")
MIN_WORDS = 15

def sentences(norm):
    for raw in SENT_SPLIT.split(norm):
        t = raw.strip()
        if len(t.split()) >= MIN_WORDS:
            yield t

sent_occ = {}
for path in FILES:
    for lineno, raw in paragraphs(path):
        norm = normalize(raw)
        if re.match(r"^#{1,6}\s", norm) or re.match(r"^[-*_]{3,}$", norm):
            continue
        for t in sentences(norm):
            sent_occ.setdefault(t, []).append((path, lineno))

sent_dups = [(t, locs) for t, locs in sent_occ.items() if len(locs) > 1]
if not sent_dups:
    print("PASS  C18  zero duplicated sentence(s) (>= %d words) across the same four files"
          % MIN_WORDS)
else:
    print("INFO  C18  %d duplicated sentence(s) (>= %d words) across the same four files "
          "(never affects FAILURES)" % (len(sent_dups), MIN_WORDS))
    for t, locs in sent_dups[:20]:
        loc_str = ", ".join(f"{f}:{l}" for f, l in locs)
        print(f"            {loc_str}: {t[:80]!r}")
    if len(sent_dups) > 20:
        print(f"            ... and {len(sent_dups) - 20} more")
PYEOF
echo

# ---------------------------------------------------------------------------
# C19: docstring-coverage floor (reporting-only)
#
# Declaration-shaped lines (theorem|lemma|def|structure|inductive|class|abbrev|
# instance) in non-Boneyard FormalSystem/**/*.lean. `lemma` is G-12's one
# deliberate addition to the review's own keyword list. The baseline is G-12's
# heuristic, not D-15's 91.8% "core scope" figure -- G-12's is the only one with
# a named, re-runnable method (see this task's plan Overview for the full
# rationale); D-15's baseline is explicitly NOT used here.
#
# TWO figures are computed and both are reported, so a future reader can see
# that the number moved because the definition of "documented" was widened, not
# because coverage itself changed:
#
#   (i)  UNREFINED (G-12 exactly as specified): a declaration counts as
#        documented iff a `/-- ... -/` doc comment ends within the three lines
#        immediately above it. Measured 89.37% (10427 total, 1108 undocumented)
#        -- under the 90% floor -- when the refinement below was adopted; the
#        check prints the current value on every run.
#   (ii) REFINED (this check's reported figure): (i), OR the declaration falls
#        within the scope of the nearest preceding `/-! ... -/` section
#        comment. That scope begins immediately after the section comment's
#        own closing `-/` and ends at the EARLIEST of: another `/-!` comment
#        opening, a `namespace`/`section`/`end` command, a declaration that is
#        itself (i)-documented (the author explicitly labelled a new unit, so
#        the ambient section's credit ends there), or end of file. Measured
#        92.32% (9626 documented) at adoption -- clears the floor. The
#        current value is printed on every run.
#
# The refinement was authorized (not assumed) after the unrefined figure was
# found under 90%: this blind spot was already documented as a KNOWN, ANTICIPATED
# limitation of G-12's heuristic ("under-reports coverage for declarations
# documented by an enclosing /-! -/ section comment") before this check existed,
# not a new discovery invented to clear the floor. It was applied ONCE as a
# single, precisely-specified rule and measured once -- not iterated toward a
# target. Verified in both directions before adoption: (a) manually inspecting 8
# of the ORIGINAL undocumented hits confirmed they were genuinely covered by an
# enclosing section, not actually undocumented; (b) manually inspecting several
# NEWLY-credited hits after a first draft of the rule found real over-crediting
# (a section header 664 lines away crediting an unrelated theorem deep in an
# 11000-line file with no intervening boundary) -- the "ends at the next
# (i)-documented declaration too" clause was added specifically to close that
# gap, and the largest remaining credited gap (241 lines, in
# WeakCanonical/GroupModel/MonoDiscrete.lean) was re-checked and found genuine:
# the section header explicitly names every theorem in the batch it covers.
#
# The aggregate is dominated by `theorem`, so a category-level gap barely moves
# it. The check therefore also prints one per-keyword INFO line (refined
# figure) for every keyword in decl_re, in a fixed order. These lines are pure
# reporting: they tally the same per-declaration verdicts the aggregate uses
# and change none of them. A keyword with zero declarations prints n/a (live
# `lemma` is forbidden by C23, so it always does). Read the current per-keyword
# rates from the check's output rather than from this comment.
#
# Reporting-only: never increments FAILURES, no ENFORCE_C19 flag. No build
# invocation; runs under --no-build like C17/C18.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re

def live_lean_files(base):
    out = []
    for root, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d != "Boneyard"]
        for f in files:
            if f.endswith(".lean"):
                out.append(os.path.join(root, f))
    return sorted(out)

decl_re = re.compile(
    r"^(?:@\[[^\]]*\]\s*)*"
    r"(?:private\s+|protected\s+|noncomputable\s+|scoped\s+|local\s+|mutual\s+)*"
    r"(theorem|lemma|def|structure|inductive|class|abbrev|instance)\s+[A-Za-z_]"
)
def strip_comments(lines):
    """(started-inside-a-block-comment, comment-stripped text) per line.

    The same helper C17 uses. A declaration-shaped line inside a `/- ... -/`
    block or after a `--` is not a declaration: before this, 196 such phantoms
    were counted tree-wide, inflating every denominator built from this regex.
    """
    depth, inside, code = 0, [], []
    for raw in lines:
        inside.append(depth > 0)
        out, i, n = [], 0, len(raw)
        while i < n:
            if depth == 0 and raw.startswith("--", i):
                break
            if raw.startswith("/-", i):
                depth += 1; i += 2; continue
            if depth > 0 and raw.startswith("-/", i):
                depth -= 1; i += 2; continue
            if depth == 0:
                out.append(raw[i])
            i += 1
        code.append("".join(out))
    return inside, code

boundary_re = re.compile(r"^(namespace|section|end)\b")

total = 0
documented_unrefined = 0
documented_refined = 0
# Per-keyword refined tally: reporting-only, keyed on the keyword decl_re
# already captures. Never feeds back into any per-declaration verdict.
KEYWORDS = ["class", "instance", "lemma", "theorem", "def", "abbrev", "structure", "inductive"]
kw_total = {k: 0 for k in KEYWORDS}
kw_refined = {k: 0 for k in KEYWORDS}

for path in (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
             + live_lean_files("BimodalLib")):
    text = open(path, encoding="utf-8", errors="replace").read()
    lines = text.split("\n")
    n = len(lines)

    doc_ends = set()
    for m in re.finditer(r"/--.*?-/", text, re.DOTALL):
        doc_ends.add(text.count("\n", 0, m.end()) + 1)

    section_end_lines = set()
    for m in re.finditer(r"/-!.*?-/", text, re.DOTALL):
        section_end_lines.add(text.count("\n", 0, m.end()) + 1)

    inside_c, code = strip_comments(lines)
    decl_lines = {}
    decl_kw = {}
    for i in range(1, n + 1):
        if inside_c[i - 1]:
            continue
        m_decl = decl_re.match(code[i - 1].strip())
        if m_decl:
            decl_lines[i] = any((i - k) in doc_ends for k in (1, 2, 3))
            decl_kw[i] = m_decl.group(1)

    active = False
    for i in range(1, n + 1):
        line = lines[i - 1].strip()
        if i in section_end_lines:
            active = True
            continue
        if boundary_re.match(line):
            active = False
        if i in decl_lines:
            total += 1
            kw_total[decl_kw[i]] += 1
            if decl_lines[i]:
                documented_unrefined += 1
                documented_refined += 1
                kw_refined[decl_kw[i]] += 1
                active = False
            elif active:
                documented_refined += 1
                kw_refined[decl_kw[i]] += 1

pct_unrefined = 100.0 * documented_unrefined / total if total else 0.0
pct_refined = 100.0 * documented_refined / total if total else 0.0
FLOOR = 90.0

print(f"INFO  C19  docstring coverage (unrefined G-12): {documented_unrefined}/{total} = {pct_unrefined:.2f}%")
if pct_refined >= FLOOR:
    print(f"PASS  C19  docstring coverage (refined, /-! section credit): {documented_refined}/{total} = {pct_refined:.2f}% (floor: {FLOOR:.0f}%)")
else:
    print(f"TODO  C19  docstring coverage (refined, /-! section credit): {documented_refined}/{total} = {pct_refined:.2f}% -- below the {FLOOR:.0f}% floor (never affects FAILURES)")
for k in KEYWORDS:
    if kw_total[k] == 0:
        note = "; C23 forbids lemma" if k == "lemma" else ""
        print(f"INFO  C19  per-keyword (refined): {k} n/a (0 declarations{note})")
    else:
        kp = 100.0 * kw_refined[k] / kw_total[k]
        flag = "" if kp >= FLOOR else f" -- below the {FLOOR:.0f}% floor"
        print(f"INFO  C19  per-keyword (refined): {k} {kw_refined[k]}/{kw_total[k]} = {kp:.2f}%{flag}")
PYEOF
echo

# ---------------------------------------------------------------------------
# C21: every result MainResults.lean advertises is axiom-pinned
#
# `FormalSystem/MainResults.lean` is the one-page list of headline results, and it is
# publication-facing: doc-gen4 renders it, and it is what a reader who wants "the theorems"
# is pointed at. A page like that earns its keep only if the guarantee it states is checked
# somewhere. This check is that somewhere.
#
# It is a SUBSET ASSERTION, deliberately, and NOT a third axiom baseline. C2 pins fifty
# declarations by exact `#print axioms` string equality and C14 pins the rest, 251 between
# them; every name MainResults.lean carries is already in that set. Adding a third recorded
# baseline for the same declarations would mean three places to update on any change and three
# chances for them to disagree -- which is precisely the drift that retired the hand-transcribed
# `#print axioms` output blocks two Metalogic modules used to carry. So this check asserts a
# closure property over the two baselines that already exist: a declaration may not appear on
# the main-results page unless one of them pins its axiom set.
#
# It therefore fails, rather than warns, on an unpinned name. A warning would let the page
# advertise a result whose axiom dependencies nothing is watching, which is the whole failure
# mode.
#
# Note what this does NOT do: it does not check the axiom SETS (C2 and C14 do that, under
# --no-build's `#print axioms` half), and it does not check that every pinned declaration is on
# the page (the baselines are far broader than the headline list, by design).
# ---------------------------------------------------------------------------
C21_SRC="FormalSystem/MainResults.lean"
if [ ! -f "$C21_SRC" ]; then
  fail C21 "$C21_SRC is missing -- the main-results page is part of the published surface"
else
  C21_NAMES=$(grep -oE '^#print axioms [A-Za-z_][A-Za-z0-9_.'"'"']*' "$C21_SRC" \
    | awk '{print $3}' | sort -u)
  C21_PINNED=$(printf '%s\n%s\n' "$AXIOM_BASELINE" "$C14_BASELINE" \
    | grep -oE "^'[^']+'" | tr -d "'" | sort -u)
  C21_TOTAL=$(printf '%s' "$C21_NAMES" | grep -c . || true)
  C21_MISSING=$(comm -23 <(printf '%s\n' "$C21_NAMES") <(printf '%s\n' "$C21_PINNED") | grep . || true)
  C21_MISS_COUNT=$(printf '%s' "$C21_MISSING" | grep -c . || true)
  if [ "$C21_TOTAL" -eq 0 ]; then
    fail C21 "$C21_SRC carries no '#print axioms' directive -- the page states no guarantee"
  elif [ "$C21_MISS_COUNT" -eq 0 ]; then
    pass C21 "all $C21_TOTAL declaration(s) named in MainResults.lean are pinned by C2 or C14"
  else
    MSG="$C21_MISS_COUNT of $C21_TOTAL MainResults.lean declaration(s) are pinned by neither C2 nor C14"
    if [ "$ENFORCE_C21" -eq 1 ]; then fail C21 "$MSG"; else soft C21 "$MSG (not yet enforced)"; fi
    printf '%s\n' "$C21_MISSING" | while IFS= read -r l; do note "$l"; done
    note "add the declaration to the C14 baseline pair, or take it off the main-results page"
  fi
fi
echo

# ---------------------------------------------------------------------------
# C22: the two `allAxiomNames` lists agree
#
# `BimodalTools/AxiomNames.lean` and `BimodalTools/ProofExtractorMain.lean` both declare a list
# called `allAxiomNames`, and the duplication is DELIBERATE and documented at the second
# site: `ProofExtractorMain.lean` is a `lean_exe` root that declares its own `main`, so it
# cannot import the leaf module that owns the canonical list. The names are therefore not
# renamed apart -- renaming one would hide the fact that they must agree, which is the only
# thing worth checking about them.
#
# What can go wrong is the two lists drifting when a constructor is added to `inductive
# Axiom`. Nothing noticed before this check: neither file imports the other, so the compiler
# cannot compare them, and each list is internally consistent whatever it contains.
#
# The comparison is on the SET of quoted strings, not on order or layout: the two lists are
# formatted differently on purpose (one groups by axiom layer with comments, the other runs
# in source order), and requiring byte equality would fail on that cosmetic difference alone.
# ---------------------------------------------------------------------------
ENFORCE_C22=${ENFORCE_C22:-1} # the two allAxiomNames lists agree (enforced)
C22_A="BimodalTools/AxiomNames.lean"
C22_B="BimodalTools/ProofExtractorMain.lean"
if [ ! -f "$C22_A" ] || [ ! -f "$C22_B" ]; then
  fail C22 "one of the two allAxiomNames modules is missing"
else
  c22_names() {
    awk '/^def allAxiomNames/,/^[[:space:]]*\][[:space:]]*$/' "$1" \
      | grep -oE '"[a-zA-Z_][a-zA-Z0-9_]*"' | tr -d '"' | sort -u
  }
  C22_NA=$(c22_names "$C22_A")
  C22_NB=$(c22_names "$C22_B")
  C22_CA=$(printf '%s' "$C22_NA" | grep -c . || true)
  C22_CB=$(printf '%s' "$C22_NB" | grep -c . || true)
  C22_ONLY_A=$(comm -23 <(printf '%s\n' "$C22_NA") <(printf '%s\n' "$C22_NB") | grep . || true)
  C22_ONLY_B=$(comm -13 <(printf '%s\n' "$C22_NA") <(printf '%s\n' "$C22_NB") | grep . || true)
  if [ "$C22_CA" -eq 0 ] || [ "$C22_CB" -eq 0 ]; then
    fail C22 "could not extract an allAxiomNames list from one of the two modules"
  elif [ -z "$C22_ONLY_A" ] && [ -z "$C22_ONLY_B" ]; then
    pass C22 "the two allAxiomNames lists agree ($C22_CA names each)"
  else
    MSG="the two allAxiomNames lists disagree ($C22_CA vs $C22_CB names)"
    if [ "$ENFORCE_C22" -eq 1 ]; then fail C22 "$MSG"; else soft C22 "$MSG (not yet enforced)"; fi
    [ -n "$C22_ONLY_A" ] && printf '%s\n' "$C22_ONLY_A" \
      | while IFS= read -r l; do note "only in AxiomNames.lean: $l"; done
    [ -n "$C22_ONLY_B" ] && printf '%s\n' "$C22_ONLY_B" \
      | while IFS= read -r l; do note "only in ProofExtractorMain.lean: $l"; done
    note "both lists must be updated in the same change; neither file imports the other"
  fi
fi
echo

# ---------------------------------------------------------------------------
# C24: every FormalSystem module (transitively) imports FormalSystem.Init
#
# `FormalSystem/Init.lean` is this library's root file, modelled on `Mathlib.Init`
# and on CSLib's `Cslib/Init.lean`: the single place from which repository-wide
# linter options, `set_option` defaults and common tactic imports are meant to be
# inherited. That guarantee is worth exactly as much as its weakest module -- a
# file with no path to `Init` silently opts out of every option the root sets, and
# nothing about a green build reveals it. This check is what makes the root's
# promise an invariant rather than a convention.
#
# `lake exe checkInitImports` reads the real import graph out of the compiled
# environment (`CoreM.withImportModules #[`FormalSystem]` plus ImportGraph's
# transitive closure), not out of the text of the `import` lines, so it sees
# inheritance through intermediate modules exactly as Lean does. The property is
# carried by the eleven minimal elements of the internal DAG -- the modules with no
# `FormalSystem.*` import of their own -- so the tree satisfies this with eleven
# import lines, not one per module.
#
# Ships ENFORCED, with no soft period, and this is deliberate: unlike C8/C9/C10,
# whose debt was still outstanding the day they were written, the adoption work
# landed in the same change as this block, so the check is green from its first
# run. A soft period here would only create a window in which the invariant could
# regress unnoticed. Never flip ENFORCE_C24 to 0 to quiet a failure -- add the
# missing import at the offending module's own minimal element instead, or, if the
# module genuinely cannot depend on `FormalSystem.*` (the `ForMathlib` upstreaming
# rule is the one live instance), record it in `exceptions` in
# scripts/CheckInitImportsMain.lean with its reason written beside it.
#
# Inside the RUN_BUILD guard because `CoreM.withImportModules` loads `.olean`s: the
# check cannot run at all without a built tree, so under --no-build it reports
# INFO and skips, exactly as C16 and C2 do.
#
# Negative-tested per docs/development/MODULE_INVARIANTS.md's "Adding a Check"
# mandate: the import line was removed from one low-fan-out leaf, this block was
# observed to report FAIL C24 with a non-zero script exit, and the line was
# restored and the PASS re-observed. Re-run that test after any change to this
# check's scope or to CheckInitImportsMain.lean's exit path -- the executable
# previously returned `diff.length.toUInt32`, which an 8-bit exit status truncates,
# so it would have reported failure while handing the shell a 0 at any count that
# happened to be a multiple of 256.
# ---------------------------------------------------------------------------
if [ "$RUN_BUILD" -eq 1 ]; then
  C24_LOG=$(mktemp)
  if lake exe checkInitImports >"$C24_LOG" 2>&1; then
    pass C24 "every FormalSystem module transitively imports FormalSystem.Init"
  else
    MSG="module(s) in the FormalSystem root closure do not transitively import FormalSystem.Init"
    if [ "$ENFORCE_C24" -eq 1 ]; then fail C24 "$MSG"; else soft C24 "$MSG (not yet enforced)"; fi
    grep -m1 '^error: ' "$C24_LOG" | while IFS= read -r l; do note "$l"; done
    tail -20 "$C24_LOG" | while IFS= read -r l; do note "$l"; done
    note "add the import at the offending module's own minimal element (a module with no FormalSystem.* import), not one line per module"
  fi
  rm -f "$C24_LOG"
else
  info C24 "FormalSystem.Init transitive-import check skipped (--no-build)"
fi
echo

# ---------------------------------------------------------------------------
# C25: every `lean_exe` root declared in lakefile.toml compiles
#
# `lake build` builds the two library targets, so it elaborates exactly what is
# reachable from `FormalSystem` and `BimodalTest`. Every `lean_exe` root is outside
# both closures: nothing imports it, `lake build` never touches it, and C24's
# closure walk never reaches it either. C6's rot guard does not cover them either --
# C6 seeds its reachability walk from every `lean_exe` root in this same lakefile, so an
# exe root is *reachable* by C6's definition and listing one in
# scripts/module-invariants-manifest.txt trips C6's stale-manifest branch instead of
# covering it. That is the wrong mechanism; this check is the right one, and the
# manifest must not gain an exe-root line.
#
# The gap was not hypothetical. BimodalTools/ProofExtractorMain.lean (then
# ProofStepExport.lean) -- the
# `proof_extractor` root -- failed to elaborate for an extended period with three
# `Application type mismatch` errors masking a further 873, and no gate anywhere in
# the repository was able to observe it. `lake exe proof_extractor` was simply
# broken, and the tree was green.
#
# The root list is read from lakefile.toml at run time through scripts/lake_targets.py,
# the same reader C6's reachability block uses, so a newly declared `lean_exe` is
# covered the day it is added and there is no second list to forget to update. An
# empty list is a failure, not a silent pass: it means the lakefile moved or changed
# shape.
#
# Module targets, never exe targets. `lake build <root>` elaborates and emits C
# without linking; `lake exe <name>` would link a 240-310 MB binary per root, and
# there are fourteen of them. Elaboration coverage is what this invariant is about.
# Measured cost with the tree already built by C1, which is the position this check
# runs in: 10s wall-clock, measured at thirteen roots.
#
# Ships ENFORCED with no soft period, on the C24 precedent: the ProofExtractorMain
# repair landed in the same change, so every root is green from the first run and a
# soft window would only be a window in which the invariant could regress unnoticed.
#
# Inside the RUN_BUILD guard because it is a build; under --no-build it reports INFO
# and skips, exactly as C1/C2/C6/C16/C24 do.
#
# Negative-tested per docs/development/MODULE_INVARIANTS.md's "Adding a Check"
# mandate: a one-character break was introduced in
# BimodalTools/TraceExporterMain.lean -- deliberately NOT ProofExtractorMain,
# the module the same change repairs, since a failure there would prove nothing
# about the gate -- `FAIL C25` was observed together with a non-zero script exit
# (both, not just the printed line: `FAIL C25  1 of 13 lean_exe root module(s) do
# not compile`, script exit 1), and the file was restored and the `PASS` and exit 0
# re-observed. The sharpest part of that observation is what did NOT fail: C1
# reported `lake build exits 0` in the same run, because the broken module is
# outside the closure `lake build` walks. That is precisely the invisible-failure
# condition this check exists to close. Re-run that test after any change to this check's scope or to
# the root-scraping regex; check the shell's exit status as well as the printed
# line, because C24's history is exactly a case of a check that could print a
# failure while handing the shell a 0.
# ---------------------------------------------------------------------------
if [ "$RUN_BUILD" -eq 1 ]; then
  # Scraped once, near C16 -- see "The lakefile root scrape" above. An empty list is still a
  # failure here, not a silent pass: it means the lakefile moved or changed shape.
  C25_ROOTS="$LAKE_EXE_ROOTS"
  C25_ROOT_COUNT=$(printf '%s\n' "$C25_ROOTS" | grep -c . || true)
  if [ "$C25_ROOT_COUNT" -eq 0 ]; then
    fail C25 "no lean_exe root read from lakefile.toml -- the lakefile is missing or its shape changed"
    note "expected one or more \`[[lean_exe]]\` tables in lakefile.toml"
  else
    C25_LOG=$(mktemp)
    C25_BROKEN=""
    while IFS= read -r C25_ROOT; do
      [ -n "$C25_ROOT" ] || continue
      if ! lake build "$C25_ROOT" >"$C25_LOG" 2>&1; then
        C25_BROKEN="${C25_BROKEN}${C25_ROOT}"$'\n'
        grep -m3 '^error: ' "$C25_LOG" | while IFS= read -r l; do note "$C25_ROOT: $l"; done
      fi
    done <<< "$C25_ROOTS"
    rm -f "$C25_LOG"
    C25_BROKEN_COUNT=$(printf '%s\n' "$C25_BROKEN" | grep -c . || true)
    if [ "$C25_BROKEN_COUNT" -eq 0 ]; then
      pass C25 "all $C25_ROOT_COUNT lean_exe root module(s) from lakefile.toml compile"
    else
      MSG="$C25_BROKEN_COUNT of $C25_ROOT_COUNT lean_exe root module(s) do not compile"
      if [ "$ENFORCE_C25" -eq 1 ]; then fail C25 "$MSG"; else soft C25 "$MSG (not yet enforced)"; fi
      printf '%s\n' "$C25_BROKEN" | grep . | while IFS= read -r l; do note "broken root: $l"; done
      note "repair the root, or drop its lean_exe target; do NOT add it to scripts/module-invariants-manifest.txt (C6 fails on an exe-root line by construction)"
    fi
  fi
else
  info C25 "lean_exe root compile check skipped (--no-build)"
fi
echo

# ---------------------------------------------------------------------------
# C25N: every `lean_exe` root is named `PascalCase(target) ++ "Main"`, and `Main` is reserved
#
# The textual half of C25, run with or without --no-build. An executable's root module is
# named for its `lake exe` target: `lean_exe dataset_generator` has root `...DatasetGeneratorMain`,
# `lean_exe checkInitImports` has root `CheckInitImportsMain` (PascalCase capitalizes the first
# letter of each `_`-separated segment and keeps inner capitals). Conversely, no live `.lean`
# file that is not an exe root may have a basename ending in `Main`, so the suffix alone tells
# a reader that a module holds a root-namespace `main` and cannot be imported alongside another
# root. The rule is recorded in FormalSystem/Automation/README.md ("Module naming") and in the
# C25 row of docs/development/MODULE_INVARIANTS.md.
#
# Before the rule, `Export`/`Exporter`/`Pipeline`/`Bridge` suffixes meant "the executable" on
# some modules and "a library" on others (`DataExport` vs the `dataset_generator` root, the
# `DatasetExporter` library, `TraceExport` vs `TraceExporter`), and a new executable would
# reintroduce that drift silently without this check.
#
# Reads each `[[lean_exe]]` table's `name`, `root` and `srcDir` via scripts/lake_targets.py; the stray-`Main`
# scan walks FormalSystem/, Tests/ and scripts/ (Boneyard excluded) and compares file paths
# against the roots resolved through their srcDir.
#
# Negative-tested: adding a stray `FormalSystem/Automation/ScratchMain.lean` produced `FAIL C25N`
# with script exit 1; pointing `trace_exporter`'s `root :=` back at `TraceExporter` (in a scratch
# mirror of the lakefile, so no concurrent build saw it) produced `FAIL C25N` naming both the
# bad root and the now-orphaned `TraceExporterMain.lean`, exit 1. Both were reverted and PASS
# re-observed.
# ---------------------------------------------------------------------------
C25N_OUT=$(python3 - <<'PYEOF'
import os, subprocess, sys
r = subprocess.run([sys.executable, os.path.join("scripts", "lake_targets.py"), "exes"],
                   capture_output=True, text=True)
if r.returncode != 0:
    # No COUNT line: the shell below turns that into FAIL C25N rather than a silent pass.
    print("ERROR " + r.stderr.strip())
    raise SystemExit(0)
exes = [tuple(line.split("\t")) for line in r.stdout.splitlines() if line]
print("COUNT %d" % len(exes))
root_paths = set()
for target, root, src in exes:
    expected = "".join(seg[:1].upper() + seg[1:] for seg in target.split("_") if seg) + "Main"
    last = root.split(".")[-1]
    if last != expected:
        print("BADROOT lean_exe %s: root %s ends in %s, expected %s" % (target, root, last, expected))
    root_paths.add(os.path.normpath(os.path.join(src, *root.split(".")) + ".lean"))
for top in ("FormalSystem", "Tests", "scripts", "BimodalTools", "BimodalLib"):
    for dirpath, dirs, files in os.walk(top):
        dirs[:] = [x for x in dirs if x != "Boneyard"]
        for f in files:
            if f.endswith("Main.lean"):
                path = os.path.normpath(os.path.join(dirpath, f))
                if path not in root_paths:
                    print("STRAY %s ends in Main but is not a lean_exe root" % path)
PYEOF
)
C25N_COUNT=$(printf '%s\n' "$C25N_OUT" | sed -n 's/^COUNT //p')
C25N_BAD=$(printf '%s\n' "$C25N_OUT" | grep -E '^(BADROOT|STRAY) ' || true)
if [ -z "$C25N_COUNT" ] || [ "$C25N_COUNT" -eq 0 ]; then
  fail C25N "no lean_exe table read from lakefile.toml -- the lakefile is missing or its shape changed"
  printf '%s\n' "$C25N_OUT" | sed -n 's/^ERROR //p' | while IFS= read -r l; do note "$l"; done
elif [ -z "$C25N_BAD" ]; then
  pass C25N "all $C25N_COUNT lean_exe root(s) are named PascalCase(target)Main, and no other live module ends in Main"
else
  fail C25N "$(printf '%s\n' "$C25N_BAD" | grep -c .) exe-root naming violation(s)"
  printf '%s\n' "$C25N_BAD" | while IFS= read -r l; do note "${l#* }"; done
  note "name the root PascalCase(target) ++ Main (FormalSystem/Automation/README.md, Module naming), or drop the Main suffix from a library"
fi
echo

# ---------------------------------------------------------------------------
# C26: snake_case `def`/`abbrev` names, and in-source `nolint` attributes
#
# The four blind spots this closes are enumerated at ENFORCE_C26 above. What follows is
# how the scan itself is built, and every exemption in it with its reason.
#
# SCOPE: every live `*.lean` file under FormalSystem/, via the same `Boneyard`-pruning walk
# C16's textual half uses. No import closure is consulted anywhere in this block -- that is
# precisely what makes an out-of-closure module and a `private` declaration visible.
#
# DECLARATION KINDS: `def` and `abbrev` only.
#   -- `theorem` is excluded because snake_case is the CORRECT Mathlib convention for a
#      proposition, and the upstream linter's own `isDefinition` guard excludes it too.
#   -- `instance` is excluded on measured evidence, not on taste. All 23 live snake_case
#      `instance` declarations were probed by elaboration against the built oleans, and every
#      one of them is recorded by Lean as a `thmInfo`, not a `defnInfo` -- they are Prop-valued
#      instances, for which snake_case is again the correct convention, and which is exactly why
#      `defsWithUnderscore` never fires on them. A scan that did not exempt `instance` would
#      start life red on 23 conformant names. RESIDUAL, stated rather than hidden: a
#      data-valued (`Type`-valued) `instance` with an underscored name would be a genuine
#      violation and this exemption would miss it. There are none today; the reporting-only
#      env_linter sweep over every lakefile root (C16, second half) is what would see one,
#      because that half elaborates and can tell a `defnInfo` from a `thmInfo`.
#   -- STRUCTURE FIELDS are likewise out of scope for this textual half, and this is the same
#      distinction again. Lean turns each field into a projection `def`, so a data-valued field
#      with an underscored name IS a `defsWithUnderscore` violation -- 20 live ones exist, all
#      auto-generated projections of one `structure` in an out-of-closure module. But 188
#      structure fields tree-wide are textually snake_case and the overwhelming majority are
#      Prop-valued, hence theorems, hence correctly named: `runLinter FormalSystem` reports zero
#      on all of them. Prop-ness is not decidable from the source text, so flagging fields here
#      would be 188 findings to catch 20. Field-shaped violations are assigned to the
#      elaboration-based sweep instead, where the distinction is free.
#
# VISIBILITY: `private` declarations are IN scope. This is blind spot (4), and it is the one
# thing no env_linter can ever do.
#
# NAMING RULE, deliberately not `isBadNameWithUnderscore`: strip a leading `_root_.`, take the
# last dot-component, and flag it when it contains an underscore that is not in TRAILING
# position. Flagging a name whose last component ends `_1`/`_2`/`_mathlib` is blind spot (3).
# Not flagging a purely TRAILING underscore is a required carve-out, not a softening: `true` and
# `false` are keywords, so `MonadicFormula.true_` and `MonadicFormula.false_`
# (Metalogic/WeakCanonical/MonadicFO.lean) disambiguate by suffix and are correct as written.
# Those two names are the measured reason the rule reads "not trailing" rather than "no
# underscore at all".
#
# Runs regardless of --no-build: it reads source text and needs no oleans, exactly as C16's
# textual half and C23 do.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys

def live_lean_files(base):
    out = []
    for root, dirs, files in os.walk(base):
        dirs[:] = [d for d in dirs if d != "Boneyard"]
        for f in files:
            if f.endswith(".lean"):
                out.append(os.path.join(root, f))
    return sorted(out)

# Same walk vocabulary as C16's textual half / C23, so there is one namespace model in this
# script rather than four.
NS_OPEN = re.compile(r"^namespace\s+([A-Za-z_][A-Za-z0-9_'.]*)")
SECTION = re.compile(r"^section(?:\s+[A-Za-z_][A-Za-z0-9_']*)?\s*$")
END = re.compile(r"^end(?:\s+([A-Za-z_][A-Za-z0-9_'.]*))?\s*$")
DECL = re.compile(
    r"^\s*(?:@\[[^\]]*\]\s*)?(?:(private)\s+|protected\s+|noncomputable\s+|scoped\s+"
    r"|local\s+|partial\s+|unsafe\s+)*"
    r"(def|abbrev)\s+"
    r"([^\s\(\{\[:]+)")

def last_component(name):
    if name.startswith("_root_."):
        name = name[len("_root_."):]
    return name.split(".")[-1]

def underscored(name):
    # An underscore anywhere but the trailing position. See the NAMING RULE note above for why
    # a purely trailing underscore is correct rather than tolerated.
    return "_" in last_component(name).rstrip("_")

bad = []
for path in (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
             + live_lean_files("BimodalLib")):
    stack, frames, depth = [], [], 0
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    for i, raw in enumerate(lines, 1):
        opens, closes = raw.count("/-"), raw.count("-/")
        in_comment = depth > 0
        depth += opens - closes
        if depth < 0:
            depth = 0
        if in_comment:
            continue
        line = raw.strip()
        if line.startswith("--"):
            continue
        m = NS_OPEN.match(line)
        if m:
            segs = m.group(1).split(".")
            stack.extend(segs); frames.append(len(segs)); continue
        if SECTION.match(line):
            frames.append(0); continue
        if END.match(line):
            if frames:
                n = frames.pop()
                if n:
                    stack = stack[:-n] if n <= len(stack) else []
            continue
        m = DECL.match(line)
        if m and underscored(m.group(3)):
            bad.append((path, i, m.group(3), m.group(1) is not None))

failed = False

if not bad:
    print("PASS  C26  zero snake_case `def`/`abbrev` names in the live tree (textual scan:\n"
          "            out-of-closure modules, `private` declarations and `_1`/`_2`-shaped\n"
          "            names all in view)")
else:
    print(f"FAIL  C26  {len(bad)} snake_case `def`/`abbrev` name(s) in the live tree")
    for path, l, n, priv in bad[:10]:
        print(f"            {path}:{l}: {'private ' if priv else ''}{n}")
    if len(bad) > 10:
        print(f"            ... and {len(bad) - 10} more")
    print("            rename to lowerCamelCase. A green `lake exe runLinter FormalSystem` is")
    print("            NOT evidence against this finding -- see the four blind spots at")
    print("            ENFORCE_C26 in this script.")
    failed = True

# --- C26 half two: the in-source `nolint` attribute inventory (blind spot 2) ----------------
#
# Both attribute forms are matched: `@[... nolint X ...]` decorating the declaration that
# follows it, and `attribute [nolint X] a b c`, whose name list may run onto indented
# continuation lines (the `defsWithUnderscore` site does exactly that, one name per line with a
# trailing comment on each). A pair is keyed by (linter, name-as-written): the as-written form
# is what a reviewer sees in the diff, and matching on it is what makes the allow-list checkable
# against the source rather than against a resolved environment this half never builds.
#
# The failure is folded into the SAME check id and the same exit status as half one, and both
# halves always print. Neither can mask the other.

ALLOWLIST = os.path.join("scripts", "nolint-attribute-allowlist.txt")
allowed, allow_seen = set(), set()
try:
    for entry in open(ALLOWLIST, encoding="utf-8"):
        entry = entry.split("#", 1)[0].strip()
        if entry:
            allowed.add(entry)
except OSError:
    print(f"FAIL  C26  companion file {ALLOWLIST} is missing or unreadable")
    print("            C26's second half asserts this file against the tree; without it every")
    print("            in-source nolint attribute would silently become unreviewed again.")
    failed = True

NOLINT_ATTR = re.compile(r"^\s*attribute\s*\[([^\]]*)\]\s*(.*)$")
DECORATOR = re.compile(r"^\s*@\[([^\]]*)\]\s*(.*)$")
ANY_DECL = re.compile(
    r"^\s*(?:private\s+|protected\s+|noncomputable\s+|scoped\s+|local\s+|partial\s+"
    r"|unsafe\s+)*"
    r"(?:def|abbrev|theorem|instance|structure|inductive|class|opaque|axiom)\s+"
    r"([^\s\(\{\[:]+)")
IDENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_'.!?]*$")

def linters_in(bracket):
    return re.findall(r"nolint\s+([A-Za-z_][A-Za-z0-9_']*)", bracket)

def names_in(text):
    text = text.split("--", 1)[0]
    return [t for t in text.split() if IDENT.match(t)]

unlisted = []
for path in (live_lean_files("FormalSystem") + live_lean_files("BimodalTools")
             + live_lean_files("BimodalLib")):
    try:
        lines = open(path, encoding="utf-8", errors="replace").readlines()
    except OSError:
        continue
    depth = 0
    i = 0
    while i < len(lines):
        raw = lines[i]
        opens, closes = raw.count("/-"), raw.count("-/")
        in_comment = depth > 0
        depth += opens - closes
        if depth < 0:
            depth = 0
        if in_comment or raw.strip().startswith("--"):
            i += 1
            continue

        m = NOLINT_ATTR.match(raw)
        if m and linters_in(m.group(1)):
            names = names_in(m.group(2))
            j = i + 1
            while j < len(lines):
                cont = lines[j]
                if cont.strip() == "" or not cont[:1].isspace():
                    break
                got = names_in(cont)
                if not got:
                    break
                names.extend(got)
                j += 1
            for lint in linters_in(m.group(1)):
                for nm in names:
                    key = f"{lint}:{nm}"
                    allow_seen.add(key)
                    if key not in allowed:
                        unlisted.append((path, i + 1, key))
            i = j
            continue

        m = DECORATOR.match(raw)
        if m and linters_in(m.group(1)):
            # The decorated declaration is the rest of this line, or the next declaration line.
            target, j = None, i
            rest = m.group(2)
            d = ANY_DECL.match(rest)
            if d:
                target = d.group(1)
            else:
                j = i + 1
                while j < len(lines) and j < i + 12:
                    nxt = lines[j]
                    if nxt.strip() == "" or nxt.strip().startswith("--"):
                        j += 1
                        continue
                    d = ANY_DECL.match(nxt)
                    if d:
                        target = d.group(1)
                    break
            for lint in linters_in(m.group(1)):
                key = f"{lint}:{target if target else '<unresolved>'}"
                allow_seen.add(key)
                if key not in allowed:
                    unlisted.append((path, i + 1, key))
        i += 1

if unlisted:
    print(f"FAIL  C26  {len(unlisted)} in-source `nolint` attribute(s) not on {ALLOWLIST}")
    for path, l, key in unlisted[:10]:
        print(f"            {path}:{l}: {key}")
    if len(unlisted) > 10:
        print(f"            ... and {len(unlisted) - 10} more")
    print("            An in-source nolint produces NO finding, so nothing else in this")
    print("            repository can see it. Either remove the attribute and fix the")
    print("            declaration, or add a reasoned entry to the allow-list.")
    failed = True
else:
    print(f"PASS  C26  all {len(allow_seen)} in-source `nolint` attribute pair(s) are on\n"
          f"            {ALLOWLIST}")

stale = sorted(allowed - allow_seen)
if stale:
    print(f"INFO  C26  {len(stale)} allow-list entr(y/ies) match nothing in the tree")
    for key in stale[:10]:
        print(f"            {key}")
    print(f"            remove them from {ALLOWLIST}; a stale exemption is how such a file")
    print("            turns into a dumping ground.")

if failed:
    sys.exit(1)
PYEOF
C26_STATUS=$?
if [ "$C26_STATUS" -ne 0 ] && [ "$ENFORCE_C26" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C27: live debug directives in library code, against an exact-count allow-list
#
# A `#check`/`#eval`/`#print`/`#reduce`/`dbg_trace`/`dbgTrace` in a library module prints at
# every build and asserts nothing: a changed value scrolls past with the build still green.
# Executable probes belong in Tests/BimodalTest/, where `#guard`, `#guard_msgs` or a throwing
# `IO` test makes the same observation an assertion. The allow-list records the few files where
# printing IS the purpose -- the axiom-audit page -- with a reason line beside each entry.
#
# SCOPE: every live `*.lean` file under FormalSystem/, via the shared Boneyard-pruning walk.
# Tests/ is out of scope by design: that is where probes are supposed to live.
#
# COMMENT-AWARE, and that is the whole difficulty. scripts/lib/lean_debug_artifacts.py masks
# nested block comments, docstrings, line comments, string literals and character literals
# before matching, so a usage example in a docstring code block is documentation and needs no
# entry. A masker that loses string or char-literal state opens a phantom comment at a `"/-"`
# and silently hides every directive after it, so its fixture self-test runs FIRST and a failure
# there fails C27 outright rather than trusting a count it cannot vouch for.
#
# MATCH (one count per line): `#check`, `#eval`, `#print` or `#reduce` at the start of a masked
# line or directly after an `in` combinator (`#guard_msgs in #eval ...`), and `dbg_trace` or
# `dbgTrace` anywhere in masked text. `#check_failure` is a different command and is not matched.
#
# EXACT COUNTS, both directions. An entry records the file's live line count, so adding a
# directive to an allow-listed file fails exactly as adding one to an unlisted file does, and
# removing one fails until the entry is lowered in the same change. A listed file with no live
# directives left, or no longer present, is a stale entry and also fails.
#
# NOT cslib-equivalent: cslib's `scripts/pre-pr-check.sh` greps `^\s*(#check|#eval|dbg_trace)`
# with no comment masking. Code ported there with a docstring usage block that starts a line
# with `#check` still trips cslib's grep although C27 is green here.
#
# Runs regardless of --no-build: it reads source text and needs no oleans.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_debug_artifacts import count_lines, self_test  # noqa: E402

ALLOWLIST = os.path.join("scripts", "debug-artifact-allowlist.txt")
failed = False

st = self_test()
if st:
    print(f"FAIL  C27  comment-masker fixture self-test: {len(st)} fixture(s) miscounted")
    for k, want, got in st:
        print(f"            fixture {k}: expected {want}, got {got}")
    print("            no count from this masker can be trusted until it is repaired")
    sys.exit(1)

allowed, unreasoned, malformed = {}, [], []
try:
    prev_reason = False
    for n, raw in enumerate(open(ALLOWLIST, encoding="utf-8"), 1):
        line = raw.strip()
        if not line:
            prev_reason = False
            continue
        if line.startswith("#"):
            prev_reason = True
            continue
        parts = line.split()
        if len(parts) != 2 or not parts[1].isdigit():
            malformed.append((n, line))
        else:
            allowed[parts[0]] = int(parts[1])
            if not prev_reason:
                unreasoned.append(parts[0])
        prev_reason = False
except OSError:
    print(f"FAIL  C27  companion file {ALLOWLIST} is missing or unreadable")
    sys.exit(1)

tree = {}
for path in (live_files("FormalSystem", ".lean") + live_files("BimodalTools", ".lean")
             + live_files("BimodalLib", ".lean")):
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        continue
    c, hits = count_lines(text)
    if c:
        tree[path] = (c, hits)

unlisted = sorted(p for p in tree if p not in allowed)
mismatch = sorted((p, allowed[p], tree[p][0]) for p in tree if p in allowed and allowed[p] != tree[p][0])
stale = sorted(p for p in allowed if p not in tree)

for n, line in malformed:
    print(f"FAIL  C27  {ALLOWLIST}:{n}: malformed entry `{line}` (want `<path> <count>`)")
    failed = True
for p in unreasoned:
    print(f"FAIL  C27  {ALLOWLIST}: entry {p} has no `#` reason line directly above it")
    failed = True
if unlisted:
    failed = True
    print(f"FAIL  C27  {len(unlisted)} file(s) carry live debug directives but are not on {ALLOWLIST}")
    for p in unlisted[:10]:
        c, hits = tree[p]
        shown = ", ".join(str(h) for h in hits[:6]) + (", ..." if len(hits) > 6 else "")
        print(f"            {p}: {c} line(s) at {shown}")
    print("            move executable probes to Tests/BimodalTest/ as #guard / #guard_msgs;")
    print("            a directive whose purpose is to print needs a reasoned allow-list entry")
if mismatch:
    failed = True
    print(f"FAIL  C27  {len(mismatch)} allow-list count(s) disagree with the tree")
    for p, want, got in mismatch:
        print(f"            {p}: allow-list {want}, tree {got}")
    print("            update the count in the same change that adds or removes a directive")
if stale:
    failed = True
    print(f"FAIL  C27  {len(stale)} stale allow-list entr(y/ies): no live directive left")
    for p in stale:
        print(f"            {p}")
    print(f"            delete them from {ALLOWLIST}")

if not failed:
    total = sum(c for c, _ in tree.values())
    print(f"PASS  C27  {total} live debug directive line(s) in {len(tree)} file(s), every one allow-listed\n"
          f"            with an exact count and a reason ({len(st)} masker fixture failures)")
sys.exit(1 if failed else 0)
PYEOF
C27_STATUS=$?
if [ "$C27_STATUS" -ne 0 ] && [ "$ENFORCE_C27" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C28: compiler-warning budget, against scripts/warning-budget.txt
#
# `lake build` exits 0 while emitting compiler warnings, and C16 -- Batteries' env_linter suite
# via `lake exe runLinter` -- is a DECLARATION linter that never sees one. The two sets are
# disjoint, so before this check a module could accumulate deprecations and dead tactics with
# every gate green. C28 closes that hole with the nolints.json pattern applied to compiler
# warnings: a committed per-file, per-linter baseline that may only decrease, so a change which
# adds a warning must edit the baseline and say why.
#
# BUILD-FREE BY CONSTRUCTION, and that is the whole point of the trace-scan acquisition.
# `.github/workflows/ci.yml`'s "Check module invariants" step runs this harness as `bash
# scripts/check-module-invariants.sh` (full mode), so every check in this file -- including a
# hypothetical C28 that shelled out to `lake` directly -- would run in CI today regardless.
# scripts/warning-budget.py instead walks Lake's own .lake/build/lib/lean/**/*.trace store,
# which records each module's diagnostics and replays them on a cache hit; that replay is also
# why `lake build --wfail` fails on a warm cache, and it is why this check runs identically
# whether invoked with `--no-build` or in a full pass -- the design is right independent of
# which mode CI runs.
#
# The trace store must be QUIESCENT: a concurrent `lake build` rewrites it as it goes, so this
# check can read a half-written store and report a count that is wrong. Observed as a spurious
# `FAIL C28 ... above baseline` that did not reproduce once the build finished. The error is
# always in the safe direction (a false FAIL, never a false PASS), and CI is unaffected because
# lean-action completes before the --no-build invariants step. If C28 fails locally while a build
# is running, re-run it after the build before hunting a regression.
#
# The scanner's anti-silence guards (no traces found, no trace carrying a `log` key, or a
# non-zero recorded baseline against a zero observation) and its undispositioned-linter-class
# guard both exit 2, and exit 2 is NOT suppressed by ENFORCE_C28=0. A measurement this harness
# cannot trust is an error in every mode: a report-only window is permission to carry known
# warnings, never permission to read silence as success.
#
# SCAN ROOT, AND WHY THIS CHECK NEEDED NO WIDENING FOR `BimodalTools`. Every other check in
# this file that hardcoded `FormalSystem` as a scan root was widened when the tooling half
# moved to `lean_lib BimodalTools`. C28 was not, because it has no source scan root at all:
# scripts/warning-budget.py walks `.lake/build/lib/lean/**/*.trace` wholesale, so a tooling
# module's warnings enter the budget the moment anything builds it.
#
# DECISION, REVISED 2026-09-21 -- THE TRIGGER THIS BLOCK NAMED HAS FIRED. When the tooling
# library was split out, its two CI build steps (`lake build BimodalTools`,
# `lake build BimodalToolsTest`) were deliberately left without `--wfail`: the tooling tree
# carried warnings the library did not, a hard stop would have gated the split on that
# burndown, and C28 was recorded here as the SOLE control watching tooling compiler warnings.
# That note ended: "If the two tooling build steps ever do adopt `--wfail`, that is the point at
# which this note stops being true and should be revised rather than deleted."
#
# They have. The recorded reason no longer held: scripts/warning-budget.py reported 0 warnings
# across 0 files with every tooling root's trace warm, and -- because a trace scan shares Lake's
# replay blind spot and is not evidence on its own -- `lake build BimodalTools --wfail` and
# `lake build BimodalToolsTest --wfail` were both run and both exited 0. Both CI steps now carry
# `--wfail`, so the tooling has the same two-gate arrangement as the library: `--wfail` is the
# hard stop, and C28 is the diagnostic half that says which file and which linter, and can
# absorb a justified exception without turning CI red. The `lean_exe` root step remains without
# `--wfail`; its roots are thin mains over modules the two library steps already gate.
# ---------------------------------------------------------------------------
WARNING_BUDGET_OUT=$(python3 scripts/warning-budget.py 2>&1)
C28_STATUS=$?
if [ "$C28_STATUS" -eq 0 ]; then
  pass C28 "$(printf '%s' "$WARNING_BUDGET_OUT" | head -1 | sed 's/^warning-budget: //')"
elif [ "$C28_STATUS" -eq 2 ]; then
  # Untrustworthy measurement or an undispositioned class: an error in EVERY mode.
  fail C28 "warning-budget measurement could not be trusted (exit 2; not suppressed by ENFORCE_C28=0)"
  printf '%s\n' "$WARNING_BUDGET_OUT" | head -6 | while IFS= read -r l; do note "$l"; done
else
  MSG="compiler-warning count above scripts/warning-budget.txt baseline"
  if [ "$ENFORCE_C28" -eq 1 ]; then fail C28 "$MSG"; else soft C28 "$MSG (report-only)"; fi
  printf '%s\n' "$WARNING_BUDGET_OUT" | head -8 | while IFS= read -r l; do note "$l"; done
fi
echo

# ---------------------------------------------------------------------------
# C29: every `set_option linter.* false` carries a reason naming its linter
#
# An undocumented suppression is indistinguishable from giving up. C28 gates the compiler-warning
# COUNT, but a suppression removes the warning before it is ever counted, so a bare
# `set_option linter.X false` reports a clean zero at every gate while hiding whatever it hides.
# C29 closes that by requiring the evidence to live at the site: a `--` comment block directly
# above the suppression, naming the linter it disables and what a deletion trial actually showed.
#
# The evidence for the rule is FormalSystem/.../Bridge/RegionFrame.lean's own history. A
# `set_option linter.unusedVariables false in` was introduced for one declaration; commit
# bcb8e110b later inserted `regionRel_fib_subsingleton` between the option and its target,
# silently retargeting it; e18cd2271 then fixed the original target with a `_`-prefixed binder.
# The suppression sat dead across two further commits with every gate green. A reason comment
# naming the linter and the warning would have made the drift readable in the diff.
#
# NO COMPANION ALLOW-LIST, deliberately, unlike C27's. A reason in a central file goes stale
# silently when the code it covers moves; a reason at the site moves with it and is re-read by
# whoever next touches the declaration.
#
# SCOPE: live `.lean` under FormalSystem/, Tests/ AND scripts/, via the shared Boneyard-pruning
# walk. Tests/ is in scope (unlike C27, where a probe is the point) -- an unreasoned suppression
# does not belong anywhere. specs/ is out of scope: scratch files there are not the live tree.
#
# COMMENT-AWARE, reusing C27's masker rather than a second scanner: the match runs on MASKED
# text, so `set_option linter.X false` quoted inside a docstring (the LEAN_STYLE_GUIDE snippet
# shape) or commented out is not a suppression, and the masker's own fixture self-test runs first
# exactly as it does for C27.
#
# THE UPWARD WALK is the part a naive "non-blank line immediately above" rule gets wrong. Lean
# stacks `set_option ... in` lines, and the tree really does carry
# `set_option maxHeartbeats 4000000 in` directly above a linter suppression
# (Termination/MintBound/UntlSnceFree.lean). The rule therefore walks upward past contiguous
# `set_option ... in` lines before it starts looking for the comment block. A docstring is NOT a
# reason: it documents the declaration, not the suppression, and it is masked away.
#
# NAMING THE LINTER is required, not decorative. A suppression stack drifts onto declarations it
# was never written for, and a reason that does not say which option it is justifying cannot be
# checked against the option that is actually there.
#
# Runs regardless of --no-build: it reads source text and needs no oleans. The anti-silence
# guards -- an empty walk, or zero matched suppressions anywhere -- exit 2, and exit 2 is NOT
# suppressed by ENFORCE_C29=0: the tree has always carried suppressions, so a zero means the
# matcher, the masker or the walk stopped seeing them, never that the invariant holds.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_debug_artifacts import mask, self_test  # noqa: E402

ROOTS = ("FormalSystem", "Tests", "scripts", "BimodalTools", "BimodalLib")
SUPPRESSION = re.compile(r"^\s*set_option\s+(linter\.[A-Za-z0-9_.']+)\s+false\b")
STACKED = re.compile(r"^\s*set_option\s+\S+.*\bin\s*$")


def scan(text):
    """[(line, linter, verdict)] for every live `set_option linter.X false`.

    verdict is 'ok', 'bare' (no comment block at the site) or 'unnamed' (a comment
    block that never names the linter it is suppressing).
    """
    raw = text.split("\n")
    masked = mask(text).split("\n")

    def is_comment(j):
        # A genuine line comment masks to whitespace; a `--` inside a string does not.
        return raw[j].lstrip().startswith("--") and masked[j].strip() == ""

    out = []
    for idx, mline in enumerate(masked):
        m = SUPPRESSION.match(mline)
        if not m:
            continue
        linter = m.group(1)
        j = idx - 1
        while j >= 0 and STACKED.match(masked[j]):
            j -= 1
        block = []
        while j >= 0 and is_comment(j):
            block.append(raw[j].strip().lstrip("-").strip())
            j -= 1
        body = " ".join(reversed(block)).strip()
        if not body:
            out.append((idx + 1, linter, "bare"))
        elif linter.split(".", 1)[1] not in body:
            out.append((idx + 1, linter, "unnamed"))
        else:
            out.append((idx + 1, linter, "ok"))
    return out


# Each fixture is (source, expected scan()).  Every shape here is one a naive
# "non-blank line immediately above" rule gets wrong in one direction or the other.
_FIXTURES = [
    ("set_option linter.unusedTactic false in\ntheorem t : True := trivial\n",
     [(1, "linter.unusedTactic", "bare")]),
    ("-- `linter.unusedTactic` is load-bearing: see the deletion trial.\n"
     "set_option linter.unusedTactic false in\ntheorem t : True := trivial\n",
     [(2, "linter.unusedTactic", "ok")]),
    # a stacked `set_option ... in` must not hide the reason above it
    ("-- `linter.unusedTactic` is load-bearing: see the deletion trial.\n"
     "set_option maxHeartbeats 400 in\nset_option linter.unusedTactic false in\n"
     "theorem t : True := trivial\n",
     [(3, "linter.unusedTactic", "ok")]),
    # a commented-out suppression is not a suppression
    ("-- set_option linter.unusedTactic false in\ntheorem t : True := trivial\n", []),
    # nor is one quoted inside a docstring or a module doc
    ("/-- Write `set_option linter.unusedTactic false in` above it. -/\ndef x := 1\n", []),
    ("/-!\nset_option linter.unusedTactic false\n-/\ndef x := 1\n", []),
    # a docstring is documentation OF THE DECLARATION, never a reason for the suppression
    ("/-- A docstring, not a reason. -/\nset_option linter.unusedTactic false in\n"
     "theorem t : True := trivial\n",
     [(2, "linter.unusedTactic", "bare")]),
    # a comment block that never names the linter it suppresses
    ("-- see the note above\nset_option linter.unusedTactic false in\n"
     "theorem t : True := trivial\n",
     [(2, "linter.unusedTactic", "unnamed")]),
    # and one that names a DIFFERENT linter
    ("-- `linter.unusedVariables` is unavoidable here.\n"
     "set_option linter.unusedTactic false in\ntheorem t : True := trivial\n",
     [(2, "linter.unusedTactic", "unnamed")]),
    # file-scoped (no `in`) is in scope exactly as declaration-scoped is
    ("-- `linter.unusedSectionVars` cannot be `omit`-ed at these declarations.\n"
     "set_option linter.unusedSectionVars false\n",
     [(2, "linter.unusedSectionVars", "ok")]),
    # a blank line breaks the block: the reason must sit AT the site
    ("-- `linter.unusedTactic` reason.\n\nset_option linter.unusedTactic false in\n"
     "theorem t : True := trivial\n",
     [(3, "linter.unusedTactic", "bare")]),
    # only `false` is a suppression
    ("set_option linter.unusedTactic true in\ntheorem t : True := trivial\n", []),
    # a `--` inside a string is not a comment block
    ('def s := "-- `linter.unusedTactic` reason"\nset_option linter.unusedTactic false in\n'
     "theorem t : True := trivial\n",
     [(2, "linter.unusedTactic", "bare")]),
]


def c29_self_test():
    bad = []
    for k, (src, want) in enumerate(_FIXTURES):
        got = scan(src)
        if got != want:
            bad.append((k, want, got))
    return bad


failed = False

st = self_test()
if st:
    print(f"FAIL  C29  comment-masker fixture self-test: {len(st)} fixture(s) miscounted")
    for k, want, got in st:
        print(f"            fixture {k}: expected {want}, got {got}")
    print("            no verdict from this masker can be trusted until it is repaired")
    sys.exit(1)

bad = c29_self_test()
if bad:
    print(f"FAIL  C29  reason-rule fixture self-test: {len(bad)} fixture(s) misjudged")
    for k, want, got in bad:
        print(f"            fixture {k}: expected {want}, got {got}")
    sys.exit(1)

sites, scanned = [], 0
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        if "linter." not in text:          # exact pre-filter: every match contains it
            continue
        for ln, linter, verdict in scan(text):
            sites.append((path, ln, linter, verdict))

if scanned == 0:
    print("FAIL  C29  the walk produced ZERO .lean files across "
          f"{', '.join(ROOTS)} -- the scan cannot vouch for a tree it never read")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)
if not sites:
    print("FAIL  C29  ZERO `set_option linter.* false` occurrence(s) found in "
          f"{scanned} live .lean file(s) -- silence, not a pass")
    print("            the tree has always carried some; a zero here means the matcher, the")
    print("            masker or the walk stopped seeing them, not that they were all removed")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)

bare = [s for s in sites if s[3] == "bare"]
unnamed = [s for s in sites if s[3] == "unnamed"]

if bare:
    failed = True
    print(f"FAIL  C29  {len(bare)} `set_option linter.* false` occurrence(s) carry no reason")
    for p, ln, linter, _ in bare[:10]:
        print(f"            {p}:{ln}: {linter}")
    print("            put a `--` comment block directly above the suppression (above any")
    print("            stacked `set_option ... in`) naming the linter and what a deletion")
    print("            trial actually showed; model: MintBound/Invariants.lean")
if unnamed:
    failed = True
    print(f"FAIL  C29  {len(unnamed)} reason comment(s) never name the linter being suppressed")
    for p, ln, linter, _ in unnamed[:10]:
        print(f"            {p}:{ln}: comment above does not mention `{linter}`")
    print("            name the linter in the comment: a suppression stack drifts onto other")
    print("            declarations, and an unnamed reason cannot be checked against its option")

if not failed:
    files = len({s[0] for s in sites})
    print(f"PASS  C29  all {len(sites)} `set_option linter.* false` occurrence(s) in {files} file(s)")
    print(f"            carry a reason naming their linter ({scanned} live .lean file(s) scanned,")
    print(f"            {len(_FIXTURES)} reason-rule and {len(st) if st else 21} masker fixture(s) green)")
sys.exit(1 if failed else 0)
PYEOF
C29_STATUS=$?
if [ "$C29_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C29 "suppression scan could not be trusted (exit 2; not suppressed by ENFORCE_C29=0)"
elif [ "$C29_STATUS" -ne 0 ] && [ "$ENFORCE_C29" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C30: zero blanket linter suppressions and zero unscoped heartbeat budgets
#
# C29 makes every suppression carry a reason; it does not stop a reason-carrying suppression
# from covering a whole file. A file-scoped `set_option linter.X false` silences every
# declaration below it, including ones written long after the reason was, and a file- or
# section-scoped `set_option maxHeartbeats N` hides which declaration is actually expensive.
# Both were measured in the tree when Mathlib's standard linter set was adopted: one blanket
# `linter.unusedSectionVars` suppression, fixed by splitting a `variable` block, and seven
# unscoped budgets, of which a per-declaration measurement showed several covered declarations
# that need no raised budget at all.
#
# RULE, on comment-masked text (the C27/C29 masker):
#   (a) `set_option linter.<X> <v>` must end in `in`, except `linter.style.longFile <N>` with
#       N > 0 -- Mathlib's in-source long-file baseline, a length ceiling the linter keeps tight.
#       `linter.style.longFile 0` is a disable and is NOT excepted.
#   (b) `set_option <...maxHeartbeats...> <N>` (including `synthInstance.maxHeartbeats`) must
#       end in `in`.
# The value is not inspected for (a): `set_option linter.X true` at file scope is as much a
# file-wide policy decision as `false`, and the place for policy is lakefile.toml.
#
# ZERO BASELINE, NO ALLOW-LIST: a blanket form has no legitimate use the scoped form cannot
# express. Runs regardless of --no-build (source text only). Anti-silence: an empty walk, or zero
# matched scoped `set_option ... in` (the tree carries dozens), exits 2 in every mode.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_debug_artifacts import mask  # noqa: E402

ROOTS = ("FormalSystem", "Tests", "scripts", "BimodalTools", "BimodalLib")
SETOPT = re.compile(r"^\s*set_option\s+(\S+)\s+(\S+)(.*)$")


def scan(text):
    """(blanket, scoped): blanket is [(line, option, value)], scoped counts `... in` forms."""
    blanket, scoped = [], 0
    for idx, mline in enumerate(mask(text).split("\n")):
        m = SETOPT.match(mline)
        if not m:
            continue
        opt, val, rest = m.group(1), m.group(2), m.group(3).strip()
        if rest == "in" or rest.startswith("in "):
            scoped += 1
            continue
        if opt.startswith("linter."):
            if opt == "linter.style.longFile" and val.isdigit() and int(val) > 0:
                continue
            blanket.append((idx + 1, opt, val))
        elif "maxHeartbeats" in opt.split("."):
            blanket.append((idx + 1, opt, val))
    return blanket, scoped


# Each fixture is (source, expected blanket list).
_FIXTURES = [
    # the blanket form this check exists for
    ("set_option linter.style.show false\ntheorem t : True := trivial\n",
     [(1, "linter.style.show", "false")]),
    # declaration-scoped: allowed
    ("-- linter.style.show: reason\nset_option linter.style.show false in\n"
     "theorem t : True := trivial\n", []),
    # the long-file baseline: allowed
    ("set_option linter.style.longFile 1800\n", []),
    # ... but a zero long-file limit is a disable
    ("set_option linter.style.longFile 0\n", [(1, "linter.style.longFile", "0")]),
    # a commented-out blanket form is not one
    ("-- set_option linter.style.show false\ntheorem t : True := trivial\n", []),
    # nor is one quoted in a docstring
    ("/-- Never write `set_option linter.style.show false` here. -/\ndef x := 1\n", []),
    # unscoped heartbeat budgets, both option names
    ("set_option maxHeartbeats 400000\n", [(1, "maxHeartbeats", "400000")]),
    ("set_option synthInstance.maxHeartbeats 40000\n",
     [(1, "synthInstance.maxHeartbeats", "40000")]),
    # scoped heartbeat budget with its reason after the `in`: allowed
    ("set_option maxHeartbeats 400000 in\n-- reason\ntheorem t : True := trivial\n", []),
    # a trailing comment after `in` is masked away, so still scoped
    ("set_option maxHeartbeats 400000 in -- reason\ntheorem t : True := trivial\n", []),
    # an unrelated option is out of scope
    ("set_option autoImplicit false\n", []),
    # a linter option set to true at file scope is still file-wide policy
    ("set_option linter.unusedVariables true\n", [(1, "linter.unusedVariables", "true")]),
]


def c30_self_test():
    bad = []
    for k, (src, want) in enumerate(_FIXTURES):
        got = scan(src)[0]
        if got != want:
            bad.append((k, want, got))
    return bad


bad = c30_self_test()
if bad:
    print(f"FAIL  C30  fixture self-test: {len(bad)} fixture(s) misjudged")
    for k, want, got in bad:
        print(f"            fixture {k}: expected {want}, got {got}")
    sys.exit(1)

hits, scoped, scanned = [], 0, 0
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        if "set_option" not in text:        # exact pre-filter: every match contains it
            continue
        b, sc = scan(text)
        scoped += sc
        hits += [(path, ln, opt, val) for ln, opt, val in b]

if scanned == 0:
    print("FAIL  C30  the walk produced ZERO .lean files across "
          f"{', '.join(ROOTS)} -- the scan cannot vouch for a tree it never read")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)
if scoped == 0:
    print(f"FAIL  C30  ZERO scoped `set_option ... in` found in {scanned} live .lean file(s)")
    print("            -- silence, not a pass: the tree carries dozens, so the matcher or the")
    print("            masker stopped seeing them (exit 2 in every mode)")
    sys.exit(2)
if hits:
    print(f"FAIL  C30  {len(hits)} blanket linter option(s) or unscoped heartbeat budget(s)")
    for p, ln, opt, val in hits[:15]:
        print(f"            {p}:{ln}: set_option {opt} {val}")
    print("            scope it to the declaration that needs it (`set_option ... in`, with a C29")
    print("            reason for a linter suppression, or a `--` reason after the `in` for a")
    print("            heartbeat budget); project-wide linter policy belongs in lakefile.toml")
    sys.exit(1)
print(f"PASS  C30  zero blanket linter options and zero unscoped heartbeat budgets")
print(f"            ({scanned} live .lean file(s) scanned, {scoped} scoped `set_option ... in`,")
print(f"            {len(_FIXTURES)} fixture(s) green)")
sys.exit(0)
PYEOF
C30_STATUS=$?
if [ "$C30_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C30 "blanket-suppression scan could not be trusted (exit 2; not suppressed by ENFORCE_C30=0)"
elif [ "$C30_STATUS" -ne 0 ] && [ "$ENFORCE_C30" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C31: every bibkey cited in a `## References` block resolves in references.bib
#
# WHY THIS EXISTS: docs/development/REFERENCE_NORMAL_FORM.md writes a published work as
# `* [Author, *Title*][key]`, with `key` resolving in the repository-root references.bib. C15
# reads only the def|thm|lem|cor|app|rmk paper anchors, so nothing read the bibkeys: two of them
# (`stavi1979` and `gabbay1980`, in FormalSystem/Metalogic/Expressiveness.lean) dangled with every
# standing gate green, and were found by hand. The normal-form document carried the resolution
# rule only as a one-off `comm` pipeline a maintainer had to remember to run.
#
# SCOPE: live .lean files under FormalSystem/, BimodalTools/ and Tests/, walked through
# scripts/lib/live_walk.py so `Boneyard/` is excluded by the one shared definition of "live".
# Only the INTERIOR of a `## References` / `### References` block inside a doc comment is read --
# from the heading to the next heading of equal or higher level, or to the end of the comment.
# Two citation shapes are read there: the reference-style second bracket `][key]`, and a bare
# `[key]` of bibkey shape (letters, a four-digit year, an optional suffix) not followed by `(`.
#
# DELIBERATELY OUT OF SCOPE:
#   * inline-prose bibkey mentions outside a References block. The normal form governs the
#     block, not running prose, and a bracketed year-bearing token in prose is as often an
#     interval or an index as a citation.
#   * the `sub:` paper-anchor prefix (and every other paper anchor). Those are C15's subject, and
#     `sub:` is ungated there on purpose; this check reads bibkeys only and never an anchor.
#
# ADVISORY HALF (INFO, never gated, never touches FAILURES): references.bib entries cited by no
# .lean file and no .typ file. TWO citation syntaxes are unioned before the difference is taken,
# because the two consumers cite differently: a .lean docstring writes `[key]`, a Typst document
# writes `@key` (or `cite(<key>)`). Scanning only the Lean syntax reports every Typst-only entry
# as unused -- most of the bibliography -- and an advisory that is mostly wrong is never read.
#
# Anti-silence: an unreadable or empty references.bib, an empty walk, or zero References blocks
# (the tree carries hundreds) exits 2 in every mode. Runs regardless of --no-build.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402

BIB = "references.bib"
ROOTS = ("FormalSystem", "BimodalTools", "BimodalLib", "Tests")
TYPST_ROOT = "typst"

HEAD = re.compile(r"^\s*(#{2,3})\s+References\s*$")
ANYHEAD = re.compile(r"^\s*(#{1,6})\s+\S")
BIBENTRY = re.compile(r"^@[A-Za-z]+\{([^,\s]+),", re.M)
KEY_TOKEN = re.compile(r"^[A-Za-z][A-Za-z0-9_:.-]*$")
KEY_REF = re.compile(r"\]\[([^\]]+)\]")                                  # [Author, *Title*][key]
KEY_BARE = re.compile(r"(?<!\])\[([A-Za-z]+[0-9]{4}[A-Za-z]*)\](?![\[(])")  # [key]


def block_keys(text):
    """[(line, key)] for every bibkey cited inside a References block of a doc comment."""
    out = []
    depth = 0          # block-comment nesting depth at the START of the current line
    level = 0          # heading level of the open References block, 0 when none is open
    for idx, line in enumerate(text.split("\n"), 1):
        inside = depth > 0 or "/-" in line
        body = line
        if level:
            close = line.find("-/")
            if ANYHEAD.match(line) and len(ANYHEAD.match(line).group(1)) <= level \
                    and not HEAD.match(line):
                level = 0
            elif close >= 0:
                body = line[:close]
        if level:
            for m in KEY_REF.finditer(body):
                if KEY_TOKEN.match(m.group(1)):
                    out.append((idx, m.group(1)))
            for m in KEY_BARE.finditer(body):
                out.append((idx, m.group(1)))
        m = HEAD.match(line)
        if m and inside:
            level = len(m.group(1))
        depth += line.count("/-") - line.count("-/")
        if depth <= 0:
            depth = 0
            level = 0   # the comment closed: the block closes with it
    return out


# Each fixture is (source, expected [(line, key)]).
_FIXTURES = [
    # the normal form, resolving or not is the caller's business: the key is READ
    ("/-!\n## References\n\n* [A. Author, *Title*][author1999], §4\n-/\n", [(4, "author1999")]),
    # a bare year-bearing key in the block is read too
    ("/-!\n## References\n* see [author1999]\n-/\n", [(3, "author1999")]),
    # the `###` level is a References block as well
    ("/--\n### References\n* [B, *T*][other2001]\n-/\ndef x := 1\n", [(3, "other2001")]),
    # a key in running prose OUTSIDE the block is deliberately not read
    ("/-!\nAs [author1999] shows.\n\n## References\n* `Foo/Bar.lean` — sibling\n-/\n", []),
    # the block ends at the next heading of equal or higher level
    ("/-!\n## References\n* [A, *T*][author1999]\n## Notes\nsee [later2005]\n-/\n",
     [(3, "author1999")]),
    # ... but a deeper heading stays inside it
    ("/-!\n## References\n### Primary\n* [A, *T*][author1999]\n-/\n", [(4, "author1999")]),
    # the block ends with the doc comment: code below it is never read
    ("/-!\n## References\n* [A, *T*][author1999]\n-/\nexample : xs[later2005] = 0 := rfl\n",
     [(3, "author1999")]),
    # a `## References` line outside any comment opens nothing
    ("-- ## References\n## References\ntheorem t : a[year2000] = 1 := rfl\n", []),
    # paper anchors, the ungated `sub:` prefix included, are not bibkeys
    ("/-!\n## References\n* JPL paper `sub:Logic` and `def:frame`\n-/\n", []),
    # a markdown link and a math-shaped second bracket are not bibkeys
    ("/-!\n## References\n* [site](https://x.org/a2020) and φ[a][1/v₂]\n-/\n", []),
]


def c31_self_test():
    wrong = []
    for k, (src, want) in enumerate(_FIXTURES):
        got = block_keys(src)
        if got != want:
            wrong.append((k, want, got))
    return wrong


wrong = c31_self_test()
if wrong:
    print(f"FAIL  C31  fixture self-test: {len(wrong)} fixture(s) misjudged")
    for k, want, got in wrong:
        print(f"            fixture {k}: expected {want}, got {got}")
    sys.exit(1)

try:
    bib_keys = set(BIBENTRY.findall(open(BIB, encoding="utf-8", errors="replace").read()))
except OSError:
    bib_keys = set()
if not bib_keys:
    print(f"FAIL  C31  {BIB} is missing, unreadable or carries no `@type{{key,` entry")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)

cited, lean_text, scanned, blocks = [], [], 0, 0
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        lean_text.append(text)
        if "References" not in text:        # exact pre-filter: every block heading contains it
            continue
        blocks += sum(1 for l in text.split("\n") if HEAD.match(l))
        cited += [(path, ln, key) for ln, key in block_keys(text)]

if scanned == 0 or blocks == 0:
    print(f"FAIL  C31  the walk found {scanned} live .lean file(s) and {blocks} References "
          f"block(s) across {', '.join(ROOTS)}")
    print("            -- silence, not a pass: the tree carries hundreds of blocks, so the walk or")
    print("            the heading matcher stopped seeing them (exit 2 in every mode)")
    sys.exit(2)

dangling = [(p, ln, k) for p, ln, k in cited if k not in bib_keys]
status = 0
if dangling:
    print(f"FAIL  C31  {len(dangling)} of {len(cited)} References-block bibkey citation(s) "
          f"resolve to no entry in {BIB}")
    for p, ln, k in dangling[:15]:
        print(f"            {p}:{ln} -> [{k}]")
    if len(dangling) > 15:
        print(f"            ... and {len(dangling) - 15} more")
    print("            fix the key, or re-point the citation at an entry that is already verified;")
    print("            never invent a references.bib entry to make a key resolve")
    status = 1
else:
    print(f"PASS  C31  all {len(cited)} References-block bibkey citation(s) "
          f"({len({k for _, _, k in cited})} distinct key(s)) resolve in {BIB}")
    print(f"            ({blocks} References block(s) in {scanned} live .lean file(s), "
          f"{len(bib_keys)} bib entries, {len(_FIXTURES)} fixture(s) green)")

# Advisory half: both consumers' syntaxes, unioned, then subtracted from the bibliography.
lean_all = "\n".join(lean_text)
used_lean = {k for k in bib_keys if "[" + k + "]" in lean_all}
typ_all = "\n".join(open(p, encoding="utf-8", errors="replace").read()
                    for p in live_files(TYPST_ROOT, ".typ"))
typ_tokens = set(re.findall(r"@([A-Za-z][A-Za-z0-9_-]*)", typ_all)) \
    | set(re.findall(r"<([A-Za-z][A-Za-z0-9_-]*)>", typ_all))
used_typ = bib_keys & typ_tokens
unused = sorted(bib_keys - used_lean - used_typ)
print(f"INFO  C31  {len(unused)} of {len(bib_keys)} {BIB} entr(y/ies) are cited by no .lean "
      f"`[key]` and no .typ `@key` (advisory, never gated)")
print(f"            ({len(used_lean)} cited from .lean, {len(used_typ)} from .typ, "
      f"{len(used_lean & used_typ)} from both; a Lean-only scan would report "
      f"{len(bib_keys - used_lean)})")
for i in range(0, len(unused), 6):
    print("            " + " ".join(unused[i:i + 6]))
sys.exit(status)
PYEOF
C31_STATUS=$?
if [ "$C31_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C31 "bibkey scan could not be trusted (exit 2; not suppressed by ENFORCE_C31=0)"
elif [ "$C31_STATUS" -ne 0 ] && [ "$ENFORCE_C31" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C32: every relative markdown link inside a .lean comment resolves on disk
#
# WHY THIS EXISTS: C13 resolves the relative markdown links of docs/ and README.md, and
# scripts/readme-lint.sh reads README.md files only, so a `[text](path)` link written inside a
# .lean docstring was read by nothing. 37 of them were broken when the docstrings were last
# swept -- 16 of those stale `Logos/Core/...` paths from before the tree was renamed -- and every
# target was resolvable, i.e. each was a rename nobody propagated, exactly the defect a gate
# exists to catch.
#
# SCOPE: live .lean files under FormalSystem/, BimodalTools/ and Tests/, walked through
# scripts/lib/live_walk.py so `Boneyard/` is excluded by the one shared definition of "live".
# Only COMMENT text is read (`/-- -/`, `/-! -/`, plain `/- -/` and `--` line comments -- a link in
# a line comment is still documentation), via `comments_only` in
# scripts/lib/lean_debug_artifacts.py, the same scan C27/C29/C30 mask with; a bracket-paren pair
# in code or in a string literal is not a link. The target is resolved relative to the CITING
# FILE'S OWN DIRECTORY, which is what a markdown renderer does and is the depth a hand-written
# `../../` gets wrong.
#
# THE PATH-SHAPED FILTER IS LOAD-BEARING, NOT POLISH. Measured when this check was written: the
# bare link regex `\[..\]\(..\)` matches 82 times in live .lean comments, and 71 of those are
# inline mathematics -- `[z_0, z_1](x, y)`, `s^[m-n] b`, `f[a](root)` -- almost all in the Kamp
# expressiveness subtree. Without a filter this check's very first run is a wall of false
# positives and it is never trusted again. So a match is treated as a link only when its target
# (a) is a conservative path token -- ASCII word characters, `.`, `/`, `-`, with an optional
# `#fragment`; no whitespace, no comma, no subscript -- AND (b) contains a `/` or ends in a
# recognised file extension. `http://`, `https://`, `mailto:` and `#` targets are skipped and a
# `#fragment` is stripped, as C13 does. Filtered, the tree carries 8 relative links, all
# resolving. The raw, external and path-shaped counts are all printed, so a filter that has
# drifted too tight (hiding real links) or too loose is visible in the PASS line itself.
#
# As in C13, a target that exists only because it is gitignored is reported BROKEN: it resolves
# in a working copy and fails in a fresh clone or on CI.
#
# OUT OF SCOPE: the `sub:` paper-anchor prefix and every other paper anchor (C15's subject; this
# check reads link targets, never anchors), and backticked repository-relative paths, which are
# the normal form's module cross-reference and are not markdown links.
#
# No anti-silence guard on a ZERO link count: the normal form prefers the backticked path over a
# markdown link, so zero is a legitimate end state. The fixtures carry the matcher's soundness
# instead. An empty walk still exits 2 in every mode. Runs regardless of --no-build.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, subprocess, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_debug_artifacts import comments_only  # noqa: E402

ROOTS = ("FormalSystem", "BimodalTools", "BimodalLib", "Tests")
LINK = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
EXTERNAL = ("http://", "https://", "mailto:", "#")
PATH_TOKEN = re.compile(r"^[A-Za-z0-9_./-]+(?:#[A-Za-z0-9_.:-]*)?$")
EXTS = (".lean", ".md", ".typ", ".bib", ".tex", ".txt", ".toml", ".json", ".py", ".sh",
        ".yml", ".yaml", ".pdf")


def path_shaped(target):
    if not PATH_TOKEN.match(target):
        return False
    path = target.split("#")[0]
    return "/" in path or path.endswith(EXTS)


def links(text):
    """(raw, external, [(line, target)]): the third is the path-shaped relative links."""
    raw = ext = 0
    out = []
    for idx, line in enumerate(comments_only(text).split("\n"), 1):
        for target in LINK.findall(line):
            raw += 1
            if target.startswith(EXTERNAL):
                ext += 1
            elif path_shaped(target):
                out.append((idx, target))
    return raw, ext, out


def resolves(citer, target):
    """(exists, normalised full path), relative to the citing file's own directory."""
    path = target.split("#")[0]
    full = path if path.startswith("/") else os.path.join(os.path.dirname(citer) or ".", path)
    return os.path.exists(full), os.path.normpath(full)


# Each fixture is (source, expected path-shaped links).
_FIXTURES = [
    # a sibling and a parent-relative link in a module docstring
    ("/-!\nSee [Search](Search.lean) and [Meta](../../Tactic/Meta.lean).\n-/\n",
     [(2, "Search.lean"), (2, "../../Tactic/Meta.lean")]),
    # the stale pre-rename shape this check exists for is READ (resolving it is the caller's job)
    ("/-- See [Formula](Logos/Core/Syntax/Formula.lean#L10). -/\ndef x := 1\n",
     [(1, "Logos/Core/Syntax/Formula.lean#L10")]),
    # a `--` line comment is documentation too
    ("-- see [the guide](../docs/guide.md)\ndef x := 1\n", [(1, "../docs/guide.md")]),
    # inline mathematics is not a link: comma, whitespace, subscript, or no path shape at all
    ("/-- `φ[z_0, z_1](x, y)` and `s^[m-n] b` via [f](succ a), `[z₀,z₁](x)`, `g[a](root)`. -/\n"
     "def y := 1\n", []),
    # external targets and pure fragments are skipped, as C13 skips them
    ("/-- [site](https://example.org/a.lean) [mail](mailto:a@b.c) [here](#usage) -/\ndef z := 1\n",
     []),
    # a bracket-paren pair in CODE is not a link
    ("def f (xs : Array Nat) := xs[0](Foo/Bar.lean)\n", []),
    # nor is one inside a string literal
    ('def s := "[doc](Foo/Bar.lean)"\n', []),
]


def c32_self_test():
    wrong = []
    for k, (src, want) in enumerate(_FIXTURES):
        got = links(src)[2]
        if got != want:
            wrong.append((k, want, got))
    # Resolution is relative to the CITING FILE, not the repository root: the same target must
    # resolve from one directory and fail from another.
    here = os.path.join("scripts", "lib", "probe.lean")
    for citer, target, want in ((here, "../check-module-invariants.sh", True),
                                (here, "live_walk.py#L1", True),
                                ("probe.lean", "../check-module-invariants.sh", False),
                                (here, "Logos/Core/Syntax/Formula.lean", False)):
        got = resolves(citer, target)[0]
        if got != want:
            wrong.append(("resolve %s from %s" % (target, citer), want, got))
    return wrong


wrong = c32_self_test()
if wrong:
    print(f"FAIL  C32  fixture self-test: {len(wrong)} fixture(s) misjudged")
    for k, want, got in wrong:
        print(f"            fixture {k}: expected {want}, got {got}")
    sys.exit(1)

raw = ext = scanned = 0
broken, present = [], []
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        if "](" not in text:                # exact pre-filter: every link contains it
            continue
        r, e, found = links(text)
        raw += r
        ext += e
        for ln, target in found:
            ok, full = resolves(path, target)
            if ok:
                present.append((path, ln, target, full))
            else:
                broken.append((path, ln, target))

if scanned == 0:
    print("FAIL  C32  the walk produced ZERO .lean files across "
          f"{', '.join(ROOTS)} -- the scan cannot vouch for a tree it never read")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)

# Judge a present target by what git tracks, not by what happens to be on disk (C13's guard).
if present:
    try:
        r = subprocess.run(["git", "check-ignore", "--stdin"], text=True, capture_output=True,
                           input="\n".join(sorted({p[3] for p in present})) + "\n")
        ignored = set(r.stdout.splitlines()) if r.returncode in (0, 1) else set()
    except OSError:
        ignored = set()
    for path, ln, target, full in present:
        if full in ignored:
            broken.append((path, ln, target + "  (exists locally but is gitignored)"))

total = len(present) + len([b for b in broken if "gitignored" not in b[2]])
counts = (f"{raw} link-shaped match(es) in {scanned} live .lean file(s): {total} path-shaped "
          f"relative, {ext} external, {raw - ext - total} not path-shaped (inline mathematics)")
if broken:
    print(f"FAIL  C32  {len(broken)} of {total} relative markdown link(s) in .lean comments "
          "do not resolve")
    for path, ln, target in sorted(broken)[:20]:
        print(f"            {path}:{ln}: -> {target}")
    if len(broken) > 20:
        print(f"            ... and {len(broken) - 20} more")
    print("            resolved relative to the citing file's own directory; prefer the normal")
    print("            form's backticked repository-relative path, which has no depth to get wrong")
    print(f"            ({counts})")
    sys.exit(1)
print(f"PASS  C32  all {total} relative markdown link(s) in .lean comments resolve, relative to "
      "the citing file")
print(f"            ({counts};")
print(f"            {len(_FIXTURES) + 4} fixture(s) green)")
sys.exit(0)
PYEOF
C32_STATUS=$?
if [ "$C32_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C32 "docstring-link scan could not be trusted (exit 2; not suppressed by ENFORCE_C32=0)"
elif [ "$C32_STATUS" -ne 0 ] && [ "$ENFORCE_C32" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C33: the generated library root FormalSystem.lean is byte-current
#
# WHY THIS EXISTS: the library root is no longer hand-maintained. It is the output of
# `lake exe mk_all --lib FormalSystem` -- one `import` line for every .lean file under
# FormalSystem/, sorted, and nothing else -- and everything that makes the C6 manifest empty
# rests on it: a module is reachable from `lake build` BECAUSE the root imports it. A module
# added without regenerating the root is compiled by nothing, and would surface only as a C6
# failure naming the symptom (an unmanifested unreachable module) rather than the cause. A
# module deleted or moved without regenerating it breaks the build outright. This check names
# the cause, in both directions, before either happens.
#
# WHY A SCANNER AND NOT `lake exe mk_all --lib FormalSystem --check`: the same reasoning that
# made C28 a trace scan. A check that shells out to `lake` costs the full-mode delta documented
# in docs/development/CI_CD_PROCESS.md's "Check Module Invariants Step" section every time it
# fires, and a local `--no-build` run would skip it entirely. So the generator is re-implemented
# here in a dozen lines of python3 and runs in every mode, build-free. The authoritative
# cross-check remains `lake exe mk_all --lib FormalSystem --check`, which CI runs as its own
# step after the Lake cache is warm; the two must agree, and a disagreement means this scanner
# has drifted from Mathlib's generator, not that the tree is wrong.
#
# WHAT IS MIRRORED, from Mathlib's scripts/mk_all.lean and Mathlib/Util/GetAllModules.lean at the
# pinned tag: a FILESYSTEM walk of FormalSystem/ (not `git ls-files`, so an untracked stray
# .lean file fails locally exactly as it would fail `mk_all --check`); every file with extension
# `lean`; the module name is the path with separators turned into dots; names sorted by plain
# string `<` (code-point order, which python's `sorted` on `str` reproduces -- so
# `FormalSystem.Automation` sorts before `FormalSystem.Automation.Normalization`, and sorting
# the DOTTED name, not the path, is what makes that so); each rendered `import <name>`, joined
# with newlines, plus one trailing newline. No copyright header, no docstring, no `module`
# keyword: the root is not a module-system file, and mk_all infers that from the file itself.
#
# `--lib FormalSystem` is not a preference. A bare `lake exe mk_all` errors on this package:
# `BimodalTest` and `BimodalToolsTest` declare `srcDir = "Tests"` while the generator resolves a
# library name as a directory relative to the working directory, and a generated
# `BimodalTools.lean` would import the `*Main` modules, whose `main` declarations cannot
# share one environment. Those three aggregators stay hand-maintained under C8.
#
# DO NOT "fix" a failure by editing FormalSystem.lean by hand, and do not add a header or a
# docstring to it: the comparison is byte-for-byte, here and in mk_all. Runs regardless of
# --no-build.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, sys

LIB = "FormalSystem"
ROOT_FILE = LIB + ".lean"


def render(module_names):
    """The exact text mk_all writes for a non-Mathlib, non-module-system library."""
    return "\n".join("import " + m for m in sorted(module_names)) + "\n"


def module_names(lib_dir):
    out = []
    for dirpath, _dirs, files in os.walk(lib_dir):
        for fn in files:
            if os.path.splitext(fn)[1] == ".lean":
                rel = os.path.join(dirpath, fn)[: -len(".lean")]
                out.append(rel.replace(os.sep, "."))
    return out


# Fixtures: the two properties of the ordering that a path-based sort gets wrong or that a
# future "tidy-up" of `render` could silently change.
_fx = render(["A.B.C", "A.BC", "A.B", "A"])
if _fx != "import A\nimport A.B\nimport A.B.C\nimport A.BC\n":
    print("FAIL  C33  self-test: render() no longer sorts dotted names in code-point order")
    sys.exit(2)
if render(["Z"]) != "import Z\n":
    print("FAIL  C33  self-test: render() no longer ends in exactly one newline")
    sys.exit(2)

if not os.path.isdir(LIB):
    print(f"FAIL  C33  {LIB}/ is not a directory; is this the repository root?")
    sys.exit(2)
names = module_names(LIB)
if not names:
    print(f"FAIL  C33  the walk of {LIB}/ found no .lean file (anti-silence guard)")
    sys.exit(2)
try:
    with open(ROOT_FILE, encoding="utf-8", newline="") as fh:
        actual = fh.read()
except OSError as exc:
    print(f"FAIL  C33  cannot read {ROOT_FILE}: {exc}")
    sys.exit(2)

expected = render(names)
if actual == expected:
    print(f"PASS  C33  {ROOT_FILE} is byte-for-byte the generated root: "
          f"{len(names)} import line(s), one per .lean file under {LIB}/")
    sys.exit(0)

on_disk = set(names)
in_root = {ln[len("import "):].strip() for ln in actual.splitlines() if ln.startswith("import ")}
missing = sorted(on_disk - in_root)
stale = sorted(in_root - on_disk)
print(f"FAIL  C33  {ROOT_FILE} is not the generated root "
      f"({len(missing)} module(s) not imported, {len(stale)} import(s) naming no file)")
for m in missing[:10]:
    print(f"            not imported: {m}")
if len(missing) > 10:
    print(f"            ... and {len(missing) - 10} more")
for m in stale[:10]:
    print(f"            names no file: {m}")
if len(stale) > 10:
    print(f"            ... and {len(stale) - 10} more")
if not missing and not stale:
    print("            the import SET is right but the bytes differ: a header, a docstring, a "
          "blank line, the ordering, or the trailing newline")
print("            fix: lake exe mk_all --lib FormalSystem   (never edit the file by hand)")
sys.exit(1)
PYEOF
C33_STATUS=$?
if [ "$C33_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C33 "generated-root scan could not be trusted (exit 2; not suppressed by ENFORCE_C33=0)"
elif [ "$C33_STATUS" -ne 0 ] && [ "$ENFORCE_C33" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C34: hypothesis honesty -- no constraint-independence claim over a bundling class
#
# `FrameOver.IsRegular` bundles all four of `def:frame`'s constraints (*Compositionality*,
# *Seriality*, *Limit*, *Saturation*), so an `[F.IsRegular]` binder silently supplies every one
# of them. For an ordinary soundness, validity or transfer theorem that is the CORRECT ambient
# hypothesis and nothing is wrong. The defect is narrower and it is a conjunction: a declaration
# whose statement, name or docstring ASSERTS that the result holds WITHOUT some constraint, while
# its binder supplies that constraint anyway. Such a claim is vacuous as a minimality claim, and
# the vacuity is invisible at every call site. This check is not an unbundling campaign; it never
# objects to the class alone.
#
# THE MARKER is a `Constraints consumed: ...` line in the declaration's own `/--` block, over the
# closed vocabulary above (or `None`). It is a CONSUMPTION ENUMERATION, not an independence
# assertion: the listed constraints are the whole of what the elaborated proof term reaches, so
# every UNLISTED constraint is thereby claimed unconsumed. That shape subsumes the independence
# claim and also fits the sites that legitimately DO consume *Saturation*, so the audit record
# covers the whole population instead of only its defects. `docs/development/REFERENCE_NORMAL_FORM.md`
# defines the form; this is its gate.
#
# TABLE-DRIVEN over `(class, field-vocabulary)` pairs. `IsRegular` is the only class of this kind
# in the tree today; a second one costs a table row, not a redesign.
#
# THE CENSUS below is ungated and prints at every run: it is the re-runnable classification
# record the audit rests on, so that the population is never a figure quoted from a document that
# has since drifted. Anti-silence: an empty walk, zero declaration spans recovered, or zero
# bracketed binder sites found is a BROKEN MATCHER, not a clean tree -- exit 2, and exit 2 is NOT
# suppressed by ENFORCE_C34=0.
# ---------------------------------------------------------------------------
python3 - <<'PYEOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_citations import decl_spans  # noqa: E402
from lean_debug_artifacts import mask, comments_only  # noqa: E402

ROOTS = ("FormalSystem", "Tests")
ENFORCE_A = os.environ.get("ENFORCE_C34A", "1") == "1"
ENFORCE_B = os.environ.get("ENFORCE_C34B", "1") == "1"

# (class, field-vocabulary): the closed, case-sensitive marker vocabulary each bundling class
# stands for. One row today; a second bundling class is a second row.
BUNDLERS = {
    "IsRegular": ("Compositionality", "Seriality", "Limit", "Saturation"),
}
VOCAB = {v for vocab in BUNDLERS.values() for v in vocab}

# The same table read the other way round: which FIELD of each bundling class stands for which
# constraint name. The field re-export discharge below needs the mapping field -> constraint, and
# it takes it from here BY NAME rather than by positional index into the vocabulary tuple above,
# so that reordering that tuple cannot silently remap a field to the wrong constraint.
BUNDLER_FIELDS = {
    "IsRegular": {
        "comp": "Compositionality",
        "serial": "Seriality",
        "limit": "Limit",
        "saturation": "Saturation",
    },
}
# Anti-silence over the two tables: a class whose field table does not spell its vocabulary
# exactly -- a field added to the class, a constraint renamed, a row forgotten -- would make the
# re-export discharge quietly unable to recognize that field. That is a broken matcher, not a
# clean tree, so it is exit 2 in every mode.
for _cls, _vocab in BUNDLERS.items():
    if sorted(BUNDLER_FIELDS.get(_cls, {}).values()) != sorted(_vocab):
        print(f"FAIL  C34  the field-to-constraint table for `{_cls}` spells "
              f"{sorted(BUNDLER_FIELDS.get(_cls, {}).values())}, not its vocabulary "
              f"{sorted(_vocab)}")
        print("            (exit 2: an untrustworthy scan is an error in every mode)")
        sys.exit(2)

MARKER = re.compile(r"Constraints consumed:\s*([^\n]*)")
# A declaration's span runs to the line before the NEXT declaration's span, so a `variable`
# block, a section marker or a module docstring sitting between two declarations falls inside
# the earlier one's span. Scanning through it would attribute a `variable [F.IsRegular]` binder
# to whatever theorem happened to precede it -- exactly the must-not-match case the fixtures
# pin. The scan therefore truncates at the first top-level command after the keyword line.
#
# `example` and `omit` are in this list for the same reason and are worth naming: `example` is
# an anonymous declaration, so it is in neither `lean_citations.DECL` nor any span of its own,
# and an `example (F : FrameOver D) [F.IsRegular] : ...` sitting under a theorem would put that
# binder -- and every identifier of the example's proof -- inside the theorem's scanned body.
# `omit [F.IsRegular] in` is the same shape one keyword further out: a top-level modifier line
# that belongs to the declaration BELOW it, never to the one above.
TOPLEVEL = re.compile(
    r"^\s*(?:variable|universe|namespace|end|section|open|attribute|set_option|deriving"
    r"|example|omit)\b|^\s*/-!")
IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_.'!?]*")

# C34b's TRIGGER heuristic, read over the declaration's own doc block. It fires when a sentence
# names one of the constraints and either negates something or talks about consumption. It is a
# trigger, never a verdict: its only remedy is a marker line.
TRIG_VOCAB = re.compile(
    r"\b(Compositionality|Compositional|Seriality|Serial|Limit|Saturation|Saturated)\b")
TRIG_NEG = re.compile(
    r"\b(not|never|no|without|free of|independent|independently|neither|nor|avoids?|"
    r"drops? out|unused|needless)\b", re.I)
TRIG_CONS = re.compile(
    r"\b(consumed|consumes|consuming|consumption|spent|spends|eliminat\w*|reach\w*)\b", re.I)


def binder_re(cls):
    """A BRACKETED binder mentioning `cls`. Bracketed-only is deliberate: a declaration whose
    CONCLUSION is `F.IsRegular` (an instance, a construction) assumes nothing and is out of
    scope."""
    return re.compile(r"\[[^\]\n]*\b" + re.escape(cls) + r"\b[^\]\n]*\]")


BINDER_RES = {cls: binder_re(cls) for cls in BUNDLERS}
MENTION_RES = {cls: re.compile(r"\b" + re.escape(cls) + r"\b") for cls in BUNDLERS}
# The binder's SUBJECT (and the instance name, when the binder is named): `[h : F.IsRegular]`
# yields `h` and `F`, `[F.IsRegular]` yields `F` alone. Both are legitimate heads of a field
# projection, and nothing else is.
SUBJECT_RES = {cls: re.compile(r"\[\s*(?:(\w+)\s*:\s*)?(\w+)\." + re.escape(cls) + r"\s*\]")
               for cls in BUNDLERS}
PROJECTION = re.compile(r"(\w+)((?:\.\w+)*)\.(\w+)")


def reexport_field(body, binders):
    """The single constraint `body` RE-EXPORTS under its own name, or None.

    A FIELD RE-EXPORT is a declaration whose whole proof term is one field projection off its own
    bound instance, or off the subject the binder names: `h.saturation`, `F.toFibre.saturation`.
    Re-exporting a field is not a claim about consumption -- the declaration IS that field, under
    the name it had before the class existed -- so marking it at exactly that one field's
    constraint is honest even though its binder supplies the other three. `reexports` below is
    the discharge; this is only the recognizer.

    Narrow by construction, and fail-closed at every step: exactly one bundling class in the
    binders, a recoverable binder subject, exactly one `:=` in the whole span, a tail matching the
    projection shape IN FULL (so a body that applies a further lemma to the projection is not a
    re-export), and no other field of the class anywhere in the projection chain."""
    if len(binders) != 1:
        return None
    cls = next(iter(binders))
    m = SUBJECT_RES[cls].search(body)
    if m is None:
        return None
    heads = {h for h in (m.group(1), m.group(2)) if h}
    parts = body.split(":=")
    if len(parts) != 2:
        return None
    tail = " ".join(parts[1].split())
    fields = BUNDLER_FIELDS[cls]
    tm = PROJECTION.fullmatch(tail)
    if tm is None or tm.group(1) not in heads or tm.group(3) not in fields:
        return None
    if any(c in fields for c in tm.group(2).split(".") if c):
        return None
    return fields[tm.group(3)]


def classify(text):
    """[(name, binders, mentions, marker, idents, doc)] for every declaration of `text`.

    `binders` and `mentions` are the sets of bundling classes the declaration's CODE (comments
    masked, keyword line to end of span) carries as a bracketed binder, and mentions at all --
    the latter catching an in-proof `haveI : F.IsRegular`. `marker` is None when the declaration
    carries no `Constraints consumed:` line, the string "MALFORMED" when its list leaves the
    closed vocabulary, and otherwise the frozenset of constraints it enumerates (empty for
    `None`). `idents` is every identifier the code names, bare last components included.
    `reexport` is the single constraint the declaration re-exports as a bare field projection off
    its own binder (see `reexport_field`), or None."""
    lines = text.split("\n")
    code_lines = mask(text).split("\n")
    doc_lines = comments_only(text).split("\n")
    out = []
    for d in decl_spans(lines):
        body = []
        for k in range(d.line - 1, min(d.end, len(code_lines))):
            if k > d.line - 1 and TOPLEVEL.match(code_lines[k]):
                break
            body.append(code_lines[k])
        body = "\n".join(body)
        binders = {c for c, r in BINDER_RES.items() if r.search(body)}
        mentions = {c for c, r in MENTION_RES.items() if r.search(body)}
        idents = set()
        for tok in IDENT.findall(body):
            idents.add(tok)
            idents.add(tok.split(".")[-1])
        doc = "\n".join(doc_lines[d.start - 1:d.line - 1])
        m = MARKER.search(doc)
        if m is None:
            marker = None
        else:
            raw = m.group(1).strip()
            if raw.endswith("-/"):
                raw = raw[:-2].strip()
            raw = raw.rstrip(".").strip()
            if raw == "None":
                marker = frozenset()
            else:
                toks = [t.strip() for t in raw.split(",") if t.strip()]
                marker = ("MALFORMED" if not toks or any(t not in VOCAB for t in toks)
                          else frozenset(toks))
        out.append((d.name, frozenset(binders), frozenset(mentions), marker, frozenset(idents),
                    doc, reexport_field(body, binders)))
    return out


def delegates(row, index):
    """C34a's discharge: `row`'s code names a declaration carrying the IDENTICAL marker list and
    mentioning no bundling class at all.

    This is the fix pattern of record -- the independence claim is proved at a binder-free twin
    and the binder-carrying declaration is a one-line corollary of it -- and it is what keeps
    C34a from failing on exactly the arrangement that makes such a claim honest. A bare
    independence claim over a binder, delegating to nothing, still fails."""
    _name, _binders, _mentions, marker, idents, _doc, _reexport = row
    for ident in idents:
        for cand_marker, cand_mentions in index.get(ident, ()):
            if cand_marker == marker and not cand_mentions:
                return True
    return False


def build_index(rows):
    """name -> [(marker, mentions)] over every marked declaration in the walk."""
    index = {}
    for name, _b, mentions, marker, _i, _d, _r in rows:
        if marker is None or marker == "MALFORMED":
            continue
        index.setdefault(name, []).append((marker, mentions))
        index.setdefault(name.split(".")[-1], []).append((marker, mentions))
    return index


def reexports(row):
    """C34a's SECOND discharge: the declaration is a bare field re-export (`reexport_field`) and
    its marker names EXACTLY that one field's constraint.

    Route (a) -- restate at explicit hypotheses and demote the original to a corollary -- cannot
    reach a field re-export even in principle: `delegates` requires a twin mentioning no bundling
    class anywhere, and any restatement of "the class supplies this field" must name the class.
    The marker identity is what keeps this narrow: a re-export marked at a DIFFERENT field, or at
    more than the one field it projects, is not discharged."""
    marker, reexport = row[3], row[6]
    if reexport is None or marker is None or marker == "MALFORMED":
        return False
    return marker == frozenset({reexport})


def omitted(row):
    """The constraints `row`'s marker claims unconsumed while its own binder supplies them."""
    _name, binders, _mentions, marker, _idents, _doc, _reexport = row
    if marker is None or marker == "MALFORMED" or not binders:
        return set()
    out = set()
    for cls in binders:
        out |= set(BUNDLERS[cls]) - marker
    return out


def discharge(row, index):
    """Which of C34a's two discharges applies to `row`: "delegation", "re-export", or None when
    neither does. The order is fixed so the PASS line's attribution is deterministic."""
    if delegates(row, index):
        return "delegation"
    if reexports(row):
        return "re-export"
    return None


def c34a_violation(row, index):
    """A marker that OMITS a constraint its own binder supplies, discharged by NEITHER of C34a's
    two escapes: delegation to a binder-free twin carrying the identical list (`delegates`), or a
    bare field re-export marked at exactly that field's constraint (`reexports`)."""
    o = omitted(row)
    if not o:
        return None
    if discharge(row, index) is not None:
        return None
    return sorted(o)


def c34b_trigger(row):
    """An UNMARKED bracketed-binder declaration whose doc block reads as an independence claim."""
    _name, binders, _mentions, marker, _idents, doc, _reexport = row
    if marker is not None or not binders:
        return None
    for line in doc.split("\n"):
        if TRIG_VOCAB.search(line) and (TRIG_NEG.search(line) or TRIG_CONS.search(line)):
            return line.strip()
    return None


# Each fixture is a whole source file plus the expected (c34a violation names, c34b hit names).
_FIXTURES = [
    # classify() basics ------------------------------------------------------
    # the bracketed binder this check counts; a CONCLUDING class is out of scope; a `variable`
    # block binder belongs to no declaration; a binder QUOTED in a docstring is not a binder.
    ("theorem foo [F.IsRegular] : True := trivial\n"
     "instance bar : F.IsRegular := inst\n"
     "theorem baz : True := trivial\n\nvariable [F.IsRegular]\n\n"
     "theorem qux : True := trivial\n"
     "/-- Never write `[F.IsRegular]` here. -/\ntheorem quux : True := trivial\n",
     [], []),
    # C34a must-fail: marked, binder-carrying, omitting Saturation, delegating to nothing
    ("/-- Constraints consumed: Limit -/\ntheorem bare [F.IsRegular] : True := trivial\n",
     ["bare"], []),
    # C34a must-pass: the corollary pattern -- a binder-free twin with the identical list
    ("/-- Constraints consumed: Limit -/\ntheorem twin (hlim : L) : True := trivial\n"
     "/-- Constraints consumed: Limit -/\ntheorem cor [F.IsRegular] : True := twin F.limit\n",
     [], []),
    # C34a must-fail: the named twin carries a DIFFERENT list, so it proves a different claim
    ("/-- Constraints consumed: Seriality -/\ntheorem other (hser : S) : True := trivial\n"
     "/-- Constraints consumed: Limit -/\ntheorem cor [F.IsRegular] : True := other F.serial\n",
     ["cor"], []),
    # C34a must-fail: the named twin carries the right list but a binder of its own
    ("/-- Constraints consumed: Limit -/\ntheorem alsobound [F.IsRegular] : True := trivial\n"
     "/-- Constraints consumed: Limit -/\ntheorem cor [F.IsRegular] : True := alsobound\n",
     ["alsobound", "cor"], []),
    # C34a exempt: a marker that omits nothing claims nothing
    ("/-- Constraints consumed: Compositionality, Seriality, Limit, Saturation -/\n"
     "theorem full [F.IsRegular] : True := trivial\n",
     [], []),
    # C34a scanning to END OF SPAN: an in-proof `haveI` is a mention, not a bracketed binder,
    # so it is out of C34a's binder-scoped reach but still visible to the census
    ("theorem hv : True := by\n  haveI : F.IsRegular := inst\n  trivial\n", [], []),
    # C34b must-fail: an unmarked binder-carrying declaration whose docstring negates a constraint
    ("/-- *Saturation* is not consumed here. -/\ntheorem claim [F.IsRegular] : True := trivial\n",
     [], ["claim"]),
    # C34b must-pass: the same docstring, once a marker line is added
    ("/-- *Saturation* is not consumed here.\nConstraints consumed: Limit -/\n"
     "theorem claim (hlim : L) : True := trivial\n", [], []),
    # C34b must-pass: an ordinary ambient theorem makes no claim and needs no marker
    ("/-- Soundness over a regular frame. -/\ntheorem amb [F.IsRegular] : True := trivial\n",
     [], []),
    # `None` is the constraint-free marker and is not malformed; with no binder it claims
    # nothing C34a can object to
    ("/-- Constraints consumed: None -/\ntheorem p : True := trivial\n", [], []),
    # an `@[simp]` attribute line does not detach a declaration from its doc block
    ("/-- Constraints consumed: Limit -/\n@[simp]\ntheorem s (hlim : L) : True := trivial\n",
     [], []),
    # the `example` truncation: an `example` is ANONYMOUS, so it opens no span of its own and
    # without the truncation its bracketed binder is attributed to the marked declaration ABOVE
    # it -- turning an honest binder-free marker into a C34a violation out of thin air
    ("/-- Constraints consumed: Limit -/\ntheorem tw (hlim : L) : True := trivial\n\n"
     "example (F : FrameOver D) [F.IsRegular] : True := trivial\n",
     [], []),
    # the same one keyword further out: `omit [..] in` modifies the declaration BELOW it, so it
    # must not be read as a binder of the declaration above it either
    ("/-- Constraints consumed: Limit -/\ntheorem tw2 (hlim : L) : True := trivial\n\n"
     "omit [F.IsRegular] in\ntheorem below (hlim : L) : True := trivial\n",
     [], []),
    # the field re-export discharge ---------------------------------------------
    # must-pass: the whole proof term is one field projection off the declaration's own bound
    # instance, and the marker names exactly that field's constraint
    ("/-- Constraints consumed: Saturation -/\n"
     "theorem re (F : X) [h : F.IsRegular] : P F := h.saturation\n",
     [], []),
    # must-pass: the same through a projection CHAIN, off the binder's subject rather than a
    # named instance -- `F.toFibre.saturation` is still one field, reached through no other
    ("/-- Constraints consumed: Saturation -/\n"
     "theorem rechain (F : X) [F.IsRegular] : P F := F.toFibre.saturation\n",
     [], []),
    # must-fail: the marker names a DIFFERENT field than the one projected
    ("/-- Constraints consumed: Limit -/\n"
     "theorem wrongfield (F : X) [h : F.IsRegular] : P F := h.saturation\n",
     ["wrongfield"], []),
    # must-fail: the body reaches TWO fields while the marker names one -- not a re-export of
    # anything, and the tail is not a single projection term
    ("/-- Constraints consumed: Limit -/\n"
     "theorem twofields (F : X) [h : F.IsRegular] : P F := \u27e8h.limit, h.comp\u27e9\n",
     ["twofields"], []),
    # must-fail: a bare projection under the constraint-free marker `None`, which claims all four
    # unconsumed while the binder supplies them
    ("/-- Constraints consumed: None -/\n"
     "theorem nonemarked (F : X) [h : F.IsRegular] : P F := h.saturation\n",
     ["nonemarked"], []),
    # must-fail, and this is the fixture that keeps the rule NARROW: the body applies a further
    # lemma to the projection instead of being the bare projection, so it is a consumption
    ("/-- Constraints consumed: Saturation -/\n"
     "theorem applied (F : X) [h : F.IsRegular] : P F := of_sat h.saturation\n",
     ["applied"], []),
    # must-fail: the projection chain passes THROUGH another field of the same class, so the
    # term reaches two constraints and marking only the last one would understate it
    ("/-- Constraints consumed: Compositionality -/\n"
     "theorem viafield (F : X) [h : F.IsRegular] : P F := h.limit.comp\n",
     ["viafield"], []),
    # must-fail: the re-export shape carries no marker at all, so the new rule exempts it from
    # nothing -- its claim-shaped docstring is still a C34b hit
    ("/-- *Saturation* by citation: this is the field the Step Lemma consumes. -/\n"
     "theorem nomarker (F : X) [h : F.IsRegular] : P F := h.saturation\n",
     [], ["nomarker"]),
]


def self_test():
    bad = []
    for k, (src, want_a, want_b) in enumerate(_FIXTURES):
        rows = classify(src)
        if any(r[3] == "MALFORMED" for r in rows):
            bad.append((k, "no MALFORMED marker", "a marker left the vocabulary"))
            continue
        index = build_index(rows)
        got_a = sorted(r[0] for r in rows if c34a_violation(r, index) is not None)
        got_b = sorted(r[0] for r in rows if c34b_trigger(r) is not None)
        if got_a != sorted(want_a) or got_b != sorted(want_b):
            bad.append((k, (sorted(want_a), sorted(want_b)), (got_a, got_b)))
    return bad


bad = self_test()
if bad:
    print(f"FAIL  C34  fixture self-test: {len(bad)} fixture(s) misjudged")
    for k, want, got in bad:
        print(f"            fixture {k}: expected {want}, got {got}")
    sys.exit(2)

scanned = decls = 0
all_rows = []          # (path, row)
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        if "Constraints consumed:" not in text and not any(c in text for c in BUNDLERS):
            decls += len(decl_spans(text.split("\n")))
            continue
        rows = classify(text)
        decls += len(rows)
        all_rows += [(path, r) for r in rows]

index = build_index([r for _p, r in all_rows])
binder_sites = [(p, r) for p, r in all_rows if r[1]]
marked = [(p, r) for p, r in all_rows if r[3] is not None and r[3] != "MALFORMED"]
malformed = [(p, r) for p, r in all_rows if r[3] == "MALFORMED"]

if scanned == 0:
    print("FAIL  C34  the walk produced ZERO .lean files across "
          f"{', '.join(ROOTS)} -- the scan cannot vouch for a tree it never read")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)
if decls == 0:
    print(f"FAIL  C34  ZERO declaration spans recovered from {scanned} live .lean file(s)")
    print("            -- silence, not a pass: the span reader stopped seeing declarations")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)
if not binder_sites:
    print(f"FAIL  C34  ZERO bracketed {'/'.join(BUNDLERS)} binder site(s) found in {scanned} live")
    print("            .lean file(s) -- silence, not a pass: the tree carries hundreds, so the")
    print("            binder matcher or the comment masker stopped seeing them")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)
if not marked:
    print(f"FAIL  C34  ZERO `Constraints consumed:` marker(s) found in {scanned} live .lean")
    print("            file(s) -- silence, not a pass: the tree carries them, so the marker")
    print("            matcher or the doc-block reader stopped seeing them")
    print("            (exit 2: an untrustworthy scan is an error in every mode)")
    sys.exit(2)

# THE CENSUS -- ungated, printed at every run. This is the re-runnable classification record.
sat_free = [r for r in marked if "Saturation" not in r[1][3]]
unmarked_binders = [r for r in binder_sites if r[1][3] is None]
binder_files = len({p for p, _r in binder_sites})
print(f"INFO  C34  census: {len(binder_sites)} declaration(s) in {binder_files} file(s) carry a "
      f"bracketed bundling binder")
print(f"            {len(marked)} declaration(s) carry a `Constraints consumed:` marker, "
      f"{len(sat_free)} of them omitting Saturation")
print(f"            {len(unmarked_binders)} binder-carrying declaration(s) carry no marker")
print(f"            ({scanned} live .lean file(s), {decls} declaration span(s), "
      f"{len(_FIXTURES)} fixture(s) green)")

failed = False

if malformed:
    print(f"FAIL  C34  {len(malformed)} `Constraints consumed:` line(s) leave the closed "
          f"vocabulary {sorted(VOCAB)} (or `None`)")
    for p, r in malformed[:15]:
        print(f"            {p}: {r[0]}")
    failed = True

# C34a -- the structural assertion.
viol = [(p, r, c34a_violation(r, index)) for p, r in marked]
viol = [(p, r, o) for p, r, o in viol if o is not None]
if viol:
    print(f"FAIL  C34a {len(viol)} marker(s) omit a constraint their own binder supplies, with "
          f"no binder-free declaration carrying the same claim")
    for p, r, o in viol[:15]:
        print(f"            {p}: {r[0]} -- claims {', '.join(o)} unconsumed over [.. IsRegular ..]")
    print("            fix: restate at the explicit hypotheses the proof consumes and demote this")
    print("            one to a corollary of it, or correct the marker to list what is consumed")
    failed = failed or ENFORCE_A
else:
    binder_marked = [r for _p, r in marked if r[1]]
    kinds = [discharge(r, index) for r in binder_marked if omitted(r)]
    print(f"PASS  C34a all {len(marked)} marker(s) are honest: none omits a constraint its own "
          f"binder supplies")
    print(f"            ({len(binder_marked)} of them carry a binder: "
          f"{kinds.count('delegation')} discharge it by delegating to a binder-free "
          f"declaration,")
    print(f"            {kinds.count('re-export')} by field re-export, and "
          f"{len(binder_marked) - len(kinds)} omit nothing and so claim nothing)")

# C34b -- the trigger assertion. Its only remedy is a marker line; it renders no verdict.
hits = [(p, r, c34b_trigger(r)) for p, r in binder_sites]
hits = [(p, r, t) for p, r, t in hits if t is not None]
if hits:
    lab = "FAIL  C34b" if ENFORCE_B else "TODO  C34b"
    print(f"{lab} {len(hits)} unmarked binder-carrying declaration(s) whose docstring reads as a "
          f"constraint claim")
    for p, r, t in hits[:15]:
        print(f"            {p}: {r[0]}")
        print(f"                | {t[:96]}")
    print("            fix: add a `Constraints consumed:` line (the remedy is always the marker,")
    print("            never an exemption); where the honest list would omit a constraint the")
    print("            binder supplies, the declaration needs a binder-free twin first -- see")
    print("            docs/development/REFERENCE_NORMAL_FORM.md's constraint-consumption form")
    if not ENFORCE_B:
        print("            (softened: ENFORCE_C34B=0 is set, so this is not exit-code-affecting)")
    failed = failed or ENFORCE_B
else:
    print(f"PASS  C34b no unmarked binder-carrying declaration reads as a constraint claim")

sys.exit(1 if failed else 0)
PYEOF
C34_STATUS=$?
if [ "$C34_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C34 "binder/marker scan could not be trusted (exit 2; not suppressed by the ENFORCE flags)"
elif [ "$C34_STATUS" -ne 0 ]; then
  # The python above reads ENFORCE_C34A / ENFORCE_C34B itself and exits non-zero only on a
  # GATED failure, so there is no flag test to repeat here.
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C35: the generated cross-repository citation manifest is byte-current
#
# WHY THIS EXISTS: C20 already encodes the right convention -- tier 2 asks publication-facing
# surfaces to cite declaration NAMES, and the declaration-span assertion fails a named
# `file.lean:NNN` citation that does not land inside the named declaration, precisely because a
# shifted citation almost always lands on some OTHER non-blank line and tier 1 passes it. But
# C20's live scope is this repository's own files. A consuming repository's adequacy argument
# cited four declarations of Metalogic/Independence/ZTimeSharpness.lean by line, all four drifted
# by exactly +38 lines, all four landed inside `not_validOn_z1_dense`, and nothing in either
# repository read them. This check closes the cross-repository half: the line-numbered view is
# GENERATED (scripts/export-lean-citations.py, from scripts/lean-citation-seeds.txt), and a rename
# or a docstring sweep that invalidates it fails loudly HERE rather than silently rotting a table
# over there.
#
# BUILD-FREE, on the C33/C34 precedent: a pure python3 scan over source text, so it runs under
# --no-build as well as in a full pass, and therefore in CI either way. An environment-reading
# executable would still run in CI today (CI invokes this script in full mode), but would add to
# the ~4m14s full-mode delta over a `--no-build` run every time this check fires -- staying
# build-free keeps this check cheap under local `--no-build` iteration too.
#
# ANTI-SILENCE, exit 2 in every mode and suppressed by no flag: a missing seed list or manifest,
# an empty seed list, zero declarations found in the scanned roots, or zero entries compared is a
# broken matcher, not a pass.
# ---------------------------------------------------------------------------
python3 - <<'C35EOF'
import importlib.util
import json
import os
import sys

EXPORTER = "scripts/export-lean-citations.py"
SEEDS = "scripts/lean-citation-seeds.txt"
MANIFEST = "scripts/lean-citation-manifest.json"

for path in (EXPORTER, SEEDS, MANIFEST):
    if not os.path.isfile(path):
        print(f"FAIL  C35  missing {path} (anti-silence guard)")
        sys.exit(2)

spec = importlib.util.spec_from_file_location("export_lean_citations", EXPORTER)
mod = importlib.util.module_from_spec(spec)
try:
    spec.loader.exec_module(mod)
except Exception as exc:  # a broken exporter is an untrustworthy scan, not a pass
    print(f"FAIL  C35  cannot load {EXPORTER}: {exc}")
    sys.exit(2)

seeds = mod.parse_seeds(SEEDS)
if not seeds:
    print(f"FAIL  C35  {SEEDS} names no declaration (anti-silence guard)")
    sys.exit(2)

index, per_file = mod.build_index()
if not index:
    print("FAIL  C35  zero declarations found in the scanned library roots (anti-silence guard)")
    sys.exit(2)

fresh, _failures = mod.resolve(seeds, index, per_file)
try:
    with open(MANIFEST, encoding="utf-8") as fh:
        recorded = json.load(fh)["entries"]
except (OSError, ValueError, KeyError) as exc:
    print(f"FAIL  C35  cannot read {MANIFEST}: {exc}")
    sys.exit(2)

if not recorded:
    print(f"FAIL  C35  {MANIFEST} records no entry (anti-silence guard)")
    sys.exit(2)


def key(e):
    """Compare per declaration, so a reordered or regrouped seed list is not a diff.

    A field row's `field` is `None` in the manifest and in a fresh resolution alike; it is
    normalised to `""` here so the keys stay sortable alongside the string-valued ones.
    """
    return (e["name"], e.get("field") or "")


fresh_by = {key(e): e for e in fresh}
recorded_by = {key(e): e for e in recorded}
if not fresh_by:
    print("FAIL  C35  zero entries compared (anti-silence guard)")
    sys.exit(2)

problems = []
for k in sorted(set(recorded_by) - set(fresh_by)):
    problems.append(f"{k[0]}: recorded in the manifest but no longer seeded")
for k in sorted(set(fresh_by) - set(recorded_by)):
    problems.append(f"{k[0]}: seeded but absent from the manifest")
for k in sorted(set(fresh_by) & set(recorded_by)):
    now, was = fresh_by[k], recorded_by[k]
    if now["status"] != "resolved":
        problems.append(f"{k[0]}: {now['status']} -- {now.get('detail', '')}")
        continue
    if was.get("status") != "resolved":
        problems.append(
            f"{k[0]}: now resolves, but the manifest records it as {was.get('status')}")
        continue
    for field, label in (("file", "file"), ("keyword_line", "keyword line"),
                         ("span_start", "span start"), ("span_end", "span end")):
        if now[field] != was.get(field):
            problems.append(f"{k[0]}: {label} recorded {was.get(field)}, "
                            f"now {now[field]} (in {now['file']})")

if not problems:
    print(f"PASS  C35  {MANIFEST} is byte-current: all {len(fresh_by)} seeded declaration(s) "
          f"resolve at the recorded file, keyword line and span")
    sys.exit(0)

print(f"FAIL  C35  {len(problems)} citation-manifest problem(s)")
for line in problems[:15]:
    print(f"            {line}")
if len(problems) > 15:
    print(f"            ... and {len(problems) - 15} more")
print("            fix: python3 scripts/export-lean-citations.py   "
      "(never edit the manifest by hand)")
print("            an UNRESOLVED name is a rename this repository made and never propagated to")
print("            a consuming document, or a typo in scripts/lean-citation-seeds.txt")
sys.exit(1)
C35EOF
C35_STATUS=$?
if [ "$C35_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C35 "citation-manifest scan could not be trusted (exit 2; not suppressed by ENFORCE_C35=0)"
elif [ "$C35_STATUS" -ne 0 ] && [ "$ENFORCE_C35" -eq 1 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C36: NON-VACUITY -- every certificate class carries an interesting witness, and the
#      coverage-limit refutations stay in the tree and pinned
#
# VOCABULARY (Beer, Ben-David, Eisner, Rodeh 2001). A sub-formula AFFECTS a formula in a model if
# replacing it can change the verdict; a formula is VACUOUSLY satisfied when some sub-formula does
# not affect it; ANTECEDENT FAILURE is the propositional special case; an INTERESTING WITNESS is a
# model satisfying the formula non-vacuously. Their setting is post hoc and model-relative, so no
# algorithm is ported. What transfers is the criterion, read at a condition set `Certifies : C ->
# Prop` with closure-guarded clauses: an inhabitant is an interesting witness for clause kind K iff
# the closure puts a K-formula in play AND some label of the witness carries one, so that K's
# guard is occupied there and negating K's body would flip `Certifies`. An empty closure
# (`Probe.exists_certifying_triv`) satisfies every clause by antecedent failure and witnesses
# nothing.
#
# TWO HALVES. C36a is structural and build-free (every mode): it enumerates the certifying
# predicates from source, requires a `witness` row per predicate, checks each row's declaration
# exists with a CLOSED-term statement of the predicate, and checks that every witness and
# coverage-limit declaration is pinned by C2's or C14's axiom baseline -- a C21-style subset
# assertion over the baselines that exist, never a third one, so an axiom leaking into a witness
# is reported once, by C2. C36b (RUN_BUILD=1, after C1, so under the shared build lock C1 holds)
# compiles a scratch file that `#eval`s every witness row's interest expression and closure
# cardinality against the built library and requires `true` and a positive number per row.
#
# COVERAGE-LIMIT GUARD. The lasso-based class is incomplete -- a genuine Z-time non-validity has
# no certifying family of any size, and hop-free families fail on a second target. The
# `coverage-limit` rows name the declarations that record this. They are asserted to exist and
# to be pinned so that the old class's coverage cannot be overstated again. A commented, reserved
# row group names the finite-carrier refutations pending their module; the census counts them
# and the check asserts nothing about them until they are uncommented.
#
# Anti-silence (exit 2 in every mode, suppressed by no flag): a missing or empty inventory, zero
# live .lean files walked, fewer certifying predicates than the tree is known to carry, or an
# unreadable baseline block. A fixture self-test for the closed-term matcher runs first.
# ---------------------------------------------------------------------------
C36_EVALS=$(mktemp)
export C36_EVALS
python3 - <<'C36EOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_citations import decl_spans  # noqa: E402
from lean_debug_artifacts import mask  # noqa: E402

INVENTORY = "scripts/certificate-witness-inventory.txt"
SCRIPT = "scripts/check-module-invariants.sh"
PRED_ROOT = "FormalSystem/Metalogic/Decidability"
NS_ROOT = "FormalSystem.Metalogic.Decidability"
MIN_CLASSES = 4   # the tree carries four certifying predicates; fewer is a broken matcher
KINDS = {"imp", "untl", "snce", "box", "stab"}
ENFORCE = os.environ.get("ENFORCE_C36", "1") == "1"
EVALS = os.environ.get("C36_EVALS", "")

NS_RE = re.compile(r"^\s*namespace\s+([A-Za-z_][\w.']*)")
END_RE = re.compile(r"^\s*end\s+([A-Za-z_][\w.']*)")
PRED_RE = re.compile(r"^\s*(?:private\s+|protected\s+)?(?:def|abbrev)\s+(Certifies|PlusCertifies)\b")
DECL_RE = re.compile(r"^\s*(?:@\[[^\]]*\]\s*)*(?:private\s+|protected\s+|noncomputable\s+)*"
                     r"(?:theorem|lemma|def|abbrev|instance|structure|inductive)\s+([A-Za-z_][\w.']*)")
OPEN, CLOSE = "([{⟨", ")]}⟩"


def namespaced(lines):
    """[(namespace stack as a string, line index)] -- the enclosing namespace at every line."""
    stack, out = [], []
    for l in lines:
        m = NS_RE.match(l)
        if m:
            stack.append(m.group(1))
        else:
            m = END_RE.match(l)
            if m and stack and stack[-1] == m.group(1):
                stack.pop()
        out.append(".".join(stack))
    return out


def rel(full):
    return full[len(NS_ROOT) + 1:] if full.startswith(NS_ROOT + ".") else full


def type_of(statement):
    """The type text of a masked `theorem name <binders> : <type> := ...` statement, or None."""
    depth, colon = 0, -1
    for i, ch in enumerate(statement):
        if ch in OPEN:
            depth += 1
        elif ch in CLOSE:
            depth -= 1
        elif depth == 0 and ch == ":" and colon < 0 and not statement.startswith(":=", i):
            colon = i
        elif depth == 0 and statement.startswith(":=", i):
            if colon < 0:
                return None
            return statement[colon + 1:i].strip()
    return statement[colon + 1:].strip() if colon >= 0 else None


def closed_witness(ty, pred):
    """True iff `ty` is `<term>.<pred> <args>` with no logical connective at paren depth 0."""
    if ty is None:
        return False
    depth, flat = 0, []
    for ch in ty:
        if ch in OPEN:
            depth += 1
        elif ch in CLOSE:
            depth -= 1
        flat.append(ch if depth == 0 else " ")
    top = "".join(flat)
    if any(c in top for c in "∃∀→¬↔∧∨"):
        return False
    return re.search(r"\." + pred + r"(\s|$)", top) is not None


_FIXTURES = [
    ("theorem a : (famA p).PlusCertifies 0 :=", "PlusCertifies", True),
    ("theorem b : liveFamily.toSharing.Certifies (-1) :=", "Certifies", True),
    ("theorem c (p : Atom) : (famB p).PlusCertifies 0 :=", "PlusCertifies", True),
    ("theorem d : ∃ bx : PlusFormula → Bool, (triv.withBx bx).Certifies :=", "Certifies", False),
    ("theorem e (W : WitnessFamily Γ Del) {t : ℤ} (h : W.Certifies t) : W.toSharing.Certifies t :=", "Certifies", True),
    ("theorem f : ∀ W, W.Certifies t → W.toSharing.Certifies t :=", "Certifies", False),
    ("theorem g : ¬ (G.sliced 0).Certifies :=", "Certifies", False),
    ("theorem h : (W.sliced t).TailStable :=", "Certifies", False),
    ("theorem i : (famA p).PlusCertifies 0 ↔ True :=", "PlusCertifies", False),
]
bad = [(st, want, closed_witness(type_of(st), pred)) for st, pred, want in _FIXTURES
       if closed_witness(type_of(st), pred) != want]
if bad:
    print(f"FAIL  C36  fixture self-test: {len(bad)} closed-term fixture(s) misjudged")
    for st, want, got in bad:
        print(f"            {st[:70]}: expected {want}, got {got}")
    sys.exit(2)

# --- the inventory ---
if not os.path.isfile(INVENTORY):
    print(f"FAIL  C36  missing {INVENTORY} (anti-silence guard)")
    sys.exit(2)
witness_rows, limit_rows, reserved, malformed = [], [], 0, []
for n, raw in enumerate(open(INVENTORY, encoding="utf-8"), 1):
    line = raw.rstrip("\n")
    if not line.strip():
        continue
    if line.lstrip().startswith("#"):
        if re.match(r"^#\s*coverage-limit\s*\|", line.lstrip()):
            reserved += 1
        continue
    kind = line.split("|", 1)[0].strip()
    if kind == "witness":
        f = [x.strip() for x in line.split("|", 6)]
        if len(f) != 7 or not all(f):
            malformed.append((n, "witness row needs 7 `|`-separated fields"))
            continue
        kinds = {k.strip() for k in f[4].split(",")}
        if not kinds <= KINDS or not kinds:
            malformed.append((n, f"clause kinds {sorted(kinds)} leave {sorted(KINDS)}"))
            continue
        witness_rows.append({"line": n, "cls": f[1], "decl": f[2], "target": f[3],
                             "kinds": sorted(kinds), "closure": f[5], "expr": f[6]})
    elif kind == "coverage-limit":
        f = [x.strip() for x in line.split("|")]
        if len(f) != 4 or not all(f):
            malformed.append((n, "coverage-limit row needs 4 `|`-separated fields"))
            continue
        limit_rows.append({"line": n, "decl": f[1], "what": f[2], "anchor": f[3]})
    else:
        malformed.append((n, f"unknown row kind `{kind}`"))
if not witness_rows and not limit_rows:
    print(f"FAIL  C36  {INVENTORY} carries no row at all (anti-silence guard)")
    sys.exit(2)

# --- the certifying predicates, from source ---
preds, scanned = {}, 0
index = {}   # rel FQN -> (path, keyword line, masked statement)
for path in live_files("FormalSystem", ".lean"):
    try:
        text = open(path, encoding="utf-8", errors="replace").read()
    except OSError:
        continue
    scanned += 1
    masked = mask(text)
    lines = masked.split("\n")
    ns = namespaced(lines)
    if path.startswith(PRED_ROOT + "/"):
        for k, l in enumerate(lines):
            m = PRED_RE.match(l)
            if m:
                full = (ns[k] + "." if ns[k] else "") + m.group(1)
                preds[rel(full)] = (path, k + 1)
    for d in decl_spans(lines):
        m = DECL_RE.match(lines[d.line - 1])
        if not m:
            continue
        full = (ns[d.line - 1] + "." if ns[d.line - 1] else "") + m.group(1)
        stmt = " ".join(x.strip() for x in lines[d.line - 1:d.end])
        index.setdefault(rel(full), (path, d.line, stmt))
if scanned == 0:
    print("FAIL  C36  the walk produced ZERO .lean files under FormalSystem/ (anti-silence guard)")
    sys.exit(2)
if len(preds) < MIN_CLASSES:
    print(f"FAIL  C36  only {len(preds)} `def Certifies`/`def PlusCertifies` found under "
          f"{PRED_ROOT}/ (the tree carries {MIN_CLASSES}; anti-silence guard)")
    for k, v in sorted(preds.items()):
        print(f"            {k} at {v[0]}:{v[1]}")
    sys.exit(2)

# --- the C2 and C14 baselines, read from this script's own text (C21 style) ---
try:
    script = open(SCRIPT, encoding="utf-8").read()
except OSError as exc:
    print(f"FAIL  C36  cannot read {SCRIPT}: {exc}")
    sys.exit(2)
pinned = set()
for tag in ("BASELINE", "C14BASE"):
    m = re.search(r"<<'" + tag + r"'\n(.*?)\n" + tag + r"\n", script, re.S)
    if not m:
        print(f"FAIL  C36  cannot locate the {tag} heredoc in {SCRIPT} (anti-silence guard)")
        sys.exit(2)
    # The captured name is delimited greedily up to the LAST `' depends on axioms` on the line,
    # not by a no-apostrophe character class: this tree names declarations with a trailing prime
    # (`not_plusValidZTime_neg_θ'`), and a `[^']+` class stops at that prime, so the whole line
    # fails to match and a declaration the C2 baseline really does pin is reported as "pinned by
    # neither C2 nor C14". The same one-way-safety argument as C15's Unicode identifier class
    # applies: a greedier delimiter can only let a baseline line that was previously invisible be
    # seen, and each baseline line carries exactly one ` depends on axioms`.
    pinned |= set(re.findall(r"^'(.+)' depends on axioms", m.group(1), re.M))
if not pinned:
    print("FAIL  C36  the C2/C14 baselines name no declaration (anti-silence guard)")
    sys.exit(2)

# --- census, ungated ---
print(f"INFO  C36  census: {len(preds)} certifying predicate(s) under {PRED_ROOT}/; "
      f"{len(witness_rows)} witness row(s), {len(limit_rows)} coverage-limit row(s), "
      f"{reserved} reserved (commented) row(s); {len(pinned)} pinned declaration(s) in C2+C14")
for k, v in sorted(preds.items()):
    rows = [r for r in witness_rows if r["cls"] == k]
    print(f"            {k} ({v[0]}): {len(rows)} witness row(s)"
          + (" -- " + ", ".join(r["decl"].rsplit(".", 1)[-1] + "[" + ",".join(r["kinds"]) + "]"
                                for r in rows) if rows else ""))

failed = []
for n, why in malformed:
    failed.append(f"{INVENTORY}:{n}: malformed row -- {why}")
for k in sorted(preds):
    if not any(r["cls"] == k for r in witness_rows):
        failed.append(f"antecedent failure: no interesting witness exhibited for {k} "
                      f"({preds[k][0]}:{preds[k][1]})")
for r in witness_rows:
    if r["cls"] not in preds:
        failed.append(f"{INVENTORY}:{r['line']}: stale row -- no `def Certifies`/`def "
                      f"PlusCertifies` named {r['cls']} under {PRED_ROOT}/")
    hit = index.get(r["decl"])
    if hit is None:
        failed.append(f"{INVENTORY}:{r['line']}: stale row -- declaration {r['decl']} not found "
                      f"under FormalSystem/")
        continue
    pred = r["cls"].rsplit(".", 1)[-1]
    if not closed_witness(type_of(hit[2]), pred):
        failed.append(f"{INVENTORY}:{r['line']}: {r['decl']} ({hit[0]}:{hit[1]}) does not state "
                      f"`.{pred}` on a closed term -- an existence theorem is not a witness")
    if NS_ROOT + "." + r["decl"] not in pinned:
        failed.append(f"{INVENTORY}:{r['line']}: witness {r['decl']} is pinned by neither C2 nor "
                      f"C14 -- add its `#print axioms` row to C2")
for r in limit_rows:
    hit = index.get(r["decl"])
    if hit is None:
        failed.append(f"{INVENTORY}:{r['line']}: stale coverage-limit row -- declaration "
                      f"{r['decl']} not found under FormalSystem/")
        continue
    if NS_ROOT + "." + r["decl"] not in pinned:
        failed.append(f"{INVENTORY}:{r['line']}: coverage-limit {r['decl']} is pinned by neither "
                      f"C2 nor C14 -- its refutation must stay axiom-watched")
    if not os.path.isfile(r["anchor"]):
        failed.append(f"{INVENTORY}:{r['line']}: anchor file {r['anchor']} is not on the tree")
    elif hit[0] != r["anchor"]:
        failed.append(f"{INVENTORY}:{r['line']}: {r['decl']} lives in {hit[0]}, not the recorded "
                      f"anchor {r['anchor']}")

# The scratch body C36b compiles, written whether or not it will run (one parser, two halves).
if EVALS:
    with open(EVALS, "w", encoding="utf-8") as fh:
        for r in witness_rows:
            short = r["decl"].rsplit(".", 1)[-1]
            fh.write('#eval s!"C36 ' + short + ' card={(' + r["closure"] + ').card} '
                     'interesting={' + r["expr"] + '}"\n')

if failed:
    print(f"FAIL  C36a {len(failed)} non-vacuity problem(s)")
    for line in failed[:20]:
        print(f"            {line}")
    sys.exit(1 if ENFORCE else 0)
print(f"PASS  C36a every certificate class carries an interesting witness: {len(preds)} "
      f"predicate(s), {len(witness_rows)} closed-term witness row(s) and {len(limit_rows)} "
      f"coverage-limit row(s), all pinned; no antecedent failure")
sys.exit(0)
C36EOF
C36_STATUS=$?
if [ "$C36_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C36 "witness-inventory scan could not be trusted (exit 2; not suppressed by ENFORCE_C36=0)"
elif [ "$C36_STATUS" -ne 0 ]; then
  # The python above reads ENFORCE_C36 itself and exits non-zero only on a GATED failure.
  FAILURES=$((FAILURES + 1))
fi

# C36b: the interest expressions, evaluated against the built library. The preamble below is
# the vocabulary the inventory's expression column is written in; a helper added here is a
# helper the companion file's header must also document.
if [ "$RUN_BUILD" -eq 1 ] && [ "$C36_STATUS" -eq 0 ]; then
  C36_SRC=$(mktemp --suffix=.lean)
  cat >"$C36_SRC" <<'LEAN'
import FormalSystem
open FormalSystem.Syntax FormalSystem.PlusLanguage
open FormalSystem.Metalogic.Decidability
open FormalSystem.Metalogic.Decidability.WitnessFamily
open FormalSystem.Metalogic.Decidability.PlusSharingWitnessFamily

def c36P : Atom := Atom.mkBase "p"
def c36Imp : PlusFormula → Bool | .imp _ _ => true | _ => false
def c36Box : PlusFormula → Bool | .box _ => true | _ => false
def c36Untl : PlusFormula → Bool | .untl _ _ => true | _ => false
def c36Snce : PlusFormula → Bool | .snce _ _ => true | _ => false
def c36Stab : PlusFormula → Bool | .stab _ => true | _ => false
def c36ImpF : Formula → Bool | .imp _ _ => true | _ => false
def c36BoxF : Formula → Bool | .box _ => true | _ => false
def c36UntlF : Formula → Bool | .untl _ _ => true | _ => false
def c36SnceF : Formula → Bool | .snce _ _ => true | _ => false
def c36In (k : PlusFormula → Bool) (C : Finset PlusFormula) : Bool := decide (∃ φ ∈ C, k φ = true)
def c36InF (k : Formula → Bool) (C : Finset Formula) : Bool := decide (∃ φ ∈ C, k φ = true)
def c36Family (ks : List (PlusFormula → Bool)) (C : Finset PlusFormula)
    (labels : List (Finset PlusFormula)) : Bool :=
  ks.all fun k => c36In k C && labels.any fun X => c36In k X
def c36FamilyF (ks : List (Formula → Bool)) (C : Finset Formula)
    (labels : List (Finset Formula)) : Bool :=
  ks.all fun k => c36InF k C && labels.any fun X => c36InF k X
def c36PlusLabels {Γ Del : PlusContext} (W : PlusWitnessFamily Γ Del) : List (Finset PlusFormula) :=
  (W.lassos.map fun ℓ => ℓ.back ++ ℓ.mid ++ ℓ.fwd).flatten
def c36Labels {Γ Del : Context} (W : WitnessFamily Γ Del) : List (Finset Formula) :=
  (W.lassos.map fun ℓ => ℓ.back ++ ℓ.mid ++ ℓ.fwd).flatten
def c36Sliced {Γ Del : PlusContext} (ks : List (PlusFormula → Bool))
    (G : PlusSlicedCertificate Γ Del) : Bool :=
  ks.all fun k => c36In k (plusClosureOf (Γ ++ Del)) &&
    decide (∃ t ∈ G.winTimes, ∃ w : Fin G.n, ∃ χ ∈ G.slab t w, k χ = true)
LEAN
  cat "$C36_EVALS" >>"$C36_SRC"
  C36_EXPECTED=$(grep -c '^#eval' "$C36_EVALS" || true)
  C36_OUT=$(lake env lean "$C36_SRC" 2>&1)
  rm -f "$C36_SRC"
  C36_ROWS=$(printf '%s\n' "$C36_OUT" | grep -c '^"C36 ' || true)
  C36_GOOD=$(printf '%s\n' "$C36_OUT" | grep -cE '^"C36 [^"]* card=[1-9][0-9]* interesting=true"$' || true)
  if [ "$C36_EXPECTED" -eq 0 ]; then
    fail C36b "no witness row reached the evaluative half (anti-silence guard)"
  elif [ "$C36_ROWS" -ne "$C36_EXPECTED" ] || [ "$C36_GOOD" -ne "$C36_EXPECTED" ]; then
    fail C36b "antecedent failure or elaboration error: $C36_GOOD of $C36_EXPECTED interest expression(s) evaluate true at a non-empty closure"
    printf '%s\n' "$C36_OUT" | grep -v '^"C36 .* interesting=true"$' | head -20 \
      | while IFS= read -r l; do note "$l"; done
  else
    pass C36b "every certificate class carries an interesting witness: all $C36_EXPECTED interest expression(s) evaluate true at a non-empty closure; no antecedent failure"
    printf '%s\n' "$C36_OUT" | grep '^"C36 ' | tr -d '"' | while IFS= read -r l; do note "$l"; done
  fi
elif [ "$RUN_BUILD" -eq 1 ]; then
  info C36b "skipped: C36a did not pass, so there is nothing trustworthy to evaluate"
else
  info C36b "skipped (--no-build)"
fi
rm -f "$C36_EVALS"
echo

# ---------------------------------------------------------------------------
# C37: CLAUSE-SHAPE CHECK -- every biconditional clause under the certificate roots is reviewed
#
# See the ENFORCE_C37 paragraph above for Shape (S) and why this is enumerate-and-allowlist. The
# matcher: every def/abbrev/structure/class span (via `decl_spans`) under the three roots whose
# COMMENT-MASKED text (`lean_debug_artifacts.mask`: comments, docstrings, strings and char
# literals blanked, line numbers preserved) contains `↔`. Theorems are not definitions and are
# not hits: a biconditional STATED about a clause is not a clause.
#
# Anchors: a declaration name (found by `decl_spans` under FormalSystem/), a structure-field name
# (`  name :` on a masked line), a file-qualified `<path>#<name>` resolved inside that file only,
# or a file path on disk. Several anchors, comma-separated, must ALL resolve.
#
# Anti-silence (exit 2 in every mode, suppressed by no flag): zero live .lean files, zero spans,
# zero hits, a missing or empty allowlist, or a misjudged fixture.
# ---------------------------------------------------------------------------
python3 - <<'C37EOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from live_walk import live_files  # noqa: E402
from lean_citations import decl_spans  # noqa: E402
from lean_debug_artifacts import mask  # noqa: E402

ALLOWLIST = "scripts/clause-shape-allowlist.txt"
BASE = "FormalSystem/Metalogic/Decidability"
ROOTS = [BASE + "/" + r for r in ("PlusWitnessFamily", "PlusSlicedCertificate", "WitnessFamily")]
VERDICTS = ("INTENDED", "RESIDUAL", "OUT-OF-SHAPE")
ENFORCE = os.environ.get("ENFORCE_C37", "1") == "1"
KW = re.compile(r"^\s*(?:@\[[^\]]*\]\s*)*(?:private\s+|protected\s+|noncomputable\s+)*"
                r"(def|abbrev|structure|class)\s+([A-Za-z_][\w.']*)")
ANY_DECL = re.compile(r"^\s*(?:@\[[^\]]*\]\s*)*(?:private\s+|protected\s+|noncomputable\s+)*"
                      r"(?:theorem|lemma|def|abbrev|instance|structure|class|inductive)\s+"
                      r"([A-Za-z_][\w.']*)")
FIELD = re.compile(r"^\s+([A-Za-z_][\w']*)\s*:(?!=)")
REFL = re.compile(r"^theorem .*_refl'?\b|^@\[refl\]|\bReflexive\b")


def hits_in(text):
    """[(declaration, keyword line, first ↔ line)] for the masked def/abbrev/structure/class spans."""
    lines = mask(text).split("\n")
    out = []
    for d in decl_spans(lines):
        m = KW.match(lines[d.line - 1])
        if not m:
            continue
        body = lines[d.line - 1:d.end]
        iff = [i for i, l in enumerate(body) if "↔" in l]
        if iff:
            out.append((m.group(2), d.line, d.line + iff[0]))
    return out


_FIXTURES = [
    ("def a (x y : Prop) : Prop := x ↔ y\n", ["a"]),
    ("/-- a docstring mentioning p ↔ q -/\ndef b : Prop := True\n", []),
    ("-- a line comment with ↔\ndef c : Prop := True\n", []),
    ("theorem t (x : Prop) : x ↔ x := Iff.rfl\n", []),
    ("structure S where\n  f : ∀ x : Nat, x = x → (True ↔ x = x)\n", ["S"]),
    ("abbrev d : Prop := ∀ j, R i j → (P ↔ Q j)\n\ndef e : Nat := 0\n", ["d"]),
    ("def s : String := \"↔\"\n", []),
]
bad = [(src, want, [h[0] for h in hits_in(src)]) for src, want in _FIXTURES
       if [h[0] for h in hits_in(src)] != want]
if bad:
    print(f"FAIL  C37  fixture self-test: {len(bad)} fixture(s) misjudged")
    for src, want, got in bad:
        print(f"            {src.splitlines()[0][:60]!r}: expected {want}, got {got}")
    sys.exit(2)

# --- the allowlist ---
if not os.path.isfile(ALLOWLIST):
    print(f"FAIL  C37  missing {ALLOWLIST} (anti-silence guard)")
    sys.exit(2)
rows, malformed = [], []
for n, raw in enumerate(open(ALLOWLIST, encoding="utf-8"), 1):
    line = raw.rstrip("\n")
    if not line.strip() or line.lstrip().startswith("#"):
        continue
    f = [x.strip() for x in line.split("|", 6)]
    if len(f) != 7 or not all(f):
        malformed.append((n, "a row needs 7 `|`-separated fields"))
        continue
    if f[3] not in VERDICTS:
        malformed.append((n, f"verdict `{f[3]}` is not one of {', '.join(VERDICTS)}"))
        continue
    rows.append({"line": n, "path": f[0], "decl": f[1], "clause": f[2], "verdict": f[3],
                 "guard": f[4], "anchors": [a.strip() for a in f[5].split(",") if a.strip()],
                 "reason": f[6]})
if not rows:
    print(f"FAIL  C37  {ALLOWLIST} carries no row (anti-silence guard)")
    sys.exit(2)

# --- the scan ---
scanned = spans = 0
hits = {}           # (path, decl) -> (keyword line, ↔ line)
per_root = {r: 0 for r in ROOTS}
refl_roster = []
for root in ROOTS:
    for path in live_files(root, ".lean"):
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        scanned += 1
        spans += len(decl_spans(mask(text).split("\n")))
        for decl, kw, iff in hits_in(text):
            hits[(path, decl)] = (kw, iff)
            per_root[root] += 1
        for l in text.split("\n"):
            m = REFL.search(l)
            if m:
                name = re.search(r"theorem\s+([\w.']+)", l)
                refl_roster.append(name.group(1) if name else l.strip()[:40])
if scanned == 0 or spans == 0 or not hits:
    print(f"FAIL  C37  the walk saw {scanned} file(s), {spans} span(s), {len(hits)} hit(s) "
          "under the certificate roots -- silence, not a pass (anti-silence guard)")
    sys.exit(2)

# --- the anchor index: declarations and structure fields, everywhere under FormalSystem/ ---
decl_at, field_at = {}, {}
for path in live_files("FormalSystem", ".lean"):
    try:
        lines = mask(open(path, encoding="utf-8", errors="replace").read()).split("\n")
    except OSError:
        continue
    for d in decl_spans(lines):
        m = ANY_DECL.match(lines[d.line - 1])
        if m:
            decl_at.setdefault(m.group(1).rsplit(".", 1)[-1], set()).add(path)
    for l in lines:
        m = FIELD.match(l)
        if m:
            field_at.setdefault(m.group(1), set()).add(path)


def resolves(anchor):
    """(True, how) when the anchor is on the tree, else (False, why)."""
    if "#" in anchor:
        path, name = anchor.split("#", 1)
        if not os.path.isfile(path):
            return False, f"file {path} is not on the tree"
        if path in decl_at.get(name, ()):
            return True, "declaration"
        if path in field_at.get(name, ()):
            return True, "field"
        return False, f"no declaration or field `{name}` in {path}"
    if anchor.endswith(".lean") or anchor.endswith(".md"):
        return (True, "file") if os.path.isfile(anchor) else (False, f"file {anchor} is not on the tree")
    if anchor in decl_at:
        return True, "declaration"
    if anchor in field_at:
        return True, "field"
    return False, f"no declaration or field `{anchor}` under FormalSystem/"


# --- census, ungated ---
verdicts = {v: sum(1 for r in rows if r["verdict"] == v) for v in VERDICTS}
print(f"INFO  C37  census: {len(hits)} biconditional-bearing definition(s) across {scanned} live "
      f".lean file(s) ({spans} span(s)) -- "
      + ", ".join(f"{os.path.basename(r)}/ {per_root[r]}" for r in ROOTS))
print(f"            {len(rows)} reviewed row(s): " +
      ", ".join(f"{verdicts[v]} {v}" for v in VERDICTS))
print(f"            reflexive-relation roster under the roots: {len(refl_roster)} site(s) -- "
      + ", ".join(sorted(set(refl_roster)))[:200])

failed = []
for n, why in malformed:
    failed.append(f"{ALLOWLIST}:{n}: malformed row -- {why}")
keyed = {(r["path"], r["decl"]) for r in rows}
for (path, decl), (kw, iff) in sorted(hits.items()):
    if (path, decl) not in keyed:
        failed.append(f"unreviewed biconditional clause: {path}:{iff} in `{decl}` (keyword line "
                      f"{kw}) has no row -- review it and add a verdict with an anchor")
for r in rows:
    if (r["path"], r["decl"]) not in hits:
        failed.append(f"{ALLOWLIST}:{r['line']}: stale row -- `{r['decl']}` in {r['path']} is no "
                      f"longer a biconditional-bearing definition (or the file moved)")
    for a in r["anchors"]:
        ok, how = resolves(a)
        if not ok:
            failed.append(f"{ALLOWLIST}:{r['line']}: anchor no longer on the tree -- {how}"
                          + (" (a RESIDUAL row: re-review the verdict, do not just repoint it)"
                             if r["verdict"] == "RESIDUAL" else ""))

if failed:
    print(f"FAIL  C37  {len(failed)} clause-shape problem(s)")
    for line in failed[:20]:
        print(f"            {line}")
    sys.exit(1 if ENFORCE else 0)
print(f"PASS  C37  all {len(hits)} biconditional-bearing definition(s) under the certificate roots "
      f"are reviewed ({len(rows)} row(s): {verdicts['INTENDED']} INTENDED, "
      f"{verdicts['RESIDUAL']} RESIDUAL, {verdicts['OUT-OF-SHAPE']} OUT-OF-SHAPE); every anchor resolves")
sys.exit(0)
C37EOF
C37_STATUS=$?
if [ "$C37_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C37 "clause-shape scan could not be trusted (exit 2; not suppressed by ENFORCE_C37=0)"
elif [ "$C37_STATUS" -ne 0 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C38 PURITY of the ModalTemporalBoolean scope rules -- see the ENFORCE_C38 header
# paragraph above for the full design record (D1-D7), the recorded negative-test
# observation, and the self-test override. Summary: a declaration's RESULT TYPE (never a
# comment or docstring heading) classifies it as a closed schema (empty context) or a
# contextual rule (non-empty context), via the two notation forms at
# FormalSystem/ProofSystem/Derivation.lean:346,351 plus their explicit
# `(Plus)DerivationTree` spellings; a non-judgment result type is ignored, and a
# judgment-shaped type matching neither shape is a BROKEN MATCHER (exit 2). Only a
# contextual rule's CONCLUSION is scanned, never a premise, for the whole Boolean family
# (`.imp`/`.and`/`.or`/`.iff`/`.neg`/`.top`/`.bot`, their `Formula.`/`PlusFormula.`-qualified
# forms, and the notation characters `→∧∨↔¬⊤⊥`).
#
# C38_FILES (space-separated, env var) overrides the two canonical files below -- D6 in the
# header paragraph above records why, and the no-PASS-line-under-override guard this block
# enforces.
#
# Anti-silence (exit 2 in every mode, suppressed by no flag): zero files read, zero
# declaration spans, zero contextual rules classified, an unclassifiable judgment-shaped
# result type, or a misjudged fixture.
# ---------------------------------------------------------------------------
python3 - <<'C38EOF'
import os, re, sys
sys.path.insert(0, os.path.join("scripts", "lib"))
from lean_citations import decl_spans  # noqa: E402
from lean_debug_artifacts import mask  # noqa: E402

CANONICAL = [
    "FormalSystem/Theorems/ProofMode/ModalTemporalBoolean.lean",
    "FormalSystem/Theorems/ProofMode/PlusModalTemporalBoolean.lean",
]
OVERRIDE = os.environ.get("C38_FILES", "").split()
FILES = OVERRIDE if OVERRIDE else CANONICAL
SELF_TEST_MODE = bool(OVERRIDE)
ENFORCE = os.environ.get("ENFORCE_C38", "1") == "1"

BOOLEAN_RE = re.compile(
    r"\.(?:imp|and|or|iff|neg|top|bot)\b"
    r"|\b(?:Plus)?Formula\.(?:imp|and|or|iff|neg|top|bot)\b"
    r"|[→∧∨↔¬⊤⊥]"
)
DERIV_RE = re.compile(r"^(?:Plus)?DerivationTree\s+\S+\s+(\[\]|\S+)")


def signature_bounds(text):
    """(colon_idx, assign_idx) of the depth-0 ':' that opens the result type and the
    depth-0 ':=' that ends it, scanning `text` from its start (the keyword line onward).
    Raises ValueError when either is missing -- a matcher failure, never a silent guess."""
    depth, colon_idx = 0, None
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in "([{":
            depth += 1
        elif c in ")]}":
            depth = max(0, depth - 1)
        elif depth == 0 and c == ":":
            if i + 1 < n and text[i + 1] == "=":
                if colon_idx is None:
                    raise ValueError("no depth-0 ':' before the body separator")
                return colon_idx, i
            if colon_idx is None:
                colon_idx = i
        i += 1
    raise ValueError("no depth-0 ':=' in span")


def classify_result_type(rt):
    """'closed' | 'contextual' | 'ignored' | 'unclassifiable', per the D1 table: `⊢[fc] φ`
    / `(Plus)DerivationTree <fc> [] (…)` is closed; `Γ ⊢[fc] φ` /
    `(Plus)DerivationTree <fc> <ident> (…)` is contextual; anything naming neither `⊢` nor
    `DerivationTree` is not a judgment (ignored); anything else judgment-shaped is
    unclassifiable."""
    idx = rt.find("⊢[")
    if idx != -1:
        return "closed" if rt[:idx].strip() == "" else "contextual"
    m = DERIV_RE.match(rt.strip())
    if m:
        return "closed" if m.group(1) == "[]" else "contextual"
    if "⊢" not in rt and "DerivationTree" not in rt:
        return "ignored"
    return "unclassifiable"


def classify_decls(text):
    """[(name, keyword_line, class, result_type_or_reason)] for every declaration span of
    comment-masked `text`, read from the keyword line onward (never the docstring above
    it)."""
    lines = mask(text).split("\n")
    out = []
    for d in decl_spans(lines):
        joined = "\n".join(lines[d.line - 1:d.end])
        try:
            colon_idx, assign_idx = signature_bounds(joined)
        except ValueError as e:
            out.append((d.name, d.line, "unclassifiable", str(e)))
            continue
        rt = joined[colon_idx + 1:assign_idx].strip()
        out.append((d.name, d.line, classify_result_type(rt), rt))
    return out


def findings_of(text):
    """([(name, keyword_line, result_type)] of every contextual rule whose conclusion names
    a Boolean-family connective, [(name, keyword_line, reason)] of every unclassifiable
    span)."""
    found, broken = [], []
    for name, line, cls, rt in classify_decls(text):
        if cls == "unclassifiable":
            broken.append((name, line, rt))
        elif cls == "contextual" and BOOLEAN_RE.search(rt):
            found.append((name, line, rt))
    return found, broken


_FIXTURES = [
    # a clean contextual rule, TM notation -- no finding
    ("def r1 {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.allFuture := "
     "sorry\n", []),
    # a clean contextual rule, TM⁺ notation, wrapped -- no finding
    ("def r2 {Γ : PlusContext} (P : PlusFormula) (h : PlusDerivationTree fc Γ P.box) :\n"
     "    PlusDerivationTree fc Γ P.box.allPast := sorry\n", []),
    # a closed schema naming .imp, TM notation -- unconstrained, no finding
    ("def f1 (A : Formula) : ⊢[fc] A.box.imp A.allFuture.box := sorry\n", []),
    # a closed schema naming .imp, TM⁺ notation -- unconstrained, no finding
    ("def f2 (A : PlusFormula) : PlusDerivationTree fc [] (A.box.imp A.allFuture) := "
     "sorry\n", []),
    # a contextual rule concluding .imp -- finding
    ("def bad1 {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.imp "
     "A.allFuture := sorry\n", ["bad1"]),
    # a contextual rule concluding .and with no .imp anywhere -- finding (broad set, D3)
    ("def bad2 {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.and "
     "A.allFuture := sorry\n", ["bad2"]),
    # an implication in the PREMISE only -- no finding (D2, conclusion-keyed)
    ("def ok1 {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.imp A) : Γ ⊢[fc] A.box.allFuture "
     ":= sorry\n", []),
    # docstring prose containing → and ↔ -- masked, so no finding
    ("/-- prose with → and ↔ should not be read as code -/\n"
     "def ok2 {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.box) : Γ ⊢[fc] A.box.allFuture "
     ":= sorry\n", []),
    # a non-judgment declaration -- ignored, no finding
    ("private def atom : Formula := .atom (Atom.mkFresh \"\" 0)\n", []),
    # a wrapped multi-line signature whose conclusion sits on its own line -- no finding
    ("def wrapped {Γ : Context} (A : Formula) (h : Γ ⊢[fc] A.box) :\n"
     "    Γ ⊢[fc] A.box.allFuture :=\n  sorry\n", []),
]
bad = []
for src, want in _FIXTURES:
    found, broken = findings_of(src)
    got = sorted(n for n, _, _ in found)
    if got != sorted(want) or broken:
        bad.append((src, want, got, broken))
if bad:
    print(f"FAIL  C38  fixture self-test: {len(bad)} fixture(s) misjudged")
    for src, want, got, broken in bad:
        print(f"            {src.splitlines()[0][:70]!r}: expected {want}, got {got}"
              + (f", unclassifiable: {broken}" if broken else ""))
    sys.exit(2)

# --- the real (or, under C38_FILES, the self-test) scan ---
scanned = spans = 0
all_found, all_broken = [], []
census = {"closed": 0, "contextual": 0, "ignored": 0}
per_file = {}
for path in FILES:
    try:
        text = open(path, encoding="utf-8").read()
    except OSError:
        continue
    scanned += 1
    decls = classify_decls(text)
    spans += len(decls)
    per_file[path] = sum(1 for _, _, cls, _ in decls if cls == "contextual")
    for _, _, cls, _ in decls:
        if cls in census:
            census[cls] += 1
    found, broken = findings_of(text)
    all_found.extend((path, n, l, rt) for n, l, rt in found)
    all_broken.extend((path, n, l, rt) for n, l, rt in broken)

if scanned == 0 or spans == 0 or census["contextual"] == 0:
    print(f"FAIL  C38  the walk saw {scanned} file(s), {spans} span(s), "
          f"{census['contextual']} contextual rule(s) -- silence, not a pass "
          "(anti-silence guard)")
    sys.exit(2)
if all_broken:
    print(f"FAIL  C38  {len(all_broken)} unclassifiable declaration(s) -- the matcher "
          "cannot be trusted")
    for path, name, line, reason in all_broken:
        print(f"            {path}:{line} `{name}`: {reason}")
    sys.exit(2)

print(f"INFO  C38  census: {scanned} file(s), {spans} span(s) -- "
      f"{census['contextual']} contextual, {census['closed']} closed, "
      f"{census['ignored']} ignored -- "
      + ", ".join(f"{os.path.basename(p)} {c}" for p, c in per_file.items()))
if SELF_TEST_MODE:
    print("INFO  C38  self-test mode (C38_FILES override in effect) -- not a gate pass")

if all_found:
    print(f"FAIL  C38  {len(all_found)} contextual scope rule(s) whose conclusion names a "
          "Boolean-family connective")
    for path, name, line, rt in all_found:
        print(f"            {path}:{line} `{name}`: {rt}")
    sys.exit(1 if ENFORCE else 0)

if not SELF_TEST_MODE:
    print(f"PASS  C38  all {census['contextual']} contextual scope rule(s) across "
          f"{scanned} file(s) are pure (no Boolean-family connective in any conclusion)")
sys.exit(0)
C38EOF
C38_STATUS=$?
if [ "$C38_STATUS" -eq 2 ]; then
  # An untrustworthy scan is an error in EVERY mode.
  fail C38 "purity scan could not be trusted (exit 2; not suppressed by ENFORCE_C38=0)"
elif [ "$C38_STATUS" -ne 0 ]; then
  FAILURES=$((FAILURES + 1))
fi
echo

# ---------------------------------------------------------------------------
# C9-DOCS: task-number citations under docs/
#
# `.claude/rules/no-task-references-in-deliverables.md` binds docs/ exactly as it
# binds FormalSystem/, and docs/ now satisfies it: the citations that kept this soft
# (the deleted docs/development/PHASED_IMPLEMENTATION.md plus a dozen other files'
# residue) have all been cleared to durable anchors. Enforced from the outset, the
# same as C9 itself.
#
# Do not silently omit this check to keep the gate quiet, and do not flip the flag
# to 0 once it is 1. Clear the citations instead.
# ---------------------------------------------------------------------------
DOCS_TASK_REFS=$(grep -rniE --include='*.md' \
  '\b(tasks?[[:space:]]+#?[0-9]+|task-[0-9]+)\b|specs/[0-9]{3}_[A-Za-z0-9_]+' docs 2>/dev/null || true)
DOCS_TASK_REF_COUNT=$(printf '%s' "$DOCS_TASK_REFS" | grep -c . || true)
if [ "$DOCS_TASK_REF_COUNT" -eq 0 ]; then
  pass C9D "zero task-number citations under docs/"
else
  MSG="$DOCS_TASK_REF_COUNT task-number citation(s) under docs/ (use a durable anchor instead)"
  if [ "$ENFORCE_C9_DOCS" -eq 1 ]; then fail C9D "$MSG"; else soft C9D "$MSG (not yet enforced)"; fi
  printf '%s\n' "$DOCS_TASK_REFS" | cut -d: -f1 | sort | uniq -c | sort -rn | head -5 \
    | while IFS= read -r l; do note "$l"; done
  note "set ENFORCE_C9_DOCS=1 to make this exit-code-affecting once the citations are cleared"
fi
echo

# ---------------------------------------------------------------------------
echo "==========================================================="
if [ "$FAILURES" -eq 0 ]; then
  echo "ALL CHECKS PASSED"
  exit 0
else
  echo "$FAILURES CHECK GROUP(S) FAILED"
  exit 1
fi
