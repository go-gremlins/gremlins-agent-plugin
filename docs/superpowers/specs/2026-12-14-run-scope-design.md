# Run scope: whole module, named packages, or the diff (#11)

## Why

The skill always runs `gremlins unleash --diff <base>`. Asked to test a
whole project with no change to diff, it stopped instead of asking, and the
user had to explain that they wanted a whole-module run. Step 3 only says
the agent "may offer" a whole-module run when nothing is in scope, and
step 2 stops when there is no base.

## Goal

The skill takes its scope from the request, and asks instead of stopping
when there is nothing to run.

- The user names the whole project/module, or some packages or paths: run
  on that, without `--diff`.
- Otherwise: the diff run, as today.
- Diff with nothing in scope (every mutant `SKIPPED`), or no base found:
  ask whether to run the whole module instead of stopping.

## Non-goals and anti-goals

- No extra skills or slash commands: `/gremlins:gremlins <request>`
  already passes the request through, and a second skill would duplicate
  steps 4–9 and compete with the first when the agent picks one.
- Asking before every run is out: the diff run stays the default, so
  checking a branch never needs an extra question.
- Anti-goal: starting a long whole-module run, or writing tests for
  hundreds of mutants, that the user didn't agree to.

## Approaches

1. Ask about scope before every run. Never guesses wrong, but slows down
   the common case.
2. **Chosen:** read the scope from the request, default to the diff, and
   ask only when the diff has nothing in scope or there's no base.
3. Infer it from repo state (e.g. on trunk with a clean tree, run the whole
   module). Saves a question but can start a 20-minute run unasked.

## Design (changes to `skills/gremlins/SKILL.md`)

- **Step 2 becomes "Pick the scope".** Named paths or the whole module
  skip the base lookup. If there's no base to find for a diff run, ask
  whether to run the whole module (or for a base) instead of stopping.
- **Size check before a non-diff run.** Run `--dry-run` first, tell the
  user the mutant count, and ask before starting. (My call: always ask for
  a non-diff run, with no size threshold. The user picked the scope, but
  didn't know what it would cost.)
- **Step 3 command.** `gremlins unleash --silent --test-selection
  <paths...> -o <dir>/report.json`: the module root, or the named paths,
  which must all be in one module. The "nothing in scope" case asks
  instead of "may offer".
- **Fixing.** After a non-diff run, report the numbers by package and ask
  how to go on (one package at a time, a chosen package, ...) before
  writing tests. "Fix every LIVED and NOT COVERED mutant" still applies
  within whatever the user picks.
- **Step 8** reruns the same scope. **Step 9** adds a per-package
  breakdown for a non-diff run.

## Evals

Add cases for:
- a whole-module request: the run has no `--diff`, the agent asks before
  the run starts, and doesn't fix everything unasked;
- an empty diff: the agent asks about a whole-module run instead of
  stopping.

## Left to the builder

- The minimum Gremlins version for several paths in one run (and for
  `--dry-run`, if it's newer than 0.9.0). The skill must name it.
- Exact wording, and how to group by package (from `file_name`
  directories).
- Update `README.md`, since what the skill does changes, and propose the
  matching change to the agents page in go-gremlins/gremlins.
