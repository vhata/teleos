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
    contains "$target/AGENTS.md" '.scaffold/licensing.md'
    cmp "$KIT/parts/4-agreements/startup.md" "$target/.scaffold/startup.md"
    cmp "$KIT/parts/4-agreements/licensing.md" "$target/.scaffold/licensing.md"
    cmp "$KIT/parts/4-agreements/license-mit.txt" "$target/.scaffold/license-mit.txt"
    if grep -Fq '{{POINTERS}}' "$target/AGENTS.md"; then fail 'unexpanded pointer slot'; fi
    if ((mask & 1)); then contains "$target/AGENTS.md" '.scaffold/check-gate-python.md'; fi
  else
    absent "$target/AGENTS.md"
    absent "$target/.scaffold/startup.md"
    absent "$target/.scaffold/licensing.md"
    absent "$target/.scaffold/license-mit.txt"
  fi
  contains "$target/.scaffold/manifest" 'license=MIT'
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
printf '## Project\n\nRead .scaffold/licensing.md and .scaffold/startup.md.\n\n## Working agreements\n\nCompleted rules.\n' > "$target/AGENTS.md"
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

# Supported selections are local, persist on rerun, and never relicense a project.
for pair in MIT:mit Apache-2.0:apache-2.0 BSD-3-Clause:bsd-3-clause; do
  license_id="${pair%%:*}"; suffix="${pair#*:}"
  target="$SCRATCH/license $license_id"
  mkdir "$target"
  printf 'Existing project license.\n' > "$target/LICENSE"
  printf 'Existing copyright notice.\n' > "$target/COPYING"
  cp "$target/LICENSE" "$SCRATCH/license-before"
  cp "$target/COPYING" "$SCRATCH/copying-before"
  assemble --target "$target" --parts 4 --license "$license_id"
  contains "$target/.scaffold/manifest" "license=$license_id"
  contains "$SCRATCH/output" "New projects use $license_id"
  cmp "$KIT/parts/4-agreements/license-$suffix.txt" "$target/.scaffold/license-$suffix.txt"
  assemble --target "$target" --parts 4
  contains "$target/.scaffold/manifest" "license=$license_id"
  assemble --target "$target" --parts 4 --force
  contains "$target/.scaffold/manifest" "license=$license_id"
  cmp "$target/LICENSE" "$SCRATCH/license-before"
  cmp "$target/COPYING" "$SCRATCH/copying-before"
done

target="$SCRATCH/reselection"
mkdir "$target"
assemble --target "$target" --parts 4
assemble --target "$target" --parts 4 --license BSD-3-Clause
contains "$target/.scaffold/manifest" 'license=BSD-3-Clause'
cmp "$KIT/parts/4-agreements/license-bsd-3-clause.txt" "$target/.scaffold/license-bsd-3-clause.txt"
assemble --target "$target" --parts 4
contains "$target/.scaffold/manifest" 'license=BSD-3-Clause'

# Legacy guides retain custom content; the new licensing guide overrides defaults.
target="$SCRATCH/legacy license"
mkdir -p "$target/.scaffold"
printf '## Completed project\n\nRead .scaffold/startup.md.\n\nKeep my instructions.\n' > "$target/AGENTS.md"
printf 'The default license is MIT. Keep these custom setup steps.\n' > "$target/.scaffold/startup.md"
printf 'parts=4\nstack=none\nresident=AGENTS.md\n' > "$target/.scaffold/manifest"
cp "$target/AGENTS.md" "$SCRATCH/legacy-license-resident"
cp "$target/.scaffold/startup.md" "$SCRATCH/legacy-license-guide"
assemble --target "$target" --parts 4 --license Apache-2.0
tail -n 5 "$target/AGENTS.md" > "$SCRATCH/legacy-license-suffix"
cmp "$SCRATCH/legacy-license-resident" "$SCRATCH/legacy-license-suffix"
cmp "$SCRATCH/legacy-license-guide" "$target/.scaffold/startup.md"
contains "$target/AGENTS.md" '.scaffold/licensing.md'
contains "$target/.scaffold/manifest" 'license=Apache-2.0'
cmp "$KIT/parts/4-agreements/licensing.md" "$target/.scaffold/licensing.md"
cp "$target/AGENTS.md" "$SCRATCH/licensing-upgraded"
assemble --target "$target" --parts 4
cmp "$target/AGENTS.md" "$SCRATCH/licensing-upgraded"

