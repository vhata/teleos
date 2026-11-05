# Part 3 — Contracts

**Answers:** *What shape must this be?*

**Installs as:** `ARCHITECTURE.md` at the repo root, plus a pointer line in part 4.

## What this is not

Not a tour of the codebase. Not a list of what is in each directory — the directory
listing already does that, and better, because it cannot go stale.

This is the **seams**: the interfaces between parts, the shape of the data crossing
them, and the properties that must hold everywhere. The things an agent would
otherwise have to read three files to infer, or ask you about, or guess at and get
subtly wrong.

## When it earns its place

This part has a threshold rather than a slope. On a single-file script it buys
nothing. It starts paying when any of these are true:

- there is more than one module and they talk to each other
- there is a wire format, a schema, or a stored file anything else must still read
- you run parallel agents, or work in worktrees
- the project has outlived your memory of why the seam is where it is

Below that threshold, skip it. Installing it anyway gives you a document that drifts,
and a drifted contract is worse than none: the agent writes confidently against a
shape that is no longer true, and now you are debugging the document.

## Invariants are the valuable half

The section most people leave out is the one that does most of the work. An
invariant is a property that must hold across the whole system — *this is
deterministic given a seed*, *credentials never reach the browser*, *the output is
never silent*, *every write is idempotent*.

They are worth writing down because they are **unguessable from any single file**.
An agent reading one module cannot infer that the whole system is meant to be
reproducible. Told, it will preserve the property. Not told, it will reach for
`Math.random()` in a helper and nothing will catch it, because nothing is testing
for a property nobody wrote down.

Where an invariant can be tested, test it, and say in this file which test does.

## Keeping it current

One rule, and it is the whole game: **a change to a seam updates this file in the
same commit.** Not afterwards, not in a cleanup pass. If that feels like friction,
it is the friction of the change actually being a breaking one, which is worth
feeling.
