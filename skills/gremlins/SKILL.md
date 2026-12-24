---
name: gremlins
description: Mutation-test a Go change, module or package with Gremlins, then write the tests that catch what the current tests miss, proving each one. Use when the user asks to run Gremlins, to mutation-test, to check whether their Go tests would actually catch bugs, or to kill surviving (LIVED) mutants; or when they ask whether the tests for a Go change are good enough.
---

# Gremlins: find, fix and verify

Gremlins changes the code a little at a time (a `<` becomes `<=`, a `+`
becomes `-`) and runs the tests against each change, called a mutant. A
mutant the tests catch is KILLED. One they don't catch LIVED: no test pins
that behaviour. Your job is to find the LIVED mutants of a change (or of the
module or packages the user names), write the tests that kill them, and
prove each kill by running it.

Everything you report comes from what Gremlins printed or wrote, never from
memory or reasoning.

## 1. Preflight

Run `gremlins --version`. It prints `gremlins version <version> <os>/<arch>`.
Compare versions number by number, not as text: 0.10.0 is newer than 0.9.0.

- **Command not found, or a release older than 0.9.0:** this needs
  Gremlins 0.9.0 or later. Tell the user, then:
  - If `mise` is on the PATH, ask whether to install it with
    `mise use -g github:go-gremlins/gremlins@latest`. Run that only after
    they say yes, then check `gremlins --version` again. If the shell still
    can't find it, run Gremlins as `mise exec -- gremlins` from then on. If
    they say no, stop.
  - Otherwise, don't install anything. Point them to
    https://gremlins.dev/latest/install/, which covers Homebrew
    (`brew tap go-gremlins/tap`, `brew trust go-gremlins/tap`, then
    `brew install --cask go-gremlins/tap/gremlins`), winget
    (`winget install GoGremlins.Gremlins`), Scoop, mise, Docker,
    `go install` and the release archives, and stop.
- **`dev`, or anything that isn't a release number:** a build from source.
  Go on, and say that its version couldn't be checked.

Also stop, and say why, if the directory isn't inside a Go module. A diff
run (step 2) also needs a git or jj repository: without one, ask whether to
run on the whole module instead, unless the user asked for a diff against
a base, in which case stop and say why. A jj repository that isn't
colocated with git needs `jj` on the PATH: Gremlins runs `jj diff` itself
(a colocated one falls back to git without it).

## 2. Pick the scope

- **The whole module or project:** if the user asks for it, run on the
  module root (`.` from the directory of `go.mod`).
- **Packages or paths the user names:** run on those. They must all be in
  the same module.
- **Otherwise, the change:** a diff run against a base, as below. This is
  the default.

A module or package run has no `--diff` and no base: skip to step 3.

For a diff run, use the revision the user named. Otherwise use the trunk:

- In a jj repository (`jj root` succeeds), pass the revision as written:
  `trunk()` by default, or `@-`, a change ID, a bookmark, quoted for the
  shell (`--diff 'trunk()'`). A remote branch is written `main@origin`, not
  `origin/main`. If `jj log --no-graph -r 'trunk()' -T commit_id` prints
  all zeros, `trunk()` is the root commit: there's no trunk.
- Otherwise, the default branch:
  `git symbolic-ref --short refs/remotes/origin/HEAD`, or `main` if that
  fails. If `main` doesn't exist either, there's no trunk.

With no trunk, don't stop: ask whether to run on the whole module instead,
or which base to use.

In a git repository, `--diff` compares against the merge base with that
revision and includes uncommitted and untracked files. In a jj repository,
it compares `fork_point(<base> | @)` with the working copy, and jj tracks
new files itself. Tell the user which scope you used, and for a diff run,
which base.

## 3. Run

Make a directory for the reports once, with
`mktemp -d "${TMPDIR:-/tmp}/gremlins.XXXXXX"`, and use it for every run in
this task. Gremlins removes the old report when a run starts, and writes a
new one for every run that reaches a verdict.

For a diff run:

```sh
gremlins unleash --silent --test-selection --diff <base> -o <dir>/report.json
```

For a module or package run, the paths take the place of `--diff`:

```sh
gremlins unleash --silent --test-selection <paths...> -o <dir>/report.json
```

