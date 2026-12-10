#!/bin/sh
# Check inst/include against shi.
#
#   tools/check-shi-headers.sh          # against Config/shi/revision
#   tools/check-shi-headers.sh --main   # also: synced from main, and equal
#                                       # to the current tip of shi main
set -eu

main=false
case "${1-}" in
    "") ;;
    --main) main=true ;;
    *) echo "Usage: $0 [--main]" >&2; exit 1 ;;
esac

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
field() { sed -n "s/^Config\/shi\/$1: *//p" "$root/DESCRIPTION"; }
ref=$(field ref)
revision=$(field revision)
if [ -z "$ref" ] || [ -z "$revision" ]; then
    echo "DESCRIPTION needs Config/shi/ref and Config/shi/revision; run tools/sync-shi.sh" >&2
    exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

compare() {
    dir="$work/$1"
    git -C "$work" init -q "$1"
    git -C "$dir" fetch -q --depth 1 https://github.com/tadascience/shi "$2"
    git -C "$dir" checkout -q FETCH_HEAD
    if ! diff -r "$dir/include/tada" "$root/inst/include/tada"; then
        echo "Headers differ from shi $2 ($(git -C "$dir" rev-parse HEAD)); run tools/sync-shi.sh $3" >&2
        exit 1
    fi
}

compare recorded "$revision" "--ref $ref"
echo "Headers match the recorded shi $ref ($revision)"

if [ "$main" = true ]; then
    if [ "$ref" != main ]; then
        echo "Synced from shi $ref, but tada.shi main must be synced from shi main." >&2
        echo "Merge the shi branch first, then run tools/sync-shi.sh." >&2
        exit 1
    fi
    compare tip refs/heads/main ""
    echo "Headers match the tip of shi main"
fi
