# Part 4 — Working agreements

**Answers:** *Am I allowed to do this?*

**Installs as:** a block inside `AGENTS.md`, or whatever file your agent loads
without being told. Not a separate file.

## Why it cannot be a separate file

Every other part in this kit is a satellite: a file the agent reads *because
something told it to*. This part is the thing that tells it. It has to live in the
file that loads automatically, or nothing else here fires.

That means two things when you install another part:

1. copy the part's file into the repo, and
2. append the part's pointer line from `pointers/` into this block.

`assemble.sh` does both. If you install by hand, do not skip the second step. A
`TODO.md` nobody has been told to read is just a file.

## What goes in it

`agreements.md` is the template. Four things, in this order:

- **Orientation** — what this project is, in two or three sentences, and which
  satellite files to read first. This is the pointer harness.
- **The irreversible act** — name it, and settle permission for it once, in writing.
  For most repos this is "push to main deploys" or "publish to the registry". If
  nothing in the project is irreversible, say *that*; an agent with nothing to fear
  stops asking for reassurance.
- **How work is done here** — the gate, the test convention, what gets committed.
- **The accrual line** — the instruction to write down what was learned. This is the
  only part of the kit that compounds, and it costs one sentence.

## The accrual line

Keep it even if you cut everything else:

> When you learn something that cost you more than a few minutes to work out — a
> workaround, a platform quirk, a wrong assumption — write it into this file before
> you finish, under the heading it belongs to. The next session starts where you
> stopped, not where you started.

For example, a project might have a flaky dependency that takes several sessions to
understand. Recording the symptoms and workaround gives the next session a useful
starting point. A template cannot supply that project-specific knowledge in advance;
it can supply the instruction to record it as it is learned.

## Filling it in

Replace every `<...>` in `agreements.md`. The bracketed prompts are instructions to
you, not content — if you leave them in, the agent will read them as real and act on
them. An empty scaffold is worse than no scaffold, because it lies.
