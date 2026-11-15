#!/usr/bin/env bash
# Prepares the export demo (docs/export.tape) from the worked example, so it doesn't depend on earlier takes:
#   <demo-dir>/projects/brightwater-booking-app/  a copy of examples/brightwater-booking-app (own git repo), with the
#                                                  demo wiki added to INDEX.md *External sources* (direction export)
#   <demo-dir>/inputs/                             the steering-call transcript, copied into inbox/ by the tape
#   <demo-dir>/demo-wiki.pl, demo-wiki.json        the stand-in wiki MCP server and the --mcp-config that starts it
#   <demo-dir>/wiki/                               its pages (empty)
# The KB path is the one docs/init.tape uses, so the folder-trust dialog is already answered after the first take.
# Usage (from the plugin repo root): bash docs/export-setup.sh [demo-dir]   — prints the demo dir.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="${TMPDIR:-/tmp}"; DEMO="${1:-${T%/}/archivist-demo}"
KB="$DEMO/projects/brightwater-booking-app"

rm -rf "$KB" "$DEMO/wiki" "$DEMO/inputs"
mkdir -p "$DEMO/projects" "$DEMO/inputs" "$DEMO/wiki"
cp -R "$ROOT/examples/brightwater-booking-app" "$KB"
cp "$ROOT"/docs/demo-inputs/* "$DEMO/inputs/"
cp "$ROOT/docs/demo-mcp/demo-wiki.pl" "$DEMO/demo-wiki.pl"

# The wiki as an export destination: a row under the *External sources* table header.
perl -0pi -e 's/(\| Source \| Server \| Direction \| What it holds \| Status \|\n\|[-|]+\|\n)/$1| Project wiki | `demo-wiki` | export | client-facing pages, space `BRIGHT` | connected |\n/' "$KB/INDEX.md"
grep -q '`demo-wiki` | export' "$KB/INDEX.md" || { echo "could not add the wiki row to INDEX.md" >&2; exit 1; }

jq -n --arg pl "$DEMO/demo-wiki.pl" --arg dir "$DEMO/wiki" \
  '{mcpServers: {"demo-wiki": {command: "perl", args: [$pl], env: {DEMO_WIKI_DIR: $dir, DEMO_WIKI_SPACE: "BRIGHT"}}}}' \
  > "$DEMO/demo-wiki.json"

( cd "$KB" && git init -q && git add -A && git -c user.name=demo -c user.email=demo@example.test commit -qm "example KB" )
echo "$DEMO"
