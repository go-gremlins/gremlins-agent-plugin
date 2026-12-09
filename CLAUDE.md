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
