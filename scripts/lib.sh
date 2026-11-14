#!/usr/bin/env bash
# Shared helpers for the project-archivist plugin scripts. Source, don't execute.

# kb_roots [START]
# Prints the absolute path of every knowledge base relevant to START (default: pwd), one per line.
#   1. START is inside a KB (kb.yaml in START or an ancestor) -> that KB only.
#   2. Otherwise START is a workspace -> every KB found up to 3 levels below it.
# Unfilled templates (kb.yaml still containing {{...}} placeholders) are ignored.
# In a workspace, a KB is also skipped when its folder, or a folder between it and START, contains a `.kb-ignore` file
# (examples, archived KBs). Opening a session inside such a KB still works: rule 1 wins.
# kb_enclosing [START] -> the KB that contains START (START itself or an ancestor), if any.
kb_enclosing() {
  local dir
  dir=$(cd "${1:-$(pwd)}" 2>/dev/null && pwd -P) || return 0
  while :; do
    if [ -f "$dir/kb.yaml" ] && ! grep -q '{{' "$dir/kb.yaml"; then
      echo "$dir"; return 0
    fi
    [ "$dir" = "/" ] && return 0
    dir=$(dirname "$dir")
  done
}

# kb_ignored DIR STOP -> true if DIR or an ancestor below STOP holds a .kb-ignore marker.
kb_ignored() {
  local dir="$1"
  while [ "$dir" != "$2" ] && [ "$dir" != "/" ]; do
    [ -e "$dir/.kb-ignore" ] && return 0
    dir=$(dirname "$dir")
  done
  return 1
}

kb_roots() {
  local start enclosing
  start=$(cd "${1:-$(pwd)}" 2>/dev/null && pwd -P) || return 0
  enclosing=$(kb_enclosing "$start")
  [ -n "$enclosing" ] && { echo "$enclosing"; return 0; }
  find "$start" -maxdepth 4 \( -name .git -o -name node_modules -o -name .claude \) -prune \
       -o -type f -name kb.yaml -print 2>/dev/null |
    while IFS= read -r f; do
      grep -q '{{' "$f" && continue
      kb_ignored "$(dirname "$f")" "$start" || dirname "$f"
    done | sort
}

# kb_field FILE KEY -> value of a top-level "key: value" line in kb.yaml.
# Understands "double-quoted" and 'single-quoted' values (a # inside quotes is kept); strips trailing comments otherwise.
kb_field() {
  perl -ne 'BEGIN { $k = shift @ARGV }
    next unless /^\Q$k\E:\s*(.*?)\s*$/;
    my $v = $1;
    if    ($v =~ /^"((?:[^"\\]|\\.)*)"/) { $v = $1; $v =~ s/\\(.)/$1/g }
    elsif ($v =~ /^\x27((?:[^\x27]|\x27\x27)*)\x27/) { $v = $1; $v =~ s/\x27\x27/\x27/g }
    else  { $v =~ s/\s+#.*$//; $v =~ s/\s+$// }
    print $v; exit' "$2" "$1"
}
