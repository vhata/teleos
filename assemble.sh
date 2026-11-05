#!/usr/bin/env bash
# Assemble a combination of scaffolding parts into a target repository.
# See ASSEMBLY.md for what each part does and how to install by hand.

set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET=""
PARTS=""
STACK=""
RESIDENT="AGENTS.md"
LICENSE_ID=""
FORCE=0
DRY=0

ALL_PARTS="1 2 3 4 5 6"
SATELLITES="2 3 5 6"
declare -a PART_NAME=(
  [1]="check-gate" [2]="blocked-work" [3]="contracts"
  [4]="agreements" [5]="decisions" [6]="feedback-channel"
)
declare -a PART_FILE=(
  [2]="TODO.md" [3]="ARCHITECTURE.md" [5]="DECISIONS.md" [6]="FEEDBACK-LOG.md"
)

die() { printf 'error: %s\n' "$*" >&2; exit 1; }
note() { printf '  %s\n' "$*"; }

usage() {
  cat <<'USAGE'
usage: assemble.sh --target DIR --parts LIST [--stack NAME] [options]

  --target DIR     repository to install into (must exist)
  --parts LIST     comma-separated, e.g. 1,2,4  (or "all")
  --stack NAME     typescript-node | python | rust | go | generic-make
                   required when part 1 is selected
  --resident FILE  file the agent auto-loads (default: AGENTS.md)
  --license ID     MIT | Apache-2.0 | BSD-3-Clause
                   default: saved selection, or MIT for a new installation
  --force          overwrite copied files; preserve existing resident agreements
  --dry-run        print what would happen, change nothing
  --list           show the parts and exit

parts:
  1  check-gate        one command that decides done        (per stack)
  2  blocked-work      TODO.md with Blocked by / Ready
  3  contracts         ARCHITECTURE.md, seams and invariants
  4  agreements        the resident block; carries the pointers
  5  decisions         DECISIONS.md, settled / deferred / open
  6  feedback-channel  FEEDBACK-LOG.md, for work a machine cannot judge

Part 4 is the substrate: it is the only part placed in the auto-loaded file, and it
carries the pointer lines that make the others visible. Installing satellites
without it is allowed, and warned about, because the agent will not be told they
exist.
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target)   TARGET="${2:-}"; shift 2 ;;
    --parts)    PARTS="${2:-}"; shift 2 ;;
    --stack)    STACK="${2:-}"; shift 2 ;;
    --resident) RESIDENT="${2:-}"; shift 2 ;;
    --license)
      [ -n "${2:-}" ] || die "--license needs an ID (MIT, Apache-2.0, BSD-3-Clause)"
      LICENSE_ID="$2"; shift 2 ;;
    --force)    FORCE=1; shift ;;
    --dry-run)  DRY=1; shift ;;
    --list|-l)  usage; exit 0 ;;
    -h|--help)  usage; exit 0 ;;
    *)          die "unknown argument: $1 (try --help)" ;;
  esac
done

[ -n "$TARGET" ] || { usage >&2; die "--target is required"; }
[ -n "$PARTS" ]  || { usage >&2; die "--parts is required"; }
[ -d "$TARGET" ] || die "target directory does not exist: $TARGET"
TARGET="$(cd "$TARGET" && pwd)"
[ "$TARGET" != "$KIT" ] || die "refusing to install the kit into itself"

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
  MIT)          LICENSE_FILE="license-mit.txt" ;;
  Apache-2.0)   LICENSE_FILE="license-apache-2.0.txt" ;;
  BSD-3-Clause) LICENSE_FILE="license-bsd-3-clause.txt" ;;
  *) die "unsupported license '$LICENSE_ID'; choose MIT, Apache-2.0, or BSD-3-Clause" ;;
esac
[ -f "$KIT/parts/4-agreements/$LICENSE_FILE" ] || die "missing bundled license template: $LICENSE_FILE"

if [ "$PARTS" = "all" ]; then
  SELECTED="$ALL_PARTS"
else
  SELECTED="$(printf '%s' "$PARTS" | tr ',' ' ')"
fi

for p in $SELECTED; do
  case " $ALL_PARTS " in *" $p "*) ;; *) die "no such part: $p (try --list)" ;; esac
done

