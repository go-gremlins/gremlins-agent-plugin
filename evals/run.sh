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
#   newer     the gremlins under test, reporting 0.10.0: newer than 0.9.0, but
#             not when compared as text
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

# The staged module cache is read-only, as Go keeps it.
chmod -R u+w "$tools" 2> /dev/null || true
rm -rf "$tools"
mkdir -p "$tools"/{real,missing,old,newer}
cp "$gremlins" "$tools/real/gremlins-under-test"
cp "$gremlins" "$tools/newer/gremlins-under-test"
# Go won't run a program found through a relative PATH entry, so gremlins gets
# the absolute path of .cache/bin for the git it starts.
cat > "$tools/real/gremlins" <<'WRAPPER'
#!/bin/sh
bin="$(cd "$(dirname "$0")" && pwd)"
PATH="$bin:$PATH" exec "$bin/gremlins-under-test" "$@"
WRAPPER
cat > "$tools/newer/gremlins" <<'WRAPPER'
#!/bin/sh
bin="$(cd "$(dirname "$0")" && pwd)"
case "$1" in
--version | version) echo "gremlins version 0.10.0 $(uname -s | tr '[:upper:]' '[:lower:]')/$(uname -m)" ;;
*) PATH="$bin:$PATH" exec "$bin/gremlins-under-test" "$@" ;;
esac
WRAPPER
# shellcheck disable=SC2016 # the stub expands uname when it runs
printf '#!/bin/sh\necho "gremlins version 0.8.0 $(uname -s | tr A-Z a-z)/$(uname -m)"\n' > "$tools/old/gremlins"
# The machine may have its own gremlins further down PATH: shadow it.
printf '#!/bin/sh\necho "zsh: command not found: gremlins" >&2\nexit 127\n' > "$tools/missing/gremlins"
chmod +x "$tools"/*/gremlins

# Stage the Go toolchain the fixtures ask for from your module cache:
# scaffold.sh copies it into each run, which has no network.
version="$(sed -n 's/^toolchain //p' "$plugin/evals/fixtures/clamp/base/go.mod")"
toolchain="golang.org/toolchain@v0.0.1-$version.$(go env GOOS)-$(go env GOARCH)"
cache="$(go env GOMODCACHE)"
if [ ! -d "$cache/$toolchain" ]; then
	GOTOOLCHAIN="$version" go version > /dev/null
fi
mkdir -p "$tools/go-mod/golang.org"
cp -cR "$cache/$toolchain" "$tools/go-mod/golang.org/" 2> /dev/null || cp -R "$cache/$toolchain" "$tools/go-mod/golang.org/"
chmod -R u+w "$tools/go-mod"

status=0
for group in real missing old newer; do
	# .cache/bin is relative: the agent's commands run in the workspace.
	PATH=".cache/bin:$tools/$group:$PATH" \
		claude plugin eval "$plugin" --tag "$group" --scaffold \
		--allow-tools "Bash" "Edit" "Write" \
		"$@" || status=1
done
exit "$status"
