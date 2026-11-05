# Part 5 — Decisions

**Answers:** *Should I be doing this at all?*

**Installs as:** `DECISIONS.md` at the repo root, plus a pointer line in part 4.

## The two lists that matter

**Deferred** is the one that pays. It is the list of things deliberately not built,
each with a reason. Without it an agent cannot distinguish "nobody has got to this"
from "we decided against this", so it either builds something you did not want or
stops to ask whether it should. With it, both go away.

**Open** is the other half: questions genuinely not settled, and who settles them.
An agent that finds its question already on that list knows it is not supposed to
answer it alone, and knows that asking is not a failure.

A delegated choice belongs in **Settled** once the agent has made it. For example,
if the user wants a friendly tool and has no interface preference, the agent can
choose a first interface, explain why and build it. Listing that choice as Open
would hand back work the user already delegated.

The settled decisions themselves are worth recording too, but they are the part most
teams already do in some form, and they are not where the behaviour change comes
from.

## Slow-acting

Be honest with yourself about the timescale. The value of this part is every
conversation that does not happen over the following month. You will not see it in a
week, and it is the worst candidate in the kit for a short experiment — there is
nothing to count, because the thing it produces is an absence.

Install it on a project you expect to still be working on at the end of the quarter.
Skip it on a spike.

## Format

One file beats a directory of numbered ADRs for this purpose. The point is that an
agent reads the whole thing in one go before deciding what to build; a directory
means it reads the three with promising filenames and misses the one that mattered.

If the file gets long enough that this stops being true, that is the signal to split
it — by area, not by date.

## Keeping it current

A decision that gets reversed is **edited in place, with a dated note saying it
changed and why**. Not deleted, and not left standing with a contradiction
underneath it. The reversals are often the most useful entries, because they are the
ones an agent would otherwise re-propose.
