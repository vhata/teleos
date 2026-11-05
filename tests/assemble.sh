#!/usr/bin/env bash
# Exercise the installer using disposable directories and no network tools.
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
contains() { grep -Fq -- "$2" "$1" || fail "$1 lacks $2"; }
absent() { [ ! -e "$1" ] || fail "unexpected path: $1"; }
assemble() { "$BASH" "$KIT/assemble.sh" "$@" > "$SCRATCH/output"; }

# Every selection still composes, and part 4 always carries startup with it.
for ((mask=1; mask<64; mask++)); do
  target="$SCRATCH/selection $mask"
  mkdir "$target"
  selected=""
  for ((part=1; part<=6; part++)); do
    if ((mask & (1 << (part - 1)))); then selected="${selected:+$selected,}$part"; fi
  done
  assemble --target "$target" --parts "$selected" --stack python
  if ((mask & 8)); then
    contains "$target/AGENTS.md" '.scaffold/startup.md'
    cmp "$KIT/parts/4-agreements/startup.md" "$target/.scaffold/startup.md"
    cmp "$KIT/parts/4-agreements/license-mit.txt" "$target/.scaffold/license-mit.txt"
    if grep -Fq '{{POINTERS}}' "$target/AGENTS.md"; then fail 'unexpanded pointer slot'; fi
    if ((mask & 1)); then contains "$target/AGENTS.md" '.scaffold/check-gate-python.md'; fi
  else
    absent "$target/AGENTS.md"
    absent "$target/.scaffold/startup.md"
    absent "$target/.scaffold/license-mit.txt"
  fi
  for pair in 2:TODO.md 3:ARCHITECTURE.md 5:DECISIONS.md 6:FEEDBACK-LOG.md; do
    part="${pair%%:*}"; file="${pair#*:}"
    if ((mask & (1 << (part - 1)))); then
      [ -f "$target/$file" ] || fail "missing satellite $file"
      if ((mask & 8)); then contains "$target/AGENTS.md" "\`$file\`"; fi
    else
      absent "$target/$file"
    fi
  done
done

# Each recipe is reachable by the agent, but the installer does not apply it.
for stack in python rust go typescript-node generic-make; do
  target="$SCRATCH/stack $stack"
  mkdir "$target"
  assemble --target "$target" --parts all --stack "$stack"
  cmp "$KIT/parts/1-check-gate/stacks/$stack.md" "$target/.scaffold/check-gate-$stack.md"
  contains "$target/AGENTS.md" ".scaffold/check-gate-$stack.md"
  absent "$target/README.md"
  absent "$target/LICENSE"
  absent "$target/.git"
done

# Reruns and forced recipe refreshes preserve completed resident instructions.
target="$SCRATCH/custom resident"
mkdir "$target"
resident="$target/PROJECT NOTES.md"
printf 'Existing project rules.\n' > "$resident"
assemble --target "$target" --parts 1,2,4 --stack python --resident 'PROJECT NOTES.md'
printf '\nCompleted local decisions.\n' >> "$resident"
cp "$resident" "$SCRATCH/resident-before"
printf 'Existing work.\n' > "$target/TODO.md"
printf 'Local recipe edits.\n' > "$target/.scaffold/check-gate-python.md"
assemble --target "$target" --parts 1,2,4 --stack python --resident 'PROJECT NOTES.md'
cmp "$resident" "$SCRATCH/resident-before"
contains "$target/TODO.md" 'Existing work.'
contains "$target/.scaffold/check-gate-python.md" 'Local recipe edits.'
assemble --target "$target" --parts 1,2,4 --stack python --resident 'PROJECT NOTES.md' --force
cmp "$resident" "$SCRATCH/resident-before"
cmp "$target/.scaffold/check-gate-python.md" "$KIT/parts/1-check-gate/stacks/python.md"
absent "$target/AGENTS.md"

# Old installations gain startup discovery without losing their agreements.
target="$SCRATCH/upgrade"
mkdir "$target"
printf '## Project\n\n### Working agreements\n\nKeep these completed rules.\n' > "$target/AGENTS.md"
cp "$target/AGENTS.md" "$SCRATCH/legacy-before"
assemble --target "$target" --parts 4
contains "$target/AGENTS.md" '.scaffold/startup.md'
contains "$target/AGENTS.md" 'Keep these completed rules.'
tail -n 5 "$target/AGENTS.md" > "$SCRATCH/legacy-after"
cmp "$SCRATCH/legacy-before" "$SCRATCH/legacy-after"
cp "$target/AGENTS.md" "$SCRATCH/upgraded-before"
assemble --target "$target" --parts 4
cmp "$SCRATCH/upgraded-before" "$target/AGENTS.md"

# Agents can reformat completed agreements without making a rerun add placeholders.
target="$SCRATCH/completed"
mkdir "$target"
printf '## Project\n\nRead .scaffold/startup.md.\n\n## Working agreements\n\nCompleted rules.\n' > "$target/AGENTS.md"
cp "$target/AGENTS.md" "$SCRATCH/completed-before"
assemble --target "$target" --parts 4
cmp "$SCRATCH/completed-before" "$target/AGENTS.md"
assemble --target "$target" --parts 4 --force
cmp "$SCRATCH/completed-before" "$target/AGENTS.md"

target="$SCRATCH/legacy heading"
mkdir "$target"
printf '## Working Agreements\n\nCompleted rules.\n' > "$target/AGENTS.md"
assemble --target "$target" --parts 4
contains "$target/AGENTS.md" '.scaffold/startup.md'
contains "$target/AGENTS.md" 'Completed rules.'
if grep -Fq '<name>' "$target/AGENTS.md"; then fail 'upgrade reintroduced project placeholders'; fi

# A dry run leaves both a new target and existing files untouched.
target="$SCRATCH/dry-run"
mkdir "$target"
assemble --target "$target" --parts all --stack python --dry-run
[ -z "$(ls -A "$target")" ] || fail 'dry run wrote files'
cp -R "$SCRATCH/upgrade" "$SCRATCH/upgrade-before-dry"
assemble --target "$SCRATCH/upgrade" --parts all --stack python --dry-run --force
diff -r "$SCRATCH/upgrade-before-dry" "$SCRATCH/upgrade"

# The kit remains usable as a plain copy with only standard local utilities.
mkdir "$SCRATCH/plain kit" "$SCRATCH/bin" "$SCRATCH/offline target"
cp "$KIT/assemble.sh" "$SCRATCH/plain kit/"
cp -R "$KIT/parts" "$SCRATCH/plain kit/"
ln -s "$BASH" "$SCRATCH/bin/bash"
for command in dirname basename tr cat mktemp rm awk grep cp mkdir date; do
  ln -s "$(command -v "$command")" "$SCRATCH/bin/$command"
done
PATH="$SCRATCH/bin" bash "$SCRATCH/plain kit/assemble.sh" \
  --target "$SCRATCH/offline target" --parts all --stack python > "$SCRATCH/output"
contains "$SCRATCH/offline target/.scaffold/manifest" 'kit_commit=unknown'
contains "$SCRATCH/offline target/AGENTS.md" '.scaffold/startup.md'

printf 'PASS: 63 selections, five stacks, preservation, upgrade, dry runs and offline assembly.\n'
