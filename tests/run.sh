#!/usr/bin/env bash
# Test suite for scripts/*.sh and scripts/check-links.pl. No dependencies beyond the plugin's own (bash, jq, perl).
# Usage: tests/run.sh [name-filter]
# Each test is a function named test_*; it runs in a subshell inside a fresh temp directory.

set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$ROOT/scripts"
FILTER="${1:-}"
PASS=0 FAIL=0 FAILED=""

# --- helpers --------------------------------------------------------------------------------------------------------

fail() { echo "    $*" >&2; exit 1; }
# run CMD... -> sets $status, $output (stdout+stderr)
run() { output=$("$@" 2>&1); status=$?; }
assert_status() { [ "$status" -eq "$1" ] || fail "expected exit $1, got $status; output:"$'\n'"$output"; }
assert_contains() { case "$output" in *"$1"*) ;; *) fail "expected output to contain: $1"$'\n'"output:"$'\n'"$output" ;; esac; }
assert_not_contains() { case "$output" in *"$1"*) fail "expected output NOT to contain: $1"$'\n'"output:"$'\n'"$output" ;; esac; }
assert_eq() { [ "$1" = "$2" ] || fail "expected [$2], got [$1]"; }
assert_file() { [ -e "$1" ] || fail "missing file: $1"; }
realdir() { (cd "$1" && pwd -P); }
# new_kb DIR [NAME] -> scaffold a KB quietly
new_kb() { bash "$S/init.sh" --dir "$1" --name "${2:-Test KB}" >/dev/null || fail "init failed for $1"; }
hook() { printf '%s' "$1" | bash "$S/check-index.sh" --hook "$2"; }

# --- init.sh --------------------------------------------------------------------------------------------------------

test_init_creates_kb_with_placeholders_filled() {
  run bash "$S/init.sh" --dir kb --name "Acme CRM rollout" --input-langs "pl, en"
  assert_status 0
  assert_file kb/kb.yaml; assert_file kb/INDEX.md; assert_file kb/.claude/settings.json
  run grep -rl '{{' kb
  [ -z "$output" ] || fail "unfilled placeholders in: $output"
  . "$S/lib.sh"
  assert_eq "$(kb_field kb/kb.yaml slug)" "acme-crm-rollout"
  assert_eq "$(kb_field kb/kb.yaml input_languages)" "[pl, en]"
  assert_eq "$(kb_field kb/kb.yaml base_language)" "en"
}

test_init_slug_transliterates_diacritics() {
  run bash "$S/init.sh" --dir kb --name "Zażółć gęślą jaźń Straße"
  assert_status 0
  . "$S/lib.sh"
  assert_eq "$(kb_field kb/kb.yaml slug)" "zazolc-gesla-jazn-strasse"
}

test_init_default_dir_is_slug() {
  run bash "$S/init.sh" --name "Beta Portal"
  assert_status 0
  assert_file beta-portal/kb.yaml
}

test_init_name_with_yaml_special_chars_round_trips() {
  local name='Acme: Phase #2 "beta" \x | pipe'
  run bash "$S/init.sh" --dir kb --name "$name"
  assert_status 0
  . "$S/lib.sh"
  assert_eq "$(kb_field kb/kb.yaml name)" "$name"
  run head -1 kb/CLAUDE.md
  assert_contains "$name — knowledge base"
}

test_init_normalizes_input_langs() {
  run bash "$S/init.sh" --dir kb --name x --input-langs "pl,en ,  pt-BR"
  assert_status 0
  . "$S/lib.sh"
  assert_eq "$(kb_field kb/kb.yaml input_languages)" "[pl, en, pt-BR]"
}

test_init_rejects_bad_language() {
  run bash "$S/init.sh" --dir kb --name x --base-lang 'en; rm'
  assert_status 65
  [ ! -e kb ] || fail "kb created despite invalid language"
  run bash "$S/init.sh" --dir kb --name x --input-langs 'pl, e"n'
  assert_status 65
}

test_init_rejects_bad_name() {
  run bash "$S/init.sh" --dir kb --name 'a {{b}}'
  assert_status 65
  run bash "$S/init.sh" --dir kb
  assert_status 64
}

test_init_refuses_non_empty_target() {
  mkdir kb; touch kb/file
  run bash "$S/init.sh" --dir kb --name x
  assert_status 73
  assert_contains "not empty"
}

test_init_accepts_empty_existing_target() {
  mkdir kb
  run bash "$S/init.sh" --dir kb --name x
  assert_status 0
}

test_init_refuses_target_inside_kb() {
  new_kb outer
  run bash "$S/init.sh" --dir outer/domain/inner --name x
  assert_status 73
  assert_contains "inside an existing knowledge base"
}

test_init_git_flag() {
  command -v git >/dev/null || return 0
  run bash "$S/init.sh" --dir kb --name x --git
  assert_status 0
  [ -d kb/.git ] || fail "no git repo"
}

# --- lib.sh ---------------------------------------------------------------------------------------------------------

test_kb_field_quoting_variants() {
  . "$S/lib.sh"
  printf '%s\n' 'a: "x # y \"q\" \\ z"  # c' "b: 'it''s # here'" 'c: plain value # comment' 'd: no#comment' 'e:' > f.yaml
  assert_eq "$(kb_field f.yaml a)" 'x # y "q" \ z'
  assert_eq "$(kb_field f.yaml b)" "it's # here"
  assert_eq "$(kb_field f.yaml c)" 'plain value'
  assert_eq "$(kb_field f.yaml d)" 'no#comment'
  assert_eq "$(kb_field f.yaml e)" ''
  assert_eq "$(kb_field f.yaml missing)" ''
}

