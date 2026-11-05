# Check gate — TypeScript / Node

Hypothetical example for a TypeScript or Node project. Adapt the commands to its own
tools.

## Add to `package.json`

```json
{
  "scripts": {
    "lint": "biome check .",
    "fix": "biome check --write .",
    "typecheck": "tsc --noEmit -p tsconfig.json",
    "test": "vitest run",
    "check": "npm run lint && npm run typecheck && npm test"
  }
}
```

    npm install -D @biomejs/biome typescript vitest

Biome does formatting and lint in one pass and needs no config to start. If you are
already on eslint + prettier, keep them:

```json
"lint": "prettier --check . && eslint ."
```

## Several tsconfigs

A project with distinct compilation targets — a server and a browser bundle, say,
or source and test trees with different `lib` settings — needs each one checked.
`tsc` takes one project at a time, so chain them:

```json
"typecheck": "tsc --noEmit -p tsconfig.json && tsc --noEmit -p web/tsconfig.json"
```

Types that only fail in the config nobody checks are the most annoying class of bug
an agent can hand you, because it genuinely believed it was done.

## Mixed test runners

Vanilla JS modules that run in a browser are often easier to test with node's own
runner than with vitest. Running both is fine:

```json
"test": "vitest run && node --test \"test/*.test.js\""
```

## Monorepos

Run the gate at the root and let the workspace tool fan out:

```json
"check": "npm run check --workspaces --if-present"
```

Define a `check` in each package. The root `check` is still one command.

## Verify it

    npm run check          # should pass on a clean tree
    echo "const x: number = 'nope'" >> src/index.ts
    npm run check          # should now exit non-zero
    git checkout src/index.ts

Do that once. A gate nobody has seen fail is not known to work.
