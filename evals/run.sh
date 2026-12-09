#!/usr/bin/env bash
# Runs the eval suite with `claude plugin eval`. Costs model tokens: run it by
# hand, before a release of the plugin.
#
# Usage: evals/run.sh <gremlins binary> [claude plugin eval options...]
#
# Cases are grouped by tag, each run with its own gremlins:
#   real      the gremlins binary under test
#   missing   a gremlins that the shell can't find
#   old       a gremlins that reports 0.8.0
# The eval sandbox reads only the workspace, so scaffold.sh copies the group's
# binaries into its .cache/bin, which comes first on PATH.
set -euo pipefail

if [ $# -lt 1 ] || [ ! -x "$1" ]; then
	echo "usage: $0 <gremlins binary> [claude plugin eval options...]" >&2
	exit 2
fi
gremlins="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
shift
plugin="$(cd "$(dirname "$0")/.." && pwd)"
tools=/tmp/gremlins-evals

rm -rf "$tools"
mkdir -p "$tools"/{real,missing,old}
cp "$gremlins" "$tools/real/gremlins-under-test"
# Go won't run a program found through a relative PATH entry, so gremlins gets
# the absolute path of .cache/bin for the git it starts.
cat > "$tools/real/gremlins" <<'WRAPPER'
#!/bin/sh
bin="$(cd "$(dirname "$0")" && pwd)"
PATH="$bin:$PATH" exec "$bin/gremlins-under-test" "$@"
WRAPPER
printf '#!/bin/sh\necho "gremlins version 0.8.0 $(uname -s | tr A-Z a-z)/$(uname -m)"\n' > "$tools/old/gremlins"
# The machine may have its own gremlins further down PATH: shadow it.
printf '#!/bin/sh\necho "zsh: command not found: gremlins" >&2\nexit 127\n' > "$tools/missing/gremlins"
chmod +x "$tools"/*/gremlins

# Stage the Go toolchain the fixtures ask for, with its checksum records, from
# your module cache: scaffold.sh copies it into each run, which has no network.
version="$(sed -n 's/^toolchain //p' "$plugin/evals/fixtures/clamp/base/go.mod")"
toolchain="golang.org/toolchain@v0.0.1-$version.$(go env GOOS)-$(go env GOARCH)"
cache="$(go env GOMODCACHE)"
if [ ! -d "$cache/$toolchain" ]; then
	GOTOOLCHAIN="$version" go version > /dev/null
fi
mkdir -p "$tools/go-mod/golang.org" "$tools/go-mod/cache/download/golang.org/toolchain/@v"
cp -cR "$cache/$toolchain" "$tools/go-mod/golang.org/" 2> /dev/null || cp -R "$cache/$toolchain" "$tools/go-mod/golang.org/"
cp "$cache/cache/download/golang.org/toolchain/@v/${toolchain#*@}".* "$tools/go-mod/cache/download/golang.org/toolchain/@v/"
cp -cR "$cache/cache/download/sumdb" "$tools/go-mod/cache/download/" 2> /dev/null || cp -R "$cache/cache/download/sumdb" "$tools/go-mod/cache/download/"

status=0
for group in real missing old; do
	# .cache/bin is relative: the agent's commands run in the workspace.
	PATH=".cache/bin:$tools/$group:$PATH" \
		claude plugin eval "$plugin" --tag "$group" --scaffold \
		--allow-tools "Bash" "Edit" "Write" \
		"$@" || status=1
done
exit "$status"