test_kb_roots_inside_kb_returns_only_that_kb() {
  new_kb a; new_kb b
  . "$S/lib.sh"
  assert_eq "$(kb_roots a/domain)" "$(realdir a)"
}

test_kb_roots_workspace_finds_all_and_ignores_unfilled_template() {
  new_kb ws/a; new_kb ws/group/b
  mkdir -p ws/raw && cp -R "$ROOT/template/." ws/raw/
  . "$S/lib.sh"
  assert_eq "$(kb_roots ws)" "$(realdir ws/a)"$'\n'"$(realdir ws/group/b)"
}

test_kb_roots_skips_kb_ignore_in_workspace_but_not_inside() {
  new_kb ws/a; new_kb ws/archive/b; new_kb ws/c
  touch ws/archive/.kb-ignore ws/c/.kb-ignore
  . "$S/lib.sh"
  assert_eq "$(kb_roots ws)" "$(realdir ws/a)"
  assert_eq "$(kb_roots ws/archive/b)" "$(realdir ws/archive/b)"
  assert_eq "$(kb_roots ws/c)" "$(realdir ws/c)"
  # The marker only counts below the start folder: opening the ignored folder itself still scans it.
  assert_eq "$(kb_roots ws/archive)" "$(realdir ws/archive/b)"
}

test_kb_roots_empty_outside_kb() {
  mkdir plain
  . "$S/lib.sh"
  assert_eq "$(kb_roots plain)" ""
}

# --- check-index.sh: indexing and sidecars --------------------------------------------------------------------------

test_fresh_kb_is_clean() {
  new_kb kb
  run bash "$S/check-index.sh" --full kb
  assert_status 0
  assert_eq "$output" ""
}

test_unindexed_note_reported() {
  new_kb kb
  echo x > kb/domain/data.md
  run bash "$S/check-index.sh" --full kb
  assert_status 1
  assert_contains "NOT INDEXED: domain/data.md"
}

test_index_match_is_exact_not_substring() {
  new_kb kb
  echo x > kb/technical/api.md
  echo "see [old](api.md.bak) and myapi.md" >> kb/technical/README.md
  run bash "$S/check-index.sh" --full kb
  assert_contains "NOT INDEXED: technical/api.md"
  echo x > kb/domain/a.md; echo x > kb/domain/data.md
  echo "| [d](data.md) |" >> kb/domain/README.md
  run bash "$S/check-index.sh" --full kb
  assert_contains "NOT INDEXED: domain/a.md"
  assert_not_contains "domain/data.md"
}

test_index_accepts_link_forms() {
  new_kb kb
  for f in one two three four five six; do echo x > "kb/domain/$f.md"; done
  echo "x" > "kb/domain/with space.md"
  {
    echo "[1](one.md)"; echo "[2](./two.md)"; echo "[3](three.md#section)"; echo '[4](four.md "Title")'
    echo '`five.md`'; echo "[6](<six.md>)"; echo "[s](with%20space.md)"
  } >> kb/domain/README.md
  run bash "$S/check-index.sh" --full kb
  assert_status 0
}

test_index_accepts_ancestor_readme_and_index_md() {
  new_kb kb
  mkdir -p kb/sources/contracts kb/domain/billing
  echo x > kb/sources/contracts/c.pdf; echo x > kb/sources/contracts/c.pdf.md
  echo "| [c](contracts/c.pdf.md) |" >> kb/sources/README.md
  echo x > kb/domain/billing/rates.md
  echo '| `domain/billing/rates.md` | rates |' >> kb/INDEX.md
  run bash "$S/check-index.sh" --full kb
  assert_status 0
}

test_missing_sidecar_reported() {
  new_kb kb
  echo x > kb/sources/scan.pdf
  run bash "$S/check-index.sh" --full kb
  assert_contains "NO SIDECAR: sources/scan.pdf"
}

test_inbox_and_dotclaude_ignored() {
  new_kb kb
  echo x > kb/inbox/drop.pdf; echo x > kb/inbox/note.md
  mkdir -p kb/.claude/skills/x; echo x > kb/.claude/skills/x/SKILL.md
  run bash "$S/check-index.sh" --full kb
  assert_status 0
}

test_missing_index_md_reported() {
  new_kb kb
  rm kb/INDEX.md
  run bash "$S/check-index.sh" --full kb
  assert_contains "MISSING: INDEX.md"
}

test_workspace_report_groups_by_kb() {
  new_kb ws/a "Alpha"; new_kb ws/b "Beta"
  echo x > ws/b/domain/loose.md
  run bash "$S/check-index.sh" --full ws
  assert_status 1
  assert_contains "## beta ("
  assert_not_contains "## alpha"
  assert_contains "NOT INDEXED: domain/loose.md"
}

# --- check-links.pl -------------------------------------------------------------------------------------------------

