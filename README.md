# Teleos

A kit of separable parts for making a coding agent finish what it started.

Most of the time an agent stops mid-task it is not because the task is hard. It is
because it has hit one of three questions the repository cannot answer:

- *Am I allowed to do this?*
- *How do I know when it is done?*
- *What do I do with something I cannot resolve myself?*

Each part here answers one of those, in a form the agent reads without being asked.
The parts are deliberately independent so you can install two, work for a fortnight,
add a third, and see what changed.

## What is included

Teleos contains the templates, instructions and assembly script needed to use the
parts. Assembly works offline from a local copy, with Bash 3.2 or newer and standard
command-line utilities. Git is optional and only records the kit revision in the
installation manifest. There is no account, hosted service or companion project to
set up.

The stack recipes are hypothetical examples for projects using those tools. Choose
and adapt a recipe to your project's existing checks.

Treat the parts as a hypothesis to test. `EXPERIMENTS.md` explains how to measure
whether they help on your own work.

## The parts

| Part | Answers | Form |
|---|---|---|
| `1-check-gate` | Is this done? | a script entry, per stack |
| `2-blocked-work` | What do I do with what I cannot resolve? | `TODO.md` |
| `3-contracts` | What shape must this be? | `ARCHITECTURE.md` |
| `4-agreements` | Am I allowed? | a block inside `AGENTS.md` |
| `5-decisions` | Should I be doing this at all? | `DECISIONS.md` |
| `6-feedback-channel` | How does human judgement get back in? | `FEEDBACK-LOG.md` |

Part 4 is the substrate. It is the only one that goes in the file an agent reads
automatically, and it carries the pointer lines that make the other parts visible at
all. Install it with every combination, or the satellites sit unread.

Part 6 only earns its place on work a machine cannot fully check — anything graphical,
audible, or judged by taste. See `parts/1-check-gate/README.md` for how to tell.

## Using it

    ./assemble.sh --target ../my-project --stack python --parts 1,2,4

Then start an agent in that directory and describe the product you want. For example:

> Build a Python tool for solving number-substitution puzzles. I do not know which
> interface it should have; make it friendly to use.

Part 4 tells the agent to read the bundled startup procedure. It chooses reversible
defaults from your brief, fills the scaffold, applies the selected check-gate recipe
and continues building. You do not need a setup preamble or a preference questionnaire.

For a new project, the defaults are MIT licensing under the project owner's name,
a first commit containing `README.md` and the license, and a second containing the
completed scaffold and gate setup. Select a different bundled license at assembly
time with `--license Apache-2.0` or `--license BSD-3-Clause`. The choice is saved in
`.scaffold/manifest` and retained on later runs without the flag. The agent reads it
without needing a license instruction in the product prompt. Existing history,
licensing and project rules are preserved.

Read `ASSEMBLY.md` for installation and upgrades, or `EXPERIMENTS.md` for measuring
whether the parts help. Assembly checks run with `bash tests/assemble.sh`.

## Licence

MIT. See [LICENSE](LICENSE).