has_part() { case " $SELECTED " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

if has_part 1; then
  [ -n "$STACK" ] || die "part 1 needs --stack (typescript-node, python, rust, go, generic-make)"
  [ -f "$KIT/parts/1-check-gate/stacks/$STACK.md" ] \
    || die "no recipe for stack '$STACK'; see $KIT/parts/1-check-gate/stacks/"
fi

WARN_NO_RESIDENT=0
if ! has_part 4; then
  for p in $SATELLITES; do
    if has_part "$p"; then WARN_NO_RESIDENT=1; fi
  done
fi

install_file() {  # src dst
  local src="$1" dst="$2"
  if [ -e "$dst" ] && [ "$FORCE" -eq 0 ]; then
    note "skip   $(basename "$dst")  (exists; --force to overwrite)"
    return 0
  fi
  if [ "$DRY" -eq 1 ]; then note "would write $(basename "$dst")"; return 0; fi
  cp "$src" "$dst"
  note "write  $(basename "$dst")"
}

printf '\nassembling parts [%s] into %s\n\n' "$(echo "$SELECTED" | tr ' ' ',')" "$TARGET"

# --- satellites -------------------------------------------------------------
for p in $SATELLITES; do
  has_part "$p" || continue
  install_file "$KIT/parts/$p-${PART_NAME[$p]}/${PART_FILE[$p]}" "$TARGET/${PART_FILE[$p]}"
done

# --- part 4: resident block, with pointers for whatever was selected --------
if has_part 4; then
  if [ "$DRY" -eq 0 ]; then mkdir -p "$TARGET/.scaffold"; fi
  install_file "$KIT/parts/4-agreements/startup.md" "$TARGET/.scaffold/startup.md"
  install_file "$KIT/parts/4-agreements/licensing.md" "$TARGET/.scaffold/licensing.md"
  install_file "$KIT/parts/4-agreements/$LICENSE_FILE" "$TARGET/.scaffold/$LICENSE_FILE"
  tmp_p="$(mktemp)"; tmp_b="$(mktemp)"
  trap 'rm -f "$tmp_p" "$tmp_b"' EXIT
  if has_part 1; then
    # shellcheck disable=SC2016 # Markdown backticks are literal.
    printf -- '- `.scaffold/check-gate-%s.md` — apply this recipe during startup and record the gate command.\n' "$STACK" >> "$tmp_p"
  fi
  for p in $SATELLITES; do
    has_part "$p" || continue
    cat "$KIT/parts/4-agreements/pointers/$p-${PART_NAME[$p]}.md" >> "$tmp_p"
  done

  if [ -s "$tmp_p" ]; then
    awk -v f="$tmp_p" '
      $0 == "{{POINTERS}}" {
        print "Read these first:"; print ""
        while ((getline line < f) > 0) print line
        next
      }
      { print }
    ' "$KIT/parts/4-agreements/agreements.md" > "$tmp_b"
  else
    grep -v '^{{POINTERS}}$' "$KIT/parts/4-agreements/agreements.md" > "$tmp_b"
  fi

  if [ "$DRY" -eq 1 ]; then
    note "would add the agreements block to $RESIDENT"
  elif [ -e "$TARGET/$RESIDENT" ]; then
    if grep -Fq '.scaffold/startup.md' "$TARGET/$RESIDENT" && grep -Fq '.scaffold/licensing.md' "$TARGET/$RESIDENT"; then
      note "skip   $RESIDENT  (already has startup instructions)"
    elif grep -Fq '.scaffold/startup.md' "$TARGET/$RESIDENT" || grep -Eiq '^#{1,6}[[:space:]]+Working agreements[[:space:]]*$' "$TARGET/$RESIDENT"; then
      {
        awk '/^## This project:/ { exit } { print }' "$KIT/parts/4-agreements/agreements.md"
        cat "$TARGET/$RESIDENT"
      } > "$tmp_b"
      cat "$tmp_b" > "$TARGET/$RESIDENT"
      note "update $RESIDENT  (startup instructions added; existing agreements preserved)"
    else
      { printf '\n---\n\n'; cat "$tmp_b"; } >> "$TARGET/$RESIDENT"
      note "append $RESIDENT  (agreements block added at the end)"
    fi
  else
    cp "$tmp_b" "$TARGET/$RESIDENT"
    note "write  $RESIDENT"
  fi
fi

# --- part 1: the gate cannot be copied in safely, so hand over the recipe ---
if has_part 1; then
  if [ "$DRY" -eq 1 ]; then
    note "would place the $STACK check-gate recipe in .scaffold/"
  else
    mkdir -p "$TARGET/.scaffold"
    install_file "$KIT/parts/1-check-gate/stacks/$STACK.md" "$TARGET/.scaffold/check-gate-$STACK.md"
    install_file "$KIT/parts/1-check-gate/observability.md" "$TARGET/.scaffold/observability.md"
  fi
fi

# --- manifest ---------------------------------------------------------------
if [ "$DRY" -eq 0 ]; then
  kit_commit="$(cd "$KIT" && git rev-parse --short HEAD 2>/dev/null || echo unknown)"
  mkdir -p "$TARGET/.scaffold"
  cat > "$TARGET/.scaffold/manifest" <<MANIFEST
# written by assemble.sh; used by EXPERIMENTS.md to know what was installed
installed=$(date +%Y-%m-%d)
parts=$(echo "$SELECTED" | tr ' ' ',')
stack=${STACK:-none}
resident=$RESIDENT
license=$LICENSE_ID
kit_commit=$kit_commit
MANIFEST
  note "write  .scaffold/manifest"
fi

# --- next session ----------------------------------------------------------
printf '\nnext session:\n\n'
if [ "$WARN_NO_RESIDENT" -eq 1 ]; then
  printf '  WARNING: satellites installed without part 4. Nothing tells the agent\n'
  printf '           they exist, so they will sit unread. Add pointer lines by\n'
  printf '           hand, or re-run with part 4 included.\n\n'
fi
if has_part 4; then
  printf '  Describe what you want to build. The agent reads .scaffold/startup.md\n'
  printf '  through %s, completes the scaffold, applies the selected gate, and\n' "$RESIDENT"
  printf '  continues the task. New projects use %s and two setup commits:\n' "$LICENSE_ID"
  printf '  README + license first, completed scaffold second. Existing project\n'
  printf '  rules and explicit user instructions take precedence.\n'
else
  printf '  New-project license selection: %s.\n' "$LICENSE_ID"
  printf '  Include part 4 to have the agent complete setup from your product brief.\n'
  printf '  Otherwise complete the placeholders and apply any selected gate recipe\n'
  printf '  yourself, then tell the agent where to read the installed files.\n'
fi
printf '\n'