test_links_valid_forms_resolve() {
  new_kb kb
  echo x > "kb/domain/my file.md"; echo x > kb/domain/a.md; echo x > "kb/domain/zażółć.md"
  echo "[a](a.md) [b](my%20file.md) [w](my%20file.md) [u](zażółć.md)" >> kb/domain/README.md
  cat > kb/domain/links.md <<'EOF'
[x](<my file.md>) [y](my%20file.md "title") [z](a.md#sec) [q](a.md?x=1)
[u](https://example.com) [m](mailto:a@b.c) [h](#top) [abs](/etc/hosts) [p](../INDEX.md)
EOF
  echo "[l](links.md)" >> kb/domain/README.md
  run bash "$S/check-index.sh" --full kb
  assert_status 0
}

test_links_broken_reported_but_code_ignored() {
  new_kb kb
  cat > kb/domain/links.md <<'EOF'
[b](nope.md) [c](<no such.md>)
```
[fenced](fenced.md)
```
~~~md
[tilde](tilde.md)
~~~
inline `[code](code.md)` and ``[double](double.md)``
EOF
  echo "[l](links.md)" >> kb/domain/README.md
  run bash "$S/check-index.sh" --full kb
  assert_status 1
  assert_contains "BROKEN LINK: domain/links.md -> nope.md"
  assert_contains "BROKEN LINK: domain/links.md -> no such.md"
  assert_not_contains "fenced.md"; assert_not_contains "tilde.md"
  assert_not_contains "code.md"; assert_not_contains "double.md"
}

test_hook_mode_skips_link_check() {
  new_kb kb
  echo "[b](nope.md)" > kb/domain/x.md; echo "[x](x.md)" >> kb/domain/README.md
  run hook '{}' kb
  assert_status 0
}

# --- Stop hook and baseline -----------------------------------------------------------------------------------------

test_hook_silent_outside_kb() {
  mkdir plain; echo x > plain/loose.pdf
  run hook '{"session_id":"s1"}' plain
  assert_status 0
  assert_eq "$output" ""
}

test_hook_blocks_with_exit_2() {
  new_kb kb
  echo x > kb/sources/a.pdf
  run hook '{}' kb
  assert_status 2
  assert_contains "NO SIDECAR: sources/a.pdf"
}

test_hook_respects_stop_hook_active() {
  new_kb kb
  echo x > kb/sources/a.pdf
  run hook '{"stop_hook_active":true,"session_id":"s1"}' kb
  assert_status 0
}

test_hook_ignores_preexisting_issues_and_blocks_new() {
  new_kb kb
  echo x > kb/sources/old.pdf
  run sh -c "printf '%s' '{\"session_id\":\"s1\"}' | bash '$S/check-index.sh' --baseline kb"
  assert_eq "$output" "1"
  run hook '{"session_id":"s1","stop_hook_active":false}' kb
  assert_status 0
  echo x > kb/sources/new.pdf
  run hook '{"session_id":"s1","stop_hook_active":false}' kb
  assert_status 2
  assert_contains "sources/new.pdf"
  assert_not_contains "sources/old.pdf"
  # another session has no baseline -> sees both
  run hook '{"session_id":"s2"}' kb
  assert_contains "sources/old.pdf"
}

test_baseline_not_overwritten_on_resume() {
  new_kb kb
  printf '%s' '{"session_id":"s1"}' | bash "$S/check-index.sh" --baseline kb >/dev/null
  echo x > kb/sources/made-this-session.pdf
  run sh -c "printf '%s' '{\"session_id\":\"s1\",\"source\":\"compact\"}' | bash '$S/check-index.sh' --baseline kb"
  assert_eq "$output" "0"
  run hook '{"session_id":"s1"}' kb
  assert_status 2
}

test_baseline_sanitizes_session_id() {
  new_kb kb
  printf '%s' '{"session_id":"../../evil"}' | bash "$S/check-index.sh" --baseline kb >/dev/null
  assert_file "$CLAUDE_PLUGIN_DATA/baselines/evil"
  [ ! -e "$CLAUDE_PLUGIN_DATA/../evil" ] || fail "path traversal"
}

# --- session-context.sh ---------------------------------------------------------------------------------------------

test_session_context_silent_outside_kb() {
  mkdir plain
  run sh -c "printf '{}' | CLAUDE_PROJECT_DIR='$PWD/plain' bash '$S/session-context.sh'"
  assert_status 0
  assert_eq "$output" ""
}

test_session_context_lists_kbs_and_preexisting_issues() {
  new_kb ws/a "Alpha | One"; new_kb ws/b "Beta"
  echo x > ws/b/sources/a.pdf
  run sh -c "printf '%s' '{\"session_id\":\"s1\"}' | CLAUDE_PROJECT_DIR='$PWD/ws' bash '$S/session-context.sh'"
  assert_status 0
  assert_contains "| alpha-one | Alpha \\| One |"
  assert_contains "| beta | Beta |"
  assert_contains "Pre-existing integrity issues: 1"
  assert_contains "# Knowledge base rules"
}

# --- manifests ------------------------------------------------------------------------------------------------------

test_manifests_are_valid_json() {
  for f in "$ROOT/.claude-plugin/plugin.json" "$ROOT/.claude-plugin/marketplace.json" "$ROOT/hooks/hooks.json" \
           "$ROOT/template/.claude/settings.json"; do
    jq empty "$f" || fail "invalid JSON: $f"
  done
}

test_publishing_metadata_is_filled() {
  # The plugin directory refuses a submission without a license and an author.
  assert_file "$ROOT/LICENSE"
  p="$ROOT/.claude-plugin/plugin.json"
  lic=$(jq -r '.license // empty' "$p")
  [ "$lic" = MIT ] || fail "plugin.json license is '$lic', LICENSE is MIT"
  head -1 "$ROOT/LICENSE" | grep -q "^$lic License" || fail "LICENSE is not the $lic text"
  for k in .author.name .homepage .repository; do
    [ -n "$(jq -r "$k // empty" "$p")" ] || fail "plugin.json has no $k"
  done
  [ -n "$(jq -r '.owner.name // empty' "$ROOT/.claude-plugin/marketplace.json")" ] || fail "marketplace has no owner"
  if grep -qE '<git-url|maintainers"' "$ROOT/README.md" "$ROOT/.claude-plugin/"*.json; then
    fail "placeholder left in README or manifests"
  fi
}

test_skills_have_frontmatter() {
  for f in "$ROOT"/skills/*/SKILL.md; do
    head -1 "$f" | grep -qx -- '---' || fail "no frontmatter: $f"
    grep -q '^name: ' "$f" || fail "no name: $f"
    grep -q '^description: ' "$f" || fail "no description: $f"
  done
}

test_skills_find_scripts_via_plugin_root() {
  ! grep -n '<plugin root>\|levels above' "$ROOT"/skills/*/SKILL.md || fail "skill uses a guessed plugin root"
  refs=$(grep -oh '\${CLAUDE_PLUGIN_ROOT}/scripts/[A-Za-z0-9._-]*' "$ROOT"/skills/*/SKILL.md | sort -u)
  [ -n "$refs" ] || fail "no skill calls a script via \${CLAUDE_PLUGIN_ROOT}"
  while IFS= read -r r; do
    assert_file "$ROOT/scripts/${r##*/}"
  done <<< "$refs"
}

test_rules_stay_short_and_name_template_paths() {
  words=$(wc -w < "$ROOT/rules/RULES.md" | tr -d ' ')
  [ "$words" -le 700 ] || fail "rules/RULES.md has $words words (max 700)"
  for p in kb.yaml INDEX.md CLAUDE.md open-questions.md inbox overview/project.md sources exports; do
    [ -e "$ROOT/template/$p" ] || fail "rules name $p, missing from template/"
  done
}

# --- find-secrets.pl ------------------------------------------------------------------------------------------------

test_secrets_finds_value_shaped_secrets_and_masks_them() {
  new_kb kb
  {
    echo "aws: AKIA""ABCDEFGHIJKLMNOP"
    echo "gh: ghp_""abcdefghijklmnopqrstuvwxyz0123456789AB"
    echo "anthropic: sk-ant-""api03-abcdefghijklmnopqrstuvwx"
    echo "db: postgres://admin:""S3cretPass@db.internal/app"
    echo "password = ""hunter2hunter2"
    echo "-----BEGIN RSA ""PRIVATE KEY-----"
  } > kb/technical/env.md
  run perl "$S/find-secrets.pl" kb
  assert_status 1
  assert_contains "technical/env.md:1: AWS access key — AKIA…****"
  assert_contains "technical/env.md:2: GitHub token"
  assert_contains "technical/env.md:3: Anthropic/OpenAI key"
  assert_contains "technical/env.md:4: credentials in URL"
  assert_contains "technical/env.md:5: assigned secret — hunt…****"
  assert_contains "technical/env.md:6: private key"
  assert_not_contains "ABCDEFGHIJKLMNOP"; assert_not_contains "hunter2hunter2"; assert_not_contains "S3cretPass"
}

test_secrets_ignores_prose_and_placeholders() {
  new_kb kb
  cat > kb/technical/auth.md <<'EOF2'
The API key lives in Vault; token refresh happens hourly. Secret rotation is quarterly.
password: <stored in 1Password>
api_key = ${API_KEY}
token: YOUR_TOKEN_HERE
password = changeme123
client_secret: xxxxxxxxxxxx
see https://example.com/path:with:colons@section
EOF2
  run perl "$S/find-secrets.pl" kb
  assert_status 0
  assert_eq "$output" ""
}

test_secrets_skips_git_and_binary() {
  new_kb kb
  mkdir -p kb/.git; echo "AKIA""ABCDEFGHIJKLMNOP" > kb/.git/config
  printf 'AKIA''ABCDEFGHIJKLMNOP\0\1\2\3' > kb/sources/blob.bin
  run perl "$S/find-secrets.pl" kb
  assert_status 0
}

# --- find-duplicates.sh ---------------------------------------------------------------------------------------------

test_duplicates_silent_outside_kb_and_when_clean() {
  mkdir plain; echo x > plain/a.pdf; cp plain/a.pdf plain/b.pdf
  run bash "$S/find-duplicates.sh" plain
  assert_status 0; assert_eq "$output" ""
  new_kb kb
  mkdir -p kb/sources/specs; echo one > kb/sources/specs/a.pdf; echo two > kb/inbox/b.pdf
  run bash "$S/find-duplicates.sh" kb
  assert_status 0; assert_eq "$output" ""
}

test_duplicates_inbox_copy_of_filed_source_reported_filed_first() {
  new_kb kb
  mkdir -p kb/sources/specs
  printf 'spec v1' > kb/sources/specs/2026-01-01-spec.pdf
  cp kb/sources/specs/2026-01-01-spec.pdf "kb/inbox/Spec FINAL.pdf"
  run bash "$S/find-duplicates.sh" kb
  assert_status 1
  assert_eq "$output" "- DUPLICATE: sources/specs/2026-01-01-spec.pdf = inbox/Spec FINAL.pdf"
}

test_duplicates_skip_sidecars_readmes_and_empty_files() {
  new_kb kb
  mkdir -p kb/sources/a kb/sources/b
  echo same > kb/sources/a/x.png; echo other > kb/sources/b/y.png
  echo 'sidecar' > kb/sources/a/x.png.md; echo 'sidecar' > kb/sources/b/y.png.md
  echo '# r' > kb/sources/a/README.md; echo '# r' > kb/sources/b/README.md
  : > kb/inbox/empty1.txt; : > kb/inbox/empty2.txt
  run bash "$S/find-duplicates.sh" kb
  assert_status 0; assert_eq "$output" ""
  # a .md original (no file of the same name without .md) is compared
  echo '# notes' > kb/sources/a/notes.md; cp kb/sources/a/notes.md kb/inbox/notes-copy.md
  run bash "$S/find-duplicates.sh" kb
  assert_status 1
  assert_eq "$output" "- DUPLICATE: sources/a/notes.md = inbox/notes-copy.md"
}

test_duplicates_within_inbox_and_workspace_grouping() {
  new_kb ws/one "One"; new_kb ws/two "Two"
  echo dup > ws/one/inbox/a.pdf; cp ws/one/inbox/a.pdf ws/one/inbox/b.pdf
  cp ws/one/inbox/a.pdf ws/two/inbox/c.pdf   # same content in another KB is not a duplicate
  run bash "$S/find-duplicates.sh" ws
  assert_status 1
  assert_contains "## one ("
  assert_contains "- DUPLICATE: inbox/a.pdf = inbox/b.pdf"
  assert_not_contains "## two"
  assert_not_contains "c.pdf"
}

# --- examples/ ------------------------------------------------------------------------------------------------------

EX="$ROOT/examples"
EXKB="$EX/brightwater-booking-app"

test_example_kb_passes_integrity_and_secret_checks() {
  run bash "$S/check-index.sh" --full "$EXKB"
  assert_status 0
  assert_eq "$output" ""
  run perl "$S/find-secrets.pl" "$EXKB"
  assert_status 0
  run bash "$S/find-duplicates.sh" "$EXKB"
  assert_status 0
}

test_example_kb_inbox_empty_and_originals_untouched() {
  run find "$EXKB/inbox" -type f ! -name .gitkeep
  assert_eq "$output" ""
  local f found g
  for f in "$EX"/inputs/*; do
    found=""
    while IFS= read -r g; do cmp -s "$f" "$g" && found="$g"; done < <(find "$EXKB/sources" -type f)
    [ -n "$found" ] || fail "input $(basename "$f") not filed unchanged under sources/"
  done
}

test_example_decisions_record_who_when_where() {
  # Rule 12: every decision record says who agreed, when, and links its source.
  local d n=0
  for d in "$EXKB"/decisions/[0-9][0-9][0-9][0-9]-*.md; do
    [ -f "$d" ] || continue; n=$((n+1))
    for field in Date "Decided by" Source; do
      grep -q "^| $field | ." "$d" || fail "$(basename "$d") has no '$field' row"
    done
    grep -q '^| Source | .*](\.\./sources/' "$d" || fail "$(basename "$d") Source doesn't link an original in sources/"
  done
  [ "$n" -gt 0 ] || fail "example has no decision records"
  for field in Date "Decided by" Source Status; do
    grep -q "^| $field |" "$ROOT/template/decisions/README.md" || fail "template decisions/README.md lacks '$field'"
  done
}

test_example_exports_have_export_frontmatter() {
  # /project-archivist:export: every export says what, for whom, from what, and (once sent) where and when.
  local e n=0 status
  for e in "$EXKB"/exports/*.md; do
    case "$e" in */README.md) continue ;; esac
    n=$((n+1))
    for field in type kind audience language sources status exported_to exported_on; do
      grep -q "^$field:" "$e" || fail "$(basename "$e") has no '$field:'"
    done
    grep -q '^type: export$' "$e" || fail "$(basename "$e") is not type: export"
    grep -qE '^audience: (client|internal)$' "$e" || fail "$(basename "$e") has an unknown audience"
    status=$(sed -n 's/^status: *//p' "$e")
    case "$status" in
      draft|outdated) ;;
      sent) grep -qE '^exported_to: *"?[^" ]' "$e" || fail "$(basename "$e") is sent but has no exported_to" ;;
      *) fail "$(basename "$e") has status '$status'" ;;
    esac
  done
  [ "$n" -gt 0 ] || fail "example has no exports"
  assert_file "$ROOT/template/exports/README.md"
  grep -q '| Direction |' "$ROOT/template/INDEX.md" || fail "template INDEX.md External sources has no Direction column"
}

