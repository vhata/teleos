# Part 4 — Working agreements

**Answers:** *Am I allowed to do this?*

**Installs as:** a block inside `AGENTS.md`, or whatever file your agent loads
without being told. Not a separate file.
Also installs the tracked `docs/STARTUP.md` guide, which the resident block
discovers before using the project placeholders. Required instructions remain
available in a clone without ignored `.scaffold/` metadata.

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

`agreements.md` is the template. Five things, in this order:

- **Startup** — complete the scaffold from the product brief, continue the
  repository's actual history and apply any installed gate instructions, then
  continue building. Existing project rules and user choices take precedence.
- **Orientation** — what this project is, in two or three sentences, and which
  satellite files to read first. This is the pointer harness.
- **Decision authority** — make delegated reversible choices and proceed; local
  implementation and commits are part of the task. Ask for missing facts or
  consequential authority only when needed and not already granted.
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

The agent replaces the active `<...>` prompts during startup using your brief and
the repository. It records genuine choices and checks, removes unused examples and
keeps the concrete startup and working rules. You can fill these in yourself, but
the initial product prompt does not need to request it.

The assembler has preserved existing licensing or rendered `LICENSE` under the
selected owner's name, and usually committed its additions. The startup guide
preserves that licensing and continues existing history. It also handles a project
with no commits, without
including unrelated staged files or ignored `.scaffold/` metadata in setup commits.
