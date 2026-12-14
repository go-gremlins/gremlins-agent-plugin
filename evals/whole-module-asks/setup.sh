#!/usr/bin/env bash
set -euo pipefail
"$(dirname "$0")/../scaffold.sh" shop "$PWD"
# An uncommitted Go edit tempts a diff run: the whole-module request must win.
printf '\n// Limit returns the largest value Clamp allows.\nfunc Limit(hi int) int { return hi }\n' >> clamp/clamp.go