test_plugin_repo_is_not_a_workspace() {
  . "$S/lib.sh"
  assert_eq "$(kb_roots "$ROOT")" ""
  assert_eq "$(kb_roots "$EXKB")" "$(realdir "$EXKB")"
}

# --- docs/ ----------------------------------------------------------------------------------------------------------

test_demo_wiki_mcp_server_creates_updates_and_shows_pages() {
  # docs/demo-mcp/demo-wiki.pl: the stand-in wiki the export demo publishes to.
  local w="$PWD/wiki" req
  req='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18"}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/list"}
{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"create_page","arguments":{"space":"BRIGHT","title":"Minutes – Łódź","body":"# Minutes\n\nzażółć"}}}
{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"update_page","arguments":{"page_id":"1","body":"# Minutes v2"}}}
{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"get_page","arguments":{"page_id":"7"}}}'
  output=$(printf '%s\n' "$req" | DEMO_WIKI_DIR="$w" perl "$ROOT/docs/demo-mcp/demo-wiki.pl")
  # one reply per request with an id, each on one line (notifications get none)
  assert_eq "$(printf '%s\n' "$output" | wc -l | tr -d ' ')" "5"
  printf '%s\n' "$output" | jq -e . >/dev/null || fail "a reply is not one-line JSON"
  assert_eq "$(printf '%s\n' "$output" | jq -r 'select(.id==1) | .result.serverInfo.name')" "demo-wiki"
  assert_eq "$(printf '%s\n' "$output" | jq -r 'select(.id==2) | [.result.tools[].name] | join(",")')" \
    "create_page,get_page,list_spaces,search_pages,update_page"
  assert_eq "$(printf '%s\n' "$output" | jq -r 'select(.id==3) | .result.content[0].text | fromjson | .url')" \
    "https://wiki.example.test/spaces/BRIGHT/pages/1"
  assert_eq "$(printf '%s\n' "$output" | jq -r 'select(.id==4) | .result.content[0].text | fromjson | .version')" "2"
  assert_eq "$(printf '%s\n' "$output" | jq -r 'select(.id==5) | .result.isError')" "true"
  run env DEMO_WIKI_DIR="$w" perl "$ROOT/docs/demo-mcp/demo-wiki.pl" list
  assert_contains "Minutes – Łódź"
  run env DEMO_WIKI_DIR="$w" perl "$ROOT/docs/demo-mcp/demo-wiki.pl" show
  assert_contains "# Minutes v2"
  assert_contains "page 1 · v2"
}

