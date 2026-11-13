# Experiments

The parts in this kit are a hypothesis about what helps an agent finish its work.
This file is how you find out whether they do anything for you.

Read it before you install anything, because the first thing you need is a baseline
and you cannot take one retroactively.

## The metric

**Count the messages you send that are not new information.**

Three kinds count as a handback:

1. **Permission.** "Yes", "go ahead", "that's fine", "please continue."
2. **Settled questions.** Anything you have already answered, or that the repo
   already answers if the agent had looked.
3. **Completion checks.** "Did you run the tests?", "does it build?", "are you
   sure?" — anything asking whether the work is actually done.

These do not count: new requirements, changes of mind, genuine design decisions that
are yours to make, and answers to questions only you could answer. Those are the
system working.

Count per session. Record the session's rough size too — number of your messages
total — because 3 handbacks in 40 messages is a different result from 3 in 6.

## Why this metric

It is countable off a transcript with no instrumentation, it is the thing you
actually want to change, and it is hard to game. Time-to-completion is tempting and
useless: it moves with task difficulty far more than with scaffolding, and an agent
that finishes fast by doing less has not helped you.

## Protocol

**1. Baseline. Two or three sessions, nothing installed.** Count handbacks. Note
what each one was about — the pattern matters more than the number. If all of them
are "is it done", you already know which part to install first.

**2. Install parts 1, 2 and 4.** Give the agent a product task; it completes the
scaffold through the startup procedure. Work normally for two weeks.

**3. Count again.** Same counting rules.

**4. Add one more part. Count again.** One at a time. Two at once and you learn
nothing about either.

## First-session check

Before a longer trial, install the scaffold into a fresh local repository. Check
that the installer creates `LICENSE`, commits the tracked additions by default,
and leaves `.scaffold/` ignored. Give the agent only a product brief and optionally
a language. Explicitly leave one reversible choice, such as the interface or stack,
to its judgment.

Check the resulting behavior: it chooses and records a first approach without a
preference question, fills the active scaffold, preserves the generated license,
continues the existing setup history, applies the gate and continues into useful
implementation. With no chosen stack, it should supply appropriate commands after
choosing one. Test `--no-commit` separately, including a new project whose agent
creates the README/license and completed-scaffold commits. Reruns should report
identical copied files as kept and differing files as skipped. `--force` should
replace differing copied files without prompting. `--dry-run` should preview those
writes without changing the target or Git state.

Use a task with several independently checkable behaviors to assess commit cadence.
Inspect the transcript and Git history: the agent identifies commit boundaries,
commits each completed behavior with its related tests and documentation after
applicable checks pass, then begins the next independent change. Setup commits
alone do not demonstrate this. Inspect startup edits too: filling placeholders must
preserve the working agreements and their conditions.

Repeat from a clone with no `.scaffold/` directory. The tracked resident and `docs/`
instructions should still be sufficient; the agent should not ask for missing
local installation metadata.

Installer tests prove which files and pointers are present. They do not prove that
an agent follows them. Keep the fresh-session result separate from those tests and
count any extra setup instructions you had to add as handbacks.

## Holding things still

The parts interact with the *kind of work* far more than they interact with each
other. Most ways of running this experiment measure the task and not the
scaffolding.

- **Same project, or same kind of project.** Baseline on a Rust library and then
  test on a graphical app and you have measured observability, not part 2.
- **Same you.** The scaffolding changes the agent's behaviour; your own habits
  change the count just as much. If you learn to stop sending "yes, go ahead"
  because you have been thinking about this, the number drops for a reason that has
  nothing to do with the kit.
- **Watch for the honeymoon.** Freshly written documents are accurate. Month-old
  ones may not be. If a part looks like it stopped working, check whether it drifted
  before concluding it never worked.

## Part-specific warnings

**Part 3 has a threshold, not a slope.** On a single-module project it does nothing,
and you will conclude it is useless. Test it on something with real seams, or do not
test it at all.

**Part 5 is slow-acting and nearly unmeasurable.** What it produces is conversations
that do not happen, over weeks. It will not move a two-week count. Install it on
long-lived projects on the strength of the argument, not the number.

**Part 6 only applies to work a machine cannot judge.** On fully checkable work it
is dead weight and will show as noise.

**Part 4 is the substrate, not a variable.** Removing it to see what happens tells
you only that unreferenced files go unread, which you already know.

## What a result looks like

Expect something modest and real rather than dramatic. Halving the "is it done"
handbacks with part 1 would be a good result and is plausible. Driving the total to
zero is not a thing that happens, because some of what you are counting is you.

Pay more attention to **which kind** of handback disappears than to the total. If
you install part 1 and the completion checks stop but the permission-asking does
not, that is a clean signal: part 1 worked, and your agreements block needs the
irreversible act named properly.

## Log

One row per counted stretch. The local `.scaffold/manifest`, when present, records
what was installed and when. It is ignored and is absent in a clone; use the
installed files and Git history to reconstruct the selection there.

| Dates | Project | Stack | Parts | Sessions | My msgs | Handbacks | Permission | Settled | Done-checks | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| | | | none (baseline) | | | | | | | |
| | | | 1,2,4 | | | | | | | |
| | | | | | | | | | | |

## Honest caveats

A project can run smoothly for reasons unrelated to these parts: its author's
experience, its scope, or the maturity of its tools. A good result after installing
the kit does not establish that the kit caused it. Compare against your baseline
and record what else changed.

You are also not blind. You know which parts are installed, you want them to work,
and you are the one counting. That is not fatal for a decision this cheap to
reverse, but it means a small difference is not a difference. If the count moves by
one or two, you have learned nothing.

The cheapest honest outcome is finding that one part carries nearly all the value —
the prediction is that it is the gate — and that the rest is tidiness. That would be
worth knowing, and it would save you installing five things where one would do.
