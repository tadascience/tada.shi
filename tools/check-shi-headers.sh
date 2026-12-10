#!/bin/sh
# Check that inst/include matches the shi commit recorded in DESCRIPTION.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
revision=$(sed -n 's/^Config\/shi\/revision: *//p' "$root/DESCRIPTION")
if [ -z "$revision" ]; then
    echo "DESCRIPTION has no Config/shi/revision" >&2
    exit 1
fi

shi=$(mktemp -d)
trap 'rm -rf "$shi"' EXIT
git -C "$shi" init -q
git -C "$shi" fetch -q --depth 1 https://github.com/tadascience/shi "$revision"
git -C "$shi" checkout -q FETCH_HEAD

diff -r "$shi/include/tada" "$root/inst/include/tada"
echo "Headers match shi $revision"