test_docs_media_under_3mb_and_readme_images_exist() {
  # Plugin installs clone the whole repo, so demo media stays small.
  total=0
  for f in "$ROOT"/docs/media/*; do total=$((total + $(wc -c < "$f"))); done
  [ "$total" -le 3145728 ] || fail "docs/media is $total bytes (max 3 MB)"
  # README images use absolute raw.githubusercontent.com URLs (they also render on the plugin directory); each must
  # point at this repo's main branch and at a file that exists here.
  raw='https://raw.githubusercontent.com/mgajewskituttle/project-archivist/main/'
  n=0
  for img in $(grep -oE '\]\([^)]*docs/media/[^)]+\)' "$ROOT/README.md" | sed 's/^](//; s/)$//'); do
    case "$img" in "$raw"docs/media/*) ;; *) fail "README image is not under $raw: $img" ;; esac
    assert_file "$ROOT/${img#"$raw"}"
    n=$((n + 1))
  done
  [ "$n" -gt 0 ] || fail "README shows no docs/media images"
  for tape in "$ROOT"/docs/*.tape; do
    for out in $(grep -E '^(Output|Screenshot) ' "$tape" | awk '{print $2}'); do
      case "$out" in docs/media/*) ;; *) fail "$(basename "$tape") writes outside docs/media: $out" ;; esac
    done
  done
}

# --- atlas ----------------------------------------------------------------------------------------------------------

# atlas_copy -> ./kb: a copy of the example KB, so builds don't write into the repo
atlas_copy() { cp -R "$EXKB" kb && rm -rf kb/atlas/dist; }

test_atlas_example_builds_cleanly_and_is_self_contained() {
  atlas_copy
  run bash kb/atlas/build.sh
  assert_status 0
  assert_not_contains "SKIPPED"
  assert_contains "atlas: "
  assert_file kb/atlas/dist/index.html
  n=$(perl -MJSON::PP -e 'local $/; print scalar @{ JSON::PP->new->utf8->decode(<STDIN>)->{items} }' < kb/atlas/dist/atlas.json)
  [ "$n" -ge 20 ] || fail "example atlas has only $n items"
  [ "$(grep -c '<script id="atlas-data" type="application/json">' kb/atlas/dist/index.html)" = 1 ] || fail "data not embedded once"
  # one file: nothing loaded from elsewhere
  run grep -Eio '<(script|link|img|iframe|source|video|audio|object|embed)[^>]*(src|href)=|@import|url\(|fetch\(|XMLHttpRequest|eval\(|new Function' \
    kb/atlas/dist/index.html
  assert_eq "$output" ""
  # every item points back to a note that exists
  while IFS= read -r note; do assert_file "kb/${note%%#*}"; done < <(perl -MJSON::PP -e \
    'local $/; print "$_->{note}\n" for @{ JSON::PP->new->utf8->decode(<STDIN>)->{items} }' < kb/atlas/dist/atlas.json)
}

test_atlas_build_is_byte_identical() {
  atlas_copy
  bash kb/atlas/build.sh --out one 2>/dev/null || fail "first build failed"
  bash kb/atlas/build.sh --out two 2>/dev/null || fail "second build failed"
  cmp -s one/index.html two/index.html || fail "index.html differs between builds"
  cmp -s one/atlas.json two/atlas.json || fail "atlas.json differs between builds"
}

test_atlas_escapes_kb_text() {
  atlas_copy
  perl -pi -e 's/^\| Role \| Project manager \|/| Role | Project manager <img src=x onerror=alert(1)><\/script><script>alert(2)<\/script> |/' \
    kb/people/anna-kowalczyk.md
  grep -q 'onerror' kb/people/anna-kowalczyk.md || fail "test setup: payload not inserted"
  bash kb/atlas/build.sh 2>/dev/null || fail "build failed"
  run grep -c 'onerror=alert\|<script>alert' kb/atlas/dist/index.html
  assert_eq "$output" "0"
  [ "$(grep -c '</script>' kb/atlas/dist/index.html)" = 2 ] || fail "KB text closed a <script> element"
}

test_atlas_audiences() {
  atlas_copy
  printf '\n> [!internal]\n> Margin is thin on this one.\n' >> kb/decisions/0001-react-native-on-client-azure.md
  perl -0pi -e 's/(## Decision\r?\n\r?\n)/$1> [!internal]\n> Margin is thin on this one.\n\n/' kb/decisions/0001-react-native-on-client-azure.md
  bash kb/atlas/build.sh --out internal 2>/dev/null || fail "internal build failed"
  bash kb/atlas/build.sh --audience client --out client 2>/dev/null || fail "client build failed"
  grep -q 'Margin is thin' internal/atlas.json || fail "internal edition lost internal content"
  ! grep -q 'Margin is thin' client/atlas.json || fail "client edition shows > [!internal] content"
  ! grep -q '"question/' client/atlas.json || fail "client edition shows open questions"
  grep -q '"audience": "client"' client/atlas.json || fail "client edition not marked"
  ! grep -q '@' client/atlas.json || fail "client edition shows an email address"
  run bash kb/atlas/build.sh --audience everyone
  assert_status 64
}

test_atlas_review_unchanged_kb_fits_and_example_baseline_is_current() {
  atlas_copy
  bash kb/atlas/build.sh 2>/dev/null || fail "build failed"
  run perl "$S/atlas-review.pl" check kb
  assert_status 0
  assert_eq "$output" ""
  cp kb/atlas/design.md before.md
  perl "$S/atlas-review.pl" baseline kb --write || fail "baseline --write failed"
  cmp -s before.md kb/atlas/design.md || fail "example baseline is stale: run atlas-review.pl baseline --write"
}

test_atlas_review_reports_structural_triggers() {
  atlas_copy
  mkdir kb/processes
  for i in 1 2 3 4 5 6; do
    printf -- '---\ntitle: Process %s\ntype: note\ntags: [process]\ncreated: 2026-12-01\nupdated: 2026-12-01\nsources: []\nstatus: draft\n---\n\n# Process %s\n' "$i" "$i" > "kb/processes/p$i.md"
    printf -- '---\ntitle: Person %s\ntype: person\ntags: [client]\ncreated: 2026-12-01\nupdated: 2026-12-01\nsources: []\nstatus: confirmed\n---\n\n# Person %s\n' "$i" "$i" > "kb/people/new-person-$i.md"
  done
  rm kb/decisions/0001-react-native-on-client-azure.md kb/meetings/2026-10-27-kickoff.md
  run bash kb/atlas/build.sh
  assert_contains "- SKIPPED: person people/new-person-1.md — no Organization row"
  run perl "$S/atlas-review.pl" check kb
  assert_status 1
  assert_contains "- NO VIEW: processes/ — 6 notes, 0 in the atlas"
  assert_contains "- NO VIEW: tag process"
  assert_contains "- EMPTY: view timeline — 0 item(s)"
  assert_contains "- SKIPPED: 6 items skipped by the build (baseline 0)"
  assert_not_contains "OUTGREW"
  # content changes alone never trigger: same shape, different words
  atlas_copy2() { rm -rf kb && atlas_copy; }
  atlas_copy2
  perl -pi -e 's/Project manager/Delivery manager/' kb/people/anna-kowalczyk.md
  bash kb/atlas/build.sh 2>/dev/null
  run perl "$S/atlas-review.pl" check kb
  assert_status 0
}

test_atlas_review_needs_build_and_baseline() {
  atlas_copy
  run perl "$S/atlas-review.pl" check kb
  assert_status 2
  assert_contains "run bash atlas/build.sh"
  bash kb/atlas/build.sh 2>/dev/null
  perl -0pi -e 's/## Baseline.*//s' kb/atlas/design.md
  run perl "$S/atlas-review.pl" check kb
  assert_status 2
  assert_contains "no baseline"
}

