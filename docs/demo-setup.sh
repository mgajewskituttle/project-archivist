#!/usr/bin/env bash
# Prepares the demo folders for docs/init.tape, docs/demo.tape and docs/screens.tape:
#   <demo-dir>/projects/  empty: init.tape creates the KB here
#   <demo-dir>/inputs/    the example inputs, copied into the KB's inbox/ by demo.tape
# Usage (from the plugin repo root): bash docs/demo-setup.sh [demo-dir]   — prints the demo dir.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="${TMPDIR:-/tmp}"; DEMO="${1:-${T%/}/archivist-demo}"

rm -rf "$DEMO"
mkdir -p "$DEMO/projects" "$DEMO/inputs"
cp "$ROOT"/examples/inputs/* "$DEMO/inputs/"
echo "$DEMO"
