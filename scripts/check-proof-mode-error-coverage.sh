#!/usr/bin/env bash
# ============================================================================
# check-proof-mode-error-coverage.sh
#
# Mechanical coverage gate over the diagnostic surface of the derivation proof
# mode. Every `throwError` / `throwErrorAt` site under
# FormalSystem/Automation/ProofMode/ and FormalSystem/Tactic/ must carry exactly
# one reviewed row in scripts/proof-mode-error-coverage-manifest.txt, and every
# COVERED row must be backed by a message-asserting `#guard_msgs` expectation
# that the check validates against the site's own message template.
#
# WHAT THIS CHECK ASSERTS
#   1. Site enumeration     -- every `throwError`/`throwErrorAt` occurrence in
#                              the in-scope files is enumerated and keyed.
#   2. One row per site     -- a site with no manifest row is a FAIL
#                              ("unreviewed diagnostic site").
#   3. One site per row     -- a row resolving to no site is a FAIL
#                              ("stale row"); so is a row whose declaration
#                              name no longer exists in the named file.
#   4. COVERED is earned    -- a COVERED row is validated by Tier A (a tagged
#                              fixture naming this exact site, whose pinned
#                              `error:` message fullmatches the site's
#                              template) or Tier B (the named legacy test file
#                              holds a `#guard_msgs` `error:` expectation that
#                              fullmatches this site's template AND fullmatches
#                              exactly one site in the whole in-scope corpus).
#   5. Non-COVERED is reasoned -- an UNREACHABLE or DYNAMIC row carries a
#                              reason and an anchor the check resolves.
#   6. Import closure       -- every Tests/BimodalTest/Automation/ProofMode/
#                              *.lean file is imported by
#                              Tests/BimodalTest/Automation/ProofModeTest.lean,
#                              so no family test file is silently uncompiled.
#
# WHAT THIS CHECK DOES NOT ASSERT
#   It never INFERS a disposition. The disposition column is recorded human
#   judgement, exactly as scripts/clause-shape-allowlist.txt states for its own
#   VERDICT column. An unreviewed site FAILs; the remedy is a reviewed row plus
#   a fixture, never an exemption. It also does not judge whether a pinned
#   message is the best wording -- only that the pin and the source agree.
#
#   It is NOT a substring matcher. Measurement showed substring matching
#   produces both false positives (a short message contained in a longer one)
#   and false negatives (an interpolation spanning a line continuation). The
#   matcher expands the site literal's backslash escapes, replaces each
#   top-level `{...}` interpolation with a non-greedy wildcard, and requires a
#   full match of the whole template against the whole pinned message.
#
# FILE FILTER (in scope)
#   FormalSystem/Automation/ProofMode/*.lean and FormalSystem/Tactic/*.lean --
#   exactly those two directories, named explicitly rather than reached by a
#   recursive glob. The second one hosts the views tier (`register_lview`,
#   `lunfold`, `lfold`), the position and polarity planner, and the operator
#   resolver both sit on, all of which a proof-mode invocation runs through.
#   FormalSystem/Automation/Tactics/ carries diagnostic sites of its own and is
#   EXCLUDED BY NAME: a recursive glob would grow the denominator by that tree
#   silently, and it belongs to a separate coverage record.
#
#   The expectation corpus is a SEPARATE tuple (EXPECTATION_ROOTS), deliberately
#   wider than the tag reader's own root: two of the views tier's messages have
#   been pinned in Tests/BimodalTest/Syntax/ since those files were written, and
#   that credit is real, while the tag reader and the import-closure check stay
#   anchored to Tests/BimodalTest/Automation/ alone.
#
# THE SITE KEY
#   A site is identified by the 4-tuple
#       (source file, enclosing declaration, occurrence ordinal, message template)
#   where the ordinal is the 1-based index of the site within its enclosing
#   declaration, in source order. No line number appears in any key: line
#   numbers move on every edit, so a line-anchored manifest would go stale on
#   unrelated changes.
#
#   The first three components are jointly unique, which is what lets the tag
#   below name a site in three fields. The fourth component, the message
#   template, is carried in the manifest row's last field and VALIDATED rather
#   than used to disambiguate: if a site's message is reworded without its row
#   being updated, the row is reported stale. Scoping the ordinal to the
#   declaration rather than to the (declaration, template) bucket is what buys
#   that -- a bucket-scoped ordinal needs the template to identify a site at
#   all, and so cannot also check it.
#
# THE TAG CONVENTION (Tier A)
#   A fixture in Tests/BimodalTest/Automation/ProofMode/ErrorTest.lean is bound
#   to its site by a tag comment on the line(s) immediately preceding its
#   `#guard_msgs`:
#       -- @site: Boolean.lean#applyBooleanRule#1
#   i.e. `<basename>#<declaration>#<ordinal>`. The tag is exact and injective
#   by construction -- one tag, one site -- regardless of how many sites share
#   a message. A tag naming no enumerated site is a FAIL.
#
# ADMISSION BAR FOR A NEW MANIFEST ROW
#   A row's ANCHOR must be a declaration name, a file-qualified `<path>#<name>`,
#   a file path, or a file path with a line span -- never a task-management
#   number and never a task-management path. Every anchor must resolve on the
#   tree. A non-COVERED
#   row additionally needs a REASON established by a compiled probe, not by a
#   reading of the source.
#
#   STANDING OBLIGATION: a later change that adds a `throwError` site to an
#   in-scope file -- under EITHER FormalSystem/Automation/ProofMode/ or
#   FormalSystem/Tactic/ -- adds its manifest row and its tagged fixture in the
#   SAME change. This check fails on the new site otherwise, which is the
#   intended behaviour -- no second backfill is ever needed.
#
# USAGE
#   bash scripts/check-proof-mode-error-coverage.sh              # the gate
#   bash scripts/check-proof-mode-error-coverage.sh --list-sites # enumeration only
#
# EXIT CODE CONTRACT
#   0 iff every enumerated site has a row, every row resolves, every COVERED
#   row passes its tier's validation, every non-COVERED row carries a reason
#   and a resolving anchor, and the import closure holds. Nonzero otherwise.
#   `--list-sites` is informational and exits 0 unless enumeration itself fails.
# ============================================================================
set -uo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root" || exit 1