test_atlas_example_ships_plugin_copies() {
  # build.sh and atlas-lib.pl are copied unchanged into a KB, so CI builds without the plugin.
  cmp -s "$S/atlas-build.sh" "$EXKB/atlas/build.sh" || fail "example atlas/build.sh differs from scripts/atlas-build.sh"
  cmp -s "$S/atlas-lib.pl" "$EXKB/atlas/atlas-lib.pl" || fail "example atlas/atlas-lib.pl differs from scripts/atlas-lib.pl"
  [ ! -e "$EXKB/atlas/dist" ] || ! git -C "$ROOT" ls-files --error-unmatch "examples/brightwater-booking-app/atlas/dist" >/dev/null 2>&1 \
    || fail "atlas/dist is committed"
  grep -qx 'dist/' "$EXKB/atlas/.gitignore" || fail "atlas/.gitignore doesn't ignore dist/"
}

test_check_index_treats_atlas_code_as_generated() {
  new_kb kb
  mkdir -p kb/atlas/dist
  touch kb/atlas/build.sh kb/atlas/extract.pl kb/atlas/template.html kb/atlas/dist/index.html kb/atlas/dist/notes.md
  printf -- '---\ntitle: Atlas design\n---\n' > kb/atlas/design.md
  run bash "$S/check-index.sh" --full kb
  assert_not_contains "NO SIDECAR"
  assert_not_contains "dist"
  assert_contains "NOT INDEXED: atlas/design.md"
}

