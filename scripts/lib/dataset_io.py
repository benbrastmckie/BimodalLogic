#!/usr/bin/env python3
"""Transparent reader for plain and zstd-compressed JSONL datasets.

WHY THIS EXISTS.  The large dataset tiers under `data/` outgrew the volume they live on:
`data/bmlogic-c7.jsonl` is 16.1 GiB raw against roughly 19 GB free on a 96%-full disk, so it is
held as `data/bmlogic-c7.jsonl.zst` (152 MiB, 108x) and the plain file is gone.  Every consumer
that hardcoded the plain path broke at once.  This module is the one place that knows a logical
`.jsonl` path may be stored as `.jsonl.zst`, so each call site keeps naming the path a human
would type and stops caring how the bytes are stored.

STREAMING IS MANDATORY, NOT PREFERRED.  Nothing here ever decompresses to a temporary file: the
free space on this volume cannot hold the raw c7 bytes, so a decompress-to-temp helper would be
a disk-full failure dressed up as a convenience.  Every route below is a forward line scan over
a pipe or an in-process decompressor.

THE EXIT STATUS IS THE POINT.  A naive `subprocess.Popen(["zstd", "-dc", path])` wrapper reads a
failed decompression as a short or empty dataset: the reader sees end-of-file, the caller reports
"0 records", and every downstream count is quietly wrong.  `open_dataset` therefore checks the
child's status on close and raises rather than returning a truncated stream.  The one status that
is NOT a failure is the SIGPIPE a deliberate early `break` produces (`-13` from
`Popen.returncode`, or `141` when the stream passes through a shell pipe) -- a caller that reads
five lines of a 1.6 M-record file is behaving correctly and must not be punished for it.

A `.zst` FILE THAT IS NOT ZSTD IS REFUSED BEFORE ANY ROUTE RUNS.  The exit status cannot catch
it: the CLI route needs `-f` to read through symlinks, and with `-f` zstd copies input that is
not a zstd frame to stdout unchanged and exits 0.  `open_dataset` therefore reads the first four
bytes itself and raises unless they are a zstd frame's magic number.

TWO DECOMPRESSION ROUTES, MEASURED NOT PREFERRED.  The `zstandard` package is the fast path when
present (no subprocess, no pipe); it is absent here and is deliberately NOT added to any
dependency manifest, so the `zstd` CLI (1.5.7 on PATH) is the working route.  Python 3.13 has no
stdlib zstd -- `compression.zstd` arrives in 3.14 -- which is why there is no third route.  When
neither route is available the failure is one clear error naming both, never an empty stream.

PUBLIC NAMES.  `resolve_dataset_path`, `dataset_exists`, `open_dataset`, `count_records`.  Every
`path` argument accepts `str` or `pathlib.Path`.  The name is `open_dataset`, not `load_dataset`:
`scripts/generate_dataset.py` already binds `load_dataset` at module scope, and reusing it would
invite a shadowing bug at the one call site that imports both.
"""

import io
import os
import shutil
import subprocess

__all__ = [
    "resolve_dataset_path",
    "dataset_exists",
    "open_dataset",
    "count_records",
]

ZSTD_SUFFIX = ".zst"

# The first four bytes of a zstd file: a standard frame's magic number, or a skippable frame's
# (0x184D2A50 through 0x184D2A5F, little-endian on disk).
_ZSTD_FRAME_MAGIC = b"\x28\xb5\x2f\xfd"
_ZSTD_SKIPPABLE_TAIL = b"\x2a\x4d\x18"

# Child statuses that are not failures.  0 is success; -13 is SIGPIPE as `Popen.returncode`
# reports it, and 141 is the same signal seen through a shell pipe (128 + 13).  A caller that
# breaks out of the iteration early produces exactly these, and must not see an exception.
_ACCEPTABLE_CHILD_STATUSES = (0, -13, 141)


def resolve_dataset_path(path):
    """Return the path that actually holds this dataset's bytes.

    `path` unchanged when it exists; otherwise `path + ".zst"` when THAT exists; otherwise `path`
    unchanged, so a caller's own "file not found" message still names the path the user asked
    for rather than a `.zst` sibling they never mentioned.
    """
    text = os.fspath(path)
    if os.path.exists(text):
        return text
    compressed = text + ZSTD_SUFFIX
    if os.path.exists(compressed):
        return compressed
    return text


def dataset_exists(path):
    """True when either the plain path or its `.zst` sibling exists on disk."""
    return os.path.exists(resolve_dataset_path(path))


