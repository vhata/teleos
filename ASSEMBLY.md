# Assembly

How to install the parts in a repository and start work from a product brief.

## With the script

    ./assemble.sh --target ../my-project --parts 1,2,4 --stack rust

`--parts all` installs everything. The target directory must already exist.
`--dry-run` shows what would happen without changing it. `--force` overwrites copied
scaffold files while preserving completed resident agreements; it never permits
silently replacing an existing license. Run `--help` for an explanation of what
each part does and which files it installs.

The resident file defaults to `AGENTS.md`. Use `--resident FILE` to match the file
your agent loads automatically. Part 4 adds a pointer to the tracked
`docs/STARTUP.md` procedure before the project placeholders.

Run the script with Bash 3.2 or newer and standard command-line utilities. All
templates are bundled, so installation works offline. Git is needed for automatic
commits and can supply the copyright holder's name; use `--author "Your Name"`
when Git is unavailable or another copyright holder is appropriate.

### Committing the installation

If the target is the root of a Git repository or worktree, assembly creates a local
setup commit by default. This includes an empty repository with an unborn branch.
An unchanged installation succeeds without creating another commit.
Use `--no-commit` to leave the installation uncommitted instead. A plain directory
is not initialized as a repository by the installer, and a directory inside some
other repository is not committed into that enclosing project.

The setup commit contains the installed or changed tracked files, including
new or replaced licensing and `.gitignore`. It excludes preserved licenses,
`.scaffold/` and unrelated work. Existing
staged changes on other paths stay staged. Automatic committing rejects pending
changes at managed files, including `.gitignore`, and required outputs ignored by
Git. Resolve those conditions first or use `--no-commit`, which installs without
changing the index. Automatic commits also need a configured Git author and email;
`--author` controls license attribution and does not configure commit identity.

The installer adds `/.scaffold/` to `.gitignore`. That directory contains local
installation metadata, not the only copy of instructions an agent needs. Startup,
gate and observability guides live in tracked `docs/` files and survive a clone.
An ignore rule does not remove previously tracked files from Git; resolve any
tracked `.scaffold/` files explicitly before installation. Already tracked helper
files are an error even with `--no-commit`.

### Creating or preserving the license

Installation preserves existing root licensing by default, independently of which
parts are selected. When none exists, it creates `LICENSE`. MIT is the default
template, or the selection saved in `.scaffold/manifest` from an earlier install.
Choose another bundled license with:

    ./assemble.sh --target ../my-project --parts all --license Apache-2.0

Supported identifiers are `MIT`, `Apache-2.0` and `BSD-3-Clause`. The installer
renders the selected template using the current year and the copyright holder's
name. `--author NAME` supplies that name explicitly; otherwise it uses the target
repository's Git `user.name`, or the global Git name for a plain directory. A
missing name is an error when rendering a license, but is not required when
preserving existing licensing.

Conventional `LICENSE`, `LICENCE` and `COPYING` variants, and `LICENSES` or
`LICENCES` directories, are recognized. A normal install keeps them unchanged and
continues, without creating a second license or including the existing license in
its commit. This also preserves staged or unstaged edits to that license.

Supplying either `--license` or `--force` requests comparison with the rendered
template. Identical bytes are kept without prompting. Different text, including a
different copyright holder or year, prompts before any target files or Git state
change. Confirm with `y` or `yes`; any other answer or end of input cancels the
whole installation without changes. Confirmation is read from standard input, so
an unattended command must supply an answer or omit the replacement flags.
`--dry-run` reports the proposed replacement without prompting or changing files.

Replacement keeps the existing filename, such as `COPYING.txt`, and includes it in
the setup commit. It requires a single regular file: multiple license paths,
directories and symlinks require manual resolution when either replacement flag
is supplied. Omit both flags to preserve those arrangements and install the
documents. The manifest records the selected template separately from
`license_status`, which says whether licensing was created, preserved, unchanged
or replaced; a preserved license is not identified as the selected template.

### Leaving the stack undecided

Part 1 does not require `--stack`. With a stack, its example recipe is installed as
`docs/CHECK-GATE.md`. Without one, that file tells the agent to choose a stack from
the product brief and existing project, then supply appropriate gate commands.
Both forms also install `docs/OBSERVABILITY.md`.

