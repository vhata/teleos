# Part 2 — Blocked work

**Answers:** *What do I do with something I cannot resolve myself?*

**Installs as:** `TODO.md` at the repo root, plus a pointer line in part 4.

## The idea

Two very different situations had collapsed into one gesture — stopping and asking
you:

- *I am blocked.* Something needs a decision, a credential, a human's eyes.
- *I have not got to it yet.* Nothing is stopping me; this is just next.

The first is real. The second is not, and it is most of what you have been fielding.
This file separates them, and gives the first one somewhere to live that is not your
inbox.

A `Blocked by:` line is a parking space. An agent that hits a genuine dependency
writes the entry, moves down to **Ready**, and keeps working. The question still
reaches you, but it reaches you as a list you read when you feel like it, rather
than as an interruption that ended the session.

## The buckets

- **Blocked** — cannot start. Every entry has a `Blocked by:` line naming what would
  unblock it: a person, a decision, a credential, another entry.
- **Ready** — nothing is stopping this. This is what an agent picks up when it
  finishes something or gets stuck elsewhere.
- **Done** — optional, and if you keep it, prune it. The entry format wants items
  deleted when they land, with the id named in the commit message, so the git log
  carries the history instead.

## The entry format

The ids matter more than they look. For example, a stable short id means a commit
can say `Fix: parse-empty-input` and the connection survives the entry being deleted.

Each entry carries: an id, what it is in one bold sentence, where the work starts,
and what finished looks like. The starting point is doing most of the work — it is
the difference between an agent re-deriving the context and an agent opening the
right file.

## Keeping it honest

The one maintenance rule, stated in the file itself: **move an entry to Ready the
moment nothing blocks it, and delete it when it lands.** A blocked list nobody
promotes becomes a graveyard, and a graveyard teaches the agent the file is
decorative.

Review it when you review anything else. If an entry has been blocked on you for a
month, that is information about you, not about the entry.