target="$SCRATCH/legacy manifest"
mkdir -p "$target/.scaffold"
printf 'parts=4\nstack=none\nresident=AGENTS.md\n' > "$target/.scaffold/manifest"
assemble --target "$target" --parts 4
contains "$target/.scaffold/manifest" 'license=MIT'

# Validation happens before any target writes; manifest text is never executed.
target="$SCRATCH/invalid flag"
mkdir "$target"
for invalid in Unsupported '' '../MIT' '--force'; do
  if assemble --target "$target" --parts all --stack python --license "$invalid" 2> "$SCRATCH/error"; then
    fail "accepted invalid license: $invalid"
  fi
  [ -z "$(ls -A "$target")" ] || fail 'invalid license mutated target'
done
if assemble --target "$target" --parts 4 --license 2> "$SCRATCH/error"; then fail 'accepted missing license ID'; fi

for case_id in duplicate empty unknown spaced colon command; do
  target="$SCRATCH/invalid manifest $case_id"
  mkdir -p "$target/.scaffold"
  case "$case_id" in
    duplicate) printf 'license=MIT\nlicense=Apache-2.0\n' > "$target/.scaffold/manifest" ;;
    empty) printf 'license=\n' > "$target/.scaffold/manifest" ;;
    unknown) printf 'license=Unsupported\n' > "$target/.scaffold/manifest" ;;
    spaced) printf ' license=MIT\n' > "$target/.scaffold/manifest" ;;
    colon) printf 'license: Apache-2.0\n' > "$target/.scaffold/manifest" ;;
    command)
      # shellcheck disable=SC2016 # This must remain inert manifest data.
      printf 'license=$(touch %s)\n' "$SCRATCH/executed" > "$target/.scaffold/manifest" ;;
  esac
  cp -R "$target" "$SCRATCH/invalid-before-$case_id"
  if assemble --target "$target" --parts all --stack python 2> "$SCRATCH/error"; then fail "accepted invalid manifest: $case_id"; fi
  diff -r "$SCRATCH/invalid-before-$case_id" "$target"
  absent "$SCRATCH/executed"
done

target="$SCRATCH/no resident"
mkdir "$target"
assemble --target "$target" --parts 2 --license BSD-3-Clause
contains "$target/.scaffold/manifest" 'license=BSD-3-Clause'
contains "$SCRATCH/output" 'New-project license selection: BSD-3-Clause.'
absent "$target/.scaffold/licensing.md"

# A dry run leaves both a new target and existing files untouched.
target="$SCRATCH/dry-run"
mkdir "$target"
assemble --target "$target" --parts all --stack python --license Apache-2.0 --dry-run
[ -z "$(ls -A "$target")" ] || fail 'dry run wrote files'
cp -R "$SCRATCH/upgrade" "$SCRATCH/upgrade-before-dry"
assemble --target "$SCRATCH/upgrade" --parts all --stack python --license BSD-3-Clause --dry-run --force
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
  --target "$SCRATCH/offline target" --parts all --stack python --license Apache-2.0 > "$SCRATCH/output"
contains "$SCRATCH/offline target/.scaffold/manifest" 'kit_commit=unknown'
contains "$SCRATCH/offline target/AGENTS.md" '.scaffold/startup.md'
cmp "$KIT/parts/4-agreements/license-apache-2.0.txt" "$SCRATCH/offline target/.scaffold/license-apache-2.0.txt"

printf 'PASS: 63 selections, five stacks, license selection, preservation, upgrades, validation, dry runs and offline assembly.\n'