The installer does not install dependencies or edit build configuration. The agent
applies the recipe or deferred instructions during startup, records the actual gate
command in the resident file, and verifies it with the first useful behavior.

## By hand

Create the same installed layout when copying a selection yourself:

| Part | From | To |
|---|---|---|
| 2 | `parts/2-blocked-work/TODO.md` | `TODO.md` |
| 3 | `parts/3-contracts/ARCHITECTURE.md` | `docs/ARCHITECTURE.md` |
| 5 | `parts/5-decisions/DECISIONS.md` | `docs/DECISIONS.md` |
| 6 | `parts/6-feedback-channel/FEEDBACK-LOG.md` | `docs/FEEDBACK-LOG.md` |

For part 4, copy `parts/4-agreements/agreements.md` into the resident file and
`parts/4-agreements/startup.md` to `docs/STARTUP.md`. Replace the `{{POINTERS}}` line
with `Read these first:`, a blank line, and the fragments from
`parts/4-agreements/pointers/` for the satellites installed. Delete the marker if
there are no pointers. Those links make the documents visible to the agent.

For part 1, copy the chosen `parts/1-check-gate/stacks/<stack>.md` recipe, or
`parts/1-check-gate/deferred.md` if no stack is chosen, to `docs/CHECK-GATE.md`.
Copy `parts/1-check-gate/observability.md` to `docs/OBSERVABILITY.md` and add the gate
guide's path to the resident pointers.

Preserve existing licensing, or complete a bundled template under
`parts/4-agreements/` when none exists, and
add `/.scaffold/` to `.gitignore` if you keep local assembly metadata there. Keep
these local metadata files out of any commit. Review the resulting changes and
commit explicit installed paths rather than including unrelated staged work.

## Then describe the product

Start the agent in the target directory and tell it what you want to build. The
startup procedure makes completing the scaffold part of that task. The agent fills
active prompts from your brief and the repository, removes unused examples,
records its choices and continues with implementation. It does this even if the
installer has already committed the unfilled scaffold.

An undecided but reversible choice is the agent's to make. If you have no interface
preference and want the friendliest result, it selects a first interface and says
why. Only missing facts or authority that prevent correct progress need a question.
Publishing, deployment and other consequential actions still need the appropriate
authorization.

If assembly made a commit, the agent continues that history normally. It does not
rewrite the setup commit to manufacture a different first commit. When a new
project has no commits, its initial README and the existing license files can
be the first commit, followed by the completed scaffold and gate setup. Neither
commit includes `.scaffold/`. Existing history and explicit project rules take
precedence.

The first real behavior establishes meaningful tests. Subsequent implementation
commits must pass the applicable gate. You can also fill the templates by hand;
completed project-specific content remains useful input to startup.

## Maintaining an installed project

Once installed, maintain the completed documents as part of the project. Rerun
assembly with the desired combination of parts to add missing documents and their
resident pointers. Existing documents and licensing are preserved by default.
Removing a part requires removing both its file and its pointer yourself; omitting
it from `--parts` does not remove it.

Use a reviewed, targeted change when adopting newer guide text into completed
documents. `--force` replaces copied documents with templates and can discard
project-specific content; it also requests a license comparison and possible
confirmation. Existing resident agreements remain intact.

For older layouts, move completed `ARCHITECTURE.md`, `DECISIONS.md` and
`FEEDBACK-LOG.md` into `docs/` and update their pointers together. Keep their actual
content rather than replacing it with blank templates. Move any required startup
or gate instructions out of ignored `.scaffold/` paths into tracked `docs/` files.

`.scaffold/manifest`, when present, records a local installation snapshot for
experiments. It is not required in a clone; use the installed files and Git history
when that local record is absent.

## Making a reusable template

Copy a completed project into a clean template directory and remove product-specific
details. Keep the decisions that stay the same across projects: commit conventions,
gate naming and house style. A known-stack template can carry a working gate; an
undecided-stack template can carry `docs/CHECK-GATE.md` until the agent chooses one.

Keep tracked `docs/` guides and `.gitignore` with the template. Leave out `.git/`
when starting a new project's independent history. A template that already includes
a license is ready to use directly. Assembly can add documents while preserving
that license. Update satellite pointers whenever the template's installed parts
change.
