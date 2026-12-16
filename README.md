# Gremlins plugin for coding agents

![CI](https://img.shields.io/github/actions/workflow/status/go-gremlins/gremlins-agent-plugin/ci.yml?logo=github)
![Release](https://img.shields.io/github/v/release/go-gremlins/gremlins-agent-plugin)
![License](https://img.shields.io/github/license/go-gremlins/gremlins-agent-plugin)

[Gremlins](https://gremlins.dev) is a mutation testing tool for Go: it makes small changes to your code, runs your
tests against each one, and reports the changes no test noticed. This plugin teaches a coding agent to act on that
report. It runs Gremlins on your change, writes a test for each mutant that LIVED, proves each test by rerunning that
mutant, and reports what it fixed and what it left alone, with the reason.

It works with Claude Code, Codex, Antigravity CLI and Cursor, from one skill: `skills/gremlins/SKILL.md`.

## Requirements

Gremlins 0.9.0 or later on the `PATH`; see [installing Gremlins](https://gremlins.dev/latest/install/). If it's
missing or older and [mise](https://mise.jdx.dev/) is available, the agent offers to install it with
`mise use -g github:go-gremlins/gremlins@latest` and waits for your answer. A build from source works too, but its
version can't be checked.

The code has to be in a git or jj repository.

## Install

### Claude Code

```text
/plugin marketplace add go-gremlins/gremlins-agent-plugin
/plugin install gremlins@gremlins
```

Third-party marketplaces don't update on their own. Run `claude plugin update gremlins@gremlins`, or turn on
auto-update for the marketplace in `/plugin`.

### Codex

```sh
codex plugin marketplace add go-gremlins/gremlins-agent-plugin
```

Then install Gremlins from the Plugins directory. Update with `codex plugin marketplace upgrade`.

### Antigravity CLI

```sh
agy plugin install https://github.com/go-gremlins/gremlins-agent-plugin
```

### Cursor

Open **Customize**, choose **Plugins**, then **From GitHub Repository**, and enter
`https://github.com/go-gremlins/gremlins-agent-plugin`.

## Use

Ask the agent whether your tests are good enough, or to run Gremlins on your change. In Claude Code you can also run
`/gremlins:gremlins`. The agent compares your change with the trunk, or with the revision you name.

To test the whole module, or only some packages, say so. The agent tells you how many mutants that is and asks before
starting, then reports the results by package and asks where to begin. If your change has nothing to test, it asks
whether to run on the whole module instead.

The agent changes only test files. If a new test fails against your code, it stops and tells you, because that's a
bug and fixing it is your call. The one exception is a `//nomutant:` directive in your code, which it adds only with a
reason a reviewer can check, and lists every one it adds.

[Using Gremlins with coding agents](https://gremlins.dev/latest/usage/agents/) explains the loop step by step, for
agents and scripts that don't use the plugin.

## Development

`scripts/check-manifests.sh` checks that the manifest of every agent names the plugin `gremlins`, carries the same
version and sets no `skills` field. CI runs it, `claude plugin validate`, ShellCheck, and a weekly link check. A pushed
`v*` tag must match that version (`scripts/check-tag.sh`).

The eval suite in `evals/` runs the skill in Claude Code with
[`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals), against small Go modules with planted
mutants. It costs model tokens, so it runs by hand before a release, with the `gremlins` binary to test:

```sh
evals/run.sh /path/to/gremlins --trust-plugin --no-publish --threshold 0.8
```

It needs Go and git, and has been run on macOS only. `evals/run.sh` and `evals/scaffold.sh` explain how they get
both past the eval sandbox.

## Verifying a release

Releases are immutable: once published, a release's tag can't be moved or deleted, and GitHub signs an attestation
that ties the tag to its commit. Agents install the plugin from that commit, so checking the attestation checks what
they run:

```sh
gh release verify v<version> --repo go-gremlins/gremlins-agent-plugin
```

## License

[Apache 2.0](LICENSE)
