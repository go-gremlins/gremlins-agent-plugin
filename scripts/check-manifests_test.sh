#!/usr/bin/env bash
# Runs check-manifests.sh on this repo, which must pass, and on copies of it
# with one manifest broken at a time, which must fail and name the file.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
check="$root/scripts/check-manifests.sh"
failures=0

fail() {
	echo "FAIL: $1"
	failures=$((failures + 1))
}

# copy_repo puts the manifests and the skill of this repo in a temp dir.
copy_repo() {
	local dir
	dir="$(mktemp -d)"
	(cd "$root" && cp -R .claude-plugin .agents .antigravity-plugin .cursor-plugin plugin.json skills "$dir/")
	echo "$dir"
}

# expect_failure breaks <file> in a copy with the jq <filter> and checks that
# the checker fails and names the file.
expect_failure() {
	local name="$1" file="$2" filter="$3" dir out
	dir="$(copy_repo)"
	jq "$filter" "$dir/$file" > "$dir/tmp.json" && mv "$dir/tmp.json" "$dir/$file"
	if out="$("$check" "$dir" 2>&1)"; then
		fail "$name: passed, want a failure"
	elif ! grep -q "$file" <<< "$out"; then
		fail "$name: output doesn't name $file: $out"
	fi
	rm -rf "$dir"
}

if ! out="$("$check" "$root" 2>&1)"; then
	fail "this repo: $out"
fi

expect_failure "another version" .cursor-plugin/plugin.json '.version = "1.0.1"'
expect_failure "another name" plugin.json '.name = "gremlin"'
expect_failure "a skills field" .cursor-plugin/plugin.json '.skills = "./skills/"'
expect_failure "a renamed marketplace entry" .claude-plugin/marketplace.json '.plugins[0].name = "gremlin"'
expect_failure "a renamed marketplace" .cursor-plugin/marketplace.json '.name = "gremlin"'

dir="$(copy_repo)"
sed -i.bak 's/^name: gremlins$/name: gremlin/' "$dir/skills/gremlins/SKILL.md"
if "$check" "$dir" > /dev/null 2>&1; then
	fail "a renamed skill: passed, want a failure"
fi
rm -rf "$dir"

if [ "$failures" -gt 0 ]; then
	exit 1
fi
echo "ok"