exec python3 -I - "$@" <<'PYTHON_BODY'
import os
import re
import sys

# Both source directories whose diagnostic surface this check owns, named
# explicitly rather than reached by a recursive glob. Every consumer of this
# tuple iterates it: the site enumerator, the bare-declaration-name anchor walk,
# and the --list-sites banner.
SITE_DIRS = ("FormalSystem/Automation/ProofMode", "FormalSystem/Tactic")

# The test root the TAG READER and the IMPORT-CLOSURE check are anchored to.
# Deliberately narrower than EXPECTATION_ROOTS below: the proof-mode test
# directory, the aggregator and the fixture file are all derived from it by path
# join, so widening it would relocate the closure check to a directory that does
# not exist.
TEST_ROOT = "Tests/BimodalTest/Automation"
PROOFMODE_TEST_DIR = os.path.join(TEST_ROOT, "ProofMode")
AGGREGATOR = os.path.join(TEST_ROOT, "ProofModeTest.lean")
FIXTURE_FILE = os.path.join(PROOFMODE_TEST_DIR, "ErrorTest.lean")

# The EXPECTATION CORPUS: every tree swept for `#guard_msgs` expectations that
# can credit a site. Decoupled from TEST_ROOT above because two of the views
# tier's messages have been pinned in the Syntax-tree acceptance files since
# those files were written, and that credit is real -- but the tag reader and the
# import-closure check must stay on the Automation tree alone.
EXPECTATION_ROOTS = ("Tests/BimodalTest/Automation", "Tests/BimodalTest/Syntax")

MANIFEST = "scripts/proof-mode-error-coverage-manifest.txt"

# Excluded by name, never by glob accident. Carries diagnostic sites that belong
# to a separate coverage record.
EXCLUDED_DIRS = ("FormalSystem/Automation/Tactics",)

DISPOSITIONS = ("COVERED", "UNREACHABLE", "DYNAMIC")

DECL_RE = re.compile(
    r"^(?:@\[[^\]]*\]\s*)?"
    r"(?:(?:private|protected|partial|noncomputable|unsafe|scoped|local)\s+)*"
    r"(?P<kind>def|abbrev|theorem|lemma|instance|structure|inductive|class|"
    r"elab_rules|elab|macro_rules|macro|syntax|initialize|register_option)\b"
    r"\s*(?P<name>[A-Za-z_α-ω][^\s(\[{:]*)?"
)


