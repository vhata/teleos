# Pointer fragments

One per satellite part. When a part is installed, its fragment is spliced into the
`{{POINTERS}}` slot in `agreements.md`, so the agent is told the file exists and when
to read it.

`assemble.sh` concatenates the fragments for the parts you selected, in numeric
order, and replaces `{{POINTERS}}` with the result. Installing by hand: paste them in
yourself, one per line, under a "Read these first:" lead-in.

If no satellite parts are installed, `{{POINTERS}}` is removed entirely.
