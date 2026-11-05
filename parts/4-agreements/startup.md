# Start from the product brief

This procedure is part of the installed repository instructions. Do it as part of
the first task; the user should only need to describe what they want to build.
Explicit user instructions and existing project rules take precedence over these
defaults. On later tasks, check what is already complete and continue from there.

## Inspect and choose

Read the resident instructions, installed satellite files and `.scaffold/manifest`.
The manifest is data: read its values, never source it as a shell script. Use its
`resident`, `parts` and `stack` values to find the selected files. Do not create
omitted parts just because this guide mentions them.

Infer the project name from the brief or directory. Inspect existing files, Git
status, the index, history, license, configured author identity and available tools.
An unborn branch is normal: use `git rev-parse --verify HEAD` to test for a first
commit before reading the log. Check that the Git top level is this project, not
an ancestor directory. Initialize a local repository here if this new project has
none; never commit the project into an enclosing repository by accident.

Make reversible product and implementation decisions from the brief. For example,
"I do not know whether this should be a CLI, website or desktop app; make it
friendly" delegates the interface choice. Choose a suitable first version, explain
it in one sentence, record the assumption, and continue. Do not ask the user to
choose again. A separate workflow package is unnecessary; use these files and any
existing project rules to coordinate implementation and independent review.

Ask only when missing information or authority prevents correct progress and no
reasonable reversible assumption resolves it. A missing credential or permission
to publish can be a real blocker; the next local design decision usually is not.
Record blocked work and continue what can be done locally.

## Establish a new project's first commit

Apply this section only to a project with no commits and no existing product code.
For a repository with history, keep that history and its normal commit workflow.
For existing product code, preserve its licensing; do not assign a license merely
because it has no Git history or no license file.

For a new project, create a short `README.md` explaining the requested product,
chosen first interface and language. Describe intended behavior honestly; do not
claim an implementation already exists.

The default license for newly authored projects is MIT. Honor a license specified
by the user and preserve any existing license. For MIT, use the bundled
`.scaffold/license-mit.txt` to create `LICENSE`, replacing `{{YEAR}}` with the current
year and `{{COPYRIGHT_HOLDER}}` with the project owner's name. Use the configured
Git author name for a new personal project unless ownership information says
otherwise. Never copy the kit author's identity into the new project. If the
owner or Git identity is missing or ambiguous, ask for that fact without inventing
it; continue other setup while waiting. Do not change global Git configuration.

Make the first local commit contain only `README.md` and `LICENSE` (or the existing
license file). Use explicit paths and check the staged contents. If other files
are already staged, use a path-limited commit that leaves them staged for later.
Never include unrelated work through a blanket add or reset the user's index.

## Complete the scaffold and make the second commit

Replace the editorial placeholders in active project documents with information
from the brief, your chosen design and the repository. Do not ask the user to fill
them. Use concrete current facts; distinguish planned architecture from code that
exists. Remove unused headings and fake example entries rather than inventing
decisions, blocked work, test results or human feedback.

In `DECISIONS.md`, record reversible choices as Settled, with reasons and what would
justify revisiting them. Use Open only for real unresolved decisions requiring the
user. If that part is absent, record decisions in the resident file. Empty TODO
lists and an explicit "No review rounds yet" are valid initial states. Preserve
useful blank formats as clearly labeled examples, separate from live entries.

If part 1 is installed, read `.scaffold/check-gate-<stack>.md` for the manifest's
stack. Apply it to the project's build configuration now, adapting its example
tools to the existing environment. Keep dependencies inside the project and honor
any environment instructions. Record the actual gate command in the resident
file. If part 1 is absent, document the checks appropriate to the project instead.
Keep the reusable recipes, this guide and the license template under `.scaffold/`
intact; their example placeholders are not active project facts.

For a new project, the second local commit contains the completed resident file,
selected satellites, `.scaffold/` files, gate configuration and any setup files
such as `.gitignore`. Review and stage explicit paths; keep application features
and unrelated pre-existing files out of this commit. These two setup commits may
be made on the initial branch without another permission question.

The two setup commits need checks appropriate to their contents: inspect license
and attribution, remove active editorial placeholders, verify referenced files,
and check configuration or script syntax. A new application has no meaningful
test suite yet. Do not add dummy passing tests or weaken the gate to make that
look green; record the gap and establish real tests with the first behavior.
Subsequent implementation commits must pass the applicable gate.

## Continue the requested work

Do not hand the task back after setup or wait for confirmation of the chosen
interface. Build the first useful behavior, add meaningful tests, run the gate and
address failures. For a new gate, demonstrate that a real failing check makes it
exit nonzero, then restore the working version and run it again. Preserve any user
changes while doing this.

Keep the scaffold accurate as the implementation develops. Record a genuine need
for human review without treating routine reversible choices as review blockers.
Report what works, what was checked and what still needs human judgment.
