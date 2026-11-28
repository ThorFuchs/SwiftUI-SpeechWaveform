#!/usr/bin/env bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
head=$(git rev-parse HEAD)
expected="${1:-$head}"
test "$head" = "$expected"
test -z "$(git status --porcelain)"
echo "commit=$head"
echo "tree=$(git rev-parse 'HEAD^{tree}')"
uname -sm
swift --version
if [[ "$(uname -s)" == Darwin ]]; then
    xcode-select -p
    xcodebuild -version
fi
scratch=$(mktemp -d "${TMPDIR:-/tmp}/speechwaveform.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
for config in debug release; do
    echo "=== $config ==="
    swift test --configuration "$config" --scratch-path "$scratch/build" 2>&1 | tee "$scratch/$config.log"
    grep -E 'Executed [0-9]+ tests?, with 0 failures' "$scratch/$config.log"
    if [[ "$(uname -s)" == Darwin ]]; then
        grep -E 'Test Case .*testPublicViewRendersAllPresets.*passed' "$scratch/$config.log"
    fi
done
test -z "$(git status --porcelain)"
echo "QUALIFICATION_PASS commit=$head"
