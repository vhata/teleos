# Assembly

How to get the parts into a repository, and how to turn a combination into a
template you can stamp out repeatedly.

## With the script

    ./assemble.sh --target ../my-project --parts 1,2,4 --stack rust

`--parts all` installs everything. `--dry-run` shows what would happen.
`--force` overwrites files that already exist. The resident file defaults to
`AGENTS.md`; use `--resident FILE` to match the file your agent loads automatically.

Run the script with Bash 3.2 or newer and standard command-line utilities. All
templates are bundled here, so a plain local copy works offline. Git is optional;
without it, the manifest records the kit revision as `unknown`.

It is safe to re-run: existing files are skipped, and the resident block is not
appended twice.

What it does **not** do is apply the check gate. That part edits `package.json`,
`Makefile`, `pyproject.toml` — files that are yours and may already have content.
The recipe is dropped at `.scaffold/check-gate-<stack>.md` for you to apply. Its tools
are examples for the target project; assembly does not install or run them.

## By hand

Three steps. The third is the one people skip.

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

**3. Splice the pointers.** The block has a `{{POINTERS}}` line in it. Replace that
line with `Read these first:`, a blank line, and the fragment from
`parts/4-agreements/pointers/` for each satellite you installed. If you installed
none, delete the `{{POINTERS}}` line.

Step 3 is what makes the other files visible. Skip it and you have a repo full of
documents the agent has never been told to open.

**4. Apply the check gate** if part 1 is in the combination: open
`parts/1-check-gate/stacks/<your-stack>.md` and follow it.

## Then fill in the placeholders

Every `<...>` in the installed files is a prompt to you, not content. An agent
reading `<The decision, as a statement rather than a topic>` will treat it as a real
instruction, because it has no way to know otherwise.

An empty scaffold is worse than no scaffold. It costs the same to read, and it lies.

Budget twenty minutes. The parts that genuinely need thought:

- the irreversible act, and whether permission is pre-granted
- what the gate command actually is
- what a machine cannot check here
- the Deferred list, if you installed part 5 — anything you have already decided
  against is worth writing down while you still remember why

## Making it a repo template

Once a combination works for you, stop assembling it by hand.

**1. Make a repo from an assembled, filled-in project.** Strip anything
project-specific back to the generic form, but keep the decisions you make the same
way every time — your commit conventions, your gate name, your house style.

**2. Put the stack's gate in it for real.** A template with a working
`make check` from the first commit is worth far more than one with instructions for
adding one. This is why one template per stack beats one template for everything.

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

Re-run `assemble.sh` with the parts you want to add. Existing files are skipped, so
only the new ones land — but the pointer splice only happens when the resident block
is first written, so **add the new pointer line by hand**, or let the agent do it:

> Add the pointer line for `DECISIONS.md` from the kit to the "Read these first"
> list in AGENTS.md.

`.scaffold/manifest` records what was installed and when. Update the `parts=` line
yourself if you add one by hand, otherwise your experiment log will lie to you.

## Removing a part

Delete the file and delete its pointer line. Both. A pointer to a file that is not
there is worse than either problem alone — the agent goes looking, finds nothing,
and now has a reason to ask you about it.
