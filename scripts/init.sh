#!/usr/bin/env bash
# Create a new knowledge base from the plugin template.
# Usage: init.sh --dir DIR --name "Project name" [--slug slug] [--base-lang en] [--input-langs "pl, en"] [--git]
set -euo pipefail

PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
. "$PLUGIN_ROOT/scripts/lib.sh"

DIR="" NAME="" SLUG="" BASE_LANG="en" INPUT_LANGS="" GIT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="$2"; shift 2 ;;
    --name) NAME="$2"; shift 2 ;;
    --slug) SLUG="$2"; shift 2 ;;
    --base-lang) BASE_LANG="$2"; shift 2 ;;
    --input-langs) INPUT_LANGS="$2"; shift 2 ;;
    --git) GIT=1; shift ;;
    *) echo "unknown argument: $1" >&2; exit 64 ;;
  esac
done
[ -n "$NAME" ] || { echo "--name is required" >&2; exit 64; }
case "$NAME" in
  *[[:cntrl:]]*|*'{{'*|*'}}'*) echo "invalid name: no control characters, {{ or }}" >&2; exit 65 ;;
esac
if [ -z "$SLUG" ]; then
  SLUG=$(perl -CSA -Mutf8 -MUnicode::Normalize -e '$_ = NFD($ARGV[0]); s/\pM//g; tr/łŁøØđĐ/lLoOdD/; s/ß/ss/g;
          $_ = lc; s/[^a-z0-9]+/-/g; s/^-+|-+$//g; print' "$NAME")
fi
printf '%s' "$SLUG" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$' || { echo "invalid slug: $SLUG (kebab-case ASCII)" >&2; exit 65; }
[ -n "$DIR" ] || DIR="./$SLUG"
[ -n "$INPUT_LANGS" ] || INPUT_LANGS="$BASE_LANG"
LANG_RE='^[A-Za-z]{2,3}([-_][A-Za-z0-9]{2,8})*$'
printf '%s' "$BASE_LANG" | grep -qE "$LANG_RE" || { echo "invalid --base-lang: $BASE_LANG (e.g. en, pt-BR)" >&2; exit 65; }
langs=""
IFS=',' read -ra parts <<< "$INPUT_LANGS"
for l in "${parts[@]}"; do
  l=$(printf '%s' "$l" | tr -d '[:space:]')
  [ -z "$l" ] && continue
  printf '%s' "$l" | grep -qE "$LANG_RE" || { echo "invalid language in --input-langs: $l" >&2; exit 65; }
  langs="${langs:+$langs, }$l"
done
INPUT_LANGS="${langs:-$BASE_LANG}"

if [ -e "$DIR" ] && [ -n "$(ls -A "$DIR" 2>/dev/null)" ]; then
  echo "target exists and is not empty: $DIR" >&2; exit 73
fi
mkdir -p "$DIR"
inside=$(kb_enclosing "$DIR/..")
if [ -n "$inside" ]; then
  rmdir "$DIR" 2>/dev/null || true
  echo "target is inside an existing knowledge base: $inside" >&2; exit 73
fi

cp -R "$PLUGIN_ROOT/template/." "$DIR/"
find "$DIR" -name .DS_Store -delete

# kb.yaml gets the name as a YAML double-quoted string; Markdown files get it as is.
KB_NAME_YAML=$(printf '%s' "$NAME" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g')
export KB_NAME="$NAME" KB_NAME_YAML KB_SLUG="$SLUG" KB_DATE="$(date +%F)" KB_BASE="$BASE_LANG" KB_INPUT="$INPUT_LANGS"
export KB_VERSION="v$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$PLUGIN_ROOT/.claude-plugin/plugin.json")"
grep -rlI '{{' "$DIR" | while IFS= read -r f; do
  perl -pi -e 'my $n = $ARGV =~ m{(^|/)kb\.yaml$} ? $ENV{KB_NAME_YAML} : $ENV{KB_NAME};
               s/\{\{NAME\}\}/$n/g; s/\{\{SLUG\}\}/$ENV{KB_SLUG}/g; s/\{\{DATE\}\}/$ENV{KB_DATE}/g;
               s/\{\{BASE_LANG\}\}/$ENV{KB_BASE}/g; s/\{\{INPUT_LANGS\}\}/$ENV{KB_INPUT}/g;
               s/\{\{KB_VERSION\}\}/$ENV{KB_VERSION}/g' "$f"
done

if [ "$GIT" = 1 ]; then
  git -C "$DIR" init -q -b main
fi
echo "created $SLUG at $(cd "$DIR" && pwd -P)"