def fail(msg):
    print("  FAIL: " + msg)


# ---------------------------------------------------------------------------
# Source reading: comment stripping and line-continuation joining
# ---------------------------------------------------------------------------


def strip_block_comments(text):
    """Blank out /- ... -/ blocks, preserving line structure and offsets.

    Docstrings (/-- ... -/) are blanked too: no diagnostic site lives inside
    one, and leaving them in lets prose containing the word throwError register
    as a site.
    """
    out = list(text)
    i, n, depth = 0, len(text), 0
    while i < n - 1:
        two = text[i : i + 2]
        if depth == 0 and two == "/-":
            depth = 1
            out[i] = out[i + 1] = " "
            i += 2
            continue
        if depth > 0:
            if two == "/-":
                depth += 1
                out[i] = out[i + 1] = " "
                i += 2
                continue
            if two == "-/":
                depth -= 1
                out[i] = out[i + 1] = " "
                i += 2
                continue
            if text[i] != "\n":
                out[i] = " "
            i += 1
            continue
        i += 1
    if depth > 0:
        # Unterminated block comment: blank the tail rather than guess.
        for j in range(i, n):
            if text[j] != "\n":
                out[j] = " "
    return "".join(out)


def read_source(path):
    with open(path, "r", encoding="utf-8") as handle:
        return handle.read()


# ---------------------------------------------------------------------------
# Brace-aware string-literal scanning
# ---------------------------------------------------------------------------


def scan_literal(text, start):
    r"""Scan a Lean string literal beginning at text[start] == '"'.

    Returns (raw_body, index_just_past_closing_quote) or (None, start) if the
    literal does not terminate.

    Brace awareness is load-bearing: a quote inside a `{...}` interpolation
    must NOT terminate the literal. Measured truncation without it at
    Carrying.lean's `{", ".intercalate sources.toList}` and at Temporal.lean's
    equivalent. Backslash line continuations (a trailing `\` before a newline,
    which consumes the following indentation) are joined here rather than in a
    separate pass, so the body comes back as one logical string.
    """
    assert text[start] == '"'
    i = start + 1
    n = len(text)
    depth = 0
    body = []
    while i < n:
        ch = text[i]
        if ch == "\\":
            if i + 1 >= n:
                return None, start
            nxt = text[i + 1]
            if nxt == "\n":
                # Gap escape: swallow the newline and the following indent.
                i += 2
                while i < n and text[i] in " \t":
                    i += 1
                continue
            body.append(ch)
            body.append(nxt)
            i += 2
            continue
        if ch == "{":
            depth += 1
            body.append(ch)
            i += 1
            continue
        if ch == "}":
            if depth > 0:
                depth -= 1
            body.append(ch)
            i += 1
            continue
        if ch == '"' and depth == 0:
            return "".join(body), i + 1
        body.append(ch)
        i += 1
    return None, start


def expand_escapes(raw):
    """Expand the backslash escapes Lean's string literals admit."""
    out = []
    i, n = 0, len(raw)
    simple = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'"}
    while i < n:
        ch = raw[i]
        if ch == "\\" and i + 1 < n:
            nxt = raw[i + 1]
            if nxt in simple:
                out.append(simple[nxt])
                i += 2
                continue
            out.append(nxt)
            i += 2
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def template_to_regex(raw):
    """Build a fullmatch regex from a site's raw message literal.

    Each top-level `{...}` interpolation becomes a non-greedy wildcard; every
    other character is matched literally. Escapes are expanded first, so a
    `\n` in the source pins a real newline in the message.
    """
    expanded = expand_escapes(raw)
    parts = []
    i, n = 0, len(expanded)
    depth = 0
    literal = []
    while i < n:
        ch = expanded[i]
        if ch == "{":
            if depth == 0:
                if literal:
                    parts.append(re.escape("".join(literal)))
                    literal = []
            depth += 1
            i += 1
            continue
        if ch == "}" and depth > 0:
            depth -= 1
            if depth == 0:
                parts.append("(?s:.*?)")
            i += 1
            continue
        if depth == 0:
            literal.append(ch)
        i += 1
    if literal:
        parts.append(re.escape("".join(literal)))
    if not parts:
        return None
    return re.compile("".join(parts), re.DOTALL)


