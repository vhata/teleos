# Check gate — Rust

Hypothetical example for a Rust project. Adapt the commands to its own tools.

## Add `Makefile`

```make
.PHONY: check fix

check:
	cargo fmt --check
	cargo clippy --all-targets --all-features -- -D warnings
	cargo test

fix:
	cargo fmt
	cargo clippy --fix --allow-dirty --all-targets
```

`-D warnings` is the point. Clippy that only prints advice gets ignored; clippy that
fails the build gets fixed.

## Why not a cargo alias

Cargo aliases cannot chain subcommands — `check-all = "fmt --check && clippy"` does
not work. You need a real runner. `make`, `just`, or a shell script; it does not
matter which, as long as it is one word.

## With just

```just
check:
    cargo fmt --check
    cargo clippy --all-targets --all-features -- -D warnings
    cargo test
```

`just` stops on the first failure by default, same as make.

## Workspaces

`cargo fmt`, `clippy` and `test` all cover the whole workspace from the root by
default. `--all-targets` matters more here than usual: without it clippy skips tests
and benches, which is exactly where an agent's code tends to rot.

## Feature flags

`--all-features` catches the combination nobody builds locally. If features are
mutually exclusive and `--all-features` cannot compile, check the real combinations
explicitly rather than dropping the flag:

```make
check:
	cargo fmt --check
	cargo clippy --all-targets --no-default-features -- -D warnings
	cargo clippy --all-targets --features postgres -- -D warnings
	cargo test --all-features
```

## Verify it

    make check            # should pass
    # add an unused variable to any function, then:
    make check            # should now fail on clippy
