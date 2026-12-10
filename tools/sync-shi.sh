#!/bin/sh
# Copy the public headers from a shi checkout into inst/include and record
# the shi commit they come from in DESCRIPTION (Config/shi/revision).
set -eu

if [ "$#" -ne 1 ] || [ ! -d "$1/include/tada/shi" ]; then
    echo "Usage: $0 <shi-checkout>" >&2
    exit 1
fi

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
shi=$(CDPATH= cd -- "$1" && pwd)

revision=$(git -C "$shi" rev-parse HEAD)
if [ -n "$(git -C "$shi" status --porcelain -- include)" ]; then
    echo "shi headers have uncommitted changes; commit them first" >&2
    exit 1
fi

rm -rf "$root/inst/include/tada"
mkdir -p "$root/inst/include"
cp -R "$shi/include/tada" "$root/inst/include/"

description="$root/DESCRIPTION"
grep -v '^Config/shi/revision:' "$description" > "$description.tmp"
echo "Config/shi/revision: $revision" >> "$description.tmp"
mv "$description.tmp" "$description"

echo "Synced headers from shi $revision"