# ---------------------------------------------------------------------------
# Site enumeration
# ---------------------------------------------------------------------------


class Site(object):
    def __init__(self, path, decl, line, raw, has_literal, form):
        self.path = path
        self.basename = os.path.basename(path)
        self.decl = decl
        self.line = line
        self.raw = raw
        self.has_literal = has_literal
        self.form = form
        self.ordinal = 0
        self.regex = template_to_regex(raw) if has_literal else None

    @property
    def key(self):
        return (self.basename, self.decl, self.ordinal)

    def label(self):
        return "%s#%s#%d (line %d)" % (
            self.basename,
            self.decl,
            self.ordinal,
            self.line,
        )


THROW_RE = re.compile(r"\bthrowError(At)?\b")


def declaration_index(text):
    """Map each line number to the enclosing top-level declaration's name."""
    spans = []
    for idx, line in enumerate(text.split("\n"), start=1):
        if line[:1] in (" ", "\t", "", "-"):
            # Only column-0 declarations open a new span.
            if not line.startswith("@["):
                continue
        match = DECL_RE.match(line)
        if not match:
            continue
        name = match.group("name")
        kind = match.group("kind")
        if not name or kind in ("elab_rules", "macro_rules", "syntax", "elab", "macro"):
            name = kind
        spans.append((idx, name))
    return spans


def declaration_at(spans, line):
    found = "<file scope>"
    for start, name in spans:
        if start <= line:
            found = name
        else:
            break
    return found


def enumerate_sites():
    paths = []
    for site_dir in SITE_DIRS:
        paths.extend(
            os.path.join(site_dir, name)
            for name in os.listdir(site_dir)
            if name.endswith(".lean")
        )
    paths = sorted(paths)
    for excluded in EXCLUDED_DIRS:
        paths = [p for p in paths if not p.startswith(excluded)]
    sites = []
    for path in paths:
        text = strip_block_comments(read_source(path))
        spans = declaration_index(text)
        for match in THROW_RE.finditer(text):
            line = text.count("\n", 0, match.start()) + 1
            form = "throwErrorAt" if match.group(1) else "throwError"
            cursor = match.end()
            n = len(text)
            if form == "throwErrorAt":
                # Skip the syntax-ref argument: one whitespace-delimited term.
                while cursor < n and text[cursor] in " \t":
                    cursor += 1
                while cursor < n and text[cursor] not in " \t\n":
                    cursor += 1
            while cursor < n and text[cursor] in " \t":
                cursor += 1
            if cursor < n and text[cursor] == '"':
                raw, _ = scan_literal(text, cursor)
                if raw is None:
                    sites.append(
                        Site(path, declaration_at(spans, line), line, "", False, form)
                    )
                    continue
                sites.append(
                    Site(path, declaration_at(spans, line), line, raw, True, form)
                )
            else:
                # No literal follows: the message is computed at run time (a
                # re-throw of a captured message, or a variable). No
                # message-template scheme can pin it.
                sites.append(
                    Site(path, declaration_at(spans, line), line, "", False, form)
                )
    buckets = {}
    for site in sites:
        bucket = (site.basename, site.decl)
        buckets[bucket] = buckets.get(bucket, 0) + 1
        site.ordinal = buckets[bucket]
    return sites


def normalize_template(raw):
    """Collapse whitespace runs so a recorded template survives re-wrapping.

    A message literal is frequently re-wrapped across a backslash continuation
    when surrounding code moves, which changes its source whitespace but not
    the message Lean emits. Comparing normalized forms makes a REWORDING stale
    while leaving a pure RE-WRAP green.
    """
    return " ".join(raw.split())


# ---------------------------------------------------------------------------
# Test corpus: #guard_msgs expectations and @site tags
# ---------------------------------------------------------------------------


class Expectation(object):
    def __init__(self, path, line, kind, message, tags):
        self.path = path
        self.basename = os.path.basename(path)
        self.line = line
        self.kind = kind
        self.message = message
        self.tags = tags


DOCSTRING_RE = re.compile(r"/--(.*?)-/", re.DOTALL)
TAG_RE = re.compile(r"--\s*@site:\s*([^\s#]+)#([^\s#]+)#(\d+)")
KIND_RE = re.compile(r"^(error|warning|info|trace)\s*:\s*", re.MULTILINE)


