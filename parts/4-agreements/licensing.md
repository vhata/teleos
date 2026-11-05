# New-project license selection

Preserve existing license files, including `LICENSE` or `COPYING`, and existing
copyright notices. The selection below applies only to a newly authored project
with no existing product code or license. Do not relicense an existing project
because the manifest names a different license. Explicit user instructions take
precedence.

Read this before the startup procedure. Read `.scaffold/manifest` as data, never
source it as shell code. Its `license` value is the owner's choice made during
assembly. It overrides any default mentioned in an older startup guide. An older
manifest with no `license` value defaults to MIT; an unsupported value is an error,
not permission to silently choose a different license. Do not ask the user to
choose or confirm a license already selected here.

| Manifest value | Bundled template |
|---|---|
| `MIT` | `.scaffold/license-mit.txt` |
| `Apache-2.0` | `.scaffold/license-apache-2.0.txt` |
| `BSD-3-Clause` | `.scaffold/license-bsd-3-clause.txt` |

For a new project, copy the selected template to `LICENSE`. Substitute `{{YEAR}}`
with the current year and `{{COPYRIGHT_HOLDER}}` with the project owner's name. Use
the configured Git author name for a new personal project unless ownership
information says otherwise. Never use the kit author's identity as a fallback. If
the owner or Git identity is missing or ambiguous, ask for that fact and continue
independent setup while waiting. Do not change global Git configuration.

Keep the rest of the license text intact. The Apache-2.0 template includes the full
standard appendix and its example `[yyyy]` and `[name of copyright owner]` fields;
these are explanatory license text, not active scaffold prompts. The copyright
notice at the top supplies the new project's identity.

Keep reusable templates under `.scaffold/` unchanged. If templates from earlier
selections are still present, use the one named above for the current manifest
value. No network access is needed to obtain the supported license text.