class _DatasetStream:
    """A line-iterable text stream that checks its producer's exit status on close.

    Wraps whichever underlying reader `open_dataset` chose.  Usable both as a context manager
    (`with open_dataset(p) as f:`) and as a bare handle, so call sites keep their existing shape.
    """

    def __init__(self, stream, resolved, proc=None, extra_closers=()):
        self._stream = stream
        self._resolved = resolved
        self._proc = proc
        self._extra_closers = tuple(extra_closers)
        self._closed = False

    # -- stream protocol ------------------------------------------------------------------

    def __iter__(self):
        return iter(self._stream)

    def __next__(self):
        return next(self._stream)

    def read(self, *args):
        return self._stream.read(*args)

    def readline(self, *args):
        return self._stream.readline(*args)

    def readlines(self, *args):
        return self._stream.readlines(*args)

    @property
    def name(self):
        return self._resolved

    @property
    def closed(self):
        return self._closed

    # -- context-manager protocol ---------------------------------------------------------

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        # Close even when the body raised, but let that original exception win: a status check
        # that masks the caller's own traceback would hide the real failure.
        self.close(check_status=exc_type is None)
        return False

    # -- teardown -------------------------------------------------------------------------

    def close(self, check_status=True):
        if self._closed:
            return
        self._closed = True

        try:
            self._stream.close()
        except BrokenPipeError:
            # Expected on the SIGPIPE path: the child died while we were still holding the read
            # end.  Not a failure; the status check below is what decides.
            pass

        for closer in self._extra_closers:
            try:
                closer.close()
            except (BrokenPipeError, OSError):
                pass

        if self._proc is None:
            return

        status = self._proc.wait()
        if check_status and status not in _ACCEPTABLE_CHILD_STATUSES:
            raise RuntimeError(
                "zstd decompression of {} failed with exit status {} -- the stream read so far "
                "is incomplete and any count derived from it is wrong. See zstd's own message "
                "on stderr above.".format(self._resolved, status)
            )


def _open_zstandard(resolved):
    """In-process decompression via the `zstandard` package, or None when it is absent."""
    try:
        import zstandard  # noqa: F401  (presence is the whole test)
    except ImportError:
        return None

    binary = open(resolved, "rb")
    try:
        reader = zstandard.ZstdDecompressor().stream_reader(binary)
        text = io.TextIOWrapper(reader, encoding="utf-8")
    except Exception:
        binary.close()
        raise
    # No child process, so no status to check; the binary handle is closed behind the wrapper.
    return _DatasetStream(text, resolved, proc=None, extra_closers=(binary,))


def _open_zstd_cli(resolved):
    """Streamed decompression through the `zstd` CLI, or None when it is not on PATH."""
    if shutil.which("zstd") is None:
        return None

    # stderr is deliberately inherited rather than piped: zstd's own diagnostic is the most
    # useful thing a caller can see, and piping it without a reader risks a deadlock.
    #
    # `-f` IS REQUIRED, not defensive.  Without it `zstd` refuses to read a symbolic link --
    # "Warning : <path> is a symbolic link, ignoring", exit status 1 -- and `data/hf-dataset/data/`
    # is built entirely out of symlinks to the real datasets, so every read through that layer
    # would fail.  For `-dc` there is no output file, so `-f` cannot overwrite anything.  It does
    # have a second effect: with `-f`, input that is not a zstd frame is copied to stdout
    # unchanged with exit status 0.  `open_dataset` rules that input out by its magic number
    # before this function is reached.  The `zstandard` route above has neither problem, because
    # Python's `open()` follows symlinks and the decompressor rejects an unknown frame; the
    # asymmetry is the CLI's alone.
    proc = subprocess.Popen(
        ["zstd", "-dcqf", "--", resolved],
        stdout=subprocess.PIPE,
        text=True,
    )
    return _DatasetStream(proc.stdout, resolved, proc=proc)


def _is_zstd_frame(resolved):
    """Whether the file's first four bytes are a zstd frame's magic number."""
    with open(resolved, "rb") as binary:
        head = binary.read(4)
    if head == _ZSTD_FRAME_MAGIC:
        return True
    return len(head) == 4 and 0x50 <= head[0] <= 0x5F and head[1:] == _ZSTD_SKIPPABLE_TAIL


def open_dataset(path):
    """Open a dataset for line-wise reading, transparently handling `.jsonl` and `.jsonl.zst`.

    Returns a context manager that is also a bare line-iterable handle.  A plain path is a plain
    `open()`.  A `.zst` path prefers the `zstandard` package and falls back to the `zstd` CLI;
    when neither is available the failure is one clear error naming both routes.
    """
    resolved = resolve_dataset_path(path)

    if not resolved.endswith(ZSTD_SUFFIX):
        return _DatasetStream(open(resolved), resolved)

    # Checked here, for both routes, because the CLI route cannot be trusted to: `zstd -dcf`
    # copies an input that is not a zstd frame straight to stdout and exits 0, so a plain-text
    # file or a Git LFS pointer stored under a `.zst` name would be read as a short dataset and
    # counted.  The exit-status check on close never sees it.
    if not _is_zstd_frame(resolved):
        raise RuntimeError(
            "{} is named as a compressed dataset and does not begin with a zstd frame -- it is "
            "empty, plain text, or a pointer file. Refusing to read it: `zstd -f` would pass its "
            "bytes through unchanged, and they would be counted as records.".format(resolved)
        )

    stream = _open_zstandard(resolved)
    if stream is not None:
        return stream

    stream = _open_zstd_cli(resolved)
    if stream is not None:
        return stream

    raise RuntimeError(
        "cannot read compressed dataset {}: neither decompression route is available. "
        "Install the `zstandard` Python package (pip install zstandard) or put the `zstd` CLI "
        "on PATH (nixpkgs: zstd). Refusing to return an empty stream, which would be read as "
        "an empty dataset.".format(resolved)
    )


def count_records(path):
    """Count non-empty lines in one streamed pass, checking the producer's exit status.

    One pass, no temporary file: on this volume a 16.1 GiB decompression has nowhere to land.
    """
    total = 0
    with open_dataset(path) as handle:
        for line in handle:
            if line.strip():
                total += 1
    return total