A module can have far more mutants than a change: Gremlins' own module
takes 15 to 20 minutes. So before a module or package run, add `--dry-run`
to that command, with `-o <dir>/dry-run.json`. It counts the mutants
without running them: tell the user `mutants_runnable` and
`mutants_not_covered` from its report. The dry run also builds the test
map, which is why it can take minutes on a large module; the run reuses
it. Then stop and ask whether to start the run, even when the
count is small: asking for a scope isn't agreeing to its wait. Skip the
question only if the user already said to go ahead whatever the size.

Always pass `--silent`: it drops a line per mutant and the summary, which
are all in the JSON report, and keeps errors and the progress line.

Always pass `--test-selection`: it runs only the tests that reach each
mutant and fills `tests_run`. The first run builds a map of tests to lines
in the user cache directory; on a large module that takes minutes, and the
progress line starts only after it, so a long silence at the start is
expected. Later runs reuse the map.

A run can take longer than your command timeout. If you can run commands in
the background, do, and read its stderr: every 30 seconds Gremlins prints a
line like

```text
142/310 · 12m40s · killed 98 · lived 31 · timed out 2 · errored 1 · slowest 1m12s/2m40s engine/engine.go:212
```

- The first count keeps climbing: slow but healthy. Wait.
- `slowest` stays close to its deadline (the second time) while the count
  barely moves: timeouts are eating the run. Wait, and mention it.
- `slowest` is more than 10 seconds past its deadline: Gremlins is stuck.
  Stop the run and report the position it shows as a Gremlins bug.

Never edit any file while a run is in progress: Gremlins reads the source
as the run goes.

When it ends:

- **No report file:** Gremlins failed. Show its error and stop.
- **`baseline.status` is `failed`** (Gremlins 0.11.0 and later; an older
  one leaves no report): the tests fail, or don't build, on the code as it
  is, so no mutant was tested. Show `baseline.reason`, which names what
  failed, say that has to be fixed first, and stop.
- Otherwise the report's `verdict` says how the run was judged: `pass`,
  and `exit_code` and `reasons` when it didn't pass.
  - **`pass`, and every mutant is `SKIPPED`** (`mutants_skipped` equals
    `mutants_total`, 0 included): nothing was in scope. Say so, and don't
    call it a pass. Ask whether to run on the whole module instead, and
    don't start that run until they say yes.
  - **`pass`:** the run passed. Go on with the report.
  - **`exit_code` 20:** the diff changed Go files, but the run walked
    none of them. List the `diff.files` entries with `walked: false`, say
    none of the change was tested, and stop.
  - **Not `pass`:** show the `reasons` and go on with the report; the
    statuses say what to do. If the reasons don't say enough, run
    `gremlins unleash --help` and read what the `exit_code` means under
    "Exit codes".
  - **No `verdict`, but a `shard`** (Gremlins 0.11.0 and later): the run
    was given `--shard`, so it tested only its share of the mutants and
    exited 0 whatever its scores. Don't call it a pass. The run's verdict
    is in the report that `gremlins merge` makes from every shard's
    report. Go on with this one, and say its counts cover one share.

## 4. Triage

The report is JSON. Each `files[]` entry has a `file_name` and its
`mutations[]`, each with `id`, `status`, `type`, `line`, `column`,
`function`, `original`, `mutated`, `tests_run`, `killed_by` and
`coverage_reason`. When the status alone doesn't say why, `reason` does
(`timeout`, `memory_limit`, `signal`, `build_failed`, `not_in_diff`,
`suppressed`, ...), and `reason_detail` adds the specifics: the
`//nomutant` note, the signal, the memory used, the error, or the start
of go's output. Handle each mutant by its `status`:

| Status | What to do |
|---|---|
| `LIVED` | Needs a test. Step 5. |
| `NOT COVERED` | No test reaches it. Write one that does (step 5). A mutant outside a function body, such as `var limit = size * 2`, is reached by any test in its package. If `coverage_reason` says only a code change helps, don't make it: report it. If `reason` is `not_reached`, see below. |
| `TIMED OUT`, `RUN TIMED OUT` | Rerun it alone with `--mutant <id>` (step 6) before believing it. |
| `ERRORED` | Points to resources (memory, disk, too many workers), not tests; `reason` says what happened. Report it; don't write a test for it. If `reason` is `not_reached`, see below. |
| `FLAKY` | A kill that didn't repeat. Report the test as flaky. |
| `NOT VIABLE`, `SKIPPED` | Leave alone. Mention `reason` if you report them. |
| `EQUIVALENT` | Leave alone: it compiles to the same code as the original, so no test can kill it. Only `--detect-equivalent` gives this status (Gremlins 0.11.0 and later). |
| `KILLED` | Nothing to do. |

