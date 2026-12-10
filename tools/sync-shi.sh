#!/bin/sh
# Copy the public headers of a shi branch from GitHub into inst/include and
# record the branch and commit in DESCRIPTION (Config/shi/ref and
# Config/shi/revision).
#
#   tools/sync-shi.sh                  # shi main
#   tools/sync-shi.sh --ref <branch>   # a shi branch, for joint work
#
# tada.shi main must be synced with shi main; CI enforces it.
set -eu

ref=main
while [ "$#" -gt 0 ]; do
    case "$1" in
        --ref) ref=${2:?--ref needs a branch name}; shift 2 ;;
        *) echo "Usage: $0 [--ref <shi-branch>]" >&2; exit 1 ;;
    esac
done

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
shi=$(mktemp -d)
trap 'rm -rf "$shi"' EXIT

git -C "$shi" init -q
git -C "$shi" fetch -q --depth 1 https://github.com/tadascience/shi "refs/heads/$ref"
git -C "$shi" checkout -q FETCH_HEAD
revision=$(git -C "$shi" rev-parse HEAD)
if [ ! -d "$shi/include/tada/shi" ]; then
    echo "shi $ref ($revision) has no include/tada/shi" >&2
    exit 1
fi

rm -rf "$root/inst/include/tada"
mkdir -p "$root/inst/include"
cp -R "$shi/include/tada" "$root/inst/include/"

description="$root/DESCRIPTION"
grep -v '^Config/shi/' "$description" > "$description.tmp"
printf 'Config/shi/ref: %s\nConfig/shi/revision: %s\n' "$ref" "$revision" >> "$description.tmp"
mv "$description.tmp" "$description"

echo "Synced headers from shi $ref ($revision)"
