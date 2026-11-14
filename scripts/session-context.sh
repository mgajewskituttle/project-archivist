#!/usr/bin/env bash
# SessionStart hook: when the session is in a KB or a workspace of KBs, inject the KB list and the rules.
# Prints nothing outside a KB, so the plugin stays silent in unrelated projects.

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$PLUGIN_ROOT/scripts/lib.sh"

input=$(cat 2>/dev/null)
roots=$(kb_roots "${CLAUDE_PROJECT_DIR:-$(pwd)}")
[ -z "$roots" ] && exit 0

# Snapshot pre-existing integrity issues so the Stop hook only blocks on issues created during this session.
preexisting=$(printf '%s' "$input" | bash "$PLUGIN_ROOT/scripts/check-index.sh" --baseline 2>/dev/null)

echo "# project-archivist plugin — knowledge bases in this session"
echo
echo "Plugin root: $PLUGIN_ROOT"
echo
echo "| Slug | Name | Path | Base language | Input languages |"
echo "|---|---|---|---|---|"
while IFS= read -r r; do
  y="$r/kb.yaml"
  echo "| $(kb_field "$y" slug) | $(kb_field "$y" name | sed 's/|/\\|/g') | $r | $(kb_field "$y" base_language) | $(kb_field "$y" input_languages) |"
done <<< "$roots"
echo
if [ -n "$preexisting" ] && [ "$preexisting" -gt 0 ] 2>/dev/null; then
  echo "Pre-existing integrity issues: $preexisting (not blocking; mention \`/project-archivist:lint\` if relevant)."
  echo
fi
cat "$PLUGIN_ROOT/rules/RULES.md"
