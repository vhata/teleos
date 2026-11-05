## This project: `<name>`

<One paragraph: what this is, who uses it, what it talks to. Enough that someone who
has never opened the repo knows what they are looking at.>

{{POINTERS}}

### Working agreements

- **The irreversible act here is <naming it: push to main deploys / `cargo publish` /
  a migration against the production database / nothing, this is a local tool>.**
  <Settle permission once: "Finished, checked work goes straight to main without
  asking" — or — "Always stop and ask before this one step." Either is fine. Silence
  is not.>
- **The gate is `<command>`.** It must pass before <push / commit / handing back>.
  <If you have installed part 1, this is that command. If you have not, say what
  passes for one.>
- **Evidence before claims.** Run the check and read its output before saying
  something works. Say plainly what was not verified, especially <the part of this
  project a machine cannot judge — how it looks, how it sounds, whether the wording
  is right. If everything here is machine-checkable, say that instead.>
- **Tests with behaviour changes; test-first for bug fixes.** <Or your own rule. If
  you do not want tests, say so explicitly — an agent that has not been told will
  write them, or feel bad about not writing them, and either way it will ask.>
- **Commits:** <message style, author email if it matters, and whether to squash.>
- <Anything you have already had to say twice. That is the real test of whether a
  line belongs here.>

### Keeping this current

When you learn something that cost you more than a few minutes to work out — a
workaround, a platform quirk, an assumption that turned out wrong — write it into
this file before you finish, under the heading it belongs to. The next session
starts where you stopped, not where you started.

### What we know about <the awkward part of this project>

<Delete this heading if there is nothing yet. Otherwise it is where the accrued
knowledge lands: the upstream API that 403s for three seconds after a key is minted,
the test that is flaky on CI only, the build step that needs a flag nobody
remembers. One bullet each, with the fix.>
