# Part 1 — The check gate

**Answers:** *Is this done?*

**Installs as:** tracked instructions in `docs/CHECK-GATE.md` and
`docs/OBSERVABILITY.md`. The agent uses them to add one real gate command to the
project. Copying the guide is the starting point, not proof that the gate works.

## The rule

There is exactly one command. It runs everything that can fail: formatting, lint,
types, tests. It exits non-zero if any of them fail. It is named the same thing in
every project you own, so the agent never has to go looking.

Call it `check`. Not `ci`, not `verify`, not `lint-and-test`. Pick one word and keep
it across repos so the habit transfers.

## Why one command and not four

An agent that has to run four commands will run three. Worse, an agent that has to
*decide* which of four to run has been handed a judgement call, and judgement calls
are where it stops and asks you. One command, one exit code, no decision.

It also gives you something to point at in part 4: "the gate is `make check`, and it
passes before you hand anything back." That sentence is worth more than any amount of
instruction about being careful.

## Cost of the pieces

Order the gate cheapest-first so a failure comes back fast:

1. format check (milliseconds)
2. lint (seconds)
3. types (seconds)
4. tests (everything else)

If your test suite is slow enough that the agent will be tempted to skip it, that is
a real problem and the gate will not fix it. Split out a `check` that runs in under a
minute and a `check-slow` that does not, and say in part 4 which one gates what.

## The stacks

Recipes in `stacks/` are hypothetical examples for projects using those stacks.
Each gives you a file to add and commands to adapt to the tools you choose for your
project. The assembler copies a recipe; it does not install or run these tools.
The selected recipe becomes `docs/CHECK-GATE.md`. When part 4 is installed, its
startup procedure tells the agent to apply the recipe, record the real gate command
and verify it with the first useful behavior.

| File | For |
|---|---|
| `stacks/typescript-node.md` | npm / pnpm projects, workers, CLIs, web |
| `stacks/python.md` | anything with a `pyproject.toml` |
| `stacks/rust.md` | cargo projects |
| `stacks/go.md` | go modules |
| `stacks/generic-make.md` | everything else, or a polyglot repo |

Omit `--stack` if that decision is still open. The installer copies `deferred.md`
to `docs/CHECK-GATE.md` instead. It tells the agent to choose a stack from the brief
and repository, then supply appropriate commands. This is a reversible design
choice for the agent to make; it does not require another preference question.

Everything else composes the same way regardless of what you are writing. Both
the selected recipe and deferred instructions are tracked and work without local
`.scaffold/` metadata.

## When the gate cannot see everything

Read `observability.md`. The short version: if a human has to look at or listen to
the output to know whether it is right, the gate cannot be your only oracle, and you
want part 6 as well.