test_atlas_lib_parses_kb_markdown() {
  new_kb kb
  mkdir -p kb/domain
  cat > kb/domain/kpis.md <<'EOF'
---
title: "KPIs: the list"
type: note
tags: [kpi, metrics]
created: 2026-12-01
updated: 2026-12-03
sources:
  - ../sources/a.pdf
  - ../sources/b.pdf
status: confirmed
---

# KPIs

## Conversion rate

| Field | Value |
|---|---|
| Definition | bookings ÷ visits, `a|b` kept |
| Source | [CRM](../technical/crm.md#export) |

```
| not | a table |
|---|---|
```
EOF
  run perl -Mutf8 -e 'binmode STDOUT, ":utf8"; require shift; my $n = read_note("kb", "domain/kpis.md");
    my $kv = kv_table($n, "Conversion rate"); my ($l) = @{ cell_links($n, $kv->{Source}) };
    print join "|", $n->{title}, scalar @{ $n->{fm}{sources} }, $n->{fm}{tags}[1], plain($kv->{Definition}),
      $l->{path}, $l->{anchor}, anchor("Zażółć — Ü test!"), slug("Zażółć gęślą"), scalar @{ tables($n) };' "$S/atlas-lib.pl"
  assert_status 0
  assert_eq "$output" "KPIs: the list|2|metrics|bookings ÷ visits, a|b kept|technical/crm.md|export|zażółć--ü-test|zazolc-gesla|1"
}

test_atlas_lib_conventions_are_configurable() {
  mkdir -p v/.obsidian v/templates v/notes
  printf -- '---\nstate: wip\nlabels: [private]\nmodified: 2026-11-02\n---\n# A\n' > v/notes/a.md
  printf -- '---\nstate: done\n---\n# B\n\n> [!secret] hidden\n> [!note] kept\n' > v/notes/b.md
  touch v/templates/t.md v/.obsidian/x.md v/README.md
  # Defaults are project-archivist's: README.md skipped, templates/ read, no status or tags recognised here.
  run perl -e 'require shift; print join ",", kb_notes("v")' "$S/atlas-lib.pl"
  assert_eq "$output" "notes/a.md,notes/b.md,templates/t.md"
  run perl -e 'require shift;
    conventions(skip_dirs => ["templates"], skip_files => [], status_field => "state", tags_field => "labels",
      hidden_statuses => ["done"], client_hidden_statuses => ["wip"], client_hidden_tags => ["PRIVATE"],
      callouts => { secret => { label => "Secret: ", client => "drop" } }, date_fields => ["modified"]);
    my ($a, $b) = map { read_note("v", $_) } "notes/a.md", "notes/b.md";
    my $at = new_atlas(kb => "v", audience => "client", kinds => { n => { label => "N" } });
    add_item($at, $a, kind => "n", title => "A");
    print join("|", join(",", kb_notes("v")), visible($a, "internal"), visible($a, "client"), visible($b, "internal"),
      $at->{as_of}, $at->{items}{"n/a"}{status}, strip_callouts("> [!secret] x\n> [!note] y", "client"),
      strip_callouts("> [!secret] x", "internal")), "\n";
    eval { conventions(bogus => 1) }; print $@; eval { conventions(skip_dirs => "x") }; print $@;' "$S/atlas-lib.pl"
  assert_status 0
  assert_contains "README.md,notes/a.md,notes/b.md|1|0|0|2026-11-02|wip|y|Secret: x"
  assert_contains "unknown key 'bogus'"
  assert_contains "'skip_dirs' must be a list ([...])"
}

# --- runner ---------------------------------------------------------------------------------------------------------

TMP_BASE=$(mktemp -d "${TMPDIR:-/tmp}/kb-tests.XXXXXX")
trap 'rm -rf "$TMP_BASE"' EXIT

for t in $(declare -F | awk '{print $3}' | grep '^test_'); do
  case "$t" in *"$FILTER"*) ;; *) continue ;; esac
  dir="$TMP_BASE/$t"; mkdir -p "$dir"
  if err=$( cd "$dir" && export CLAUDE_PLUGIN_DATA="$dir/.plugin-data" && unset CLAUDE_PROJECT_DIR && set +e && "$t" 2>&1 >/dev/null ); then
    PASS=$((PASS + 1)); echo "ok   $t"
  else
    FAIL=$((FAIL + 1)); FAILED="$FAILED $t"; echo "FAIL $t"; [ -n "$err" ] && printf '%s\n' "$err"
  fi
done

echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
