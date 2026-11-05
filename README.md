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

    ./assemble.sh --target ../my-project --stack rust --parts 1,2,4

Read `ASSEMBLY.md` for what that does and how to do it by hand. Read
`EXPERIMENTS.md` before you install anything, so you have a baseline to compare to.

## Licence

MIT. See [LICENSE](LICENSE).