def test_files():
    collected = []
    for root in EXPECTATION_ROOTS:
        for dirpath, _dirnames, filenames in os.walk(root):
            for name in sorted(filenames):
                if name.endswith(".lean"):
                    collected.append(os.path.join(dirpath, name))
    return sorted(collected)


def read_expectations():
    """Every `#guard_msgs` docstring expectation in the test corpus.

    A docstring is attributed to a `#guard_msgs` only when the command follows
    it with nothing but whitespace, comments and `--`-tagged lines in between.
    The docstring is split on `---` separator lines (a single docstring can pin
    several messages), and each part's leading `error:` / `info:` kind marker is
    read off; only `error:` parts can credit a diagnostic site.
    """
    expectations = []
    for path in test_files():
        text = read_source(path)
        for match in DOCSTRING_RE.finditer(text):
            tail = text[match.end() :]
            gap_end = 0
            tags = []
            for raw_line in tail.split("\n"):
                stripped = raw_line.strip()
                if stripped == "":
                    gap_end += len(raw_line) + 1
                    continue
                if stripped.startswith("--"):
                    tag = TAG_RE.search(stripped)
                    if tag:
                        tags.append((tag.group(1), tag.group(2), int(tag.group(3))))
                    gap_end += len(raw_line) + 1
                    continue
                break
            rest = tail[gap_end:]
            if not rest.lstrip().startswith("#guard_msgs"):
                continue
            # Tags may equally precede the docstring; pick those up too.
            head = text[: match.start()]
            for raw_line in reversed(head.split("\n")[:-1]):
                stripped = raw_line.strip()
                if stripped == "":
                    continue
                if stripped.startswith("--"):
                    tag = TAG_RE.search(stripped)
                    if tag:
                        tags.append((tag.group(1), tag.group(2), int(tag.group(3))))
                    continue
                break
            line = text.count("\n", 0, match.start()) + 1
            body = match.group(1)
            parts = re.split(r"\n\s*---\s*(?=\n)", body)
            for part in parts:
                part = part.strip()
                if not part:
                    continue
                kind_match = KIND_RE.match(part)
                if kind_match:
                    kind = kind_match.group(1)
                    message = part[kind_match.end() :].strip()
                else:
                    kind = "unmarked"
                    message = part
                expectations.append(Expectation(path, line, kind, message, tags))
    return expectations


# ---------------------------------------------------------------------------
# Manifest
# ---------------------------------------------------------------------------


class Row(object):
    def __init__(
        self, lineno, source, decl, ordinal, disposition, anchor, note, template=None
    ):
        self.lineno = lineno
        self.source = source
        self.decl = decl
        self.ordinal = ordinal
        self.disposition = disposition
        self.anchor = anchor
        self.note = note
        # Only a non-COVERED row carries this: a COVERED row's own template IS
        # its last field. See the row grammar in the manifest preamble.
        self.template = template

    @property
    def key(self):
        return (self.source, self.decl, self.ordinal)


