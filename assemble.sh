#!/usr/bin/env bash
# Assemble local project instructions. See ASSEMBLY.md for the installation contract.
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
TARGET="" PARTS="" STACK="" RESIDENT="AGENTS.md" LICENSE_ID="" COPYRIGHT_HOLDER=""
FORCE=0 DRY=0 AUTO_COMMIT=1 OWN_REPO=0 COMMIT=0 EXPLICIT_LICENSE=0
LICENSE_REPLACE="" LICENSE_STATUS=created
ALL_PARTS="1 2 3 4 5 6"
SATELLITES="2 3 5 6"
declare -a PART_NAME=([1]="check-gate" [2]="blocked-work" [3]="contracts" [4]="agreements" [5]="decisions" [6]="feedback-channel")
declare -a PART_FILE=([2]="TODO.md" [3]="ARCHITECTURE.md" [5]="DECISIONS.md" [6]="FEEDBACK-LOG.md")
declare -a PART_DEST=([2]="TODO.md" [3]="docs/ARCHITECTURE.md" [5]="docs/DECISIONS.md" [6]="docs/FEEDBACK-LOG.md")
declare -a WRITES=() DELETES=() COMMIT_FILES=() CHECK_FILES=() EXISTING_LICENSES=()

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
note() { printf '  %s\n' "$*"; }
usage() {
  cat <<'USAGE'
usage: assemble.sh --target DIR --parts LIST [options]

  --target DIR     directory to install into (must exist)
  --parts LIST     comma-separated, e.g. 1,2,4 (or "all")
  --stack NAME     typescript-node | python | rust | go | generic-make
                   optional: without it, the agent chooses the gate commands
  --resident FILE  repository-relative agent instruction file (default: AGENTS.md)
  --license ID     MIT | Apache-2.0 | BSD-3-Clause (default: saved choice or MIT)
                   prompts before replacing different existing license text
  --author NAME    copyright holder (default: target/global Git user.name)
  --no-commit      leave changes uncommitted in an existing Git repository
  --force          replace copied scaffold files; prompt for a different license
  --dry-run        show planned changes and commit, without writing anything
  --list, --help   show this help

parts (choose the problems your project needs help with):
  1  check-gate        Define the checks that prove work is done, and what needs
                      human judgment. Installs docs/CHECK-GATE.md and
                      docs/OBSERVABILITY.md; --stack selects an example recipe.
  2  blocked-work      Record blocked tasks and their unblock conditions so the
                      agent can keep working on ready tasks. Installs TODO.md.
  3  contracts         Document module interfaces, data shapes and invariants
                      the agent must preserve. Installs docs/ARCHITECTURE.md.
  4  agreements        Set the agent's authority and working rules, and link the
                      other parts from its resident instructions (AGENTS.md by
                      default). Installs docs/STARTUP.md for product-brief setup.
  5  decisions         Record settled, deferred and open choices so the agent
                      does not revisit them. Installs docs/DECISIONS.md.
  6  feedback-channel  Turn human reviews of visual, audible or subjective work
                      into actionable feedback. Installs docs/FEEDBACK-LOG.md.

Include part 4 to make the other installed instructions discoverable.
Existing licenses are preserved by default; otherwise LICENSE is created.
With --license or --force, identical license text is kept without prompting;
different text requires confirmation before any changes. --dry-run never prompts.
Every installation adds /.scaffold/ to .gitignore. Existing Git repositories
get a local setup commit when files change; plain directories stay uncommitted.

example: assemble.sh --target ../my-project --parts 1,2,4 --stack python
USAGE
}
value_required() { [ -n "${2:-}" ] || die "$1 needs a value"; }
while [ $# -gt 0 ]; do
  case "$1" in
    --target) value_required "$@"; TARGET="$2"; shift 2 ;;
    --parts) value_required "$@"; PARTS="$2"; shift 2 ;;
    --stack) value_required "$@"; STACK="$2"; shift 2 ;;
    --resident) value_required "$@"; RESIDENT="$2"; shift 2 ;;
    --license) value_required "$@"; LICENSE_ID="$2"; EXPLICIT_LICENSE=1; shift 2 ;;
    --author) value_required "$@"; COPYRIGHT_HOLDER="$2"; shift 2 ;;
    --no-commit) AUTO_COMMIT=0; shift ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY=1; shift ;;
    --list|-l|--help|-h) usage; exit 0 ;;
    *) die "unknown argument: $1 (try --help)" ;;
  esac
