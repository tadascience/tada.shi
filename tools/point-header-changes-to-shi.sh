#!/bin/sh
# Reports the headers a pull request edits instead of syncing them from
# shi, as GitHub annotations and a job summary.
#
#   tools/point-header-changes-to-shi.sh <base commit>
set -eu

base=${1:?Usage: $0 <base commit>}
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"

# Headers equal to the recorded shi commit were synced, maybe from a shi
# commit that is not the tip of main: the check's own message covers it.
if tools/check-shi-headers.sh >/dev/null 2>&1; then
    exit 0
fi

changed=$(git diff --name-only "$base"...HEAD -- inst/include)
if [ -z "$changed" ]; then
    exit 0
fi

shi=https://github.com/tadascience/shi
for file in $changed; do
    echo "::error file=$file,title=Edit this header in shi::inst/include is copied from $shi. Submit the change as a pull request there; it then reaches tada.shi through tools/sync-shi.sh."
done

summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}
{
    echo "## Header changes belong in shi"
    echo
    echo "This pull request changes headers under \`inst/include\`, which tada.shi"
    echo "copies from [shi]($shi) and checks against the shi commit recorded in"
    echo "\`DESCRIPTION\`. Changes made here would be overwritten by the next sync."
    echo
    echo "1. Submit the change as a pull request to [tadascience/shi]($shi)."
    echo "2. Once it is merged, sync it here: \`tools/sync-shi.sh\`."
    echo
    echo "For changes to both repositories, see \"Joint work across shi and"
    echo "tada.shi\" in \`CONTRIBUTING.md\`."
    echo
    echo "Changed headers:"
    echo
    for file in $changed; do
        echo "- \`$file\`"
    done
} >>"$summary"
exit 1
