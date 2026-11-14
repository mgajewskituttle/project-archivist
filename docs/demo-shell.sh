# Sourced (hidden) by the VHS tapes in docs/: a short prompt, and a `tree` fallback when tree(1) isn't installed.
unset CLAUDE_CODE_CHILD_SESSION
export PS1='$ '
DEMO="${TMPDIR:-/tmp}"; DEMO="${DEMO%/}/archivist-demo"

if ! command -v tree >/dev/null 2>&1; then
  # tree DIR: two levels, directories marked with /, .git hidden.
  tree() {
    echo "$1"
    (cd "$1" && find . -mindepth 1 -maxdepth 2 -name .git -prune -o -mindepth 1 -print | sed 's|^\./||' | sort |
      while IFS= read -r p; do
        case "$p" in */*) pre="│   └── "; name="${p#*/}" ;; *) pre="├── "; name="$p" ;; esac
        [ -d "$p" ] && name="$name/"
        printf '%s%s\n' "$pre" "$name"
      done)
  }
fi
