# Part 6 — Feedback channel

**Answers:** *How does human judgement get back in without ending the session?*

**Installs as:** `FEEDBACK-LOG.md` at the repo root, plus a pointer line in part 4.

**Install when:** the work has a part a machine cannot judge. See
`parts/1-check-gate/observability.md` for how to tell. On fully checkable work this
part is dead weight — skip it.

## The problem it solves

On low-observability work there is an irreducible human step: someone has to look at
it, listen to it, read it, use it. That is fine. What is not fine is that step
arriving as conversation, because conversation has three properties that wreck a
session:

- it evaporates, so the same note gets given twice
- it is unstructured, so a later session cannot act on it
- it is an interruption, so the work stops while it happens

A log fixes all three. The reviewer's judgement lands as rows in a file. A later
session reads the rows. And the session that needed the review does not stop — it
logs what it needs looked at, opens a `TODO.md` entry blocked on a reviewer, and
carries on with the Ready pile.

That last point is the whole return on this part. Working this way, a handful of items
can sit waiting on a reviewer for weeks while substantial work carries on around them,
instead of each one ending a session at the moment it is reached.

## A protocol, not a feedback form

The template has two halves and people tend to skip the first one. The **protocol**
is what you show the reviewer and in what order — fixed, so two rounds a month apart
are comparable. The **table** is what comes back.

Without a fixed protocol you get impressions, and impressions do not compose. With
one, round three can be compared against round one, which is the only way to know
whether a change helped.

Where you can, show the reviewer the thing without telling them what to expect.
Labels contaminate judgement: a reviewer told "this is the improved version" will
report that it is improved.

## The blank template at the bottom

Keep it. A log with a ready-to-fill empty row gets filled in; a log that needs
someone to work out the format first does not. Copy the blank up to the top of the
results for each new round.

## Closing the loop

A finding that nobody acts on teaches the reviewer not to bother. Each round, the
agent's job is to turn findings into `TODO.md` entries with ids, and to name the
round in the entry's Context line. Then both files agree about why the work exists.
