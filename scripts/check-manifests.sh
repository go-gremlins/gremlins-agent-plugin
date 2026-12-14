#!/usr/bin/env bash
# Checks that every agent's manifest describes the same plugin: it parses,
# names it (and its marketplace) gremlins, carries one shared version and sets
# no skills field (Cursor would replace the default skills/ folder with it).
# Also checks that the one skill exists under that name.
#
# Usage: check-manifests.sh [root]   (default: the current directory)
# Prints one "<file>: <problem>" line per problem and exits 1 if there is any.
set -euo pipefail

root="${1:-.}"
plugins=(.claude-plugin/plugin.json plugin.json .antigravity-plugin/plugin.json .cursor-plugin/plugin.json)
marketplaces=(.claude-plugin/marketplace.json .agents/plugins/marketplace.json .cursor-plugin/marketplace.json)
skill=skills/gremlins/SKILL.md
problems=0
version=""
version_from=""

problem() {
	echo "$1: $2"
	problems=$((problems + 1))
}

# check_version records the first version seen and reports any other one.
check_version() {
	local file="$1" v="$2"
	if [ -z "$version" ]; then
		version="$v"
		version_from="$file"
	elif [ "$v" != "$version" ]; then
		problem "$file" "version $v, but $version_from has $version"
	fi
}

for file in "${plugins[@]}"; do
	if ! jq -e . "$root/$file" > /dev/null 2>&1; then
		problem "$file" "missing or not valid JSON"
		continue
	fi
	name="$(jq -r '.name // ""' "$root/$file")"
	[ "$name" = gremlins ] || problem "$file" "name is \"$name\", want \"gremlins\""
	v="$(jq -r '.version // ""' "$root/$file")"
	if [ -z "$v" ]; then
		problem "$file" "no version"
	else
		check_version "$file" "$v"
	fi
	if jq -e 'has("skills")' "$root/$file" > /dev/null; then
		problem "$file" "sets skills; leave it out so skills/ is found by default"
	fi
done

for file in "${marketplaces[@]}"; do
	if ! jq -e . "$root/$file" > /dev/null 2>&1; then
		problem "$file" "missing or not valid JSON"
		continue
	fi
	# The install command gremlins@gremlins names the plugin, then the marketplace.
	name="$(jq -r '.name // ""' "$root/$file")"
	[ "$name" = gremlins ] || problem "$file" "marketplace name is \"$name\", want \"gremlins\""
	if ! jq -e '[.plugins[]? | select(.name == "gremlins")] | length == 1' "$root/$file" > /dev/null; then
		problem "$file" "want exactly one plugin entry named \"gremlins\""
	fi
	if jq -e 'any(.plugins[]?; has("skills"))' "$root/$file" > /dev/null; then
		problem "$file" "a plugin entry sets skills"
	fi
	while read -r v; do
		check_version "$file" "$v"
	done < <(jq -r '.plugins[]? | .version // empty' "$root/$file")
done

if [ ! -f "$root/$skill" ]; then
	problem "$skill" "missing"
elif ! grep -qx 'name: gremlins' < <(sed -n '2,/^---$/p' "$root/$skill"); then
	problem "$skill" "frontmatter lacks \"name: gremlins\""
fi

[ "$problems" -eq 0 ]