done
[ -n "$TARGET" ] || die "--target is required"
[ -n "$PARTS" ] || die "--parts is required"
[ -d "$TARGET" ] || die "target directory does not exist: $TARGET"
TARGET="$(cd "$TARGET" && pwd -P)"
[ "$TARGET" != "$KIT" ] || die "refusing to install the kit into itself"

# Never inherit Git selectors for another checkout, index, or configuration.
git_at() (
  local directory="$1" variable pathspecs=--literal-pathspecs
  shift
  for variable in ${!GIT_@}; do unset "$variable"; done
  # check-ignore takes literal filenames itself and rejects pathspec magic.
  if [ "$1" = check-ignore ]; then pathspecs=--no-literal-pathspecs; fi
  git -C "$directory" --no-optional-locks "$pathspecs" "$@"
)
if command -v git >/dev/null 2>&1; then
  [ "$(git_at "$TARGET" rev-parse --is-bare-repository 2>/dev/null || true)" != true ] || die "target is a bare Git repository"
  if [ "$(git_at "$TARGET" rev-parse --is-inside-work-tree 2>/dev/null || true)" = true ]; then
    git_top="$(git_at "$TARGET" rev-parse --show-toplevel)"
    if [ "$(cd "$git_top" && pwd -P)" = "$TARGET" ]; then OWN_REPO=1; fi
  fi
elif [ -e "$TARGET/.git" ] || [ -L "$TARGET/.git" ]; then
  die "Git is required to install into this repository"
fi
if [ "$OWN_REPO" -eq 1 ] && [ "$AUTO_COMMIT" -eq 1 ]; then COMMIT=1; fi

# Recognize existing licensing without following links or assuming its contents.
shopt -s nullglob
for path in "$TARGET"/*; do
  name="$(printf '%s' "${path##*/}" | tr '[:upper:]' '[:lower:]')"
  case "$name" in
    license|licence|copying|license.*|licence.*|copying.*|license-*|licence-*|copying-*|licenses|licences)
      EXISTING_LICENSES+=("${path##*/}") ;;
  esac
done
shopt -u nullglob
LICENSE_REFERENCE=LICENSE
if [ "${#EXISTING_LICENSES[@]}" -eq 1 ]; then LICENSE_REFERENCE="${EXISTING_LICENSES[0]}"
elif [ "${#EXISTING_LICENSES[@]}" -gt 1 ]; then LICENSE_REFERENCE=docs/STARTUP.md; fi

