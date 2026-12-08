<p><img src="docs/brand/logo.svg" width="80" height="80" alt="Teleos: six parts forming a T"></p>

# Teleos

Composable instructions that help coding agents finish and verify their work.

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
command-line utilities. In an existing Git repository it commits the installation
by default; `--no-commit` leaves the changes uncommitted. A plain directory stays
outside Git. There is no account, hosted service or companion project to set up.

The stack recipes are hypothetical examples for projects using those tools. Choose
and adapt a recipe to your project's existing checks.

Treat the parts as a hypothesis to test. `EXPERIMENTS.md` explains how to measure
whether they help on your own work.

## The parts

| Part | Answers | Form |
|---|---|---|
| `1-check-gate` | Is this done? | `docs/CHECK-GATE.md`, then a gate command |
| `2-blocked-work` | What do I do with what I cannot resolve? | `TODO.md` |
| `3-contracts` | What shape must this be? | `docs/ARCHITECTURE.md` |
| `4-agreements` | Am I allowed? | a block inside `AGENTS.md` |
| `5-decisions` | Should I be doing this at all? | `docs/DECISIONS.md` |
| `6-feedback-channel` | How does human judgement get back in? | `docs/FEEDBACK-LOG.md` |

Part 4 is the substrate. It is the only one that goes in the file an agent reads
automatically, and it carries the pointer lines that make the other parts visible at
all. Install it with every combination, or the satellites sit unread.

Part 6 only earns its place on work a machine cannot fully check — anything graphical,
audible, or judged by taste. See `parts/1-check-gate/README.md` for how to tell.

## Using it

    ./assemble.sh --target ../my-project --stack python --parts 1,2,4

The installer compares copied files with their templates: identical files are
reported as kept, differing files are skipped, and `--force` replaces differing
files without prompting. `--dry-run` previews the changes. Run `--help` for each
part's purpose and files.

Then start an agent in that directory and describe the product you want. For example:

> Build a Python tool for solving number-substitution puzzles. I do not know which
> interface it should have; make it friendly to use.

Part 4 tells the agent to read `docs/STARTUP.md`. It chooses reversible defaults from
your brief, fills the scaffold, applies the check gate and continues building. If
you omit `--stack`, `docs/CHECK-GATE.md` tells the agent to choose the stack and
supply appropriate commands. You do not need a setup preamble or a preference
questionnaire.

When no license exists, the installer creates `LICENSE`. MIT is the default;
select another bundled template with `--license Apache-2.0` or
`--license BSD-3-Clause`. Copyright attribution uses the target's configured Git
author name, or the global Git name in a plain directory. Use `--author "Your Name"`
to supply it explicitly, including when Git is unavailable.

Installation commits contain changed files. Kept or skipped files stay out of the
commit. The installer adds `/.scaffold/` to `.gitignore` for local installation
metadata; the startup and gate instructions remain in tracked `docs/` files so
they are available in a clone. Existing history and unrelated work are preserved.

Read `ASSEMBLY.md` for installation and upgrades, or `EXPERIMENTS.md` for measuring
whether the parts help. The integration tests require Git and Python 3.12, using
only its standard library:

    PYTHON=python3.12 bash tests/assemble.sh

Set `PYTHON` to an existing Python 3.12 virtualenv interpreter if needed. These are
test prerequisites; the installer itself still uses Bash and standard utilities.

## Licence

MIT. See [LICENSE](LICENSE).
