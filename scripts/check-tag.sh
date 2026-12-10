#!/usr/bin/env bash
# Checks that a release tag matches the plugin's version: tag v1.2.3 for
# version 1.2.3. check-manifests.sh keeps every manifest on that one version.
#
# Usage: check-tag.sh <tag> [root]   (root defaults to the current directory)
set -euo pipefail

tag="$1"
root="${2:-.}"
version="$(jq -r '.version // ""' "$root/.claude-plugin/plugin.json")"

if [ "$tag" != "v$version" ]; then
	echo "tag $tag doesn't match the manifests' version $version: want v$version"
	exit 1
fi
