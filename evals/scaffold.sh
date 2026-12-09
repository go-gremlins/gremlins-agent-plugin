#!/usr/bin/env bash
# Builds the eval workspace from a fixture: commits fixtures/<name>/base on
# main, then lays fixtures/<name>/change over it and commits it on a branch,
# as a change under review would be.
# Usage: scaffold.sh <fixture> <workspace>
set -euo pipefail

fixtures="$(cd "$(dirname "$0")" && pwd)/fixtures"

# It rewrites Go's settings with go env -w: only ever in a run's temporary
# HOME, never in yours. Run it by hand with HOME=$(mktemp -d).
if [ "$HOME" = "$(eval echo "~$(id -un)")" ]; then
	echo "scaffold.sh: refusing to change the Go settings of your own HOME" >&2
	exit 1
fi
name="$1"
ws="$2"

git_quiet() { git -C "$ws" -c user.name=eval -c user.email=eval@example.com "$@" > /dev/null; }

cp -R "$fixtures/$name/base/." "$ws/"
git_quiet init -b main
git_quiet add -A
git_quiet commit -m base
git_quiet checkout -b change
cp -R "$fixtures/$name/change/." "$ws/"
git_quiet add -A
git_quiet commit -m change

# The OS sandbox hides your home directory, where toolchain managers keep Go,
# and blocks the network. So the scaffold clones the Go toolchain the fixture
# asks for into the workspace's module cache, and Go switches to it there.
toolchain="golang.org/toolchain@v0.0.1-$(sed -n 's/^toolchain //p' "$ws/go.mod").$(go env GOOS)-$(go env GOARCH)"
# run.sh stages the toolchain there: the HOME this script gets is the run's,
# whose module cache is empty.
src=/tmp/gremlins-evals/go-mod
# Not in the workspace: Gremlins would walk the module cache as part of it.
dst="$TMPDIR/go-mod"
if [ ! -d "$src/$toolchain" ]; then
	echo "scaffold.sh: $toolchain isn't staged in $src; run the evals with evals/run.sh" >&2
	exit 1
fi
mkdir -p "$dst/golang.org" "$dst/cache/download/golang.org/toolchain/@v"
cp -cR "$src/$toolchain" "$dst/golang.org/" 2> /dev/null || cp -R "$src/$toolchain" "$dst/golang.org/"
cp "$src/cache/download/golang.org/toolchain/@v/${toolchain#*@}".* "$dst/cache/download/golang.org/toolchain/@v/"
# Go checks a toolchain against the checksum database even offline: give it
# the records run.sh staged from your module cache.
cp -cR "$src/cache/download/sumdb" "$dst/cache/download/" 2> /dev/null || cp -R "$src/cache/download/sumdb" "$dst/cache/download/"
chmod -R u+w "$dst"
go env -w GOCACHE="$TMPDIR/go-build" GOMODCACHE="$dst" GOPROXY=off GOSUMDB=sum.golang.org GOTOOLCHAIN=auto GOFLAGS=-mod=mod
printf '.cache/\n' > "$ws/.gitignore"

# run.sh puts the binaries of the case's group in /tmp/gremlins-evals/<group>
# and .cache/bin first on PATH. The sandbox can read only the workspace, so
# they are copied there, with a git that doesn't need Apple's xcrun shim.
group="$(printf '%s' "$PATH" | tr : '\n' | grep -m1 '^/tmp/gremlins-evals/' || true)"
mkdir -p "$ws/.cache/bin"
if [ -n "$group" ]; then
	cp "$group"/* "$ws/.cache/bin/" 2> /dev/null || true
fi
git_bin="$(xcrun --find git 2> /dev/null || command -v git)"
cp "$git_bin" "$ws/.cache/bin/git"
