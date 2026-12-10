#!/usr/bin/env bash
# Runs check-tag.sh with the tag of this repo's version, which must pass, and
# with tags that don't match it, which must fail.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
check="$root/scripts/check-tag.sh"
version="$(jq -r .version "$root/.claude-plugin/plugin.json")"
failures=0

fail() {
	echo "FAIL: $1"
	failures=$((failures + 1))
}

"$check" "v$version" "$root" > /dev/null 2>&1 || fail "v$version: failed, want a pass"
for tag in "$version" "v$version.1" v0.0.0 "refs/tags/v$version"; do
	if "$check" "$tag" "$root" > /dev/null 2>&1; then
		fail "$tag: passed, want a failure"
	fi
done

if [ "$failures" -gt 0 ]; then
	exit 1
fi
echo "ok"
