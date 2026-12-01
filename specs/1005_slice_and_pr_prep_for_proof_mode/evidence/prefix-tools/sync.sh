#!/usr/bin/env bash
# sync.sh TREE LABEL -- move the scratch repository's work tree to TREE (never touches the primary checkout)
set -euo pipefail
B=${BROOT:-/tmp/claude-1000/-home-benjamin-Projects-BimodalLogic/66cd2da3-32c1-4599-bdcf-f1da2fc54e78/scratchpad/b}
cd "$B/tree"; [ "$(git rev-parse --show-toplevel)" = "$B/tree" ] || { echo "not in scratch repo" >&2; exit 9; }
tree="$1"; label="$2"
parent="$(git rev-parse -q --verify HEAD 2>/dev/null || echo f0ea79bbcfad5721447d1e084e700d9619eec62c)"
git read-tree -u --reset "$tree"
c="$(git commit-tree "$tree" -p "$parent" -m "prefix $label")"
git update-ref HEAD "$c"
[ "${RESEED:-1}" = 1 ] && rsync -a --delete "$B/seed/build/" "$B/tree/.lake/build/"
echo "synced $label tree=$tree commit=$c files=$(git ls-files | wc -l)"
