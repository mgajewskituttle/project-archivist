#!/usr/bin/env bash
# Knowledge-base integrity check, for one KB or every KB in a workspace.
#   --hook       Stop hook mode: exit 2 (blocks stop) if issues were found that were not already present when the
#                session started (see --baseline). Silent outside a KB. Reads the hook JSON on stdin.
#   --baseline   SessionStart mode: record the issues present now for this session (once per session id), so the
#                Stop hook only blocks on new ones. Prints the number of pre-existing issues. Reads hook JSON on stdin.
#   --full       Report mode for /project-archivist:lint: also checks broken relative links. Exit 1 if issues.
#   [DIR]        optional start directory (default: $CLAUDE_PROJECT_DIR or pwd)
# Checks per KB:
#   1. every .md file is indexed: linked (or named in `code`) from its directory README.md, an ancestor
#      directory's README.md, or INDEX.md — matched exactly, by path relative to that index file
#   2. every non-.md file has a sidecar <file>.md
#   3. (--full) relative Markdown links resolve

MODE="${1:---full}"
START="${2:-${CLAUDE_PROJECT_DIR:-$(pwd)}}"
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPTS/lib.sh"

session_id=""
if [ "$MODE" = "--hook" ] || [ "$MODE" = "--baseline" ]; then
  input=$(cat 2>/dev/null)
  if [ "$MODE" = "--hook" ]; then
    # Avoid an infinite loop: if we already blocked once this turn, let Claude stop.
    active=$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null)
    [ "$active" = "true" ] && exit 0
  fi
  session_id=$(printf '%s' "$input" | jq -r '.session_id // empty' 2>/dev/null | tr -cd 'A-Za-z0-9_-')
fi

roots=$(kb_roots "$START")
[ -z "$roots" ] && exit 0
count=$(printf '%s\n' "$roots" | wc -l | tr -d ' ')

# listed INDEXFILE TARGET -> true if INDEXFILE links to TARGET (or names it in `code`), exactly.
listed() {
  local f="$1" t="$2" e="${2// /%20}"
  [ -f "$f" ] || return 1
  grep -qF -e "]($t)" -e "]($t " -e "]($t#" -e "](./$t)" -e "](./$t " -e "](./$t#" \
           -e "](<$t>)" -e "](<./$t>)" -e "](<$t#" -e "]($e)" -e "](./$e)" -e "]($e#" \
           -e "\`$t\`" -e "\`./$t\`" "$f"
}

# is_indexed PATH -> checks the directory README.md, each ancestor README.md, then INDEX.md
is_indexed() {
  local p="$1" d rel
  d=$(dirname "$p"); rel=$(basename "$p")
  while [ "$d" != "." ]; do
    listed "$d/README.md" "$rel" && return 0
    rel="$(basename "$d")/$rel"; d=$(dirname "$d")
  done
  listed INDEX.md "$p"
}

# check_kb ROOT -> one issue per line
check_kb() {
  cd "$1" || return
  local files p
  [ -f INDEX.md ] || echo "- MISSING: INDEX.md"

  # atlas/ (made by /project-archivist:atlas) holds generated code and build output, not archived artifacts: its .md
  # files are indexed like any note, its other files need no sidecar, and atlas/dist/ is skipped.
  files=$(find . \( -path ./.git -o -path ./.claude -o -path ./inbox -o -path ./atlas/dist \) -prune -o -type f -print \
    | sed 's|^\./||' \
    | grep -v -E '(^|/)(README\.md|\.DS_Store|\.gitkeep|\.gitignore|\.mcp\.json)$' \
    | grep -v -E '^(INDEX\.md|kb\.yaml)$')

  while IFS= read -r p; do
    [ -z "$p" ] && continue
    case "$p" in
      *.md) is_indexed "$p" || echo "- NOT INDEXED: $p — add to $(dirname "$p")/README.md or INDEX.md" ;;
      atlas/*) ;;
      *)    [ -f "$p.md" ] || echo "- NO SIDECAR: $p — create $p.md" ;;
    esac
  done <<< "$files"

  if [ "$MODE" = "--full" ]; then
    find . \( -path ./.git -o -path ./.claude \) -prune -o -type f -name '*.md' -print \
      | sed 's|^\./||' | tr '\n' '\0' | xargs -0 perl "$SCRIPTS/check-links.pl"
  fi
}

# All issues as "ROOT<TAB>ISSUE" lines.
all_issues() {
  local root
  while IFS= read -r root; do
    ( check_kb "$root" ) | sed '/^$/d' | while IFS= read -r line; do printf '%s\t%s\n' "$root" "$line"; done
  done <<< "$roots"
}

# Per-session baseline of pre-existing issues.
state_dir="${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/project-archivist}/baselines"
baseline=""
[ -n "$session_id" ] && baseline="$state_dir/$session_id"

if [ "$MODE" = "--baseline" ]; then
  [ -n "$baseline" ] || exit 0
  mkdir -p "$state_dir" 2>/dev/null || exit 0
  find "$state_dir" -type f -mtime +7 -delete 2>/dev/null
  # Keep the first snapshot: resume/compact fire SessionStart again and must not absorb issues made since.
  [ -f "$baseline" ] || all_issues > "$baseline" 2>/dev/null
  wc -l < "$baseline" | tr -d ' '
  exit 0
fi

issues=$(all_issues)
if [ "$MODE" = "--hook" ] && [ -n "$baseline" ] && [ -f "$baseline" ] && [ -n "$issues" ]; then
  issues=$(printf '%s\n' "$issues" | grep -vxF -f "$baseline")
fi
[ -z "$issues" ] && exit 0

# Format: group by KB in a workspace.
report=$(printf '%s\n' "$issues" | while IFS=$'\t' read -r root line; do
  if [ "$count" -gt 1 ] && [ "$root" != "$prev" ]; then
    echo "## $(kb_field "$root/kb.yaml" slug) ($root)"; prev="$root"
  fi
  echo "$line"
done)

if [ "$MODE" = "--hook" ]; then
  printf 'Knowledge base index is out of date (new since this session started). Fix before finishing:\n%s\n' "$report" >&2
  exit 2
fi
printf '%s\n' "$report"
exit 1
