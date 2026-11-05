# Check gate — anything else, or a polyglot repo

Hypothetical example for a project using Make. Adapt the commands to its own tools.

## The shape

```make
.PHONY: check fix

check:
	<format check>
	<lint>
	<types, if the language has them>
	<tests>

fix:
	<format>
	<autofix lint>
```

Cheapest first. Non-zero exit on any failure. One word to invoke it.

## Polyglot repos

Do not try to write one flat recipe. Give each component its own gate and have the
root fan out:

```make
.PHONY: check

check:
	$(MAKE) -C api check
	$(MAKE) -C web check
	$(MAKE) -C cli check
```

The root is still one command, which is all the agent needs to know.

## Languages with no tooling to speak of

Shell scripts: `shellcheck` and `shfmt`. SQL: `sqlfluff`. Terraform: `terraform fmt
-check` and `terraform validate`. Markdown and prose: a link checker and a spell
check are better than nothing, and catch the class of error an agent actually makes.

If there is genuinely nothing to run — a repo of documents, say — then this part does
not apply and you should say so in part 4 rather than inventing a ceremonial gate:

> There is no automated check here. Done means <whatever it means>.

An honest absence is fine. A gate that always passes is not: it teaches the agent
that green means nothing.

## Verify it

Break something on purpose and watch it go red. Every gate in this kit should be
seen failing once before you trust it.