def read_manifest():
    if not os.path.exists(MANIFEST):
        return None, ["manifest not found at %s" % MANIFEST]
    rows = []
    problems = []
    with open(MANIFEST, "r", encoding="utf-8") as handle:
        for lineno, raw in enumerate(handle, start=1):
            line = raw.rstrip("\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            fields = [field.strip() for field in line.split("|")]
            if len(fields) not in (6, 7):
                problems.append(
                    "%s:%d: expected 6 or 7 `|`-separated fields, found %d"
                    % (MANIFEST, lineno, len(fields))
                )
                continue
            template = fields[6] if len(fields) == 7 else None
            source, decl, ordinal, disposition, anchor, note = fields[:6]
            if template is not None and disposition == "COVERED":
                problems.append(
                    "%s:%d: a COVERED row takes 6 fields, not 7 -- its own message template IS "
                    "its last field, and a second one would be validated twice against the same "
                    "source" % (MANIFEST, lineno)
                )
                continue
            if template is not None and not template:
                problems.append(
                    "%s:%d: the optional 7th field is present but empty -- omit it, or record "
                    "the site's message template in it" % (MANIFEST, lineno)
                )
                continue
            if disposition not in DISPOSITIONS:
                problems.append(
                    "%s:%d: disposition %r is not one of %s"
                    % (MANIFEST, lineno, disposition, "/".join(DISPOSITIONS))
                )
                continue
            if not ordinal.isdigit():
                problems.append(
                    "%s:%d: ordinal %r is not a positive integer"
                    % (MANIFEST, lineno, ordinal)
                )
                continue
            rows.append(
                Row(
                    lineno,
                    source,
                    decl,
                    int(ordinal),
                    disposition,
                    anchor,
                    note,
                    template,
                )
            )
    return rows, problems


# Lean identifiers admit `?`, `!` and `'`, none of which is a regex word character, so a
# `\b`-delimited search silently fails to resolve a name like `carryRule?`: the boundary after a
# non-word character never matches. The boundary is therefore written over Lean's own identifier
# continuation set instead. `.` is deliberately NOT in the set, so a bare member name still
# resolves inside its dotted declaration.
LEAN_IDENT_CHARS = r"A-Za-z0-9_'?!"


def lean_name_re(name):
    return re.compile(
        r"(?<![%s])%s(?![%s])" % (LEAN_IDENT_CHARS, re.escape(name), LEAN_IDENT_CHARS)
    )


def anchor_resolves(anchor):
    """A row anchor must be a real declaration, file, or file-qualified name.

    Accepted forms: `<path>`, `<path>#<name>`, `<path>#<line>-<line>`, and a
    bare declaration name (searched across the in-scope source tree).
    """
    anchor = anchor.strip()
    if not anchor:
        return False
    # Both patterns are written with a character class so that this file
    # contains no literal task-management reference of its own -- the same
    # admission bar it enforces applies to the enforcing script.
    if re.search(r"\bspec[s]/", anchor) or re.search(
        r"\btas[k]\s+[0-9]", anchor, re.IGNORECASE
    ):
        return False
    for piece in [p.strip() for p in anchor.split(",") if p.strip()]:
        if "#" in piece:
            path, name = piece.split("#", 1)
            if not os.path.exists(path):
                return False
            text = read_source(path)
            if re.match(r"^\d+(-\d+)?$", name):
                last = text.count("\n") + 1
                bounds = [int(x) for x in name.split("-")]
                if max(bounds) > last:
                    return False
                continue
            if not lean_name_re(name).search(text):
                return False
            continue
        if os.path.exists(piece):
            continue
        hit = False
        for site_dir in SITE_DIRS:
            for dirpath, _dirnames, filenames in os.walk(site_dir):
                for fname in filenames:
                    if not fname.endswith(".lean"):
                        continue
                    if lean_name_re(piece).search(
                        read_source(os.path.join(dirpath, fname))
                    ):
                        hit = True
                        break
                if hit:
                    break
            if hit:
                break
        if not hit:
            return False
    return True


# ---------------------------------------------------------------------------
# Import closure
# ---------------------------------------------------------------------------


def check_import_closure():
    problems = []
    if not os.path.isdir(PROOFMODE_TEST_DIR):
        return ["%s does not exist" % PROOFMODE_TEST_DIR]
    if not os.path.exists(AGGREGATOR):
        return ["%s does not exist" % AGGREGATOR]
    aggregator = read_source(AGGREGATOR)
    imported = set(
        re.findall(r"^import\s+([\w.]+)\s*$", aggregator, re.MULTILINE)
    )
    for name in sorted(os.listdir(PROOFMODE_TEST_DIR)):
        if not name.endswith(".lean"):
            continue
        module = "BimodalTest.Automation.ProofMode." + name[: -len(".lean")]
        if module not in imported:
            problems.append(
                "%s is not imported by %s (so it is never compiled); "
                "add `import %s`"
                % (os.path.join(PROOFMODE_TEST_DIR, name), AGGREGATOR, module)
            )
    return problems


# ---------------------------------------------------------------------------
# Reporting modes
# ---------------------------------------------------------------------------


def list_sites(sites):
    per_file = {}
    for site in sites:
        per_file.setdefault(site.basename, []).append(site)
    print(
        "=== in-scope diagnostic sites: %s ==="
        % ", ".join("%s/*.lean" % site_dir for site_dir in SITE_DIRS)
    )
    print()
    print("%-28s %6s" % ("file", "sites"))
    for name in sorted(per_file):
        print("%-28s %6d" % (name, len(per_file[name])))
    print("%-28s %6d" % ("TOTAL", len(sites)))
    print()
    dynamic = [s for s in sites if not s.has_literal]
    at_form = [s for s in sites if s.form == "throwErrorAt"]
    print("throwErrorAt form: %d" % len(at_form))
    for site in at_form:
        print("  %s" % site.label())
    print("no literal message (dynamic): %d" % len(dynamic))
    for site in dynamic:
        print("  %s" % site.label())
    print()
    print("=== full site list, keyed by (file, declaration, ordinal) ===")
    for site in sites:
        template = site.raw.replace("\n", " ") if site.has_literal else "<dynamic>"
        if len(template) > 96:
            template = template[:93] + "..."
        print("%-52s | %s" % ("%s#%s#%d" % site.key, template))
    return 0


def run_gate(sites):
    rc = 0
    expectations = read_expectations()
    error_expectations = [e for e in expectations if e.kind == "error"]

    # Tier A index: tag -> expectations carrying it.
    tagged = {}
    for exp in error_expectations:
        for tag in exp.tags:
            tagged.setdefault(tag, []).append(exp)

    by_key = {}
    for site in sites:
        by_key.setdefault(site.key, []).append(site)

    print("=== proof-mode diagnostic coverage ===")
    print()

    problems = []

    # An enumerated key must be unique -- the ordinal exists to guarantee it.
    for key, group in sorted(by_key.items()):
        if len(group) > 1:
            problems.append(
                "site key %s#%s#%d is not unique (%d sites share it) -- the "
                "enumerator's bucketing is wrong" % (key + (len(group),))
            )

    # A tag naming no enumerated site is a FAIL.
    for tag in sorted(tagged):
        if tag not in by_key:
            for exp in tagged[tag]:
                problems.append(
                    "%s:%d: @site tag %s#%s#%d names no enumerated site"
                    % ((exp.path, exp.line) + tag)
                )

    rows, manifest_problems = read_manifest()
    problems.extend(manifest_problems)
    if rows is None:
        for problem in problems:
            fail(problem)
        return 1

    rows_by_key = {}
    for row in rows:
        rows_by_key.setdefault(row.key, []).append(row)

    for key, group in sorted(rows_by_key.items()):
        if len(group) > 1:
            problems.append(
                "%s: %d rows share the key %s#%s#%d -- exactly one row per site"
                % ((MANIFEST, len(group)) + key)
            )

    # Direction 2: every row resolves to a real site, and its anchor resolves.
    for row in rows:
        if row.key not in by_key:
            problems.append(
                "%s:%d: STALE ROW -- %s#%s#%d resolves to no enumerated site"
                % ((MANIFEST, row.lineno) + row.key)
            )
            continue
        if not anchor_resolves(row.anchor):
            problems.append(
                "%s:%d: anchor %r does not resolve (or cites a "
                "task-management number or path)"
                % (MANIFEST, row.lineno, row.anchor)
            )
        if row.disposition != "COVERED" and not row.note.strip():
            problems.append(
                "%s:%d: %s row carries no reason"
                % (MANIFEST, row.lineno, row.disposition)
            )
        if row.disposition != "COVERED" and row.template is not None:
            # The 4th key component on a NON-COVERED row, validated exactly as a
            # COVERED row's is. Without this, ordinal drift that re-points a
            # non-COVERED row is silent: the row's REASON is prose the check does
            # not parse, so nothing it records is ever compared to the source.
            live = normalize_template(by_key[row.key][0].raw)
            recorded = normalize_template(row.template)
            if recorded != live:
                problems.append(
                    "%s:%d: STALE ROW -- %s#%s#%d's recorded message template no longer "
                    "matches the source. recorded: %r / source: %r"
                    % ((MANIFEST, row.lineno) + row.key + (recorded, live))
                )
        if row.disposition == "COVERED":
            # The 4th key component, validated rather than used to identify.
            live = normalize_template(by_key[row.key][0].raw)
            recorded = normalize_template(row.note)
            if recorded != live:
                problems.append(
                    "%s:%d: STALE ROW -- %s#%s#%d's recorded message template "
                    "no longer matches the source. recorded: %r / source: %r"
                    % ((MANIFEST, row.lineno) + row.key + (recorded, live))
                )

    # How many in-scope sites does a given pinned message fullmatch? Tier B
    # credit is sound only when the answer is exactly one.
    def matching_sites(message):
        return [
            site
            for site in sites
            if site.regex is not None and site.regex.fullmatch(message)
        ]

    covered = []
    unreachable = []
    dynamic = []
    uncovered = []

    for site in sites:
        group = rows_by_key.get(site.key)
        if not group:
            uncovered.append(site)
            problems.append(
                "UNREVIEWED DIAGNOSTIC SITE -- %s has no row in %s. Add a "
                "reviewed row and a tagged `#guard_msgs` fixture."
                % (site.label(), MANIFEST)
            )
            continue
        row = group[0]
        if row.disposition == "UNREACHABLE":
            unreachable.append(site)
            continue
        if row.disposition == "DYNAMIC":
            dynamic.append(site)
            continue

        # COVERED: earn it through Tier A or Tier B.
        if site.regex is None:
            problems.append(
                "%s:%d: %s is COVERED but has no literal message to pin -- a "
                "site with no literal is DYNAMIC"
                % (MANIFEST, row.lineno, site.label())
            )
            uncovered.append(site)
            continue

        tier_a = [
            exp
            for exp in tagged.get(site.key, [])
            if site.regex.fullmatch(exp.message)
        ]
        if tier_a:
            covered.append(site)
            continue
        if tagged.get(site.key):
            problems.append(
                "%s: a fixture tagged %s#%s#%d pins a message that does not "
                "match the site's template -- the pin and the source disagree"
                % ((FIXTURE_FILE,) + site.key)
            )
            uncovered.append(site)
            continue

        # Tier B: the named legacy file holds a message-injective expectation.
        anchor_paths = [
            piece.split("#", 1)[0].strip()
            for piece in row.anchor.split(",")
            if piece.strip()
        ]
        tier_b = None
        for exp in error_expectations:
            if exp.path not in anchor_paths and exp.basename not in [
                os.path.basename(p) for p in anchor_paths
            ]:
                continue
            if not site.regex.fullmatch(exp.message):
                continue
            if len(matching_sites(exp.message)) != 1:
                problems.append(
                    "%s:%d: %s cannot take untagged Tier-B credit -- the "
                    "expectation at %s:%d fullmatches %d in-scope sites, so "
                    "the credit is not injective. Re-pin it with a tagged "
                    "fixture in %s."
                    % (
                        MANIFEST,
                        row.lineno,
                        site.label(),
                        exp.path,
                        exp.line,
                        len(matching_sites(exp.message)),
                        FIXTURE_FILE,
                    )
                )
                continue
            tier_b = exp
            break
        if tier_b is not None:
            covered.append(site)
            continue
        problems.append(
            "%s:%d: %s is marked COVERED but no `#guard_msgs` `error:` "
            "expectation in %s fullmatches its message template"
            % (MANIFEST, row.lineno, site.label(), row.anchor or "<no anchor>")
        )
        uncovered.append(site)

    problems.extend(check_import_closure())

    print("  total in-scope sites : %d" % len(sites))
    print("  COVERED              : %d" % len(covered))
    print("  UNREACHABLE          : %d" % len(unreachable))
    print("  DYNAMIC              : %d" % len(dynamic))
    print("  uncovered            : %d" % len(uncovered))
    print()

    if uncovered:
        print("  remaining uncovered sites:")
        for site in uncovered:
            print("    %s" % site.label())
        print()

    if problems:
        rc = 1
        for problem in problems:
            fail(problem)
        print()
        print(
            "RESULT: FAIL (%d finding(s)) -- every in-scope diagnostic site "
            "needs one reviewed row and, when COVERED, a message-asserting "
            "`#guard_msgs` expectation." % len(problems)
        )
    else:
        print(
            "RESULT: PASS (%d site(s): %d COVERED, %d UNREACHABLE, %d DYNAMIC)"
            % (len(sites), len(covered), len(unreachable), len(dynamic))
        )
    return rc


def main(argv):
    args = argv[1:]
    if args and args[0] in ("-h", "--help"):
        print(__doc__ or "see the header of scripts/check-proof-mode-error-coverage.sh")
        return 0
    try:
        sites = enumerate_sites()
    except OSError as exc:
        print("  FAIL: cannot enumerate sites: %s" % exc)
        return 1
    if args and args[0] == "--list-sites":
        return list_sites(sites)
    if args:
        print("  FAIL: unknown argument %r" % args[0])
        return 2
    return run_gate(sites)


sys.exit(main(sys.argv))
PYTHON_BODY