With `--schemata` (Gremlins 0.11.0 and later), which the project's
configuration can turn on, `reason` is `not_reached` when the mutant's tests
ran but its own code didn't:

- **`NOT COVERED`:** look for a condition that stops the evaluation before
  the mutant. Go counts coverage per block, so in `if a && b+1 > 0` the `+`
  counts as covered even when `a` is always false: write a test where `a`
  is true. If nothing stops it, a test that does reach the code wasn't among
  those picked, often because it's in another package: add one in the
  mutant's own package.
- **`ERRORED`:** a test failed before it got to the mutant, so the failure
  says nothing about it. Report that test, which the log names, and rerun
  the mutant alone with `--mutant <id>` (step 6).

After a module or package run, don't start fixing yet: give the counts
for each package (the directory of each `file_name`) and ask how to go on,
for example one package at a time, or only the ones they pick.

Fix every LIVED and NOT COVERED mutant in scope, not a sample: the whole
change, or the packages the user picked.

## 5. Write the test

For each mutant, read the code at `file_name:line`, the code before and
after the mutation (`original`, `mutated`, with a few lines around it), and
the function it's in.
`tests_run` lists the tests that reached the mutant and still passed
(`--test-selection` fills it): strengthen one of those first, or add a
test next to them.

- Only change test files (`_test.go`). If a new test fails against the
  current code, you've found a bug: stop and report it. Don't fix the code.
- Before keeping a test, ask: *what wrong implementation would pass this?*
  If the mutated line would, the test doesn't pin the behaviour yet. Assert
  exact values and boundaries, not just "no error".
- Follow the package's existing test style.

## 6. Prove it

```sh
gremlins unleash --silent --test-selection --mutant <id> -o <dir>/mutant.json
```

Exit code 0 means KILLED. Anything else: read the mutant's `status` in that
report. Don't argue that it's killed; run it. Exit code 22 means
EQUIVALENT (Gremlins 0.11.0 and later, with `--detect-equivalent`): no test
can kill it, so stop trying, leave it, and say why. When KILLED, its
`killed_by` names the tests that failed (as `<import path>.<test name>`,
like `tests_run`); a subtest shows as its top-level test. If yours isn't
among them, your test didn't do the killing: check that it reaches the
mutant and asserts what changed. `killed_by` can be absent, for example when a test
binary crashed; that's no reason to doubt the kill. Mutant IDs don't
change when you edit test files, so the same ID works after each attempt.

If a mutant survives two honest attempts and the mutated code gives the
same result as the original for every input, it's probably equivalent:
in `if a > b { return a }; return b`, turning `>` into `>=` changes nothing,
because `a == b` returns the same value either way. Leave it and say why.

## 7. Silencing a mutant

Only when a mutant can't or shouldn't be killed, and a human could check
your reason. The directive goes at the end of the line, with a colon, the
mutant's type and the reason. The type is spelled like its flag in
`gremlins unleash --help`: the report's `type` in lowercase, with hyphens
for underscores (`CONDITIONALS_BOUNDARY` is `conditionals-boundary`,
`INVERT_BITWISE_ASSIGNMENTS` is `invert-bitwise-assignments`):

```go
if a > b { //nomutant:conditionals-boundary a == b returns the same value either way
```

Never to raise the score. List every directive you add in your report.

## 8. Rerun the scope

When every mutant is handled, run step 3's command once more: the same
base, or the paths of the packages you fixed.

## 9. Report

- `test_efficacy`, `mutations_coverage`, `mutants_total`, `mutants_killed`,
  `mutants_lived` and `mutants_not_covered`, plus any of
  `mutants_not_viable`, `mutants_timed_out`, `mutants_run_timed_out`,
  `mutants_errored`, `mutants_flaky`, `mutants_equivalent` and
  `mutants_skipped` that isn't 0, copied from that last report. Don't
  round, compute or remember them.
- For a module or package run, each package's mutants by status, counted
  from the `files[]` entries of that report: the report has no
  per-package totals.
- The mutants you killed, each with the test that kills it, from
  `killed_by` in its `--mutant` report, or the test you wrote when
  `killed_by` is absent.
- The ones you left, each with the reason: `EQUIVALENT`, probably
  equivalent, not viable, needs a code change, resources, flaky.
- Any `//nomutant:` directive you added, with its reason.
- Any bug a new test found.
