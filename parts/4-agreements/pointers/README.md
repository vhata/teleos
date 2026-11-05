# Pointer fragments

One per satellite part. When a part is installed, its fragment is spliced into the
`{{POINTERS}}` slot in `agreements.md`, so the agent is told the file exists and when
to read it.

`assemble.sh` concatenates the fragments for the parts you selected, in numeric
order, and replaces `{{POINTERS}}` with the result. Installing by hand: paste them in
yourself, one per line, under a "Read these first:" lead-in.

When part 1 is selected, the script also adds a pointer to its installed gate recipe
before the satellites, so the agent can apply it during startup.

If neither a gate recipe nor satellite parts are selected, `{{POINTERS}}` is removed
entirely. The startup instructions remain present with part 4 alone.
