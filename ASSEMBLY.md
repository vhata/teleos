# Assembly

How to get the parts into a repository, and how to turn a combination into a
template you can stamp out repeatedly.

## With the script

    ./assemble.sh --target ../my-project --parts 1,2,4 --stack rust

`--parts all` installs everything. `--dry-run` shows what would happen.
`--force` overwrites copied files, while preserving existing resident agreements.
The resident file defaults to
`AGENTS.md`; use `--resident FILE` to match the file your agent loads automatically.

Run the script with Bash 3.2 or newer and standard command-line utilities. All
templates are bundled here, so a plain local copy works offline. Git is optional;
without it, the manifest records the kit revision as `unknown`.

It is safe to re-run: existing files are skipped, and the resident block is not
appended twice.

The assembler copies the check-gate recipe to `.scaffold/check-gate-<stack>.md`.
With part 4 installed, the agent reads it during startup and applies it to your
project's build configuration. This needs the product brief and existing files, so
the copy step itself does not install dependencies or edit build files.

Part 4 also installs `.scaffold/startup.md`, `.scaffold/licensing.md` and the selected
license template. Its resident instructions point to licensing and startup before
any project placeholders.

### Choosing a new project's license

MIT is the default. Select another bundled license without an interactive prompt:

    ./assemble.sh --target ../my-project --parts all --stack python --license Apache-2.0

Supported identifiers are `MIT`, `Apache-2.0` and `BSD-3-Clause`. Their complete
templates are bundled, so startup needs no network access to obtain license text.
The assembler records the choice as `license=` in `.scaffold/manifest`. Omitting
the flag preserves a saved choice; a manifest without that field uses MIT. An
unsupported or malformed saved choice stops assembly before it writes files. An
explicit `--license` replaces the saved selection.

The selection governs new projects only. Existing license and copyright files are
preserved even with `--force`. Without part 4, the choice is recorded but automatic
license setup is not installed. Add part 4 when you want the agent to handle it.

## By hand

Four steps. The third is the one people skip.

**1. Copy the satellite files to the repo root.**

| Part | From | To |
|---|---|---|
| 2 | `parts/2-blocked-work/TODO.md` | `TODO.md` |
| 3 | `parts/3-contracts/ARCHITECTURE.md` | `ARCHITECTURE.md` |
| 5 | `parts/5-decisions/DECISIONS.md` | `DECISIONS.md` |
| 6 | `parts/6-feedback-channel/FEEDBACK-LOG.md` | `FEEDBACK-LOG.md` |

**2. Add the resident block.** Copy `parts/4-agreements/agreements.md` into
`AGENTS.md`, or the file your agent loads automatically — appended if the file
exists, as the whole file if it does not.
Copy `parts/4-agreements/startup.md`, `parts/4-agreements/licensing.md` and the
selected license template into `.scaffold/` under those same names. The template
filenames are listed in `licensing.md`. The resident block loads both guides.
Record the selected `parts`, `stack` (or `none`), `resident` and `license` in
`.scaffold/manifest` as `key=value` lines. Use `license=MIT` for the default.

**3. Splice the pointers.** The block has a `{{POINTERS}}` line in it. Replace that
line with `Read these first:`, a blank line, and the fragment from
`parts/4-agreements/pointers/` for each satellite you installed. If you installed
none, delete the `{{POINTERS}}` line.

Step 3 is what makes the other files visible. Skip it and you have a repo full of
documents the agent has never been told to open.

**4. Include the gate recipe** if part 1 is in the combination. Copy
`parts/1-check-gate/stacks/<your-stack>.md` to
`.scaffold/check-gate-<your-stack>.md` and add its path to the resident pointers.
The agent applies the recipe during startup. You can also apply
it yourself if you are assembling a fully prepared template.

## Then describe the product

Start the agent in the target directory and tell it what you want to build. The
startup procedure makes completing the scaffold part of that task. The agent fills
active `<...>` prompts from your brief and the repository, removes unused example
entries, records its choices and continues with implementation.

An undecided but reversible choice is the agent's to make. If you say you have no
interface preference and want the friendliest result, it selects a first interface
and explains why. Only missing facts or authority that prevent correct progress
need a question. The default workflow already permits local setup, checks and
commits; publishing, deployment and other consequential actions still need the
appropriate authorization.

A brand-new project uses the saved license choice under its owner's identity. Its
first commit is the short product README and license; the second is the completed
scaffold and gate setup. The first real behavior establishes meaningful tests, and
subsequent implementation commits must pass the gate. Existing history, licenses, user work
and explicit project rules take precedence. No history is rewritten during startup.

You can override these defaults in the resident file or in your request. You can
also complete the templates by hand; the startup procedure preserves completed
project-specific content.

## Making it a repo template

Once a combination works for you, stop assembling it by hand.

**1. Make a repo from an assembled, filled-in project.** Strip anything
project-specific back to the generic form, but keep the decisions you make the same
way every time — your commit conventions, your gate name, your house style.

**2. Put the stack's gate in it for real.** A template with a working
`make check` ready for the first feature is worth far more than one with instructions
for adding one. This is why one template per stack beats one template for everything.

**3. Keep a clean local template directory.** Copy its files into a new project
directory when you start work. Include hidden files such as `.scaffold/`, but leave
out any `.git/` directory so the new project starts with its own history.

**4. Keep a `{{POINTERS}}`-equivalent habit.** When you add a satellite to the
template later, add its pointer line in the same commit.

### One template or several

Several, split by stack, and only by stack. The per-stack difference is the gate and
a few style lines — everything else is identical, so the templates stay in sync
easily and diverge only where they must.

Resist splitting by project type beyond that. A "web app template" and an "API
template" will drift apart on things that had nothing to do with web or APIs.

### What cannot go in a template

The accrued knowledge. The upstream that 403s for three seconds after minting a key,
the test that is flaky only on CI, the build flag nobody remembers. Those are the
highest-value lines in any mature repo's resident block and not one of them could
have shipped in a template, because nobody had hit them yet.

What the template can carry is the *instruction to accrue* — the line in
`parts/4-agreements/agreements.md` under "Keeping this current". That sentence is
the mechanism. Everything it collects comes later, per project, for free.

## Updating a repo that already has parts installed

Re-run `assemble.sh` with the full set of parts you want to use. Existing files are
preserved. An older resident block without a startup pointer gets the startup
instructions prepended, so the next agent session discovers setup without another
prompt. Completed agreements are preserved, and repeated runs do not duplicate the
startup instructions.

Older installations with an MIT-only startup guide gain a licensing-guide pointer
before that procedure. The saved selection overrides the old default without
overwriting a customized startup guide. A changed selection installs its own
template; older templates can remain alongside it and are not used for that choice.

Pointers to newly added satellites still need adding when the resident block already
exists. Add the new pointer line by hand, or let the agent do it:

> Add the pointer line for `DECISIONS.md` from the kit to the "Read these first"
> list in AGENTS.md.

`.scaffold/manifest` records what was installed and when. Update the `parts=` line
yourself if you add one by hand, otherwise your experiment log will lie to you.

## Removing a part

Delete the file and delete its pointer line. Both. A pointer to a file that is not
there is worse than either problem alone — the agent goes looking, finds nothing,
and now has a reason to ask you about it.