# Managed files and their parents must remain inside the target.
safe_path() {
  local relative="$1" rest current component
  case "$relative" in
    ''|/*|*/|.|..|./*|../*|*/./*|*/../*|*/.|*/..|*$'\n'*|*$'\r'*) die "invalid managed path: $relative" ;;
  esac
  case "$(printf '%s' "$relative" | tr '[:upper:]' '[:lower:]')" in .git|.git/*|*/.git|*/.git/*) die "managed path enters Git metadata: $relative" ;; esac
  rest="$relative"; current="$TARGET"
  while [[ "$rest" == */* ]]; do
    component="${rest%%/*}"; rest="${rest#*/}"
    [ -n "$component" ] || die "invalid managed path: $relative"
    current="$current/$component"
    [ ! -L "$current" ] || die "managed parent is a symlink: $relative"
    [ ! -e "$current" ] || [ -d "$current" ] || die "managed parent is not a directory: $relative"
  done
  [ ! -L "$TARGET/$relative" ] || die "managed path is a symlink: $relative"
  [ ! -e "$TARGET/$relative" ] || [ -f "$TARGET/$relative" ] || die "managed path is not a regular file: $relative"
}
safe_path "$RESIDENT"
case "$(printf '%s' "${RESIDENT%%/*}" | tr '[:upper:]' '[:lower:]')" in
  license|licence|copying|license.*|licence.*|copying.*|license-*|licence-*|copying-*|licenses|licences)
    die "resident path conflicts with licensing: $RESIDENT" ;;
esac
case "$(printf '%s' "$RESIDENT" | tr '[:upper:]' '[:lower:]')" in
  license|.gitignore|.scaffold|.scaffold/*|docs|todo.md|docs/architecture.md|docs/decisions.md|docs/feedback-log.md|docs/startup.md|docs/check-gate.md|docs/observability.md)
    die "resident path conflicts with another managed file: $RESIDENT" ;;
esac
safe_path .scaffold/manifest
safe_path .gitignore
if [ -z "$LICENSE_ID" ] && [ -f "$TARGET/.scaffold/manifest" ]; then
  LICENSE_ID="$(awk '
    /^[[:space:]]*license([[:space:]]|[:=]|$)/ {
      if ($0 !~ /^license=[A-Za-z0-9.-]+$/ || seen++) exit 1
      value = substr($0, 9)
    }
    END { print value }
  ' "$TARGET/.scaffold/manifest")" || die "malformed or duplicate license selection in .scaffold/manifest"
fi
LICENSE_ID="${LICENSE_ID:-MIT}"
case "$LICENSE_ID" in
  MIT) LICENSE_FILE="license-mit.txt" ;;
  Apache-2.0) LICENSE_FILE="license-apache-2.0.txt" ;;
  BSD-3-Clause) LICENSE_FILE="license-bsd-3-clause.txt" ;;
  *) die "unsupported license '$LICENSE_ID'; choose MIT, Apache-2.0, or BSD-3-Clause" ;;
esac
if [ "$PARTS" = all ]; then SELECTED="$ALL_PARTS"; else SELECTED="$(printf '%s' "$PARTS" | tr ',' ' ')"; fi
[ -n "${SELECTED// /}" ] || die "select at least one part"
for part in $SELECTED; do
  case " $ALL_PARTS " in *" $part "*) ;; *) die "no such part: $part (try --list)" ;; esac
done
has_part() { case " $SELECTED " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
case "$STACK" in ''|typescript-node|python|rust|go|generic-make) ;; *) die "unsupported stack: $STACK" ;; esac

if [ -z "$COPYRIGHT_HOLDER" ] && command -v git >/dev/null 2>&1; then
  if [ "$OWN_REPO" -eq 1 ]; then COPYRIGHT_HOLDER="$(git_at "$TARGET" config user.name || true)"
  else COPYRIGHT_HOLDER="$(git_at "$TARGET" config --global user.name || true)"; fi
fi
if [ "${#EXISTING_LICENSES[@]}" -eq 0 ] || [ "$EXPLICIT_LICENSE" -eq 1 ] || [ "$FORCE" -eq 1 ]; then
  case "$COPYRIGHT_HOLDER" in *[![:space:]]*) ;; *) die "copyright holder is missing; supply --author NAME or configure Git user.name" ;; esac
fi
case "$COPYRIGHT_HOLDER" in *$'\n'*|*$'\r'*) die "copyright holder must be a single line" ;; esac
if [ "$OWN_REPO" -eq 1 ]; then
  tracked_helpers="$(git_at "$TARGET" ls-files -- .scaffold)"
  if git_at "$TARGET" rev-parse --verify HEAD >/dev/null 2>&1; then
    tracked_helpers="$tracked_helpers$(git_at "$TARGET" ls-tree -r --name-only HEAD -- .scaffold)"
  fi
  [ -z "$tracked_helpers" ] || die ".scaffold is already tracked; an ignore rule cannot untrack it. Resolve that first."
fi
if [ "$COMMIT" -eq 1 ]; then
  git_at "$TARGET" symbolic-ref -q HEAD >/dev/null || die "target has a detached HEAD; use --no-commit or select a branch"
  if ! git_at "$TARGET" var GIT_AUTHOR_IDENT >/dev/null 2>&1 || ! git_at "$TARGET" var GIT_COMMITTER_IDENT >/dev/null 2>&1; then
    die "configure the target Git author/email, or use --no-commit"
  fi
  for state in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply; do
    state_path="$(git_at "$TARGET" rev-parse --git-path "$state")"
    case "$state_path" in /*) ;; *) state_path="$TARGET/$state_path" ;; esac
    [ ! -e "$state_path" ] || die "target has an unfinished Git operation; finish it or use --no-commit"
  done
fi

# Prepare outputs first so validation failures leave the target untouched.
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT
OUTPUT="$STAGING/output"
mkdir "$OUTPUT"
plan_copy() {
  local source="$1" destination="$2"
  safe_path "$destination"
  case "$destination" in .scaffold/*) ;; *) CHECK_FILES+=("$destination") ;; esac
  mkdir -p "$OUTPUT/$(dirname "$destination")"
  cp "$source" "$OUTPUT/$destination"
  if [ -f "$TARGET/$destination" ] && cmp -s "$OUTPUT/$destination" "$TARGET/$destination"; then return; fi
  WRITES+=("$destination")
  case "$destination" in .scaffold/*) ;; *) COMMIT_FILES+=("$destination") ;; esac
}
plan_template() {
  local source="$1" destination="$2"
  safe_path "$destination"
  CHECK_FILES+=("$destination")
  if [ -f "$TARGET/$destination" ] && [ "$FORCE" -eq 0 ]; then note "skip   $destination (exists; --force to replace)"
  else plan_copy "$source" "$destination"; fi
}
if [ "${#EXISTING_LICENSES[@]}" -gt 0 ] && [ "$EXPLICIT_LICENSE" -eq 0 ] && [ "$FORCE" -eq 0 ]; then
  LICENSE_STATUS=preserved
  for path in "${EXISTING_LICENSES[@]}"; do note "keep   $path (existing license)"; done
else
  license_destination=LICENSE
  if [ "${#EXISTING_LICENSES[@]}" -gt 0 ]; then
    [ "${#EXISTING_LICENSES[@]}" -eq 1 ] || die "multiple existing license paths; preserve them by omitting --license and --force, or resolve them manually (nothing installed)"
    license_destination="${EXISTING_LICENSES[0]}"
    safe_path "$license_destination"
  fi
  COPYRIGHT_YEAR="$(date +%Y)"
  TELEOS_COPYRIGHT_HOLDER="$COPYRIGHT_HOLDER" TELEOS_COPYRIGHT_YEAR="$COPYRIGHT_YEAR" awk '
    function replace_literal(text, token, value, at, result) {
      result = ""
      while ((at = index(text, token)) > 0) {
        result = result substr(text, 1, at - 1) value
        text = substr(text, at + length(token))
      }
      return result text
    }
    { print replace_literal(replace_literal($0, "{{YEAR}}", ENVIRON["TELEOS_COPYRIGHT_YEAR"]), "{{COPYRIGHT_HOLDER}}", ENVIRON["TELEOS_COPYRIGHT_HOLDER"]) }
  ' "$KIT/parts/4-agreements/$LICENSE_FILE" > "$STAGING/license-rendered"
  if [ -f "$TARGET/$license_destination" ] && cmp -s "$STAGING/license-rendered" "$TARGET/$license_destination"; then
    LICENSE_STATUS=unchanged
    note "keep   $license_destination (identical license text)"
  else
    if [ "${#EXISTING_LICENSES[@]}" -gt 0 ]; then
      LICENSE_REPLACE="$license_destination"
      LICENSE_STATUS=replaced
    fi
    plan_copy "$STAGING/license-rendered" "$license_destination"
  fi
fi
for part in $SATELLITES; do
  has_part "$part" || continue
  destination="${PART_DEST[$part]}"
  if [ "$part" != 2 ] && { [ -e "$TARGET/${PART_FILE[$part]}" ] || [ -L "$TARGET/${PART_FILE[$part]}" ]; }; then
    safe_path "${PART_FILE[$part]}"
    [ ! -e "$TARGET/$destination" ] && [ ! -L "$TARGET/$destination" ] || die "both ${PART_FILE[$part]} and $destination exist; resolve the conflict first"
    plan_copy "$TARGET/${PART_FILE[$part]}" "$destination"
    DELETES+=("${PART_FILE[$part]}")
    COMMIT_FILES+=("${PART_FILE[$part]}")
    CHECK_FILES+=("${PART_FILE[$part]}")
  else plan_template "$KIT/parts/$part-${PART_NAME[$part]}/${PART_FILE[$part]}" "$destination"; fi
done
if has_part 1; then
  if [ -n "$STACK" ]; then GATE_SOURCE="$KIT/parts/1-check-gate/stacks/$STACK.md"
  else GATE_SOURCE="$KIT/parts/1-check-gate/deferred.md"; fi
  plan_template "$GATE_SOURCE" docs/CHECK-GATE.md
  plan_template "$KIT/parts/1-check-gate/observability.md" docs/OBSERVABILITY.md
fi
if has_part 4; then
  plan_template "$KIT/parts/4-agreements/startup.md" docs/STARTUP.md
  : > "$STAGING/pointers"
  if has_part 1; then
    # shellcheck disable=SC2016 # Literal Markdown code spans.
    printf '%s\n' '- `docs/CHECK-GATE.md` — choose and apply the gate commands during startup.' >> "$STAGING/pointers"
  fi
  for part in $SATELLITES; do
    has_part "$part" || continue
    cat "$KIT/parts/4-agreements/pointers/$part-${PART_NAME[$part]}.md" >> "$STAGING/pointers"
  done
  awk -v fragments="$STAGING/pointers" '
    $0 == "{{POINTERS}}" {
      if ((getline line < fragments) > 0) {
        print "Read these first:"; print ""; print line
        while ((getline line < fragments) > 0) print line
      }
      next
    }
    { print }
  ' "$KIT/parts/4-agreements/agreements.md" > "$STAGING/agreements"
  if [ ! -f "$TARGET/$RESIDENT" ]; then plan_copy "$STAGING/agreements" "$RESIDENT"
  else
    # A migrated licensing pointer can point at startup without supplying agreements.
    resident_has_agreements=0
    if grep -Fq 'docs/STARTUP.md' "$TARGET/$RESIDENT" \
      || grep -Fq '.scaffold/startup.md' "$TARGET/$RESIDENT" \
      || grep -Eiq '^#{1,6}[[:space:]]+Working agreements[[:space:]]*$' "$TARGET/$RESIDENT"; then
      resident_has_agreements=1
    fi
    # Migrate known installed references while retaining surrounding project text.
    TELEOS_LICENSE_REFERENCE="$LICENSE_REFERENCE" awk -v selected=" $SELECTED " '
      function replace_literal(text, token, value, at, result) {
        result = ""
        while ((at = index(text, token)) > 0) {
          result = result substr(text, 1, at - 1) value
          text = substr(text, at + length(token))
        }
        return result text
      }
      function move_reference(text, filename, escaped, pattern, result, matched) {
        text = replace_literal(text, "`" filename "`", "`docs/" filename "`")
        text = replace_literal(text, "`./" filename "`", "`docs/" filename "`")
        escaped = filename; gsub(/[.]/, "[.]", escaped)
        pattern = "[]][(]([.]/)?" escaped "([)#? \t])"
        result = ""
        while (match(text, pattern)) {
          matched = substr(text, RSTART, RLENGTH)
          result = result substr(text, 1, RSTART - 1) "](docs/" filename substr(matched, length(matched), 1)
          text = substr(text, RSTART + RLENGTH)
        }
        return result text
      }
      { gsub(/\.scaffold\/startup\.md/, "docs/STARTUP.md")
        $0 = replace_literal($0, ".scaffold/licensing.md", ENVIRON["TELEOS_LICENSE_REFERENCE"])
        if (index(selected, " 1 ")) gsub(/\.scaffold\/check-gate-[A-Za-z0-9-]+\.md/, "docs/CHECK-GATE.md")
        if (index(selected, " 3 ")) $0 = move_reference($0, "ARCHITECTURE.md")
        if (index(selected, " 5 ")) $0 = move_reference($0, "DECISIONS.md")
        if (index(selected, " 6 ")) $0 = move_reference($0, "FEEDBACK-LOG.md")
        print }
    ' "$TARGET/$RESIDENT" > "$STAGING/resident"
    if [ "$resident_has_agreements" -eq 1 ]; then
      if ! grep -Fq 'docs/STARTUP.md' "$STAGING/resident"; then
        awk '/^## This project:/ { exit } { print }' "$KIT/parts/4-agreements/agreements.md" > "$STAGING/intro"
        cat "$STAGING/resident" >> "$STAGING/intro"
        cp "$STAGING/intro" "$STAGING/resident"
      fi
      if has_part 1 && ! grep -Fq 'docs/CHECK-GATE.md' "$STAGING/resident"; then
        # shellcheck disable=SC2016 # Literal Markdown code spans.
        printf '\n%s\n' '- `docs/CHECK-GATE.md` — choose and apply the gate commands during startup.' >> "$STAGING/resident"
      fi
      for part in $SATELLITES; do
        has_part "$part" || continue
        if ! grep -Fq "${PART_DEST[$part]}" "$STAGING/resident"; then
          printf '\n' >> "$STAGING/resident"
          cat "$KIT/parts/4-agreements/pointers/$part-${PART_NAME[$part]}.md" >> "$STAGING/resident"
        fi
      done
    else { printf '\n---\n\n'; cat "$STAGING/agreements"; } >> "$STAGING/resident"; fi
    plan_copy "$STAGING/resident" "$RESIDENT"
  fi
fi
if [ -f "$TARGET/.gitignore" ]; then cp "$TARGET/.gitignore" "$STAGING/ignore"
else : > "$STAGING/ignore"; fi
if [ "$(awk 'NF && $0 !~ /^[[:space:]]*#/ { last = $0 } END { print last }' "$STAGING/ignore")" != '/.scaffold/' ]; then
  [ ! -s "$STAGING/ignore" ] || printf '\n' >> "$STAGING/ignore"
  printf '/.scaffold/\n' >> "$STAGING/ignore"
fi
plan_copy "$STAGING/ignore" .gitignore
kit_commit="$(git_at "$KIT" rev-parse --short HEAD 2>/dev/null || printf unknown)"
manifest_stack="${STACK:-none}"
if has_part 1 && [ -z "$STACK" ]; then manifest_stack=unspecified; fi
cat > "$STAGING/manifest" <<MANIFEST
# Local installation metadata; tracked instructions work without this file.
installed=$(date +%Y-%m-%d)
parts=$(printf '%s' "$SELECTED" | tr ' ' ',')
stack=$manifest_stack
resident=$RESIDENT
# Selected template; license_status=preserved means existing licensing was kept.
license=$LICENSE_ID
license_status=$LICENSE_STATUS
author=$COPYRIGHT_HOLDER
kit_commit=$kit_commit
MANIFEST
plan_copy "$STAGING/manifest" .scaffold/manifest

if [ "$COMMIT" -eq 1 ]; then
  for path in "${CHECK_FILES[@]:-}"; do
    [ -n "$path" ] || continue
    [ -z "$(git_at "$TARGET" status --porcelain --untracked-files=all -- "$path")" ] \
      || die "pending user changes at $path; commit them first or use --no-commit (nothing installed)"
    ignore_status=0
    git_at "$TARGET" check-ignore -q -- "$path" || ignore_status=$?
    case "$ignore_status" in
      0) die "managed file is ignored by Git: $path; use --no-commit or correct the ignore rule" ;;
      1) ;;
      *) die "could not check ignore rules for $path; nothing installed" ;;
    esac
  done
fi
if [ -n "$LICENSE_REPLACE" ]; then
  if [ "$DRY" -eq 1 ]; then
    note "would ask to overwrite $LICENSE_REPLACE with $LICENSE_ID (copyright $COPYRIGHT_YEAR $COPYRIGHT_HOLDER)"
  else
    printf 'Existing license text differs. Overwrite %s with %s (copyright %s %s)? [y/N] ' \
      "$LICENSE_REPLACE" "$LICENSE_ID" "$COPYRIGHT_YEAR" "$COPYRIGHT_HOLDER" >&2
    answer=""
    IFS= read -r answer || die "license replacement not confirmed; installation has made no changes"
    case "$answer" in
      y|Y|yes|YES|Yes) ;;
      *) die "license replacement not confirmed; installation has made no changes" ;;
    esac
  fi
fi
printf '\nassembling parts [%s] into %s\n' "$(printf '%s' "$SELECTED" | tr ' ' ',')" "$TARGET"
for path in "${WRITES[@]:-}"; do
  [ -n "$path" ] || continue
  if [ "$DRY" -eq 1 ]; then note "would write $path"
  else mkdir -p "$TARGET/$(dirname "$path")"; cp "$OUTPUT/$path" "$TARGET/$path"; note "write  $path"; fi
done
for path in "${DELETES[@]:-}"; do
  [ -n "$path" ] || continue
  if [ "$DRY" -eq 1 ]; then note "would remove $path after relocating it into docs/"
  else rm "$TARGET/$path"; note "move   $path into docs/"; fi
done
if [ "$COMMIT" -eq 1 ]; then
  if [ "${#COMMIT_FILES[@]}" -eq 0 ]; then note "no tracked changes to commit"
  elif [ "$DRY" -eq 1 ]; then note "would commit changed installed files (excluding preserved licenses and .scaffold/)"
  else
    git_at "$TARGET" add -- "${COMMIT_FILES[@]}" || die "files installed, but staging failed; changes remain available for review"
    git_at "$TARGET" commit --only -m "Add Teleos project scaffolding" -- "${COMMIT_FILES[@]}" \
      || die "files installed, but the commit failed; changes remain available for review"
  fi
else note "changes left uncommitted"; fi
if [ "$DRY" -eq 1 ]; then
  printf '\nDry run complete; no files or commits created.\n'
  exit 0
fi
printf '\nnext session:\n\n'
if has_part 4; then
  printf '  Describe the product. The agent reads docs/STARTUP.md through %s,\n' "$RESIDENT"
  printf '  completes the scaffold and any selected gate, and continues building.\n'
else
  printf '  Add the installed document pointers to your agent instructions, or\n'
  printf '  include part 4 to supply the resident instructions and startup guide.\n'
fi
printf '  Project licensing is %s. .scaffold/ holds ignored local metadata only.\n\n' "$LICENSE_STATUS"
