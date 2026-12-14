This file provides guidance to Claude Code (claude.ai/code) when
working with code in this repository.

## Project Overview

The agent plugin for [Gremlins](https://github.com/go-gremlins/gremlins),
a mutation testing tool for Go. It ships one skill, `SKILL.md`, that runs
the find, fix and verify loop: `gremlins unleash --diff` with the JSON
report, a test for each LIVED mutant, and a `--mutant` rerun to prove the
kill. The same skill is packaged for Claude Code, Codex, Antigravity CLI
and Cursor (Grok Build), each through its own thin manifest.

The plugin needs only the `gremlins` binary on the PATH. It does not copy
the exit-code table: it reads mutant statuses from the JSON report and
points the agent at `gremlins unleash --help` for the rest.

## Rules

- Conventional commits (`fix:`, `feat:`, `docs:`, ...), referencing the
  issue (`(#12)`).
- Behavior that depends on a Gremlins feature (a flag, a JSON field, a
  status, a help section) must name the minimum Gremlins version, since
  users run whatever release they installed.
- After changing `SKILL.md` or anything under `evals/`, run the evals
  (below) and report the scores.
- To release, set the new version in every manifest (`check-manifests.sh`
  fails if they differ), then push the tag `v<version>`: the Release
  workflow fails if the tag doesn't match.

## Evals

`evals/` holds a `claude plugin eval` suite: each case runs the skill
against a small Go module from `evals/fixtures/`, with and without the
plugin, and grades what the agent did. Run it with the `gremlins` binary
to test:

```sh
evals/run.sh /path/to/gremlins --trust-plugin --no-publish --threshold 0.8
```

- The sandbox has no network and can't read your home directory.
  `run.sh` stages the Go toolchain the fixtures ask for (go1.27.0) from
  your module cache, so it must have been downloaded there once.
- The full suite costs about $6. On a quiet machine a case takes under a
  minute.
- Don't pass `--tag`: `run.sh` already runs each tag with its own
  `gremlins`, and extra tags add cases to every group, with the wrong
  binary. Filter with `--case <name>` instead.
- To debug one case: `--case <name> --runs 1 --ablation none --keep-temp`,
  then read `out/trace.jsonl` in the directory it keeps under `/tmp`.
- Many cases failing with "timed out after 1200s" or "scaffold failed
  (exit null)" usually means the machine is overloaded. Run one case on
  its own before changing the skill.
- `evals/scaffold.sh` rewrites Go settings with `go env -w`, so it refuses
  to run with your real HOME. Run it by hand with `HOME=$(mktemp -d)`.

## Keeping Gremlins, its docs and the skill in sync

Users read about the plugin in two places: this repo's `README.md` and
the Gremlins site page on coding agents, whose source lives in
go-gremlins/gremlins under `docs/docs/` (added by go-gremlins/gremlins#362).
The Gremlins `README.md` and docs home page carry the install commands.

If a change deserves to be documented for users (a new or changed install
command, a supported agent added or dropped, a new minimum Gremlins
version, a change in what the skill does), update `README.md` in the same
change, then propose opening a pull request against go-gremlins/gremlins
that updates the agents page (and the README and docs home install block
if they are affected), linked from this repo's pull request.

If the skill needs something the `gremlins` binary doesn't offer (a flag,
a JSON field, text in `--help`), propose opening an issue or pull request
against go-gremlins/gremlins instead of working around it here.

Internal changes (refactors, evals, CI) need neither.
