#!/usr/bin/env bash
# Builds the eval workspace from a fixture: commits fixtures/<name>/base on
# main, then lays fixtures/<name>/change over it and commits it on a branch,
# as a change under review would be.
# Usage: scaffold.sh <fixture> <workspace>
set -euo pipefail

fixtures="$(cd "$(dirname "$0")" && pwd)/fixtures"
# The fixtures ask for a newer Go than yours may be, and there is no network:
# the go below only reads settings, so it needn't switch.
export GOTOOLCHAIN=local

# It rewrites Go's settings with go env -w: only ever in a run's temporary
# HOME, never in yours. Run it by hand with HOME=$(mktemp -d).
home="$(cd "$HOME" && pwd -P)"
if [ "$home" = "$(cd "$(eval echo "~$(id -un)")" && pwd -P)" ]; then
	echo "scaffold.sh: refusing to change the Go settings of your own HOME" >&2
	exit 1
fi
# go env -w writes to GOENV, which GOENV or XDG_CONFIG_HOME can move out of HOME.
goenv="$(go env GOENV)"
case "$goenv" in
"${HOME%/}"/* | "$home"/*) ;;
*)
	echo "scaffold.sh: refusing to write Go settings to $goenv, outside HOME" >&2
	exit 1
	;;
esac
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
# and blocks the network. So the scaffold copies the Go toolchain the fixture
# asks for next to the workspace, and puts its go first on PATH (.cache/bin).
toolchain="golang.org/toolchain@v0.0.1-$(sed -n 's/^toolchain //p' "$ws/go.mod").$(go env GOOS)-$(go env GOARCH)"
# run.sh stages the toolchain there: the HOME this script gets is the run's,
# whose module cache is empty.
src=/tmp/gremlins-evals/go-mod
# Not in the workspace: Gremlins would walk the module cache as part of it.
dst="${TMPDIR:-/tmp}/go-mod"
if [ ! -d "$src/$toolchain" ]; then
	echo "scaffold.sh: $toolchain isn't staged in $src; run the evals with evals/run.sh" >&2
	exit 1
fi
mkdir -p "$dst/golang.org"
cp -cR "$src/$toolchain" "$dst/golang.org/" 2> /dev/null || cp -R "$src/$toolchain" "$dst/golang.org/"
chmod -R u+w "$dst"
go env -w GOCACHE="${TMPDIR:-/tmp}/go-build" GOMODCACHE="$dst" GOPROXY=off GOTOOLCHAIN=local GOFLAGS=-mod=mod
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
# A link, so that go finds its standard library from where the link points.
ln -s "$dst/$toolchain/bin/go" "$ws/.cache/bin/go"
